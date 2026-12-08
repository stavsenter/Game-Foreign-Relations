## Language A: assign meanings, confirm a whole page at once.
extends Control

const U := preload("res://toys/_shared/toy_util.gd")
const LX := preload("res://toys/_archive/language/lexicon.gd")
const PAGES := [["door", "poster", "checkpoint"], ["curfew", "shrine", "queue"]]

var guesses := {}
var confirmed := {}
var selected := ""
var page := 0
var cards_box: HFlowContainer
var palette: HFlowContainer
var status: RichTextLabel
var glyphs: Array = []
var tabs: HBoxContainer

func _ready() -> void:
	U.bg(self)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 30; v.offset_top = 20; v.offset_right = -30; v.offset_bottom = -20
	v.add_theme_constant_override("separation", 14)
	add_child(v)
	v.add_child(U.label("THE NOTEBOOK · WORDS", 24))
	v.add_child(U.label("Click a word, then a meaning. Right-click a word to rub it out. The page confirms only when every word on it is right. Esc: toy box", 14, U.DIM))
	tabs = HBoxContainer.new()
	v.add_child(tabs)
	cards_box = HFlowContainer.new()
	cards_box.add_theme_constant_override("h_separation", 14)
	cards_box.add_theme_constant_override("v_separation", 14)
	cards_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(cards_box)
	v.add_child(U.label("MEANINGS I'VE GATHERED", 14, U.RED))
	palette = HFlowContainer.new()
	v.add_child(palette)
	status = U.rich(18)
	v.add_child(status)
	_build_page()

func _page_words() -> Array:
	var out := []
	for cid in PAGES[page]:
		for ctx in LX.CONTEXTS:
			if ctx.id == cid:
				for w in ctx.words:
					if not out.has(w):
						out.append(w)
	return out

func _build_page() -> void:
	for c in tabs.get_children(): c.queue_free()
	for i in PAGES.size():
		var b := U.button(("■ " if _page_done(i) else "□ ") + "Page %d" % (i + 1), 16)
		var idx := i
		b.pressed.connect(func(): page = idx; selected = ""; _build_page())
		b.disabled = i == page
		tabs.add_child(b)
	for c in cards_box.get_children(): c.queue_free()
	glyphs.clear()
	for cid in PAGES[page]:
		for ctx in LX.CONTEXTS:
			if ctx.id == cid:
				var made := LX.card(ctx, 380)
				cards_box.add_child(made.card)
				for g in made.words:
					g.clicked.connect(_on_word)
					g.gui_input.connect(func(e): _rub(e, g.word))
					glyphs.append(g)
	for c in palette.get_children(): c.queue_free()
	var meanings := _page_words().duplicate()
	var rng := RandomNumberGenerator.new(); rng.seed = 100 + page
	for i in 3:
		meanings.append(LX.DECOYS[(page * 3 + i) % LX.DECOYS.size()])
	for i in range(meanings.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t = meanings[i]; meanings[i] = meanings[j]; meanings[j] = t
	for m in meanings:
		var chip := Button.new()
		chip.text = "  %s  " % m
		chip.add_theme_font_size_override("font_size", 17)
		var mm: String = m
		chip.pressed.connect(func(): _assign(mm))
		palette.add_child(chip)
	_refresh()

func _page_done(i: int) -> bool:
	var saved := page
	page = i
	var done := true
	for w in _page_words():
		if not confirmed.has(w):
			done = false
	page = saved
	return done

func _on_word(w: String) -> void:
	if confirmed.has(w):
		status.text = "[color=#e8d89c]%s[/color] is confirmed. It's in ink now." % w
		return
	selected = w
	_refresh()

func _rub(e: InputEvent, w: String) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT and not confirmed.has(w):
		guesses.erase(w)
		_refresh()

func _assign(m: String) -> void:
	if selected == "":
		status.text = "Pick a word first."
		return
	for k in guesses.keys():
		if guesses[k] == m and not confirmed.has(k):
			guesses.erase(k)  # a meaning can only sit on one word
	guesses[selected] = m
	selected = ""
	_check()
	_refresh()

func _check() -> void:
	var words := _page_words()
	for w in words:
		if not guesses.has(w):
			status.text = "[color=#7d786c]%d of %d words guessed on this page.[/color]" % [words.filter(func(x): return guesses.has(x)).size(), words.size()]
			return
	for w in words:
		if guesses[w] != w:
			status.text = "Something on this page is wrong. I don't know what."
			return
	for w in words:
		confirmed[w] = true
	status.text = "[color=#e8d89c][b]PAGE FILED.[/b] %d words confirmed. They'll read in my own language next run.[/color]" % words.size()
	_build_page.call_deferred()

func _refresh() -> void:
	for g in glyphs:
		g.selected = g.word == selected
		g.reading = guesses.get(g.word, "")
		g.reading_state = "ink" if confirmed.has(g.word) else "pencil"
		g.queue_redraw()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		U.back_to_menu(get_tree())
