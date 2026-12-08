## Vision C: the dose lives in the text. Prose and choices lie; the photo tells the truth.
extends Control

const U := preload("res://toys/_shared/toy_util.gd")

const TRUE_TEXT := "The shrine is empty. Incense smoke hangs at head height. On the altar, a bowl of rice and a framed photograph of the Leader as a boy. The back door is chained."
const DRIFT := [
	[],
	[["empty", "empty. Almost"], ["as a boy", "as a boy, smiling"]],
	[["empty", "not empty"], ["is chained", "is chained, and the chain is moving"], ["as a boy", "as a boy, who is watching the door"]],
	[["The shrine is empty.", "The shrine is full of kneeling people, all facing you."], ["is chained", "stands open, and the dark beyond it is warm"], ["a bowl of rice", "a bowl of something that is still moving"]],
]
const CHOICES := [
	{"text": "Take a handful of rice.", "real": true, "out": "You eat it. It's just rice. The incense makes your eyes water. (Dose +1)", "dose": 1},
	{"text": "Photograph the altar.", "real": true, "photo": true},
	{"text": "Leave the way you came.", "real": true, "out": "You leave. Outside it's later than it should be."},
	{"text": "Kneel with the others.", "min_dose": 2, "real": false, "out": "You kneel. The floor is cold. There's no one beside you. There never was. Somebody outside saw a foreigner kneeling alone in a shrine, and that's a story too."},
	{"text": "Go through the open back door.", "min_dose": 3, "real": false, "out": "You walk into the chained door at full stride. When you wake, the incense has burned out, and your camera is gone."},
	{"text": "Ask the boy in the photograph what he wants.", "min_dose": 3, "real": false, "out": "He tells you. You will not remember it, but your notebook will have a new page in your handwriting, in a script you can't read."},
]

var dose := 0
var prose: RichTextLabel
var choices: VBoxContainer
var journal: RichTextLabel
var seen := []
var proven := []

func _ready() -> void:
	U.bg(self)
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 30; h.offset_top = 24; h.offset_right = -30; h.offset_bottom = -24
	h.add_theme_constant_override("separation", 30)
	add_child(h)
	var main := VBoxContainer.new()
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 16)
	h.add_child(main)
	var top := HBoxContainer.new()
	main.add_child(top)
	top.add_child(U.label("Dose (toy control):", 15, U.DIM))
	for d in 4:
		var b := U.button(" %d " % d, 18)
		var dd := d
		b.pressed.connect(func(): dose = dd; _show())
		top.add_child(b)
	top.add_child(U.label("   Esc: toy box", 14, U.DIM))
	var pic := TextureRect.new()
	pic.texture = U.noise_still(160, 80, 77, Color(0.9, 0.7, 0.5))
	pic.custom_minimum_size = Vector2(0, 260)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	main.add_child(pic)
	prose = U.rich(21)
	main.add_child(prose)
	choices = VBoxContainer.new()
	main.add_child(choices)
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 340
	h.add_child(side)
	side.add_child(U.label("JOURNAL · VISIONS", 18, U.RED))
	journal = U.rich(15)
	side.add_child(journal)
	_show()

func _prose_at(d: int) -> String:
	var txt := TRUE_TEXT
	for level in range(1, d + 1):
		for pair in DRIFT[level]:
			if txt.find(pair[0]) != -1:
				txt = txt.replace(pair[0], pair[1])
	return txt

func _show(extra: String = "") -> void:
	prose.text = _prose_at(dose) + ("\n\n" + extra if extra != "" else "")
	for c in choices.get_children(): c.queue_free()
	var i := 1
	for c in CHOICES:
		if dose < c.get("min_dose", 0):
			continue
		var b := U.button("%d. %s" % [i, c.text], 19)
		var cc: Dictionary = c
		b.pressed.connect(func(): _pick(cc))
		choices.add_child(b)
		i += 1
	_journal()

func _pick(c: Dictionary) -> void:
	if c.get("photo", false):
		var truth := TRUE_TEXT
		var lies := _prose_at(dose) != truth
		if lies:
			seen.append(_prose_at(dose).get_slice(".", 0) + ".")
		proven.append("The shrine, photographed: empty. Rice, incense, a boy's portrait, a chained door.")
		_show("[i]Click. The photo will show:[/i] [color=#e8d89c]%s[/color]%s" % [truth,
			"\n[color=#b8382e]It isn't what I'm looking at.[/color]" if lies else ""])
		return
	if not c.real:
		seen.append(c.text)
	dose = min(3, dose + c.get("dose", 0))
	_show("[color=#b8382e]%s[/color]" % c.out if not c.real else "[i]%s[/i]" % c.out)

func _journal() -> void:
	var s := "[b]What I saw[/b] [color=#7d786c](not proof)[/color]\n"
	for x in seen: s += "• " + x + "\n"
	s += "\n[b]What I can prove[/b] [color=#7d786c](photographed)[/color]\n"
	for x in proven: s += "• " + x + "\n"
	journal.text = s

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		U.back_to_menu(get_tree())
