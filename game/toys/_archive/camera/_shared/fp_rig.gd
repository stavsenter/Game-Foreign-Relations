extends CharacterBody3D
## First-person body, head and camera with every "feel" number exposed.
## Mouse input is pushed in by the toy (look()), keys are read as physical keys
## so any keyboard layout (Hebrew, AZERTY...) walks with WASD.

signal footstep

# --- movement ---
var walk_speed := 2.4
var run_speed := 3.9
var accel := 10.0          # how fast you reach speed (higher = snappier)
var decel := 12.0          # how fast you stop
# --- look ---
var mouse_sens := 0.12     # degrees per mouse pixel
var look_lag := 0.0        # seconds; 0 = raw mouse, 0.1 = heavy, floaty head
var base_fov := 70.0       # vertical FOV in degrees
var run_fov_add := 0.0
var eye_height := 1.62
# --- head bob ---
var bob_amount := 0.0      # meters of vertical bounce per step
var bob_side := 0.0        # meters of side-to-side per stride
var bob_roll := 0.0        # degrees of roll per stride
var stride := 0.75         # meters per step
var step_dip := 0.0        # extra jolt on each footfall
# --- idle / body ---
var idle_sway := 0.15      # degrees of breathing drift
var breath_rate := 0.22    # breaths per second
var strafe_lean := 0.0     # degrees of roll when strafing
var footstep_volume := -60.0

# --- written by other scripts every frame ---
var fov_offset := 0.0
var fov_override := 70.0
var fov_blend := 0.0
var sens_mult := 1.0
var sway_mult := 1.0
var extra_rot := Vector3.ZERO   # toy effects (degrees)
var hand_rot := Vector3.ZERO    # photo camera hand sway (degrees)
var move_mult := 1.0
var can_run := true
var input_enabled := true

var head: Node3D
var cam_pivot: Node3D
var camera: Camera3D
var running := false
var look_speed := 0.0           # degrees per second the view is turning

var _yaw := 0.0
var _pitch := 0.0
var _tyaw := 0.0
var _tpitch := 0.0
var _phase := 0.0
var _step_index := 0
var _dip := 0.0
var _dip_v := 0.0
var _lean := 0.0
var _run_fov := 0.0
var _t := 0.0
var _bob_w := 0.0
var _input_x := 0.0
var _noise := FastNoiseLite.new()


func _init() -> void:
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.75
	cs.shape = cap
	cs.position.y = 0.875
	add_child(cs)
	head = Node3D.new()
	head.name = "Head"
	add_child(head)
	cam_pivot = Node3D.new()
	head.add_child(cam_pivot)
	camera = Camera3D.new()
	camera.near = 0.04
	camera.far = 200.0
	camera.current = true
	camera.cull_mask = 0xFFFFF & ~2   # layer 2 = things only film can see
	cam_pivot.add_child(camera)
	_noise.frequency = 0.5
	_noise.seed = 1234
	floor_snap_length = 0.3


func teleport(xf: Transform3D) -> void:
	global_position = xf.origin
	velocity = Vector3.ZERO
	_tyaw = rad_to_deg(xf.basis.get_euler().y)
	_yaw = _tyaw
	_tpitch = 0.0
	_pitch = 0.0


func look(rel: Vector2) -> void:
	if not input_enabled:
		return
	var s := mouse_sens * sens_mult
	_tyaw -= rel.x * s
	_tpitch = clampf(_tpitch - rel.y * s, -85.0, 85.0)


## Turn the view toward a point over time (used for flinches, being grabbed...).
func nudge(yaw_deg: float, pitch_deg_amount: float) -> void:
	_tyaw += yaw_deg
	_tpitch = clampf(_tpitch + pitch_deg_amount, -85.0, 85.0)


func pitch_deg() -> float:
	return _pitch


func yaw_deg() -> float:
	return _yaw


func horizontal_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


func _physics_process(dt: float) -> void:
	var ix := 0.0
	var iz := 0.0
	if input_enabled:
		if Input.is_physical_key_pressed(KEY_W):
			iz -= 1.0
		if Input.is_physical_key_pressed(KEY_S):
			iz += 1.0
		if Input.is_physical_key_pressed(KEY_A):
			ix -= 1.0
		if Input.is_physical_key_pressed(KEY_D):
			ix += 1.0
	_input_x = ix
	var wish := Vector3(ix, 0.0, iz).limit_length(1.0).rotated(Vector3.UP, deg_to_rad(_yaw))
	running = can_run and input_enabled and Input.is_physical_key_pressed(KEY_SHIFT) and iz < 0.0
	var spd := (run_speed if running else walk_speed) * move_mult
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	var rate := accel if wish.length() > 0.01 else decel
	hv = hv.lerp(wish * spd, 1.0 - exp(-rate * dt))
	velocity.x = hv.x
	velocity.z = hv.z
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= 9.8 * dt
	move_and_slide()


func _process(dt: float) -> void:
	_t += dt
	# --- look (optionally lagged) ---
	var prev := Vector2(_yaw, _pitch)
	if look_lag <= 0.001:
		_yaw = _tyaw
		_pitch = _tpitch
	else:
		var k := 1.0 - exp(-dt / look_lag)
		_yaw = lerpf(_yaw, _tyaw, k)
		_pitch = lerpf(_pitch, _tpitch, k)
	look_speed = (Vector2(_yaw, _pitch) - prev).length() / maxf(dt, 0.0001)
	rotation.y = deg_to_rad(_yaw)
	head.position.y = eye_height
	head.rotation.x = deg_to_rad(_pitch)

	# --- head bob, driven by distance walked so it never slides ---
	var hs := horizontal_speed()
	_bob_w = lerpf(_bob_w, clampf(hs / maxf(walk_speed, 0.1), 0.0, 1.4), 1.0 - exp(-dt * 8.0))
	_phase += hs * dt / maxf(stride, 0.1) * PI
	var idx := int(floor(_phase / PI))
	if idx != _step_index:
		_step_index = idx
		if hs > 0.4:
			footstep.emit()
			_dip_v -= step_dip * 6.0
	_dip_v += (-_dip * 180.0 - _dip_v * 18.0) * dt
	_dip += _dip_v * dt
	var by := (absf(sin(_phase)) - 0.5) * bob_amount * _bob_w
	var bx := cos(_phase) * bob_side * _bob_w
	var br := cos(_phase) * bob_roll * _bob_w

	# --- breathing and idle drift ---
	var breath := sin(_t * TAU * breath_rate)
	var sway := idle_sway * sway_mult
	var sp := (breath * 0.6 + _noise.get_noise_1d(_t) * 0.9) * sway
	var sy := _noise.get_noise_1d(_t + 57.0) * 0.8 * sway

	_lean = lerpf(_lean, -_input_x * strafe_lean, 1.0 - exp(-dt * 6.0))
	cam_pivot.position = Vector3(bx, by + _dip + breath * 0.004 * sway, 0.0)
	cam_pivot.rotation_degrees = Vector3(
		sp + extra_rot.x + hand_rot.x,
		sy + extra_rot.y + hand_rot.y,
		_lean + br + extra_rot.z + hand_rot.z)

	var run_target := run_fov_add if (running and hs > 1.0) else 0.0
	_run_fov = lerpf(_run_fov, run_target, 1.0 - exp(-dt * 5.0))
	camera.fov = clampf(lerpf(base_fov + _run_fov, fov_override, fov_blend) + fov_offset, 8.0, 140.0)
