## Shared first-person body for the movement toys. Each variant extends this file and overrides
## _toy_ready / _toy_physics / _toy_process / _toy_input. Look (yaw/pitch) lives here; bob, sway,
## lean and roll are applied by the variants to $Head/Camera so they never fight the mouse.
extends CharacterBody3D

const C := preload("res://toys/_archive/movement/_shared/mv_common.gd")
const U := preload("res://toys/_shared/toy_util.gd")
const HudScript := preload("res://toys/_archive/movement/_shared/mv_hud.gd")
const SynthScript := preload("res://toys/_archive/movement/_shared/synth.gd")

const COMMON_HELP := "\nMouse look · WASD move\nR reset · F1 hide help\nTab next toy · M movement menu · Esc toy box"

@export var mouse_sensitivity := 0.0022
@export var eye_height := 1.6
@export var base_fov := 75.0

var head: Node3D
var camera: Camera3D
var hud
var steps
var yaw := 0.0
var pitch := 0.0
var look_delta := Vector2.ZERO  ## mouse movement this frame (radians), for sway effects
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var toy_title := "Movement toy"
var toy_help := ""
var _spawn: Transform3D
var _stride_acc := 0.0

func _ready() -> void:
	C.setup_inputs()
	head = $Head
	camera = $Head/Camera
	camera.fov = base_fov
	camera.current = true
	head.position.y = eye_height
	yaw = rotation.y
	_spawn = global_transform
	add_to_group("mv_player")
	hud = HudScript.new()
	add_child(hud)
	steps = SynthScript.new()
	add_child(steps)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_toy_ready()
	hud.set_help(toy_title, toy_help + "\n" + COMMON_HELP)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var d: Vector2 = event.relative * mouse_sensitivity
		look_delta += d
		_on_look(d)
		return
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if C.key_pressed(event, KEY_ESCAPE):
		U.back_to_menu(get_tree())
	elif C.key_pressed(event, KEY_TAB):
		get_tree().change_scene_to_file(C.next_variant(get_tree().current_scene.scene_file_path, 1))
	elif C.key_pressed(event, KEY_M):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file(C.SWITCHER)
	elif C.key_pressed(event, KEY_R):
		reset()
	elif C.key_pressed(event, KEY_F1):
		hud.toggle_help()
	else:
		_toy_input(event)

func _physics_process(delta: float) -> void:
	_toy_physics(delta)

func _process(delta: float) -> void:
	_apply_look(delta)
	_toy_process(delta)
	look_delta = Vector2.ZERO

func reset() -> void:
	global_transform = _spawn
	velocity = Vector3.ZERO
	yaw = rotation.y
	pitch = 0.0
	_toy_reset()

# --- overridables -----------------------------------------------------------

func _toy_ready() -> void: pass
func _toy_physics(_delta: float) -> void: pass
func _toy_process(_delta: float) -> void: pass
func _toy_input(_event: InputEvent) -> void: pass
func _toy_reset() -> void: pass

func _on_look(d: Vector2) -> void:
	yaw -= d.x
	pitch = clamp(pitch - d.y, -1.45, 1.45)

func _apply_look(_delta: float) -> void:
	rotation.y = yaw
	head.rotation.x = pitch

# --- helpers for variants ---------------------------------------------------

## WASD as a world-space direction on the ground plane, length 0..1.
func wish_dir() -> Vector3:
	var v := Input.get_vector("mv_left", "mv_right", "mv_forward", "mv_back")
	return global_transform.basis * Vector3(v.x, 0, v.y)

func hspeed() -> float:
	return Vector2(velocity.x, velocity.z).length()

## Move horizontal velocity toward target at `rate` m/s² and slide.
func drive(target: Vector3, rate: float, delta: float) -> void:
	var h := Vector3(velocity.x, 0, velocity.z)
	h = h.move_toward(Vector3(target.x, 0, target.z), rate * delta)
	velocity.x = h.x
	velocity.z = h.z
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = min(velocity.y, 0.0)
	move_and_slide()

## Distance-based footsteps. Returns true on the frame a step lands.
func track_steps(stride: float, delta: float) -> bool:
	if not is_on_floor() or hspeed() < 0.2:
		_stride_acc = min(_stride_acc, stride * 0.6)
		return false
	_stride_acc += hspeed() * delta
	if _stride_acc >= stride:
		_stride_acc -= stride
		return true
	return false

func player_points() -> Array[Vector3]:
	## head, chest, knees: what a watcher can try to see
	var o := global_position
	return [camera.global_position, o + Vector3(0, 1.1, 0), o + Vector3(0, 0.4, 0)]

func damp(current: float, target: float, speed: float, delta: float) -> float:
	return lerp(current, target, 1.0 - exp(-speed * delta))

func damp_v(current: Vector3, target: Vector3, speed: float, delta: float) -> Vector3:
	return current.lerp(target, 1.0 - exp(-speed * delta))
