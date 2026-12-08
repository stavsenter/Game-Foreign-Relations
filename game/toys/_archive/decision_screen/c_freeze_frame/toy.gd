## Decision screen C: 3D ➜ decision hand-off. The last frame you saw becomes the still.
extends Node3D

const U := preload("res://toys/_shared/toy_util.gd")
const EV := preload("res://toys/_archive/decision_screen/checkpoint_event.gd")
const SHADER := preload("res://toys/_archive/decision_screen/c_freeze_frame/freeze.gdshader")

const LOOKS := [
	{"name": "desaturated + grain", "desat": 1.0, "pixel": 1.0, "grain": 0.08, "darken": 0.65},
	{"name": "crushed to 1/4 res", "desat": 0.6, "pixel": 4.0, "grain": 0.04, "darken": 0.7},
	{"name": "untouched, just dimmed", "desat": 0.0, "pixel": 1.0, "grain": 0.0, "darken": 0.5},
]

var cam: Camera3D
var yaw := 0.0
var pitch := 0.0
var in_decision := false
var know := {}
var node_id := "start"
var look_i := 0
var page_layout := false
var ui: CanvasLayer
var freeze: TextureRect
var mat: ShaderMaterial
var panel: PanelContainer
var prose: RichTextLabel
var choices: VBoxContainer
var hint: Label
var guard_pos := Vector3(0, 0, -8)

func _ready() -> void:
	_build_world()
	_build_ui()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.32, 0.3, 0.28)
	e.ambient_light_color = Color(0.5, 0.48, 0.45)
	e.ambient_light_energy = 0.6
	e.fog_enabled = true
	e.fog_light_color = Color(0.32, 0.3, 0.28)
	e.fog_density = 0.06
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.light_energy = 0.5
	add_child(sun)
	_box(Vector3(0, -0.05, -10), Vector3(14, 0.1, 40), Color(0.25, 0.24, 0.22))  # road
	for i in 6:
		_box(Vector3(-6.5, 2.5, -2 - i * 6), Vector3(3, 5 + (i % 3), 5), Color(0.38, 0.36, 0.33))
		_box(Vector3(6.5, 2, -4 - i * 6), Vector3(3, 4 + (i % 2) * 2, 5), Color(0.35, 0.34, 0.32))
	_box(Vector3(0, 0.5, -9), Vector3(4, 0.08, 0.08), Color(0.6, 0.6, 0.58))  # bed-frame barrier
	_box(Vector3(-2, 0.25, -9), Vector3(0.08, 0.5, 0.08), Color(0.6, 0.6, 0.58))
	_box(Vector3(2, 0.25, -9), Vector3(0.08, 0.5, 0.08), Color(0.6, 0.6, 0.58))
	var guard := MeshInstance3D.new()
	var cap := CapsuleMesh.new(); cap.radius = 0.3; cap.height = 1.8
	guard.mesh = cap
	guard.position = guard_pos + Vector3(0, 0.9, -1.6)
	guard.material_override = _mat(Color(0.3, 0.34, 0.24))
	add_child(guard)
	_box(guard.position + Vector3(0, 0.75, 0), Vector3(0.62, 0.12, 0.62), Color(0.25, 0.28, 0.2))  # cap
	cam = Camera3D.new()
	cam.position = Vector3(0, 1.65, 6)
	cam.fov = 70
	add_child(cam)

func _box(p: Vector3, s: Vector3, c: Color) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new(); b.size = s
	m.mesh = b; m.position = p
	m.material_override = _mat(c)
	add_child(m)

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	return m

func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	hint = U.label("WASD + mouse. Walk to the soldier and press E.   F: freeze look   L: layout   Esc: toy box", 15)
	hint.position = Vector2(16, 12)
	ui.add_child(hint)
	freeze = TextureRect.new()
	freeze.set_anchors_preset(Control.PRESET_FULL_RECT)
	freeze.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	freeze.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	freeze.visible = false
	mat = ShaderMaterial.new(); mat.shader = SHADER
	freeze.material = mat
	ui.add_child(freeze)
	panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.045, 0.04, 0.88)
	sb.content_margin_left = 36; sb.content_margin_right = 36; sb.content_margin_top = 24; sb.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", sb)
	panel.visible = false
	ui.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	prose = U.rich(21)
	v.add_child(prose)
	choices = VBoxContainer.new()
	v.add_child(choices)
	_layout()

func _layout() -> void:
	if page_layout:
		panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
		panel.anchor_left = 0.52
		panel.offset_left = 0; panel.offset_top = 0; panel.offset_right = 0; panel.offset_bottom = 0
	else:
		panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		panel.anchor_left = 0.0
		panel.anchor_top = 0.55
		panel.offset_left = 0; panel.offset_top = 0; panel.offset_right = 0; panel.offset_bottom = 0

func _apply_look() -> void:
	var l: Dictionary = LOOKS[look_i]
	for k in ["desat", "pixel", "grain", "darken"]:
		mat.set_shader_parameter(k, l[k])
	hint.text = "Freeze look: %s   (F to cycle, L for layout)" % l.name

func _process(delta: float) -> void:
	if in_decision:
		return
	var dir := Vector3.ZERO
	if Input.is_key_pressed(KEY_W): dir.z -= 1
	if Input.is_key_pressed(KEY_S): dir.z += 1
	if Input.is_key_pressed(KEY_A): dir.x -= 1
	if Input.is_key_pressed(KEY_D): dir.x += 1
	dir = dir.normalized().rotated(Vector3.UP, yaw)
	cam.position += dir * 3.0 * delta
	cam.position.x = clamp(cam.position.x, -4.5, 4.5)
	cam.position.z = clamp(cam.position.z, -24.0 if node_id != "start" else -8.4, 8.0)
	cam.rotation = Vector3(pitch, yaw, 0)
	var near := cam.position.distance_to(guard_pos + Vector3(0, 1.65, 0)) < 3.0 and node_id == "start"
	if near:
		hint.text = "[E] The soldier holds out his hand."

func _enter_decision() -> void:
	in_decision = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hint.visible = false
	await RenderingServer.frame_post_draw
	freeze.texture = ImageTexture.create_from_image(get_viewport().get_texture().get_image())
	freeze.visible = true
	_apply_look()
	hint.visible = true
	# Shutter flash.
	var tw := create_tween()
	mat.set_shader_parameter("flash", 1.0)
	tw.tween_method(func(v): mat.set_shader_parameter("flash", v), 1.0, 0.0, 0.35)
	await tw.finished
	panel.visible = true
	_show()

func _exit_decision(passed: bool) -> void:
	panel.visible = false
	var tw := create_tween()
	tw.tween_property(freeze, "modulate:a", 0.0, 0.6)
	await tw.finished
	freeze.visible = false
	freeze.modulate.a = 1.0
	if passed:
		cam.position.z = -11.0
	else:
		node_id = "start"
		cam.position = Vector3(0, 1.65, 6); yaw = 0; pitch = 0
	in_decision = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hint.text = "WASD + mouse. Walk to the soldier and press E.   Esc: toy box"

func _show() -> void:
	var n: Dictionary = EV.NODES[node_id]
	prose.text = n.text
	for c in choices.get_children():
		c.queue_free()
	if n.has("end"):
		prose.text += "\n\n[color=#b8382e][b]%s[/b][/color]   [i]%s[/i]" % [EV.END_TITLE[n.end], n.lesson]
		var b := U.button("Walk on" if n.end == "pass" else "↺ Back to the crash", 20)
		var passed: bool = n.end == "pass"
		b.pressed.connect(func(): _exit_decision(passed))
		choices.add_child(b)
		return
	var i := 1
	for v in EV.visible_choices(n, know):
		var b := U.button("%d. %s" % [i, EV.choice_label(v.c, v.state)], 20)
		b.disabled = v.state == "locked_hint"
		var c: Dictionary = v.c
		b.pressed.connect(func(): node_id = EV.target(c, know); _show())
		choices.add_child(b)
		i += 1

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		U.back_to_menu(get_tree())
		return
	if e is InputEventMouseMotion and not in_decision:
		yaw -= e.relative.x * 0.0025
		pitch = clamp(pitch - e.relative.y * 0.0025, -1.3, 1.3)
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_E and not in_decision and node_id == "start" \
				and cam.position.distance_to(guard_pos + Vector3(0, 1.65, 0)) < 3.0:
			_enter_decision()
		elif e.keycode == KEY_F and in_decision:
			look_i = (look_i + 1) % LOOKS.size()
			_apply_look()
		elif e.keycode == KEY_L and in_decision:
			page_layout = not page_layout
			_layout()
		elif in_decision and e.keycode >= KEY_1 and e.keycode <= KEY_9:
			var btns := choices.get_children().filter(func(b): return not b.is_queued_for_deletion())
			var idx: int = e.keycode - KEY_1
			if idx < btns.size() and not btns[idx].disabled:
				btns[idx].emit_signal("pressed")
