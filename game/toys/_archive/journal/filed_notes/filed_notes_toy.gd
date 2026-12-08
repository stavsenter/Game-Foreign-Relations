## JOURNAL TOY C · "Filed notes" (player files, journal comments)
## The opposite of toys A and B: what you see and hear lands as raw scraps in an inbox.
## YOU decide where each one goes and how sure you are. The reporter's later self
## scribbles in the margin when you claim more than you know. Lessons still write
## themselves. Question this toy asks: is filing a fun verb or a chore?
extends Control

const Style = preload("res://toys/_archive/journal/_shared/style.gd")
const JournalStore = preload("res://toys/_archive/journal/_shared/journal_store.gd")
const WorldPanel = preload("res://toys/_archive/journal/_shared/world_panel.gd")
const DeathOverlay = preload("res://toys/_archive/journal/_shared/death_overlay.gd")

const SAVE := "user://journal_toy_filed_notes_extra.json"
const FILE_SECTIONS := ["Rules", "Words", "People", "Places", "Rumors", "Visions"]
const CERTAINTY := ["heard", "observed", "confirmed", "photographed"]
const OVERCLAIM := [
	"Says who?",
	"Confirmed by one source. The source was also selling eggs.",
	"Is this a fact or a hope?",
	"You weren't there. You were in a ditch.",
	"Underline this when it stops being gossip.",
]
const WRONG_SHELF := "Filed under %s. Reads more like %s."

var store: JournalStore
var world_panel: WorldPanel
var overlay: DeathOverlay
var inbox: Array = []    # [{ "text", "entry", "status", "run" }]
var filed: Array = []    # [{ "text", "entry", "status", "section", "certainty", "run" }]
var selected := -1
var pick_section := ""
var pick_certainty := ""
var page_section := "Rules"
var _pending_death := false

var inbox_list: VBoxContainer
var file_panel: VBoxContainer
var file_preview: Label
var section_buttons := {}
var certainty_buttons := {}
var file_button: Button
var page: VBoxContainer
var tab_buttons := {}
var toast_box: VBoxContainer

# knobs
var margin_notes := true
var catch_wrong_shelf := false
var lose_unfiled_on_death := true


func _ready() -> void:
	theme = Style.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	store = JournalStore.new("user://journal_toy_filed_notes.json")
	_load_extra()

	var bg := ColorRect.new()
	bg.color = Style.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var root := HBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	world_panel = WorldPanel.new()
	world_panel.setup(store, "Each button is something that happens in a run. You get raw scraps. Filing them is your job.", ["confiscate"])
	world_panel.discovery_chosen.connect(_on_discovery)
	world_panel.burn_requested.connect(_on_burn)
	root.add_child(world_panel)

	# --- inbox column
	var mid := MarginContainer.new()
	mid.custom_minimum_size.x = 380
	for m in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		mid.add_theme_constant_override(m, 12)
	root.add_child(mid)
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 8)
	mid.add_child(mv)
	mv.add_child(Style.label("TOY C · FILED NOTES", 13, Style.DIM, true))
	var knobs := VBoxContainer.new()
	mv.add_child(knobs)
	_knob(knobs, "Margin notes when you overclaim", margin_notes, func(v): margin_notes = v; _rebuild_page())
	_knob(knobs, "Margin notes catch the wrong section", catch_wrong_shelf, func(v): catch_wrong_shelf = v; _rebuild_page())
	_knob(knobs, "Unfiled scraps are lost when you die", lose_unfiled_on_death, func(v): lose_unfiled_on_death = v)
	mv.add_child(Style.label("INBOX: scraps, unsorted", 16, Style.PAPER, true))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mv.add_child(sc)
	inbox_list = VBoxContainer.new()
	inbox_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(inbox_list)

	file_panel = VBoxContainer.new()
	file_panel.add_theme_constant_override("separation", 6)
	mv.add_child(file_panel)
	file_preview = Style.label("", 14, Style.PAPER)
	file_panel.add_child(file_preview)
	file_panel.add_child(Style.label("File under:", 13, Style.DIM))
	var sf := HFlowContainer.new()
	file_panel.add_child(sf)
	for s in FILE_SECTIONS:
		var b := _small_toggle(s)
		b.pressed.connect(func(): pick_section = s; _refresh_filing())
		sf.add_child(b)
		section_buttons[s] = b
	file_panel.add_child(Style.label("How sure are you?", 13, Style.DIM))
	var cf := HFlowContainer.new()
	file_panel.add_child(cf)
	for c in CERTAINTY:
		var b := _small_toggle(store.world.status_labels[c])
		b.pressed.connect(func(): pick_certainty = c; _refresh_filing())
		cf.add_child(b)
		certainty_buttons[c] = b
	var row := HBoxContainer.new()
	file_panel.add_child(row)
	file_button = Button.new()
	file_button.text = "File it"
	file_button.pressed.connect(_file_selected)
	row.add_child(file_button)
	var toss := Button.new()
	toss.text = "Throw it away"
	toss.pressed.connect(func():
		if selected >= 0:
			inbox.remove_at(selected)
			selected = -1
			_save_extra()
			_rebuild_inbox())
	row.add_child(toss)

	# --- journal column
	var right := MarginContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for m in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		right.add_theme_constant_override(m, 12)
	root.add_child(right)
	var rv := VBoxContainer.new()
	right.add_child(rv)
	var tabs := HFlowContainer.new()
	rv.add_child(tabs)
	for s in store.world.sections:
		var b := _small_toggle(s)
		b.pressed.connect(func(): page_section = s; _rebuild_page())
		tabs.add_child(b)
		tab_buttons[s] = b
	var paper := PanelContainer.new()
	paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	paper.add_theme_stylebox_override("panel", Style.box(Style.PAPER, Style.PAPER_DARK, 2, 2, 18))
	rv.add_child(paper)
	var ps := ScrollContainer.new()
	ps.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	paper.add_child(ps)
	page = VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 14)
	ps.add_child(page)
	toast_box = VBoxContainer.new()
	toast_box.custom_minimum_size.y = 60
	rv.add_child(toast_box)

	overlay = DeathOverlay.new()
	add_child(overlay)
	overlay.finished.connect(_on_overlay_done)
	_rebuild_inbox()
	_rebuild_page()


func _knob(parent: Control, text: String, value: bool, cb: Callable) -> void:
	var c := CheckBox.new()
	c.text = text
	c.button_pressed = value
	c.add_theme_font_size_override("font_size", 13)
	c.toggled.connect(cb)
	parent.add_child(c)


func _small_toggle(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.add_theme_font_size_override("font_size", 13)
	return b


func _rebuild_inbox() -> void:
	for c in inbox_list.get_children():
		c.queue_free()
	if inbox.is_empty():
		inbox_list.add_child(Style.label("(empty)", 14, Style.DIM))
	for i in inbox.size():
		var b := Button.new()
		b.text = inbox[i].text
		b.toggle_mode = true
		b.button_pressed = (i == selected)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 14)
		b.add_theme_font_override("font", Style.font(false, true))
		b.pressed.connect(func(): selected = i; pick_section = ""; pick_certainty = ""; _rebuild_inbox())
		inbox_list.add_child(b)
	_refresh_filing()


func _refresh_filing() -> void:
	file_panel.visible = selected >= 0 and selected < inbox.size()
	if not file_panel.visible:
		return
	file_preview.text = "\"%s\"" % inbox[selected].text
	for s in section_buttons:
		section_buttons[s].button_pressed = (s == pick_section)
	for c in certainty_buttons:
		certainty_buttons[c].button_pressed = (c == pick_certainty)
	file_button.disabled = pick_section == "" or pick_certainty == ""


func _file_selected() -> void:
	var s: Dictionary = inbox[selected]
	filed.append({"text": s.text, "entry": s.entry, "status": s.status,
		"section": pick_section, "certainty": pick_certainty, "run": store.run})
	inbox.remove_at(selected)
	selected = -1
	page_section = pick_section
	_save_extra()
	_rebuild_inbox()
	_rebuild_page(filed.size() - 1)


func _rebuild_page(animate_index := -1) -> void:
	for s in tab_buttons:
		var n := 0
		for f in filed:
			if f.section == s:
				n += 1
		if s == "Lessons":
			n = store.known_in_section("Lessons").size()
		tab_buttons[s].text = "%s (%d)" % [s, n]
		tab_buttons[s].button_pressed = (s == page_section)
	for c in page.get_children():
		c.queue_free()
	page.add_child(Style.label(page_section.to_upper(), 22, Style.INK, true))
	if page_section == "Lessons":
		page.add_child(Style.label("(These write themselves. Dying is very clear about what it means.)", 13, Style.PENCIL))
		for id in store.known_in_section("Lessons"):
			page.add_child(Style.label("%s   %s" % [store.title_of(id), store.entry_text(id)], 16, Style.INK))
		return
	var any := false
	for i in filed.size():
		var f: Dictionary = filed[i]
		if f.section != page_section:
			continue
		any = true
		var v := VBoxContainer.new()
		var head := HBoxContainer.new()
		v.add_child(head)
		head.add_child(Style.stamp(store.world.status_labels[f.certainty], Style.STATUS_COLORS[f.certainty]))
		head.add_child(Style.label("  run %d" % int(f.run), 12, Style.PENCIL))
		var body := Style.label(f.text, 16, Style.INK)
		body.add_theme_font_override("font", Style.font(false, true))
		v.add_child(body)
		var note := _margin_note(f, i)
		if note != "":
			var nl := Style.label("    <- " + note, 14, Style.RED)
			nl.add_theme_font_override("font", Style.font(false, true))
			v.add_child(nl)
		page.add_child(v)
		if i == animate_index:
			Style.typewrite(body, 80.0)
	if not any:
		page.add_child(Style.label("(blank page)", 16, Style.PENCIL))


func _margin_note(f: Dictionary, i: int) -> String:
	var notes := []
	if margin_notes and CERTAINTY.find(f.certainty) > CERTAINTY.find(f.status):
		notes.append(OVERCLAIM[(i * 7 + f.text.length()) % OVERCLAIM.size()])
	var true_section: String = store.entry(f.entry).get("section", "")
	if catch_wrong_shelf and true_section != f.section:
		notes.append(WRONG_SHELF % [f.section, true_section])
	return "  ".join(notes)


func _toast(text: String) -> void:
	var l := Style.label(text, 14, Style.PAPER)
	toast_box.add_child(l)
	var t := l.create_tween()
	t.tween_interval(3.0)
	t.tween_property(l, "modulate:a", 0.0, 0.8)
	t.tween_callback(l.queue_free)


func _on_discovery(d: Dictionary) -> void:
	var n := 0
	for g in d.get("grants", []):
		if store.entry(g.entry).get("section", "") == "Lessons":
			continue
		inbox.append({"text": g.get("scrap", store.entry_text(g.entry, g.status)), "entry": g.entry, "status": g.status, "run": store.run})
		n += 1
	var changes := store.apply_discovery(d)   # only lessons are shown from this
	_save_extra()
	_rebuild_inbox()
	if d.get("death", false):
		var lesson := "(You already knew this one. You did it anyway.)"
		for c in changes:
			if store.entry(c.id).section == "Lessons":
				lesson = store.entry_text(c.id)
		world_panel.set_all_disabled(true)
		_pending_death = true
		overlay.play(d.cause, lesson, store.run + 1)
	else:
		_toast("%d new scrap%s in the inbox." % [n, "" if n == 1 else "s"])


func _on_overlay_done(seconds: float) -> void:
	world_panel.set_all_disabled(false)
	if not _pending_death:
		return
	_pending_death = false
	store.next_run()
	world_panel.new_run()
	if lose_unfiled_on_death and not inbox.is_empty():
		_toast("%d unfiled scrap%s stayed in the ditch with you." % [inbox.size(), "" if inbox.size() == 1 else "s"])
		inbox.clear()
	selected = -1
	page_section = "Lessons"
	_save_extra()
	_rebuild_inbox()
	_rebuild_page()
	_toast("Back at the crash in %.1f s (target: under 10)." % seconds)


func _on_burn() -> void:
	store.burn()
	inbox.clear()
	filed.clear()
	selected = -1
	_save_extra()
	_rebuild_inbox()
	_rebuild_page()
	_toast("You burned the journal. Every run is the first run again.")


func _save_extra() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"inbox": inbox, "filed": filed}, "  "))


func _load_extra() -> void:
	if FileAccess.file_exists(SAVE):
		var d := JournalStore.load_json(SAVE)
		inbox = d.get("inbox", [])
		filed = d.get("filed", [])


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and event.keycode == KEY_ESCAPE:
		get_tree().change_scene_to_file("res://toys/_archive/journal/journal_toys.tscn")
