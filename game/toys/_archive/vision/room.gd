## Shared sandbox for the vision/dose toys: a state apartment corridor.
## Drink from the cup (E) to raise the dose, or press 0-3. RMB raises the camera, LMB takes a photo.
## Photos are taken with vision effects OFF: the camera is the test of what's real.
extends Node3D

const U := preload("res://toys/_shared/toy_util.gd")

var dose := 0
var cam: Camera3D
var yaw := 0.0
var pitch := 0.0
var ui: CanvasLayer
var hint: Label
var dose_l: Label
var photo_rect: TextureRect
var flash: ColorRect
var film := 12
var raised := false
var lamp: OmniLight3D
var cup_pos := Vector3(1.4, 0.95, -5)
var t := 0.0
var taking := false

# Named things variants may play with.
var portrait: MeshInstance3D
var bust_head: Node3D
var wall_right_gap: MeshInstance3D
var door_frame: MeshInstance3D

func _ready() -> void:
	_build_room()
	_build_ui()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_setup_variant()
	_set_dose(0)

func _build_room() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.02, 0.02, 0.02)
	e.ambient_light_color = Color(0.3, 0.28, 0.25)
	e.ambient_light_energy = 0.35
	e.fog_enabled = true
	e.fog_light_color = Color(0.05, 0.045, 0.04)
	e.fog_density = 0.08
	we.environment = e
	add_child(we)
	lamp = OmniLight3D.new()
	lamp.position = Vector3(0, 2.6, -5)
	lamp.light_color = Color(1, 0.85, 0.6)
	lamp.light_energy = 1.4
	lamp.omni_range = 9
	add_child(lamp)
	var wall := Color(0.42, 0.4, 0.33)
	box(Vector3(0, -0.05, -6), Vector3(4, 0.1, 18), Color(0.25, 0.2, 0.16))  # floor
	box(Vector3(0, 3.05, -6), Vector3(4, 0.1, 18), Color(0.3, 0.29, 0.26))   # ceiling
	box(Vector3(-2, 1.5, -6), Vector3(0.1, 3, 18), wall)
	box(Vector3(2, 1.5, -1.5), Vector3(0.1, 3, 9), wall)
	box(Vector3(2, 1.5, -12.25), Vector3(0.1, 3, 5.5), wall)
	wall_right_gap = box(Vector3(2, 1.5, -8.25), Vector3(0.1, 3, 2.5), wall)  # where a door may appear
	door_frame = box(Vector3(1.97, 1.1, -8.25), Vector3(0.1, 2.2, 1.1), Color(0.1, 0.08, 0.06))
	door_frame.visible = false
	box(Vector3(0, 1.5, -15), Vector3(4, 3, 0.1), wall)
	box(Vector3(0, 1.5, 3), Vector3(4, 3, 0.1), wall)
	portrait = box(Vector3(0, 1.8, -14.9), Vector3(1.1, 1.4, 0.05), Color(0.55, 0.22, 0.16))
	box(Vector3(-1.4, 0.55, -8), Vector3(0.6, 1.1, 0.6), Color(0.5, 0.48, 0.44))  # plinth
	bust_head = Node3D.new()
	bust_head.position = Vector3(-1.4, 1.35, -8)
	add_child(bust_head)
	var head := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 0.22; sm.height = 0.5; sm.radial_segments = 8; sm.rings = 5
	head.mesh = sm
	head.material_override = mat(Color(0.75, 0.72, 0.66))
	bust_head.add_child(head)
	var nose := MeshInstance3D.new()
	var nb := BoxMesh.new(); nb.size = Vector3(0.06, 0.08, 0.12)
	nose.mesh = nb; nose.position = Vector3(0, 0, 0.24)
	nose.material_override = mat(Color(0.7, 0.67, 0.6))
	bust_head.add_child(nose)
	bust_head.rotation.y = PI / 2  # faces the far wall, not you
	box(Vector3(1.4, 0.45, -5), Vector3(0.8, 0.9, 0.8), Color(0.3, 0.22, 0.15))  # table
	box(cup_pos, Vector3(0.12, 0.14, 0.12), Color(0.8, 0.8, 0.78))
	cam = Camera3D.new()
	cam.position = Vector3(0, 1.6, 1.5)
	cam.fov = 70
	add_child(cam)

func box(p: Vector3, s: Vector3, c: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new(); b.size = s
	m.mesh = b; m.position = p
	m.material_override = mat(c)
	add_child(m)
	return m

func mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	return m

func _build_ui() -> void:
	ui = CanvasLayer.new()
	ui.layer = 2
	add_child(ui)
	hint = U.label("WASD · E drink from the cup · 0-3 set dose · hold RMB raise camera, LMB photo · Esc toy box", 14, U.DIM)
	hint.position = Vector2(14, 12)
	ui.add_child(hint)
	dose_l = U.label("", 16, U.RED)
	dose_l.position = Vector2(14, 34)
	ui.add_child(dose_l)
	photo_rect = TextureRect.new()
	photo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	photo_rect.size = Vector2(320, 240)
	photo_rect.position = Vector2(get_viewport().get_visible_rect().size.x - 340, 20)
	photo_rect.visible = false
	ui.add_child(photo_rect)
	flash = ColorRect.new()
	flash.color = Color(1, 1, 1, 0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(flash)

func _set_dose(d: int) -> void:
	dose = clamp(d, 0, 3)
	dose_l.text = "DOSE %d (toy readout; hidden in game)  ·  film %d" % [dose, film]
	_dose_changed(dose)

func _process(delta: float) -> void:
	t += delta
	var dir := Vector3.ZERO
	if Input.is_key_pressed(KEY_W): dir.z -= 1
	if Input.is_key_pressed(KEY_S): dir.z += 1
	if Input.is_key_pressed(KEY_A): dir.x -= 1
	if Input.is_key_pressed(KEY_D): dir.x += 1
	raised = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	cam.position += dir.normalized().rotated(Vector3.UP, yaw) * (1.2 if raised else 2.4) * delta
	cam.position.x = clamp(cam.position.x, -1.6, 1.6)
	cam.position.z = clamp(cam.position.z, -14.4, 2.5)
	cam.fov = lerp(cam.fov, 48.0 if raised else 70.0, 10 * delta)
	cam.rotation = Vector3(pitch, yaw, 0)
	lamp.light_energy = 1.4 + (sin(t * 23.0) * sin(t * 3.1) * 0.25 if dose > 0 else 0.0)
	_feedback(delta)

func facing(p: Vector3, max_deg: float = 35.0) -> bool:
	var to := p - cam.global_position
	return rad_to_deg((-cam.global_transform.basis.z).angle_to(to.normalized())) < max_deg

func _photo() -> void:
	if taking or film <= 0:
		return
	taking = true
	film -= 1
	_vision_off(true)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	_vision_off(false)
	img.resize(img.get_width() / 4, img.get_height() / 4, Image.INTERPOLATE_NEAREST)
	photo_rect.texture = ImageTexture.create_from_image(img)
	photo_rect.visible = true
	flash.color.a = 0.9
	create_tween().tween_property(flash, "color:a", 0.0, 0.4)
	_set_dose(dose)
	taking = false

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		U.back_to_menu(get_tree())
		return
	if e is InputEventMouseMotion:
		yaw -= e.relative.x * 0.0025
		pitch = clamp(pitch - e.relative.y * 0.0025, -1.3, 1.3)
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and raised:
		_photo()
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode >= KEY_0 and e.keycode <= KEY_3:
			_set_dose(e.keycode - KEY_0)
		elif e.keycode == KEY_E and cam.position.distance_to(cup_pos) < 1.8:
			_set_dose(dose + 1)
			_on_drink()

# ---------- hooks ----------
func _setup_variant() -> void: pass
func _dose_changed(_d: int) -> void: pass
func _feedback(_delta: float) -> void: pass
func _vision_off(_off: bool) -> void: pass
func _on_drink() -> void: pass
