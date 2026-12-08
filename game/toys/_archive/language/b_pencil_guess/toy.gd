## Language B: pencil guesses, tested by acting on them. Wrong readings kill.
extends Control

const U := preload("res://toys/_shared/toy_util.gd")
const LX := preload("res://toys/_archive/language/lexicon.gd")

var guesses := {}
var confirmed := {}
var wrong := {}
var selected := ""
var runs := 1
var grid: GridContainer
var palette: HFlowContainer
var status: RichTextLabel
var glyphs: Array = []
var runs_l: Label

func _ready() -> void:
	U.bg(self)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 24; v.offset_top = 16; v.offset_right = -24; v.offset_bottom = -16
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	var top := HBoxContainer.new()
	v.add_child(top)
	top.add_child(U.label("Click a word, pick a guess, then act on it. Esc: toy box", 15, U.DIM))
	runs_l = U.label("", 15, U.RED)
	runs_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	runs_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(runs_l)
	grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	v.add_child(grid)
	palette = HFlowContainer.new()
	v.add_child(palette)
	status = U.rich(18)
	v.add_child(status)
	for ctx in LX.CONTEXTS:
		var made := LX.card(ctx, 395)
		grid.add_child(made.card)
		for g in made.words:
			g.clicked.connect(func(w): selected = w; _refresh())
			glyphs.append(g)
		var act := U.button("▸ " + ctx.act, 15)
		var c: Dictionary = ctx
		act.pressed.connect(func(): _act(c))
		made.box.add_child(act)
	var all := LX.WORDS.keys()
	all.append_array(LX.DECOYS)
	all.sort()
	for m in all:
		var chip := Button.new()
		chip.text = " %s " % m
		chip.add_theme_font_size_override("font_size", 15)
		var mm: String = m
		chip.pressed.connect(func(): _assign(mm))
		palette.add_child(chip)
	_refresh()

func _assign(m: String) -> void:
	if selected == "" or confirmed.has(selected):
		return
	guesses[selected] = m
	wrong.erase(selected)
	selected = ""
	_refresh()

func _act(ctx: Dictionary) -> void:
	var missing: Array = ctx.words.filter(func(w): return not guesses.has(w))
	if missing.size() > 0:
		status.text = "I'd be acting blind. I should at least guess what it says first."
		return
	var bad: Array = ctx.words.filter(func(w): return guesses[w] != w)
	if bad.is_empty():
		for w in ctx.words:
			confirmed[w] = true
		status.text = "[color=#e8d89c]%s[/color]  [i](words inked)[/i]" % ctx.good
	else:
		for w in bad:
			wrong[w] = true
		runs += 1
		status.text = "[color=#b8382e][b]%s[/b][/color]\n[i]Learned: I misread something there.[/i] Back to the crash: run %d. (Your guesses stay in the notebook.)" % [ctx.bad, runs]
	_refresh()

func _refresh() -> void:
	runs_l.text = "Run %d · %d / %d words confirmed" % [runs, confirmed.size(), LX.WORDS.size()]
	for g in glyphs:
		g.selected = g.word == selected
		g.reading = guesses.get(g.word, "")
		g.reading_state = "ink" if confirmed.has(g.word) else ("wrong" if wrong.has(g.word) else "pencil")
		g.queue_redraw()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		U.back_to_menu(get_tree())
