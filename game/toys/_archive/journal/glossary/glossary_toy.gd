## JOURNAL TOY D · "Word glossary" (language learning)
## Chants of Sennaar style: you see the invented script in context, guess what each
## word means, and the journal only confirms guesses in batches, once each word has
## been seen in enough places. Confirmed words translate in the world. Guesses and
## confirmations persist across fake deaths; each run shows a different handful of places.
extends Control

const Style = preload("res://toys/_archive/journal/_shared/style.gd")
const Glyphs = preload("res://toys/_archive/journal/_shared/glyphs.gd")
const SAVE := "user://journal_toy_glossary.json"
const DATA := "res://toys/_archive/journal/glossary/contexts.json"

var glyphs: Glyphs
var data: Dictionary
var run := 1
var guesses := {}        # word -> meaning
var seen := {}           # word -> [context ids]
var confirmed := {}      # word -> run confirmed
var wrong_batch := []    # words in the last batch that failed
var context_id := ""
var picking := ""        # word whose meaning is being picked

var places_box: VBoxContainer
var view: VBoxContainer
var bank_box: HFlowContainer
var gloss: VBoxContainer
var toast_box: VBoxContainer
var run_label: Label

# knobs
var batch_size := 3
var sightings_needed := 2
var translate_world := true


func _ready() -> void:
	theme = Style.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	glyphs = Glyphs.new()
	var f := FileAccess.open(DATA, FileAccess.READ)
	data = JSON.parse_string(f.get_as_text())
	_load()

	var bg := ColorRect.new()
	bg.color = Style.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var root := HBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	# --- left: places this run + knobs
	var left := PanelContainer.new()
	left.custom_minimum_size.x = 320
	left.add_theme_stylebox_override("panel", Style.box(Style.PANEL, Color(0, 0, 0, 0), 0, 0, 14))
	root.add_child(left)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	left.add_child(lv)
	lv.add_child(Style.label("TOY D · WORD GLOSSARY", 13, Style.DIM, true))
	run_label = Style.label("", 14, Style.PAPER_DARK, true)
	lv.add_child(run_label)
	lv.add_child(Style.label("PLACES WITH WRITING, THIS RUN", 15, Style.TEXT, true))
	places_box = VBoxContainer.new()
	lv.add_child(places_box)
	var die := Button.new()
	die.text = "[DIE]  Start a new run (different places)"
	die.add_theme_color_override("font_color", Style.RED)
	die.pressed.connect(_new_run)
	lv.add_child(die)
	lv.add_child(HSeparator.new())
	lv.add_child(Style.label("Tuning", 13, Style.DIM, true))
	_slider(lv, "Words confirmed per batch", batch_size, 1, 4, func(v): batch_size = int(v); _check_batch())
	_slider(lv, "Places a word must be seen in", sightings_needed, 1, 3, func(v): sightings_needed = int(v); _check_batch())
	var tw := CheckBox.new()
	tw.text = "Confirmed words translate in the world"
	tw.button_pressed = translate_world
	tw.add_theme_font_size_override("font_size", 13)
	tw.toggled.connect(func(v): translate_world = v; _show_context())
	lv.add_child(tw)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(spacer)
	var burn := Button.new()
	burn.text = "Burn the glossary (wipe)"
	burn.add_theme_font_size_override("font_size", 13)
	burn.pressed.connect(func():
		guesses.clear(); seen.clear(); confirmed.clear(); wrong_batch.clear(); run = 1
		_save(); _new_run(false); _toast("Glossary burned. The world is unreadable again."))
	lv.add_child(burn)

	# --- middle: the place you're looking at
	var mid := MarginContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for m in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		mid.add_theme_constant_override(m, 18)
	root.add_child(mid)
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 14)
	mid.add_child(mv)
	view = VBoxContainer.new()
	view.add_theme_constant_override("separation", 14)
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mv.add_child(view)
	bank_box = HFlowContainer.new()
	bank_box.add_theme_constant_override("h_separation", 6)
	mv.add_child(bank_box)
	toast_box = VBoxContainer.new()
	toast_box.custom_minimum_size.y = 80
	mv.add_child(toast_box)

	# --- right: the glossary page
	var paper := PanelContainer.new()
	paper.custom_minimum_size.x = 400
	paper.add_theme_stylebox_override("panel", Style.box(Style.PAPER, Style.PAPER_DARK, 2, 0, 18))
	root.add_child(paper)
	var ps := ScrollContainer.new()
	ps.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	paper.add_child(ps)
	gloss = VBoxContainer.new()
	gloss.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gloss.add_theme_constant_override("separation", 10)
	ps.add_child(gloss)

	_new_run(false)


func _slider(parent: Control, text: String, value: int, lo: int, hi: int, cb: Callable) -> void:
	var l := Style.label("%s: %d" % [text, value], 13, Style.TEXT)
	parent.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 1
	s.value = value
	s.value_changed.connect(func(v): l.text = "%s: %d" % [text, int(v)]; cb.call(v))
	parent.add_child(s)


func _places_this_run() -> Array:
	var ids := []
	for c in data.contexts:
		ids.append(c.id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("glossary") + run * 7919
	for i in range(ids.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = ids[i]
		ids[i] = ids[j]
		ids[j] = tmp
	return ids.slice(0, int(data.per_run))


func _context(id: String) -> Dictionary:
	for c in data.contexts:
		if c.id == id:
			return c
	return {}


func _new_run(advance := true) -> void:
	if advance:
		run += 1
		_toast("Run %d. Different streets, same alphabet." % run)
	picking = ""
	_save()
	run_label.text = "RUN %d   ·   words confirmed: %d / %d" % [run, confirmed.size(), glyphs.word_ids().size()]
	for c in places_box.get_children():
		c.queue_free()
	var ids := _places_this_run()
	for id in ids:
		var b := Button.new()
		b.text = _context(id).place
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 14)
		b.pressed.connect(func(): _visit(id))
		places_box.add_child(b)
	_visit(ids[0])


func _visit(id: String) -> void:
	context_id = id
	picking = ""
	for w in _context(id).words:
		if not seen.has(w):
			seen[w] = []
		if not id in seen[w]:
			seen[w].append(id)
	_save()
	_show_context()
	_check_batch()


func _show_context() -> void:
	for c in view.get_children():
		c.queue_free()
	var c := _context(context_id)
	view.add_child(Style.label(c.place.to_upper(), 22, Style.PAPER, true))
	var cap := Style.label(c.caption, 17, Style.DIM)
	cap.add_theme_font_override("font", Style.font(false, true))
	view.add_child(cap)
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", Style.box(Color("2c2620"), Color("5a4c3c"), 3, 2, 24))
	view.add_child(plate)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 26)
	plate.add_child(row)
	for w in c.words:
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_END
		row.add_child(col)
		var tb := TextureButton.new()
		tb.texture_normal = glyphs.word_texture(w, Color("e8dcc0"), 6)
		tb.texture_hover = glyphs.word_texture(w, Color("ffb347"), 6)
		tb.texture_pressed = tb.texture_hover
		tb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tb.pressed.connect(func(): picking = w; _show_bank())
		col.add_child(tb)
		var under := ""
		var color := Style.DIM
		if confirmed.has(w) and translate_world:
			under = glyphs.meaning(w).to_upper()
			color = Color("9fd18b")
		elif guesses.has(w):
			under = guesses[w] + "?"
			color = Color("d8c79a")
		else:
			under = "..."
		var ul := Style.label(under, 15, color, confirmed.has(w))
		ul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ul.autowrap_mode = TextServer.AUTOWRAP_OFF
		col.add_child(ul)
	view.add_child(Style.label("Click a word to guess what it means.", 13, Style.DIM))
	_show_bank()
	_refresh_glossary()


func _show_bank() -> void:
	for c in bank_box.get_children():
		c.queue_free()
	if picking == "":
		return
	if confirmed.has(picking):
		bank_box.add_child(Style.label("Confirmed: %s. No need to guess." % glyphs.meaning(picking), 15, Color("9fd18b")))
		return
	var tex := TextureRect.new()
	tex.texture = glyphs.word_texture(picking, Style.PAPER, 4)
	tex.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	bank_box.add_child(tex)
	bank_box.add_child(Style.label(" means... ", 15, Style.TEXT))
	var meanings := []
	for w in glyphs.word_ids():
		meanings.append(glyphs.meaning(w))
	meanings.append_array(glyphs.lang.decoy_meanings)
	meanings.sort()
	for m in meanings:
		var b := Button.new()
		b.text = m
		b.toggle_mode = true
		b.button_pressed = guesses.get(picking, "") == m
		b.add_theme_font_size_override("font_size", 14)
		b.pressed.connect(func():
			guesses[picking] = m
			wrong_batch.erase(picking)
			_save()
			_show_context()
			_check_batch())
		bank_box.add_child(b)


func _check_batch() -> void:
	var eligible := []
	for w in glyphs.word_ids():
		if confirmed.has(w) or not guesses.has(w) or w in wrong_batch:
			continue
		if seen.get(w, []).size() >= sightings_needed:
			eligible.append(w)
	if eligible.size() < batch_size:
		_refresh_glossary()
		return
	var batch := eligible.slice(0, batch_size)
	var all_right := true
	for w in batch:
		if guesses[w] != glyphs.meaning(w):
			all_right = false
	if all_right:
		for w in batch:
			confirmed[w] = run
			_toast(data.confirm_lines.get(w, "Confirmed."))
		_toast("The page settles. %d word%s confirmed." % [batch.size(), "" if batch.size() == 1 else "s"])
	else:
		wrong_batch = batch
		_toast("Something on this page is wrong. (Change any of the marked guesses to try again.)")
	_save()
	run_label.text = "RUN %d   ·   words confirmed: %d / %d" % [run, confirmed.size(), glyphs.word_ids().size()]
	if all_right:
		_show_context()
	else:
		_refresh_glossary()


func _refresh_glossary() -> void:
	for c in gloss.get_children():
		c.queue_free()
	gloss.add_child(Style.label("WORDS", 22, Style.INK, true))
	gloss.add_child(Style.label("Guesses in pencil. Confirmed in ink.", 13, Style.PENCIL))
	var any := false
	for w in glyphs.word_ids():
		if not seen.has(w):
			continue
		any = true
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var tex := TextureRect.new()
		tex.texture = glyphs.word_texture(w, Style.INK, 4)
		tex.custom_minimum_size.x = 90
		tex.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		row.add_child(tex)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(v)
		if confirmed.has(w):
			v.add_child(Style.label(glyphs.meaning(w).to_upper(), 17, Style.INK, true))
			v.add_child(Style.stamp("CONFIRMED", Style.STATUS_COLORS.confirmed))
		else:
			var g: String = guesses.get(w, "")
			var gl := Style.label((g + "?") if g != "" else "________", 17, Style.PENCIL)
			gl.add_theme_font_override("font", Style.font(false, true))
			v.add_child(gl)
			var n: int = seen[w].size()
			var note := "seen in %d place%s" % [n, "" if n == 1 else "s"]
			if n < sightings_needed:
				note += " (need %d)" % sightings_needed
			if w in wrong_batch:
				note += "   <- doesn't sit right"
			v.add_child(Style.label(note, 12, Style.RED if w in wrong_batch else Style.PENCIL))
		gloss.add_child(row)
	if not any:
		gloss.add_child(Style.label("(blank page)", 16, Style.PENCIL))


func _toast(text: String) -> void:
	var l := Style.label(text, 15, Style.PAPER)
	toast_box.add_child(l)
	var t := l.create_tween()
	t.tween_interval(4.0)
	t.tween_property(l, "modulate:a", 0.0, 0.8)
	t.tween_callback(l.queue_free)


func _save() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"run": run, "guesses": guesses, "seen": seen, "confirmed": confirmed}, "  "))


func _load() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var f := FileAccess.open(SAVE, FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		run = int(d.get("run", 1))
		guesses = d.get("guesses", {})
		seen = d.get("seen", {})
		confirmed = d.get("confirmed", {})


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and event.keycode == KEY_ESCAPE:
		get_tree().change_scene_to_file("res://toys/_archive/journal/journal_toys.tscn")
