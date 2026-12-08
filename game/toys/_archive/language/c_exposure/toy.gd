## Language C: exposure only. The notebook guesses for you as you see words in context.
extends Control

const U := preload("res://toys/_shared/toy_util.gd")
const LX := preload("res://toys/_archive/language/lexicon.gd")
const FIRST_GUESS := {"water": "milk", "not": "stop", "leader": "father", "go": "walk"}  # early wrong readings
const GUESS_AT := 2
const INK_AT := 4

var seen := {}
var seen_ctx := {}
var order: Array = []
var step := 0
var stage: Control
var side: VBoxContainer
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	U.bg(self)
	rng.seed = 5
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 30; h.offset_top = 24; h.offset_right = -30; h.offset_bottom = -24
	h.add_theme_constant_override("separation", 30)
	add_child(h)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 14)
	h.add_child(left)
	left.add_child(U.label("Space / button: next situation. Words become readable on their own. Esc: toy box", 15, U.DIM))
	stage = CenterContainer.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(stage)
	var nxt := U.button("▸ Next situation", 20)
	nxt.pressed.connect(_next)
	left.add_child(nxt)
	side = VBoxContainer.new()
	side.custom_minimum_size.x = 330
	h.add_child(side)
	_next()

func _next() -> void:
	if order.is_empty():
		order = LX.CONTEXTS.duplicate()
		for i in range(order.size() - 1, 0, -1):
			var j := rng.randi() % (i + 1)
			var t = order[i]; order[i] = order[j]; order[j] = t
	var ctx: Dictionary = order.pop_back()
	step += 1
	for w in ctx.words:
		var key: String = w + "@" + ctx.id
		if not seen_ctx.has(key):  # only a NEW context teaches; repeats of the same sign don't
			seen_ctx[key] = true
			seen[w] = seen.get(w, 0) + 1
	for c in stage.get_children(): c.queue_free()
	var made := LX.card(ctx, 520)
	stage.add_child(made.card)
	for g in made.words:
		_read(g)
	_side()

func _read(g) -> void:
	var n: int = seen.get(g.word, 0)
	if n >= INK_AT:
		g.reading = g.word; g.reading_state = "ink"
	elif n >= GUESS_AT:
		g.reading = FIRST_GUESS.get(g.word, g.word) + "?" if n == GUESS_AT else g.word + "?"
		g.reading_state = "pencil"
	else:
		g.reading = ""
	g.queue_redraw()

func _side() -> void:
	for c in side.get_children(): c.queue_free()
	side.add_child(U.label("WORDS · situation %d" % step, 18, U.RED))
	var keys := LX.WORDS.keys()
	keys.sort_custom(func(a, b): return seen.get(a, 0) > seen.get(b, 0))
	for w in keys:
		var n: int = seen.get(w, 0)
		if n == 0:
			continue
		var row := HBoxContainer.new()
		var g := LX.GlyphWord.new().setup(w, LX.WORDS[w], 22)
		_read(g)
		g.custom_minimum_size.x = 110
		row.add_child(g)
		row.add_child(U.label("●".repeat(min(n, INK_AT)) + "○".repeat(max(0, INK_AT - n)), 16, U.DIM))
		side.add_child(row)

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		U.back_to_menu(get_tree())
	elif e is InputEventKey and e.pressed and e.keycode == KEY_SPACE:
		_next()
