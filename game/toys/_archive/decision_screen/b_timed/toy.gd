## Decision screen B: typewriter prose + a timed wait. Silence is a choice.
extends Control

const U := preload("res://toys/_shared/toy_util.gd")
const EV := preload("res://toys/_archive/decision_screen/checkpoint_event.gd")

var know := {"lead_papers": true}
var node_id := "start"
var prose: RichTextLabel
var choices: VBoxContainer
var fuse: ColorRect
var fuse_bg: ColorRect
var heart: Label
var still: TextureRect
var chars_per_sec := 45.0
var wait_time := 7.0
var t_left := -1.0
var timer_total := 7.0
var typing := false
var stop_hover_pause := true

func _ready() -> void:
	U.bg(self)
	var main := VBoxContainer.new()
	main.set_anchors_preset(Control.PRESET_FULL_RECT)
	main.offset_left = 120; main.offset_top = 30; main.offset_right = -120; main.offset_bottom = -20
	main.add_theme_constant_override("separation", 16)
	add_child(main)
	still = TextureRect.new()
	still.custom_minimum_size = Vector2(0, 300)
	still.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	still.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	still.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	main.add_child(still)
	prose = U.rich(22)
	main.add_child(prose)
	var fuse_box := Control.new()
	fuse_box.custom_minimum_size = Vector2(0, 6)
	main.add_child(fuse_box)
	fuse_bg = ColorRect.new(); fuse_bg.color = Color(0.15, 0.13, 0.12)
	fuse_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	fuse_box.add_child(fuse_bg)
	fuse = ColorRect.new(); fuse.color = U.RED
	fuse.set_anchors_preset(Control.PRESET_FULL_RECT)
	fuse_box.add_child(fuse)
	heart = U.label("", 15, U.RED)
	main.add_child(heart)
	choices = VBoxContainer.new()
	main.add_child(choices)
	# Tuning row.
	var tune := HBoxContainer.new()
	tune.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	tune.offset_top = -34; tune.offset_left = 20; tune.offset_right = -20
	add_child(tune)
	tune.add_child(U.label("type speed", 13, U.DIM))
	tune.add_child(_slider(10, 200, chars_per_sec, func(v): chars_per_sec = v))
	tune.add_child(U.label("wait (s)", 13, U.DIM))
	tune.add_child(_slider(2, 15, wait_time, func(v): wait_time = v))
	var know_w := CheckBox.new(); know_w.text = "know ⟟⌇⏃"
	know_w.toggled.connect(func(on): know["word_papers"] = on)
	tune.add_child(know_w)
	tune.add_child(U.label("Space: skip typing · 1-9 choose · Esc: toy box", 13, U.DIM))
	_show()

func _slider(lo: float, hi: float, v: float, cb: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = lo; s.max_value = hi; s.value = v
	s.custom_minimum_size.x = 140
	s.value_changed.connect(cb)
	return s

func _show() -> void:
	var n: Dictionary = EV.NODES[node_id]
	still.texture = U.noise_still(160, 100, n.still, Color(0.75, 0.8, 0.85))
	prose.text = n.text
	if n.has("end"):
		prose.text += "\n\n[color=#b8382e][b]%s[/b][/color]\n[i]%s[/i]" % [EV.END_TITLE[n.end], n.lesson]
	prose.visible_characters = 0
	typing = true
	t_left = -1.0
	fuse.visible = false
	heart.text = ""
	for c in choices.get_children():
		c.queue_free()

func _process(delta: float) -> void:
	var n: Dictionary = EV.NODES[node_id]
	if typing:
		prose.visible_characters += max(1, int(chars_per_sec * delta + randf()))
		if prose.visible_characters >= prose.get_total_character_count():
			prose.visible_characters = -1
			typing = false
			_reveal_choices(n)
		return
	if t_left > 0.0:
		t_left -= delta
		var frac: float = clamp(t_left / timer_total, 0.0, 1.0)
		fuse.anchor_right = frac
		heart.text = "He waits." if frac > 0.5 else ("He waits. He shifts his weight." if frac > 0.2 else "He is done waiting.")
		heart.modulate.a = 0.5 + 0.5 * abs(sin(Time.get_ticks_msec() / (380.0 * (0.4 + frac))))
		if t_left <= 0.0:
			node_id = n.silence
			_show()

func _reveal_choices(n: Dictionary) -> void:
	if n.has("end"):
		var again := U.button("↺ Back to the crash", 20)
		again.pressed.connect(func(): node_id = "start"; _show())
		choices.add_child(again)
		return
	var i := 1
	for v in EV.visible_choices(n, know):
		var b := U.button("%d. %s" % [i, EV.choice_label(v.c, v.state)], 20)
		b.disabled = v.state == "locked_hint"
		var c: Dictionary = v.c
		b.pressed.connect(func(): node_id = EV.target(c, know); _show())
		choices.add_child(b)
		i += 1
	if n.has("timer"):
		t_left = wait_time
		timer_total = wait_time
		fuse.visible = true
		fuse.anchor_right = 1.0

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		U.back_to_menu(get_tree())
	elif e is InputEventKey and e.pressed and e.keycode == KEY_SPACE and typing:
		prose.visible_characters = prose.get_total_character_count()
	elif e is InputEventKey and e.pressed and e.keycode >= KEY_1 and e.keycode <= KEY_9 and not typing:
		var btns := choices.get_children().filter(func(b): return not b.is_queued_for_deletion())
		var idx: int = e.keycode - KEY_1
		if idx < btns.size() and not btns[idx].disabled:
			btns[idx].emit_signal("pressed")
