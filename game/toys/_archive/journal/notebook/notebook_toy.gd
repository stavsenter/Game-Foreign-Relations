## JOURNAL TOY A · "Notebook pages"
## The journal as a physical notebook with section tabs. Entries write themselves in
## (typewriter), carry a status stamp, and list unpulled threads. Knowledge persists
## across fake deaths. Also tries the "notebook confiscated" idea.
extends Control

const Style = preload("res://toys/_archive/journal/_shared/style.gd")
const JournalStore = preload("res://toys/_archive/journal/_shared/journal_store.gd")
const WorldPanel = preload("res://toys/_archive/journal/_shared/world_panel.gd")
const DeathOverlay = preload("res://toys/_archive/journal/_shared/death_overlay.gd")

var store: JournalStore
var world_panel: WorldPanel
var overlay: DeathOverlay

var section := "Rules"
var unseen := {}            # section -> true when it has changes the player hasn't looked at
var confiscated := false
var tab_buttons := {}
var page: VBoxContainer
var page_scroll: ScrollContainer
var paper: PanelContainer
var gone_label: Label
var toast_box: VBoxContainer
var page_title: Label

# Tuning knobs (on screen)
var auto_flip := true
var cps := 70.0
var show_threads := true
var show_hints := false
var confiscation_hides := true


func _ready() -> void:
	theme = Style.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	store = JournalStore.new("user://journal_toy_notebook.json")

	var bg := ColorRect.new()
	bg.color = Style.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root := HBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	world_panel = WorldPanel.new()
	world_panel.setup(store, "Each button is something that happens in a run. Deaths end the run. The notebook keeps what you learned.")
	world_panel.discovery_chosen.connect(_on_discovery)
	world_panel.burn_requested.connect(_on_burn)
	root.add_child(world_panel)

	var right := MarginContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for m in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		right.add_theme_constant_override(m, 18)
	root.add_child(right)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 6)
	right.add_child(rv)

	rv.add_child(Style.label("TOY A · NOTEBOOK PAGES", 13, Style.DIM, true))
	rv.add_child(_build_knobs())

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 2)
	rv.add_child(tabs)
	for s in store.world.sections:
		var b := Button.new()
		b.toggle_mode = true
		b.add_theme_font_size_override("font_size", 14)
		b.pressed.connect(_flip_to.bind(s))
		tabs.add_child(b)
		tab_buttons[s] = b

	paper = PanelContainer.new()
	paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	paper.add_theme_stylebox_override("panel", Style.box(Style.PAPER, Style.PAPER_DARK, 2, 2, 22))
	rv.add_child(paper)
	var pv := VBoxContainer.new()
	paper.add_child(pv)
	page_title = Style.label("", 22, Style.INK, true)
	pv.add_child(page_title)
	page_scroll = ScrollContainer.new()
	page_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pv.add_child(page_scroll)
	page = VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 18)
	page_scroll.add_child(page)

	gone_label = Style.label("The notebook is gone. A guard has it.\nYou remember what you remember. It is less than you thought.\n\n(Anything you learn now still counts. You just can't read it until the next run.)", 18, Style.TEXT)
	gone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gone_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gone_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	gone_label.visible = false
	rv.add_child(gone_label)

	toast_box = VBoxContainer.new()
	toast_box.custom_minimum_size.y = 70
	toast_box.alignment = BoxContainer.ALIGNMENT_END
	rv.add_child(toast_box)

	overlay = DeathOverlay.new()
	add_child(overlay)
	overlay.finished.connect(_on_overlay_done)

	_refresh_tabs()
	_rebuild_page([])


func _build_knobs() -> Control:
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 16)
	var add_check := func(text: String, value: bool, cb: Callable):
		var c := CheckBox.new()
		c.text = text
		c.button_pressed = value
		c.add_theme_font_size_override("font_size", 13)
		c.toggled.connect(cb)
		h.add_child(c)
	add_check.call("Auto-flip to new entry", auto_flip, func(v): auto_flip = v)
	add_check.call("Show unpulled threads", show_threads, func(v): show_threads = v; _rebuild_page([]))
	add_check.call("...with hints", show_hints, func(v): show_hints = v; _rebuild_page([]))
	add_check.call("Search takes the notebook", confiscation_hides, func(v): confiscation_hides = v)
	var sl_box := HBoxContainer.new()
	sl_box.add_child(Style.label("Ink speed", 13, Style.DIM))
	var sl := HSlider.new()
	sl.min_value = 15
	sl.max_value = 250
	sl.value = cps
	sl.custom_minimum_size = Vector2(120, 20)
	sl.value_changed.connect(func(v): cps = v)
	sl_box.add_child(sl)
	h.add_child(sl_box)
	return h


func _flip_to(s: String, animate: Array = []) -> void:
	section = s
	unseen.erase(s)
	_refresh_tabs()
	_rebuild_page(animate)


func _refresh_tabs() -> void:
	for s in tab_buttons:
		var n: int = store.known_in_section(s).size()
		var b: Button = tab_buttons[s]
		b.text = "%s%s (%d)" % ["* " if unseen.has(s) else "", s, n]
		b.button_pressed = (s == section)
		b.add_theme_color_override("font_color", Style.RED if unseen.has(s) else Style.TEXT)
		b.disabled = confiscated


func _rebuild_page(animate: Array) -> void:
	paper.visible = not confiscated
	gone_label.visible = confiscated
	if confiscated:
		return
	for c in page.get_children():
		c.queue_free()
	page_title.text = section.to_upper()
	var ids := store.known_in_section(section)
	if ids.is_empty():
		page.add_child(Style.label("(blank page)", 16, Style.PENCIL))
		return
	var delay := 0.0
	for id in ids:
		var w := _entry_widget(id)
		page.add_child(w)
		if id in animate:
			var body: Label = w.get_meta("body")
			body.visible_ratio = 0.0
			get_tree().create_timer(delay).timeout.connect(func(): Style.typewrite(body, cps))
			delay += body.text.length() / cps + 0.3
			# Make sure the new entry is on screen.
			get_tree().process_frame.connect(func(): page_scroll.ensure_control_visible(w), CONNECT_ONE_SHOT)


func _entry_widget(id: String) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	v.add_child(head)
	var title := Style.label(store.title_of(id), 18, Style.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var st: String = store.status_of(id)
	head.add_child(Style.stamp(store.status_label(id), Style.STATUS_COLORS.get(st, Style.INK)))
	var body := Style.label(store.entry_text(id), 16, Style.INK)
	v.add_child(body)
	v.set_meta("body", body)
	var r: int = store.known[id].run
	if r == store.run:
		v.add_child(Style.label("(this run)", 12, Style.RED))
	if show_threads:
		var open := store.unexplored_links(id)
		if not open.is_empty():
			var txt := "... %d thread%s left to pull" % [open.size(), "" if open.size() == 1 else "s"]
			if show_hints:
				var hints := []
				for l in open:
					hints.append(store.entry(l).get("hint", "?"))
				txt += ": " + "  /  ".join(hints)
			var tl := Style.label(txt, 13, Style.PENCIL)
			tl.add_theme_font_override("font", Style.font(false, true))
			v.add_child(tl)
	return v


func _toast(text: String) -> void:
	var l := Style.label(text, 14, Style.PAPER)
	toast_box.add_child(l)
	var t := l.create_tween()
	t.tween_interval(3.0)
	t.tween_property(l, "modulate:a", 0.0, 0.8)
	t.tween_callback(l.queue_free)


func _on_discovery(d: Dictionary) -> void:
	if d.get("confiscate", false):
		if confiscation_hides:
			confiscated = true
			world_panel.set_all_disabled(true)
			overlay.play(d.get("cause", ""), "", store.run, "confiscate", cps)
		else:
			_toast("They searched you and gave the notebook back. Slightly damp.")
		return

	var changes := store.apply_discovery(d)
	if d.get("death", false):
		var lesson := ""
		for c in changes:
			if store.entry(c.id).get("section", "") == "Lessons":
				lesson = store.entry_text(c.id)
		if lesson == "":
			lesson = "(You already knew this one. You did it anyway.)"
		for c in changes:
			unseen[store.entry(c.id).section] = true
		world_panel.set_all_disabled(true)
		_pending_death = true
		overlay.play(d.cause, lesson, store.run + 1, "death", cps)
		return

	if changes.is_empty():
		_toast("Nothing new. The journal already knows this.")
		return
	var animate := []
	for c in changes:
		var e := store.entry(c.id)
		_toast("Journal %s: %s > %s" % ["updated" if c.kind == "upgraded" else "entry", e.section, store.title_of(c.id)])
		animate.append(c.id)
		if not confiscated:
			unseen[e.section] = true
	if confiscated:
		_toast("(No notebook. You'll have to remember it.)")
		return
	if auto_flip:
		_flip_to(store.entry(changes[0].id).section, animate)
	else:
		if unseen.has(section):
			unseen.erase(section)
		_refresh_tabs()
		_rebuild_page(animate)


func _on_overlay_done(seconds: float) -> void:
	world_panel.set_all_disabled(false)
	if _pending_death:
		_pending_death = false
		store.next_run()
		confiscated = false
		world_panel.new_run()
		_toast("Back at the crash in %.1f s (target: under 10)." % seconds)
		_flip_to("Lessons")
	else:
		# Confiscation screen closed; the run goes on without the notebook.
		world_panel.refresh()
		for id in world_panel.used:
			world_panel.buttons[id].disabled = true
		_refresh_tabs()
		_rebuild_page([])


var _pending_death := false


func _on_burn() -> void:
	store.burn()
	unseen.clear()
	confiscated = false
	section = "Rules"
	_refresh_tabs()
	_rebuild_page([])
	_toast("You burned the journal. Every run is the first run again.")


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and event.keycode == KEY_ESCAPE:
		get_tree().change_scene_to_file("res://toys/_archive/journal/journal_toys.tscn")
