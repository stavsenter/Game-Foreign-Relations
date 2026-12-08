## Manhunt A: the "declared missing" deadline, played in text (travel and decisions).
## From Stav: time passes per action; day/night change the world; the deadline gets shorter or longer
## with the player's choices; once declared missing a manhunt starts and the airport clears of planes;
## danger is read from the world, no meter. Every action, time and line here is a PLACEHOLDER.
extends Control

const LastChance := preload("res://toys/manhunt/_shared/last_chance.gd")
const MENU := "res://toys/toy_menu.tscn"
const PAPER := Color(0.84, 0.81, 0.72)
const INK := Color(0.12, 0.11, 0.1)
const PENCIL := Color(0.38, 0.36, 0.33)
const RED := Color(0.62, 0.16, 0.12)

const START := 14 * 60
const DEADLINE := 22 * 60
const ACTIONS := [
	{"text": "[Travel placeholder] Go to place A", "mins": 30},
	{"text": "[Travel placeholder] Go to place B", "mins": 60},
	{"text": "[Placeholder decision] A choice that buys time", "mins": 20, "deadline": 60},
	{"text": "[Placeholder decision] A choice that draws attention", "mins": 10, "deadline": -90},
	{"text": "[Placeholder] Wait", "mins": 60},
	{"text": "[Travel placeholder] Go to the airport", "mins": 45, "airport": true},
]
const SIGN_AT := [180, 90, 30]  # minutes before the deadline (placeholder)
const SIGN_SETS := ["none", "sparse", "dense"]

var clock := START
var deadline := DEADLINE
var declared := false
var planes := 6
var plane_clock := 0
var signs_shown := {}
var sign_mode := 1
var reveal := false
var over := false
var rng := RandomNumberGenerator.new()
var head: Label
var body: RichTextLabel
var choices: VBoxContainer
var log_lines: Array = []
var toy_info: Label

func _ready() -> void:
	rng.seed = 3
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.055, 0.05)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var page := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = PAPER
	sb.set_content_margin_all(30)
	page.add_theme_stylebox_override("panel", sb)
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.offset_left = 60; page.offset_top = 30; page.offset_right = -60; page.offset_bottom = -80
	add_child(page)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 30)
	page.add_child(h)
	var photo := ColorRect.new()
	photo.color = Color(0.35, 0.35, 0.34)
	photo.custom_minimum_size = Vector2(300, 220)
	photo.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	photo.rotation_degrees = -2
	var pl := _l("PHOTO\n(authored image, placeholder)", 14, Color(0.85, 0.85, 0.82))
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pl.set_anchors_preset(Control.PRESET_FULL_RECT)
	photo.add_child(pl)
	h.add_child(photo)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 12)
	h.add_child(v)
	head = _l("", 20, RED)
	v.add_child(head)
	body = RichTextLabel.new()
	body.bbcode_enabled = true
	body.fit_content = true
	body.add_theme_font_size_override("normal_font_size", 17)
	body.add_theme_color_override("default_color", INK)
	v.add_child(body)
	choices = VBoxContainer.new()
	v.add_child(choices)
	# Toy controls (not part of the game).
	var bar := HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -60; bar.offset_left = 60; bar.offset_right = -60; bar.offset_bottom = -20
	bar.add_theme_constant_override("separation", 18)
	add_child(bar)
	var signs := Button.new()
	signs.pressed.connect(func(): sign_mode = (sign_mode + 1) % 3; _toy_info(); signs.text = "Signs: " + SIGN_SETS[sign_mode])
	signs.text = "Signs: " + SIGN_SETS[sign_mode]
	bar.add_child(signs)
	var rv := CheckBox.new()
	rv.text = "Reveal hidden deadline (toy only)"
	rv.toggled.connect(func(on): reveal = on; _toy_info())
	bar.add_child(rv)
	var rs := Button.new()
	rs.text = "Restart"
	rs.pressed.connect(func(): get_tree().reload_current_scene())
	bar.add_child(rs)
	toy_info = _l("", 14, Color(0.6, 0.58, 0.53))
	toy_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(toy_info)
	_note("Placeholder start: after the crash. Nobody knows you're missing yet.")
	_show()

func _l(t: String, s: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", s)
	l.add_theme_color_override("font_color", c)
	return l

func _hhmm(m: int) -> String:
	return "Day %d · %02d:%02d" % [1 + m / 1440, (m / 60) % 24, m % 60]

func _is_night() -> bool:
	var h := (clock / 60) % 24
	return h >= 20 or h < 6  # placeholder hours

func _note(t: String, red := false) -> void:
	var safe := t.replace("[", "[lb]")
	log_lines.append("[color=#9e2a1e]%s[/color]" % safe if red else safe)

func _show() -> void:
	head.text = _hhmm(clock) + ("  ·  night" if _is_night() else "")
	var txt := ""
	for i in range(max(0, log_lines.size() - 7), log_lines.size()):
		var line: String = log_lines[i]
		txt += ("[color=#5e5a52]%s[/color]\n" % line) if i < log_lines.size() - 1 else ("%s\n" % line)
	body.text = txt
	for c in choices.get_children():
		c.queue_free()
	if over:
		return
	var i := 1
	for a in ACTIONS:
		var b := Button.new()
		b.flat = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 17)
		b.add_theme_color_override("font_color", INK)
		b.add_theme_color_override("font_hover_color", RED)
		b.text = "%d. %s  (%d min)" % [i, a.text, a.mins]
		var aa: Dictionary = a
		b.pressed.connect(func(): _act(aa))
		choices.add_child(b)
		i += 1
	_toy_info()

func _toy_info() -> void:
	var s := ""
	if reveal:
		s = "Hidden deadline: " + (_hhmm(deadline) if not declared else "passed, manhunt on")
	s += "   Planes left: %d" % planes if reveal else ""
	toy_info.text = s

func _act(a: Dictionary) -> void:
	var before := clock
	clock += a.mins
	if a.has("deadline"):
		deadline += a.deadline
		_note("%s. [Placeholder outcome: the deadline moved %s.]" % [a.text, "later" if a.deadline > 0 else "sooner"])
	else:
		_note(a.text + ". [Placeholder outcome.]")
	if _is_night():
		_note("[Placeholder: it's night. Curfew, different dangers.]")
	if a.get("airport", false):
		_note("[Placeholder airport: %s]" % ("%d planes on the apron." % planes if planes > 0 else "the apron is empty."))
	_signs()
	if not declared and clock >= deadline:
		declared = true
		plane_clock = clock
		_note("[Placeholder broadcast: the foreign reporter is declared missing. The manhunt starts.]", true)
	if declared:
		while clock - plane_clock >= 45 and planes > 0:  # placeholder: a plane every 45 min
			plane_clock += 45
			planes -= 1
			_note("[Placeholder broadcast: a plane leaves the airport. %d left.]" % planes)
		var hours := float(clock - deadline) / 60.0
		if rng.randf() < 0.12 + 0.08 * hours:  # placeholder odds of a chaser finding you
			_note("[Placeholder: a chaser catches you.]")
			_last_chance()
			return
	_show()

func _signs() -> void:
	if declared or sign_mode == 0:
		return
	var left := deadline - clock
	var marks: Array = SIGN_AT if sign_mode == 2 else [SIGN_AT[1]]
	for m in marks:
		if left <= m and not signs_shown.has(m):
			signs_shown[m] = true
			_note("[Placeholder sign in the world (a broadcast, a reaction, a follower): you'll be missed in about %s.]" % (("%.1f hours" % (m / 60.0)).replace(".0 ", " ") if m >= 60 else "%d minutes" % m))

func _last_chance() -> void:
	var lc := LastChance.new()
	lc.chosen.connect(func(o):
		lc.queue_free()
		match o:
			"escape": _note("[Placeholder: you got away. For now.]")
			"labor":
				_note("SENTENCED. [Placeholder: the labor camp section would start here, then the run ends.]", true); over = true
			"killed":
				_note("KILLED. [Placeholder.] The run is over.", true); over = true
		_show())
	add_child(lc)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode == KEY_ESCAPE:
			get_tree().change_scene_to_file(MENU)
		elif not over and e.physical_keycode >= KEY_1 and e.physical_keycode <= KEY_6 and get_node_or_null("LastChance") == null:
			var has_lc := false
			for c in get_children():
				if c is CanvasLayer:
					has_lc = true
			if not has_lc:
				_act(ACTIONS[e.physical_keycode - KEY_1])
