## Journal toy · String board (Stav's pick, 2026-12-08).
## Built only from Stav's answers:
##  - the game auto-pins key facts; the player pins extras
##  - the player draws strings, the game checks them: a correct connection unlocks a new
##    lead or fact; a wrong one does nothing and the string just stays, no feedback
##  - open anytime; the game pauses while the board is open
##  - losing the notebook in a text scene works like confiscation: the board is locked until
##    you recover it, or it's sold to the regime and the manhunt starts
##  - earlier answers: player notes, pinned photos, open leads, SAW / PROOF marks
## How it should look, and what to take from Shadows of Doubt: still brainstorming with Stav.
## Content: _shared/entries.json (only Stav's decided facts). Look and timings = placeholders.
extends Control

const U := preload("res://toys/_shared/toy_util.gd")
const P := preload("res://toys/journal/_shared/page_ui.gd")
const Data := preload("res://toys/journal/_shared/journal_data.gd")

const CARD_W := 260.0
const SOLD_AFTER := 90.0      # placeholder: run seconds until a lost notebook is sold


class Board extends Control:
	var toy
	func _draw() -> void:
		var tether := Color(0.85, 0.8, 0.7, 0.35)
		for k in toy.cards:
			if k.begins_with("lead:"):
				var owner: Control = toy.cards.get(k.split(":")[1])
				var lc: Control = toy.cards[k]
				if owner:
					draw_dashed_line(_c(owner), _c(lc), tether, 2.0, 8.0)
		for s in toy.data.strings:
			var a: Control = toy.cards.get(s[0])
			var b: Control = toy.cards.get(s[1])
			if a and b:
				draw_line(_c(a), _c(b), P.LEAD, 3.0, true)
		if toy.string_from != "" and toy.cards.has(toy.string_from):
			draw_line(_c(toy.cards[toy.string_from]), get_local_mouse_position(), Color(P.LEAD, 0.6), 3.0, true)
		for i in toy.data.sections.size():
			draw_string(get_theme_default_font(), Vector2(40 + i * (CARD_W + 60), 30), toy.data.sections[i].to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 1, 0.3))
	func _c(c: Control) -> Vector2:
		return c.position + c.size * 0.5


var data: Data
var board: Board
var view: Control
var run_view: Control
var lock_panel: PanelContainer
var lock_label: Label
var letter_panel: PanelContainer
var cards := {}
var cps := 60.0
var fresh := ""
var run_label: Label
var clock_label: Label
var toast: Label
var tray: VBoxContainer
var photo_tex: Texture2D

var board_open := true
var run_time := 0.0
var notebook_lost := false
var sold_in := 0.0
var sold := false

var _drag := ""
var _drag_off := Vector2.ZERO
var _pan := false
var string_from := ""


func _ready() -> void:
	data = Data.new("user://journal_toy_string_board.json")
	photo_tex = U.noise_still(120, 80, 7, Color(1.0, 0.95, 0.85))
	U.bg(self)
	var root := HBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	# ------------------------------------------------ left: stand-ins for a run
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 290
	left.add_theme_constant_override("separation", 8)
	var lm := MarginContainer.new()
	for m in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		lm.add_theme_constant_override(m, 14)
	lm.add_child(left)
	root.add_child(lm)
	left.add_child(U.label("JOURNAL · STRING BOARD", 18))
	left.add_child(U.label("Left-drag: move a card / pan. Right-drag card to card: draw a string. Wheel: zoom. Tab: open/close the board. Esc: toy menu.", 13, U.DIM))
	run_label = U.label("", 16, U.RED)
	left.add_child(run_label)
	clock_label = U.label("", 14)
	left.add_child(clock_label)
	left.add_child(_btn("The journal learns something", _learn))
	left.add_child(_btn("Add a sticky note", _add_note))
	left.add_child(_btn("Undo my last string", func():
		if not data.strings.is_empty():
			data.remove_string(data.strings.size() - 1)
			board.queue_redraw()))
	left.add_child(_btn("Text scene: the notebook gets lost", _lose_notebook))
	left.add_child(_btn("Fake death: new run (knowledge stays)", _fake_death))
	left.add_child(U.label("NOT PINNED YET (yours to pin)", 14, U.DIM))
	var ts := ScrollContainer.new()
	ts.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ts.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(ts)
	tray = VBoxContainer.new()
	tray.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ts.add_child(tray)
	toast = U.label("", 15)
	left.add_child(toast)
	left.add_child(_btn("Wipe save", func():
		data.wipe(); _reset_run(); toast.text = "Save wiped."; _rebuild()))

	# ------------------------------------------------ right: board / run stand-in
	var right := Control.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(right)

	view = Control.new()
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.clip_contents = true
	view.gui_input.connect(_on_view_input)
	right.add_child(view)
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
	var paused := U.label("BOARD OPEN · GAME PAUSED", 14, U.DIM)
	paused.autowrap_mode = TextServer.AUTOWRAP_OFF
	paused.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	paused.offset_left = 12
	paused.offset_top = -30
	paused.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(paused)

	run_view = Control.new()
	run_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	run_view.visible = false
	right.add_child(run_view)
	U.bg(run_view, Color(0.1, 0.1, 0.11))
	var rl := U.label("THE RUN (stand-in)\n\nTime is passing.\n\nTab: open the board.", 22)
	rl.set_anchors_preset(Control.PRESET_CENTER)
	rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rl.offset_left = -300
	rl.offset_right = 300
	run_view.add_child(rl)

	lock_panel = PanelContainer.new()
	lock_panel.set_anchors_preset(Control.PRESET_CENTER)
	lock_panel.offset_left = -330
	lock_panel.offset_right = 330
	lock_panel.offset_top = -150
	lock_panel.offset_bottom = 150
	lock_panel.add_theme_stylebox_override("panel", P.box(Color(0.08, 0.06, 0.05, 1.0), U.RED, 3, 24))
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 14)
	lock_panel.add_child(lv)
	lock_label = U.label("", 20, U.INK)
	lv.add_child(lock_label)
	lv.add_child(_btn("Recover the notebook (stand-in)", _recover))
	lock_panel.visible = false
	right.add_child(lock_panel)

	letter_panel = PanelContainer.new()
	letter_panel.set_anchors_preset(Control.PRESET_CENTER)
	letter_panel.offset_left = -280
	letter_panel.offset_right = 280
	letter_panel.offset_top = -220
	letter_panel.offset_bottom = 220
	letter_panel.add_theme_stylebox_override("panel", P.box(Color(0.93, 0.9, 0.82), P.PAPER_EDGE, 2, 36))
	letter_panel.visible = false
	right.add_child(letter_panel)

	_rebuild()


func _btn(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 14)
	b.pressed.connect(cb)
	return b


# ------------------------------------------------ stand-in run events

func _process(dt: float) -> void:
	var running := not board_open or notebook_lost
	if running and not sold:
		run_time += dt
		if notebook_lost:
			sold_in -= dt
			if sold_in <= 0.0:
				sold = true
				_show_lock()
	var t := "RUN CLOCK %02d:%02d  %s" % [int(run_time) / 60, int(run_time) % 60, "(running)" if running and not sold else "(paused)"]
	if notebook_lost and not sold:
		t += "\nNotebook sold in %d s (placeholder)" % ceili(sold_in)
	clock_label.text = t
	if string_from != "":
		board.queue_redraw()


func _toggle_board() -> void:
	if notebook_lost:
		board_open = true
		_show_lock()
		return
	board_open = not board_open
	_refresh_views()


func _refresh_views() -> void:
	view.visible = board_open and not notebook_lost
	run_view.visible = not view.visible
	lock_panel.visible = notebook_lost and board_open


func _lose_notebook() -> void:
	if notebook_lost or sold:
		return
	notebook_lost = true
	sold_in = SOLD_AFTER
	board_open = true
	_show_lock()


func _show_lock() -> void:
	if sold:
		lock_label.text = "SOLD TO THE REGIME.\nThe manhunt starts.\n\n(Fake death to start a new run.)"
		lock_label.add_theme_color_override("font_color", U.RED)
	else:
		lock_label.text = "The notebook is lost.\nThe board is locked until you recover it, or it's sold to the regime and the manhunt starts."
		lock_label.add_theme_color_override("font_color", U.INK)
	_refresh_views()


func _recover() -> void:
	if sold:
		return
	notebook_lost = false
	toast.text = "You recovered the notebook."
	_refresh_views()


func _reset_run() -> void:
	run_time = 0.0
	notebook_lost = false
	sold = false
	board_open = true
	_refresh_views()


func _fake_death() -> void:
	data.fake_death()
	_reset_run()
	toast.text = "Run %d. The board kept everything." % data.run
	_rebuild()


func _learn() -> void:
	var id := data.learn_next()
	if id == "":
		toast.text = "The journal has every sample fact."
		return
	if data.entry(id).get("key", false):
		fresh = id
		toast.text = "The journal pinned a key fact."
	else:
		toast.text = "Something new, not pinned. Pin it if you want it."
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


# ------------------------------------------------ board

func _rebuild() -> void:
	run_label.text = "RUN %d" % data.run
	for k in cards:
		cards[k].queue_free()
	cards.clear()
	var count := {}
	for id in data.pinned:
		var e := data.entry(id)
		var col: int = data.sections.find(e.section)
		var row: int = count.get(e.section, 0)
		count[e.section] = row + 1
		var default := Vector2(40 + col * (CARD_W + 60), 60 + row * 340)
		var card := _card(id, _fact_card(e, id == fresh), default)
		var li := 0
		for l in e.get("leads", []):
			# Stav: open leads are red boxes with questions to answer.
			var answered := _is_answered(l)
			var lp := PanelContainer.new()
			lp.add_theme_stylebox_override("panel", P.box(Color(0.55, 0.12, 0.1) if not answered else Color(0.3, 0.2, 0.18), Color(0.3, 0.05, 0.04), 2, 12))
			lp.add_child(P.label(("?  " + l) if not answered else ("ANSWERED  " + l), 17, Color(1, 0.93, 0.88) if not answered else Color(0.75, 0.68, 0.62)))
			_card("lead:%s:%d" % [id, li], lp, default + Vector2(30, 230 + li * 60))
			li += 1
		if id == fresh:
			_pop(card)
	for k in data.notes:
		if k.begins_with("note:"):
			_card(k, _note_card(k), Vector2(100, 1200))
	fresh = ""
	_rebuild_tray()
	board.queue_redraw()


func _rebuild_tray() -> void:
	for c in tray.get_children():
		c.queue_free()
	var ids := data.unpinned()
	if ids.is_empty():
		tray.add_child(U.label("(nothing)", 13, U.DIM))
	for id in ids:
		var b := Button.new()
		b.text = "Pin: " + data.entry(id).text
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 13)
		b.pressed.connect(func(): data.pin(id); fresh = id; _rebuild())
		tray.add_child(b)


func _is_answered(question: String) -> bool:
	for id in data.known:
		if question in data.entry(id).get("answers", []):
			return true
	return false


func _fact_card(e: Dictionary, animate: bool) -> Control:
	if e.get("photo", false):
		return _polaroid(e)
	if e.get("document", false):
		return _letter_card(e)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", P.box(P.PAPER, P.PAPER_EDGE, 2, 12))
	var v := VBoxContainer.new()
	p.add_child(v)
	var m := P.mark(e.get("mark", ""))
	if m:
		v.add_child(m)
	var body := P.label(e.text, 16)
	v.add_child(body)
	if animate:
		P.write_in(body, cps)
	return p


## Stav: photos look like a polaroid with a place to write a line underneath.
func _polaroid(e: Dictionary) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", P.box(Color(0.96, 0.95, 0.91), Color(0.75, 0.74, 0.7), 1, 12))
	p.rotation_degrees = -2.0
	var v := VBoxContainer.new()
	p.add_child(v)
	var t := TextureRect.new()
	t.texture = photo_tex
	t.custom_minimum_size = Vector2(CARD_W - 24, CARD_W - 24)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	v.add_child(t)
	var m := P.mark(e.get("mark", ""))
	if m:
		v.add_child(m)
	var line := LineEdit.new()
	line.placeholder_text = "write a line..."
	line.text = data.notes.get(e.id, "")
	line.flat = true
	line.alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_theme_color_override("font_color", P.NOTE)
	line.add_theme_color_override("font_placeholder_color", Color(0.6, 0.6, 0.58))
	line.text_changed.connect(func(txt): data.notes[e.id] = txt; data.save())
	v.add_child(line)
	return p


## Stav: documents open as letters, never too long.
func _letter_card(e: Dictionary) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", P.box(Color(0.9, 0.87, 0.78), P.PAPER_EDGE, 1, 12))
	var v := VBoxContainer.new()
	p.add_child(v)
	var m := P.mark(e.get("mark", ""))
	if m:
		v.add_child(m)
	v.add_child(P.label("LETTER  ·  " + e.text, 15))
	var b := Button.new()
	b.text = "Open"
	b.pressed.connect(_open_letter.bind(e))
	v.add_child(b)
	return p


func _open_letter(e: Dictionary) -> void:
	for c in letter_panel.get_children():
		c.queue_free()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	letter_panel.add_child(v)
	v.add_child(P.label(e.get("letter", e.text), 20))
	var close := Button.new()
	close.text = "Fold it back"
	close.pressed.connect(func(): letter_panel.visible = false)
	v.add_child(close)
	letter_panel.visible = true


## Stav: sticky notes.
func _note_card(key: String) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", P.box(Color(0.96, 0.88, 0.35), Color(0.75, 0.66, 0.2), 1, 10))
	p.rotation_degrees = 1.5
	var t := TextEdit.new()
	t.custom_minimum_size = Vector2(CARD_W - 20, CARD_W - 40)
	t.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	t.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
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


func _card_at(global_point: Vector2) -> String:
	for k in cards:
		if cards[k].get_global_rect().has_point(global_point):
			return k
	return ""


func _on_card_input(event: InputEvent, key: String) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_drag = key
				_drag_off = cards[key].get_local_mouse_position()
			else:
				if _drag == key:
					var p: Vector2 = cards[key].position
					data.notes["pos:" + key] = "%d,%d" % [p.x, p.y]
					data.save()
				_drag = ""
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if event.pressed:
				string_from = key
			else:
				_finish_string()
	elif event is InputEventMouseMotion and _drag == key:
		cards[key].position = board.get_local_mouse_position() - _drag_off
		board.queue_redraw()


func _finish_string() -> void:
	var from := string_from
	string_from = ""
	var to := _card_at(get_global_mouse_position())
	if from != "" and to != "" and to != from:
		var unlocked := data.add_string(from, to)
		if unlocked != "":
			fresh = unlocked
			_rebuild()
			return
	board.queue_redraw()


func _on_view_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_pan = event.pressed
		elif event.button_index == MOUSE_BUTTON_RIGHT and not event.pressed and string_from != "":
			_finish_string()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var f := 1.1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.1
			var before: Vector2 = (event.position - board.position) / board.scale.x
			var s := clampf(board.scale.x * f, 0.25, 1.5)
			board.scale = Vector2(s, s)
			board.position = event.position - before * s
	elif event is InputEventMouseMotion and _pan:
		board.position += event.relative


func _input(event: InputEvent) -> void:
	# A right-button release outside the starting card still has to end the string.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and not event.pressed and string_from != "":
		_finish_string()
		get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		U.back_to_menu(get_tree())
	elif event.keycode == KEY_TAB:
		_toggle_board()
