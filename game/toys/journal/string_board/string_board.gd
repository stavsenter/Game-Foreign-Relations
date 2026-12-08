## Journal toy 2 · String board.
## The same journal as toy 1 (same answers from Stav, same sample entries), laid out as a
## board instead of pages: entry cards, pinned photos, open leads as "?" cards on a string,
## and the player's own note cards. Drag cards to move them, drag the background to pan,
## wheel to zoom. Look = placeholder.
extends Control

const U := preload("res://toys/_shared/toy_util.gd")
const P := preload("res://toys/journal/_shared/page_ui.gd")
const Data := preload("res://toys/journal/_shared/journal_data.gd")

const CARD_W := 260.0


class Board extends Control:
	var toy
	func _draw() -> void:
		for s in toy.strings:
			var a: Control = toy.cards.get(s[0])
			var b: Control = toy.cards.get(s[1])
			if a and b:
				draw_line(a.position + a.size * 0.5, b.position + b.size * 0.5, P.LEAD, 3.0, true)
		for i in toy.data.sections.size():
			draw_string(get_theme_default_font(), Vector2(40 + i * (CARD_W + 60), 30), toy.data.sections[i].to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 1, 0.3))


var data: Data
var board: Board
var view: Control
var cards := {}       # key -> Control. Keys: entry id, "lead:<id>:<n>", "note:<n>"
var strings := []     # [key_a, key_b]
var cps := 60.0
var fresh := ""
var run_label: Label
var toast: Label
var photo_tex: Texture2D
var _drag := ""
var _drag_off := Vector2.ZERO
var _pan := false


func _ready() -> void:
	data = Data.new("user://journal_toy_string_board.json")
	photo_tex = U.noise_still(120, 80, 7, Color(1.0, 0.95, 0.85))
	U.bg(self)
	var root := HBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 280
	left.add_theme_constant_override("separation", 10)
	var lm := MarginContainer.new()
	for m in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		lm.add_theme_constant_override(m, 16)
	lm.add_child(left)
	root.add_child(lm)
	left.add_child(U.label("JOURNAL · STRING BOARD", 18))
	left.add_child(U.label("Stand-ins for playing a run. Drag cards, drag the background to pan, wheel to zoom. Esc: toy menu.", 14, U.DIM))
	run_label = U.label("", 16, U.RED)
	left.add_child(run_label)
	var learn := Button.new()
	learn.text = "The journal learns something"
	learn.pressed.connect(_learn)
	left.add_child(learn)
	var note := Button.new()
	note.text = "Pin a note of your own"
	note.pressed.connect(_add_note)
	left.add_child(note)
	var die := Button.new()
	die.text = "Fake death: new run\n(knowledge stays)"
	die.pressed.connect(func(): data.fake_death(); toast.text = "Run %d. The board kept everything." % data.run; _rebuild())
	left.add_child(die)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(spacer)
	toast = U.label("", 15)
	left.add_child(toast)
	var wipe := Button.new()
	wipe.text = "Wipe save"
	wipe.pressed.connect(func(): data.wipe(); toast.text = "Save wiped."; _rebuild())
	left.add_child(wipe)

	view = Control.new()
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view.clip_contents = true
	view.gui_input.connect(_on_view_input)
	root.add_child(view)
	var cork := ColorRect.new()
	cork.color = Color(0.2, 0.17, 0.13)   # placeholder board color
	cork.set_anchors_preset(Control.PRESET_FULL_RECT)
	cork.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(cork)
	board = Board.new()
	board.toy = self
	board.size = Vector2(2400, 1800)
	board.scale = Vector2.ONE * 0.55
	board.position = Vector2(10, 10)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(board)
	_rebuild()


func _learn() -> void:
	var id := data.learn_next()
	if id == "":
		toast.text = "The journal has every sample entry."
		return
	fresh = id
	toast.text = "The journal pinned something new."
	_rebuild()


func _add_note() -> void:
	var n := 0
	while data.notes.has("note:%d" % n):
		n += 1
	var key := "note:%d" % n
	data.notes[key] = ""
	var c := (view.size * 0.5 - board.position) / board.scale.x
	data.notes["pos:" + key] = "%d,%d" % [c.x, c.y]
	data.save()
	_rebuild()


func _rebuild() -> void:
	run_label.text = "RUN %d" % data.run
	for k in cards:
		cards[k].queue_free()
	cards.clear()
	strings.clear()
	var count := {}
	for id in data.known:
		var e := data.entry(id)
		var col: int = data.sections.find(e.section)
		var row: int = count.get(e.section, 0)
		count[e.section] = row + 1
		var default := Vector2(40 + col * (CARD_W + 60), 60 + row * 340)
		var card := _card(id, _entry_card(e, id == fresh), default)
		var li := 0
		for l in e.get("leads", []):
			var lk := "lead:%s:%d" % [id, li]
			var lead := P.label("?  " + l, 16, Color(0.95, 0.9, 0.8))
			var lp := PanelContainer.new()
			lp.add_theme_stylebox_override("panel", P.box(Color(0, 0, 0, 0.35), P.LEAD, 2, 10))
			lp.add_child(lead)
			_card(lk, lp, default + Vector2(30, 230 + li * 60))
			strings.append([id, lk])
			li += 1
		if card and id == fresh:
			_pop(card)
	for k in data.notes:
		if k.begins_with("note:"):
			_card(k, _note_card(k), Vector2(100, 1200))
	fresh = ""
	board.queue_redraw()


func _entry_card(e: Dictionary, animate: bool) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", P.box(P.PAPER, P.PAPER_EDGE, 2, 12))
	var v := VBoxContainer.new()
	p.add_child(v)
	var m := P.mark(e.get("mark", ""))
	if m:
		v.add_child(m)
	if e.get("photo", false):
		v.add_child(P.photo(photo_tex, 200))
	var body := P.label(e.text, 16)
	v.add_child(body)
	if animate:
		P.write_in(body, cps)
	var note: String = data.notes.get(e.id, "")
	var ne := LineEdit.new()
	ne.placeholder_text = "write a note..."
	ne.text = note
	ne.add_theme_color_override("font_color", P.NOTE)
	ne.text_changed.connect(func(t): data.notes[e.id] = t; data.save())
	v.add_child(ne)
	return p


func _note_card(key: String) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", P.box(Color(0.93, 0.9, 0.7), Color(0.6, 0.55, 0.3), 1, 10))
	var t := TextEdit.new()
	t.custom_minimum_size = Vector2(CARD_W - 20, 110)
	t.placeholder_text = "your note"
	t.text = data.notes[key]
	t.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	t.add_theme_color_override("font_color", P.NOTE)
	t.text_changed.connect(func(): data.notes[key] = t.text; data.save())
	p.add_child(t)
	return p


func _card(key: String, c: Control, default: Vector2) -> Control:
	c.custom_minimum_size.x = CARD_W
	var saved: String = data.notes.get("pos:" + key, "")
	if saved != "":
		var xy := saved.split(",")
		c.position = Vector2(float(xy[0]), float(xy[1]))
	else:
		c.position = default
	c.gui_input.connect(_on_card_input.bind(key))
	c.resized.connect(board.queue_redraw)
	board.add_child(c)
	cards[key] = c
	return c


func _pop(c: Control) -> void:
	c.pivot_offset = Vector2(CARD_W * 0.5, 60)
	c.scale = Vector2.ONE * 1.25
	c.create_tween().tween_property(c, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_card_input(event: InputEvent, key: String) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_drag = key
			_drag_off = cards[key].get_local_mouse_position()
		else:
			if _drag == key:
				var p: Vector2 = cards[key].position
				data.notes["pos:" + key] = "%d,%d" % [p.x, p.y]
				data.save()
			_drag = ""
	elif event is InputEventMouseMotion and _drag == key:
		cards[key].position = board.get_local_mouse_position() - _drag_off
		board.queue_redraw()


func _on_view_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_pan = event.pressed
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var f := 1.1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.1
			var before: Vector2 = (event.position - board.position) / board.scale.x
			var s := clampf(board.scale.x * f, 0.25, 1.5)
			board.scale = Vector2(s, s)
			board.position = event.position - before * s
	elif event is InputEventMouseMotion and _pan:
		board.position += event.relative


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and event.keycode == KEY_ESCAPE:
		U.back_to_menu(get_tree())
