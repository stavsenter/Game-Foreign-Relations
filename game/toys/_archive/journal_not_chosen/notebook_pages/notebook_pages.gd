## Journal toy 1 · Notebook pages.
## Built only from Stav's answers (2026-12-08): a physical notebook; a mix of entries that
## appear automatically, notes the player writes, and pinned photos; open leads
## ("more to find"); what you saw and what you can prove clearly marked (photos and
## documents are proof); only knowledge carries over between runs.
## Sections are the ones in GDD 06 (rules, words, people, places, routes, rumors).
## Entries come from _shared/entries.json (only things Stav decided). Look = placeholder.
extends Control

const U := preload("res://toys/_shared/toy_util.gd")
const P := preload("res://toys/journal/_shared/page_ui.gd")
const Data := preload("res://toys/journal/_shared/journal_data.gd")

var data: Data
var page_name := "Rules"
var cps := 60.0
var fresh := ""                 # entry to write in on the next rebuild
var tabs := {}
var page: VBoxContainer
var scroll: ScrollContainer
var run_label: Label
var toast: Label
var photo_tex: Texture2D


func _ready() -> void:
	data = Data.new("user://journal_toy_notebook_pages.json")
	photo_tex = U.noise_still(120, 80, 7, Color(1.0, 0.95, 0.85))
	U.bg(self)
	var root := HBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	# --- left: stand-in controls
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 300
	left.add_theme_constant_override("separation", 10)
	var lm := MarginContainer.new()
	for m in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		lm.add_theme_constant_override(m, 16)
	lm.add_child(left)
	root.add_child(lm)
	left.add_child(U.label("JOURNAL · NOTEBOOK PAGES", 18))
	left.add_child(U.label("Stand-ins for playing a run. Esc: toy menu.", 14, U.DIM))
	run_label = U.label("", 16, U.RED)
	left.add_child(run_label)
	var learn := Button.new()
	learn.text = "The journal learns something"
	learn.pressed.connect(_learn)
	left.add_child(learn)
	var die := Button.new()
	die.text = "Fake death: new run\n(knowledge stays)"
	die.pressed.connect(func(): data.fake_death(); _toast("Run %d. The journal kept everything." % data.run); _refresh())
	left.add_child(die)
	left.add_child(U.label("Write-in speed", 14, U.DIM))
	var sl := HSlider.new()
	sl.min_value = 15
	sl.max_value = 300
	sl.value = cps
	sl.value_changed.connect(func(v): cps = v)
	left.add_child(sl)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(spacer)
	toast = U.label("", 15)
	left.add_child(toast)
	var wipe := Button.new()
	wipe.text = "Wipe save"
	wipe.pressed.connect(func(): data.wipe(); _toast("Save wiped."); _refresh())
	left.add_child(wipe)

	# --- right: the notebook
	var rm := MarginContainer.new()
	rm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for m in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		rm.add_theme_constant_override(m, 16)
	root.add_child(rm)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 0)
	rm.add_child(rv)
	var tabrow := HFlowContainer.new()
	rv.add_child(tabrow)
	for s in data.sections + ["Open leads", "My notes"]:
		var b := Button.new()
		b.toggle_mode = true
		b.pressed.connect(func(): page_name = s; _refresh())
		tabrow.add_child(b)
		tabs[s] = b
	var paper := PanelContainer.new()
	paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	paper.add_theme_stylebox_override("panel", P.box(P.PAPER, P.PAPER_EDGE, 2, 24))
	rv.add_child(paper)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	paper.add_child(scroll)
	page = VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 20)
	scroll.add_child(page)
	_refresh()


func _learn() -> void:
	var id := data.learn_next()
	if id == "":
		_toast("The journal has every sample entry.")
		return
	fresh = id
	page_name = data.entry(id).section
	_toast("The journal wrote something new.")
	_refresh()


func _toast(t: String) -> void:
	toast.text = t


func _refresh() -> void:
	run_label.text = "RUN %d" % data.run
	for s in tabs:
		var n: int = data.open_leads().size() if s == "Open leads" else (0 if s == "My notes" else data.in_section(s).size())
		tabs[s].text = s if s == "My notes" else "%s (%d)" % [s, n]
		tabs[s].button_pressed = s == page_name
	for c in page.get_children():
		c.queue_free()
	page.add_child(P.label(page_name.to_upper(), 24))
	if page_name == "Open leads":
		_leads_page()
	elif page_name == "My notes":
		_notes_page()
	else:
		var ids := data.in_section(page_name)
		if ids.is_empty():
			page.add_child(P.label("(blank page)", 16, P.PENCIL))
		for id in ids:
			page.add_child(_entry(id))
	fresh = ""


func _entry(id: String) -> Control:
	var e := data.entry(id)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	var m := P.mark(e.get("mark", ""))
	if m:
		v.add_child(m)
	if e.get("photo", false):
		v.add_child(P.photo(photo_tex))
	var body := P.label(e.text, 18)
	v.add_child(body)
	if id == fresh:
		P.write_in(body, cps)
		get_tree().process_frame.connect(func(): if is_instance_valid(v) and v.is_inside_tree(): scroll.ensure_control_visible(v), CONNECT_ONE_SHOT)
	for l in e.get("leads", []):
		v.add_child(P.label("-> more to find: " + l, 15, P.LEAD))
	var note := LineEdit.new()
	note.placeholder_text = "write a note..."
	note.text = data.notes.get(id, "")
	note.add_theme_color_override("font_color", P.NOTE)
	note.add_theme_stylebox_override("normal", P.box(Color(0, 0, 0, 0.04), Color(0, 0, 0, 0.15), 1, 6))
	note.text_changed.connect(func(t): data.notes[id] = t; data.save())
	v.add_child(note)
	return v


func _leads_page() -> void:
	var leads := data.open_leads()
	if leads.is_empty():
		page.add_child(P.label("(no open leads)", 16, P.PENCIL))
	for pair in leads:
		page.add_child(P.label("-> " + pair[1], 18, P.LEAD))
		page.add_child(P.label("   from: " + data.entry(pair[0]).text, 14, P.PENCIL))


func _notes_page() -> void:
	var t := TextEdit.new()
	t.custom_minimum_size.y = 600
	t.placeholder_text = "Write anything here."
	t.text = data.notes.get("free", "")
	t.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	t.add_theme_color_override("font_color", P.NOTE)
	t.add_theme_stylebox_override("normal", P.box(Color(0, 0, 0, 0.03), Color(0, 0, 0, 0.15), 1, 8))
	t.text_changed.connect(func(): data.notes["free"] = t.text; data.save())
	page.add_child(t)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and event.keycode == KEY_ESCAPE:
		U.back_to_menu(get_tree())
