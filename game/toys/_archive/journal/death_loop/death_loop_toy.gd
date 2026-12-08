## JOURNAL TOY E · "Death loop"
## The journal inside a tiny playable run. Text decisions, fast deaths, the lesson writes
## itself, back to the crash. Knowledge in the journal opens new choices (Outer Wilds:
## knowledge is the key). Words in the invented script translate once the journal knows them.
## Times the restart (target < 10 s) and the run (solved run target < 20 min; here, seconds).
extends Control

const Style = preload("res://toys/_archive/journal/_shared/style.gd")
const JournalStore = preload("res://toys/_archive/journal/_shared/journal_store.gd")
const DeathOverlay = preload("res://toys/_archive/journal/_shared/death_overlay.gd")
const Glyphs = preload("res://toys/_archive/journal/_shared/glyphs.gd")
const DATA := "res://toys/_archive/journal/death_loop/loop.json"

var store: JournalStore
var glyphs: Glyphs
var data: Dictionary
var overlay: DeathOverlay
var node_id := ""
var run_started_ms := 0
var last_restart := -1.0
var escapes := 0
var fresh := {}          # entry ids written this run, for highlighting
var _pending_death := false

var story: RichTextLabel
var choices_box: VBoxContainer
var journal_box: VBoxContainer
var status_label: Label
var toast_box: VBoxContainer

# knobs
var margin_notes := false
var show_locked := false
var cps := 90.0


func _ready() -> void:
	theme = Style.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	store = JournalStore.new("user://journal_toy_death_loop.json")
	glyphs = Glyphs.new()
	data = JournalStore.load_json(DATA)

	var bg := ColorRect.new()
	bg.color = Style.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var root := HBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	# --- story column
	var mid := MarginContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for m in ["margin_left", "margin_right"]:
		mid.add_theme_constant_override(m, 48)
	for m in ["margin_top", "margin_bottom"]:
		mid.add_theme_constant_override(m, 24)
	root.add_child(mid)
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 18)
	mid.add_child(mv)
	mv.add_child(Style.label("TOY E · DEATH LOOP", 13, Style.DIM, true))
	status_label = Style.label("", 14, Style.PAPER_DARK, true)
	mv.add_child(status_label)
	var knobs := HFlowContainer.new()
	knobs.add_theme_constant_override("h_separation", 16)
	mv.add_child(knobs)
	_knob(knobs, "Journal margin notes on risky choices", margin_notes, func(v): margin_notes = v; _show_node())
	_knob(knobs, "Show locked choices as ???", show_locked, func(v): show_locked = v; _show_node())
	var restart := Button.new()
	restart.text = "Burn journal + restart"
	restart.add_theme_font_size_override("font_size", 13)
	restart.pressed.connect(func(): store.burn(); escapes = 0; _start_run(); _rebuild_journal(); _toast("Journal burned. You know nothing. You never did."))
	knobs.add_child(restart)

	story = RichTextLabel.new()
	story.bbcode_enabled = true
	story.fit_content = true
	story.scroll_active = false
	story.add_theme_font_size_override("normal_font_size", 21)
	story.add_theme_color_override("default_color", Color("ddd6c6"))
	story.add_theme_constant_override("line_separation", 6)
	mv.add_child(story)
	choices_box = VBoxContainer.new()
	choices_box.add_theme_constant_override("separation", 8)
	mv.add_child(choices_box)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mv.add_child(spacer)
	toast_box = VBoxContainer.new()
	mv.add_child(toast_box)

	# --- journal column
	var paper := PanelContainer.new()
	paper.custom_minimum_size.x = 400
	paper.add_theme_stylebox_override("panel", Style.box(Style.PAPER, Style.PAPER_DARK, 2, 0, 16))
	root.add_child(paper)
	var ps := ScrollContainer.new()
	ps.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	paper.add_child(ps)
	journal_box = VBoxContainer.new()
	journal_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	journal_box.add_theme_constant_override("separation", 6)
	ps.add_child(journal_box)

	overlay = DeathOverlay.new()
	add_child(overlay)
	overlay.finished.connect(_on_overlay_done)

	_start_run()
	_rebuild_journal()


func _knob(parent: Control, text: String, value: bool, cb: Callable) -> void:
	var c := CheckBox.new()
	c.text = text
	c.button_pressed = value
	c.add_theme_font_size_override("font_size", 13)
	c.toggled.connect(cb)
	parent.add_child(c)


func _start_run() -> void:
	run_started_ms = Time.get_ticks_msec()
	fresh.clear()
	_go(data.start)


func _go(id: String) -> void:
	node_id = id
	var n: Dictionary = data.nodes[id]
	_grant(n.get("grants", []))
	_show_node()
	Style.typewrite(story, cps * 2.0)


func _grant(list: Array) -> void:
	var any := false
	for g in list:
		var kind := store.grant(g[0], g[1])
		if kind != "":
			fresh[g[0]] = true
			any = true
			var e := store.entry(g[0])
			_toast("Journal %s: %s" % ["updated" if kind == "upgraded" else "+", e.get("title", "") if e.get("title", "") != "" else "a lesson"])
	if any:
		_rebuild_journal()


## Has the journal deciphered this word? (Any known Words entry tagged with it.)
func _knows_word(w: String) -> bool:
	for id in store.known:
		if store.entry(id).get("word", "") == w:
			return true
	return false


func _show_node() -> void:
	var n: Dictionary = data.nodes[node_id]
	story.clear()
	var parts: PackedStringArray = n.text.split("{w:")
	story.append_text(parts[0])
	for i in range(1, parts.size()):
		var close := parts[i].find("}")
		var w := parts[i].substr(0, close)
		if _knows_word(w):
			story.append_text("[color=#9fd18b][%s][/color]" % w)
		else:
			story.add_image(glyphs.word_texture(w, Color("e8dcc0"), 4))
		story.append_text(parts[i].substr(close + 1))
	status_label.text = "RUN %d   ·   deaths %d   ·   escapes %d   ·   last restart %s" % [
		store.run, store.deaths, escapes, ("%.1f s" % last_restart) if last_restart >= 0 else "-"]

	for c in choices_box.get_children():
		c.queue_free()
	for ch in n.choices:
		var reqs: Array = ch.get("requires", [])
		var ok := true
		for r in reqs:
			if not store.is_known(r):
				ok = false
		if not ok and not show_locked:
			continue
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 17)
		if ok:
			b.text = "> " + ch.text
			if not reqs.is_empty():
				b.text += "   (you know this now)"
				b.add_theme_color_override("font_color", Color("9fd18b"))
			b.pressed.connect(_choose.bind(ch))
		else:
			b.text = "> ???   (you don't know enough yet)"
			b.disabled = true
		choices_box.add_child(b)
		if margin_notes and ch.has("note") and store.is_known(ch.note.entry):
			var nl := Style.label("      journal, in the margin: \"%s\"" % ch.note.text, 14, Color("d8c79a"))
			nl.add_theme_font_override("font", Style.font(false, true))
			choices_box.add_child(nl)


func _choose(ch: Dictionary) -> void:
	if ch.has("death"):
		var d: Dictionary = ch.death
		_grant(d.get("grants", []))
		var lesson_id: String = d.get("lesson", "")
		var already := store.is_known(lesson_id)
		_grant([[lesson_id, "confirmed"]])
		var lesson := store.entry_text(lesson_id)
		if already:
			lesson = "(You already knew this one. You did it anyway.)"
		_pending_death = true
		overlay.play(d.cause, lesson, store.run + 1, "death", 45.0)
	elif ch.has("escape"):
		escapes += 1
		var secs := (Time.get_ticks_msec() - run_started_ms) / 1000.0
		_pending_death = false
		overlay.play(ch.escape, "Run time: %.0f seconds. You knew the way." % secs, store.run + 1, "escape", 45.0)
	else:
		_go(ch.goto)


func _on_overlay_done(seconds: float) -> void:
	if _pending_death:
		store.next_run()
		last_restart = seconds
	else:
		store.run += 1
		store.save()
	_pending_death = false
	_start_run()
	_rebuild_journal()


func _rebuild_journal() -> void:
	for c in journal_box.get_children():
		c.queue_free()
	journal_box.add_child(Style.label("JOURNAL", 22, Style.INK, true))
	journal_box.add_child(Style.label("Writes itself. Keeps across runs. Green = written this run.", 12, Style.PENCIL))
	for s in store.world.sections:
		var ids := store.known_in_section(s)
		if ids.is_empty():
			continue
		journal_box.add_child(Style.label(s.to_upper(), 15, Style.PENCIL, true))
		for id in ids:
			var t := store.entry_text(id) if s == "Lessons" else "%s  -  %s" % [store.title_of(id), store.entry_text(id)]
			var l := Style.label(t, 13, Color("2c5a24") if fresh.has(id) else Style.INK)
			journal_box.add_child(l)
			if s != "Lessons":
				journal_box.add_child(Style.stamp(store.status_label(id), Style.STATUS_COLORS.get(store.status_of(id), Style.INK)))


func _toast(text: String) -> void:
	var l := Style.label(text, 14, Style.PAPER)
	toast_box.add_child(l)
	var t := l.create_tween()
	t.tween_interval(2.5)
	t.tween_property(l, "modulate:a", 0.0, 0.6)
	t.tween_callback(l.queue_free)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and event.keycode == KEY_ESCAPE:
		get_tree().change_scene_to_file("res://toys/_archive/journal/journal_toys.tscn")
