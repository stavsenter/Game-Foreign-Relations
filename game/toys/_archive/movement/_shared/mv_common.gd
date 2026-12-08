## Shared helpers for the movement toys only. Toys are disposable.
## Input actions are added at runtime (prefixed mv_) so project.godot stays untouched.
extends RefCounted

const VARIANTS := [
	["heavy_walk", "res://toys/_archive/movement/heavy_walk/heavy_walk.tscn"],
	["lean_peek", "res://toys/_archive/movement/lean_peek/lean_peek.tscn"],
	["stamina_sprint", "res://toys/_archive/movement/stamina_sprint/stamina_sprint.tscn"],
	["bob_sway", "res://toys/_archive/movement/bob_sway/bob_sway.tscn"],
	["crouch_hide", "res://toys/_archive/movement/crouch_hide/crouch_hide.tscn"],
]
const SWITCHER := "res://toys/_archive/movement/movement_switcher.tscn"

static func setup_inputs() -> void:
	_keys("mv_forward", [KEY_W, KEY_UP])
	_keys("mv_back", [KEY_S, KEY_DOWN])
	_keys("mv_left", [KEY_A, KEY_LEFT])
	_keys("mv_right", [KEY_D, KEY_RIGHT])
	_keys("mv_sprint", [KEY_SHIFT])
	_keys("mv_crouch", [KEY_CTRL, KEY_C])
	_keys("mv_lean_left", [KEY_Q])
	_keys("mv_lean_right", [KEY_E])
	_keys("mv_interact", [KEY_E, KEY_F])
	_keys("mv_slow", [KEY_ALT])
	if not InputMap.has_action("mv_focus"):
		InputMap.add_action("mv_focus")
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_RIGHT
		InputMap.action_add_event("mv_focus", mb)

static func _keys(action: String, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)

## Physical key check that works on any keyboard layout (Hebrew included).
static func key_pressed(event: InputEvent, key: Key) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == key

## Gray-box checker material: 25 cm squares in world space, nearest filtering, so speed is readable.
static func checker(a: Color, b: Color, squares_per_meter: float = 4.0) -> StandardMaterial3D:
	var img := Image.create(16, 16, false, Image.FORMAT_RGB8)
	for y in 16:
		for x in 16:
			var odd := ((x / 8) + (y / 8)) % 2 == 1
			var c := b if odd else a
			# a little grime so it isn't sterile
			var n := (hash(Vector2i(x, y)) % 100) / 100.0 * 0.06
			img.set_pixel(x, y, c.darkened(n))
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * (squares_per_meter / 2.0)
	m.roughness = 1.0
	return m

static func flat(c: Color, emission: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emission
	return m

static func next_variant(current_scene: String, step: int) -> String:
	var i := 0
	for n in VARIANTS.size():
		if VARIANTS[n][1] == current_scene:
			i = n
	return VARIANTS[(i + step + VARIANTS.size()) % VARIANTS.size()][1]
