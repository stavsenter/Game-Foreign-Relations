## Decision screen A: the classic layout, knowledge-tagged choices, locked hints.
extends Control

const U := preload("res://toys/_shared/toy_util.gd")
const EV := preload("res://toys/_archive/decision_screen/checkpoint_event.gd")

var know := {}
var suspicion := 0
var minutes := 40
var node_id := "start"
var still: TextureRect
var prose: RichTextLabel
var choices: VBoxContainer
var readout: Label
var toggles := {}

func _ready() -> void:
	U.bg(self)
	var root := HBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 24; root.offset_top = 24; root.offset_right = -24; root.offset_bottom = -24
	root.add_theme_constant_override("separation", 28)
	add_child(root)
	# Left: what the player knows (toy controls).
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 270
	root.add_child(side)
	side.add_child(U.label("WHAT I KNOW (toy)", 16, U.RED))
	for k in EV.KNOWLEDGE:
		var cb := CheckBox.new()
		cb.text = k[1]
		cb.add_theme_font_size_override("font_size", 14)
		cb.toggled.connect(func(on): know[k[0]] = on; _show())
		side.add_child(cb)
		toggles[k[0]] = cb
	side.add_child(HSeparator.new())
	readout = U.label("", 14, U.DIM)
	side.add_child(readout)
	var restart := U.button("↺ Restart event", 16)
	restart.pressed.connect(_restart)
	side.add_child(restart)
	side.add_child(U.label("Esc: toy box", 13, U.DIM))
	# Right: the decision screen itself.
	var main := VBoxContainer.new()
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 18)
	root.add_child(main)
	still = TextureRect.new()
	still.custom_minimum_size = Vector2(0, 330)
	still.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	still.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	still.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	main.add_child(still)
	prose = U.rich(21)
	main.add_child(prose)
	choices = VBoxContainer.new()
	choices.add_theme_constant_override("separation", 4)
	main.add_child(choices)
	_show()

func _restart() -> void:
	node_id = "start"; suspicion = 0; minutes = 40
	_show()

func _show() -> void:
	var n: Dictionary = EV.NODES[node_id]
	still.texture = U.noise_still(160, 100, n.still, Color(0.9, 0.8, 0.65))
	prose.text = n.text
	for c in choices.get_children():
		c.queue_free()
	if n.has("end"):
		prose.text += "\n\n[color=#b8382e][b]%s[/b][/color]\n[i]%s[/i]" % [EV.END_TITLE[n.end], n.lesson]
		var again := U.button("↺ Back to the crash", 19)
		again.pressed.connect(_restart)
		choices.add_child(again)
	else:
		var i := 1
		for v in EV.visible_choices(n, know):
			var b := U.button("%d. %s" % [i, EV.choice_label(v.c, v.state)], 19)
			if v.state == "locked_hint":
				b.disabled = true
			else:
				var c: Dictionary = v.c
				b.pressed.connect(func(): _pick(c))
			choices.add_child(b)
			i += 1
	readout.text = "Suspicion (hidden in game): %d\nClock: %s" % [suspicion, U.clock_text(minutes)]

func _pick(c: Dictionary) -> void:
	suspicion += c.get("susp", 0)
	minutes += c.get("mins", 0)
	node_id = EV.target(c, know)
	_show()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		U.back_to_menu(get_tree())
	elif e is InputEventKey and e.pressed and e.keycode >= KEY_1 and e.keycode <= KEY_9:
		var idx: int = e.keycode - KEY_1
		var btns := choices.get_children().filter(func(b): return not b.is_queued_for_deletion())
		if idx < btns.size() and not btns[idx].disabled:
			btns[idx].emit_signal("pressed")
