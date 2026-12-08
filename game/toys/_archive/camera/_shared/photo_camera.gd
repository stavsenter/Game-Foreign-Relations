extends Node
## The reporter's camera: raise it, frame, shoot, advance the film. Optional flash,
## manual focus, hand sway with breath holding, and shooting from the hip.
## The photo is a real render from a second camera, judged by photo_eval.gd.

const PhotoEval := preload("res://toys/camera/_shared/photo_eval.gd")

signal shot(photo: Dictionary)
signal flash_fired
signal flash_ended

# --- film and handling ---
var film_total := 12
var film_left := 12
var viewfinder_fov := 46.0      # view FOV when the camera is at your eye
var raise_speed := 6.0          # 1 / seconds to raise
var advance_time := 0.8         # seconds before the next frame is ready
var frame_fraction := 0.8       # how much of the screen height the frame covers
var style := "slr"              # "slr" = black mask, "rangefinder" = bright frame lines
# --- flash ---
var flash_enabled := false
var flash_on := true
var flash_recharge := 4.0
var flash_range := 14.0
var flash_energy := 16.0
var flash_hold := 0.06
# --- focus ---
var focus_enabled := false
var focus_distance := 5.0
var focus_depth := 0.3          # fraction of the distance that is sharp
var dof_amount := 0.12
# --- hands ---
var hand_sway := 0.0            # degrees of drift with the camera raised
var hand_sway_growth := 0.25    # extra sway per second held
var breath_hold_max := 3.0      # seconds you can hold your breath
var breath_recover := 0.5
# --- hip shots ---
var hip_enabled := false
var hip_fov := 62.0
var hip_scatter := 10.0         # degrees of random aim error
var hip_guide := 0.0            # >0.5 shows a faint dot where the hip camera points
# --- film ---
var vision_on_film := false
var develop_required := false
var capture_size := Vector2i(360, 240)

var toy
var rig
var raise_t := 0.0
var raised := false
var want_raise := false
var advance_left := 0.0
var flash_charge := 1.0
var breath := 1.0
var holding_breath := false
var raised_time := 0.0
var sway_speed := 0.0
var photos: Array = []
var busy := false

var capture_vp: SubViewport
var capture_cam: Camera3D
var flash_light: OmniLight3D
var model: Node3D
var attrs: CameraAttributesPractical

var _noise := FastNoiseLite.new()
var _t := 0.0
var _prev_hand := Vector3.ZERO
var _hip_err := Vector3.ZERO


func setup(t, r, world: Node3D) -> void:
	toy = t
	rig = r
	capture_vp = SubViewport.new()
	capture_vp.size = capture_size
	capture_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	capture_vp.msaa_3d = Viewport.MSAA_DISABLED
	world.add_child(capture_vp)
	capture_cam = Camera3D.new()
	capture_cam.near = 0.05
	capture_cam.current = true
	capture_vp.add_child(capture_cam)

	flash_light = OmniLight3D.new()
	flash_light.light_color = Color(0.92, 0.95, 1.0)
	flash_light.visible = false
	world.add_child(flash_light)

	attrs = CameraAttributesPractical.new()
	_noise.frequency = 0.08
	_noise.seed = 99
	_build_model()
	_roll_hip_error()


func _build_model() -> void:
	model = Node3D.new()
	rig.cam_pivot.add_child(model)
	var body_m := StandardMaterial3D.new()
	body_m.albedo_color = Color(0.08, 0.08, 0.08)
	body_m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	var chrome := StandardMaterial3D.new()
	chrome.albedo_color = Color(0.55, 0.55, 0.52)
	chrome.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.14, 0.085, 0.055)
	body.mesh = bm
	body.material_override = body_m
	model.add_child(body)
	var top := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(0.14, 0.012, 0.056)
	top.mesh = tm
	top.material_override = chrome
	top.position.y = 0.048
	model.add_child(top)
	var lens := MeshInstance3D.new()
	var lm := CylinderMesh.new()
	lm.top_radius = 0.026
	lm.bottom_radius = 0.028
	lm.height = 0.05
	lm.radial_segments = 8
	lens.mesh = lm
	lens.material_override = body_m
	lens.rotation_degrees = Vector3(90, 0, 0)
	lens.position = Vector3(0, 0, -0.05)
	model.add_child(lens)


func _rest_pos() -> Vector3:
	return Vector3(0.2, -0.24, -0.38)


func _eye_pos() -> Vector3:
	return Vector3(0.0, -0.01, -0.09)


func _roll_hip_error() -> void:
	_hip_err = Vector3(randf_range(-1, 1) * 0.6, randf_range(-1, 1), randf_range(-1, 1) * 1.4) * hip_scatter


## Where a shot from the chest would point. with_error adds this frame's aim error.
func hip_transform(with_error: bool) -> Transform3D:
	var e := _hip_err if with_error else Vector3.ZERO
	var b := Basis.from_euler(Vector3(
		deg_to_rad(rig.pitch_deg() * 0.35 - 4.0 + e.x),
		deg_to_rad(rig.yaw_deg() + e.y),
		deg_to_rad(e.z)))
	var origin: Vector3 = rig.global_position + Vector3(0, rig.eye_height - 0.45, 0) + (-b.z) * 0.25
	return Transform3D(b, origin)


func focus_near() -> float:
	return focus_distance * (1.0 - focus_depth)


func focus_far() -> float:
	return focus_distance * (1.0 + focus_depth * 1.6)


func process(dt: float) -> void:
	_t += dt
	advance_left = maxf(0.0, advance_left - dt)
	if flash_enabled and flash_charge < 1.0:
		flash_charge = minf(1.0, flash_charge + dt / maxf(flash_recharge, 0.05))
		if flash_charge >= 1.0 and flash_on:
			toy.sfx("tick", -6.0, 1.6)

	raise_t = move_toward(raise_t, 1.0 if want_raise else 0.0, dt * raise_speed)
	raised = raise_t > 0.85
	var e := raise_t * raise_t * (3.0 - 2.0 * raise_t)
	rig.fov_override = viewfinder_fov
	rig.fov_blend = e
	rig.sens_mult = lerpf(1.0, viewfinder_fov / maxf(rig.base_fov, 1.0), e)
	rig.move_mult = lerpf(1.0, 0.45, e)
	rig.can_run = raise_t < 0.1

	# --- hands: sway, growing the longer you hold, calmed by holding your breath ---
	raised_time = raised_time + dt if raised else 0.0
	holding_breath = raised and hand_sway > 0.0 and breath > 0.0 and Input.is_physical_key_pressed(KEY_SHIFT)
	if holding_breath:
		breath = maxf(0.0, breath - dt / maxf(breath_hold_max, 0.1))
	elif not Input.is_physical_key_pressed(KEY_SHIFT):
		breath = minf(1.0, breath + dt * breath_recover)
	var amp := hand_sway * e * (1.0 + raised_time * hand_sway_growth)
	if holding_breath:
		amp *= 0.12
	elif breath < 0.25:
		amp *= 1.8   # gasping after holding too long
	var hand := Vector3(_noise.get_noise_1d(_t * 12.0), _noise.get_noise_1d(_t * 12.0 + 300.0), _noise.get_noise_1d(_t * 9.0 + 700.0) * 0.5) * amp * 2.0
	sway_speed = (hand - _prev_hand).length() / maxf(dt, 0.0001)
	_prev_hand = hand
	rig.hand_rot = hand

	# --- model in hand ---
	model.position = _rest_pos().lerp(_eye_pos(), e)
	model.rotation_degrees = Vector3(lerpf(-8.0, 0.0, e), lerpf(-14.0, 0.0, e), 0.0)
	model.visible = raise_t < 0.7

	# --- live depth of field while raised ---
	if focus_enabled:
		attrs.dof_blur_far_enabled = raise_t > 0.05
		attrs.dof_blur_near_enabled = raise_t > 0.05
		attrs.dof_blur_far_distance = focus_far()
		attrs.dof_blur_far_transition = maxf(1.0, focus_distance * 0.6)
		attrs.dof_blur_near_distance = maxf(0.1, focus_near())
		attrs.dof_blur_near_transition = maxf(0.2, focus_near() * 0.5)
		attrs.dof_blur_amount = dof_amount * e
		rig.camera.attributes = attrs
	else:
		rig.camera.attributes = null


func adjust_focus(steps: int) -> void:
	if not focus_enabled or raise_t < 0.5:
		return
	focus_distance = clampf(focus_distance * pow(1.12, steps), 0.8, 40.0)
	toy.sfx("tick", -10.0, 1.0 + randf() * 0.2)


func shoot(hip: bool) -> void:
	if busy:
		return
	if not hip and not raised:
		return
	if advance_left > 0.0:
		toy.sfx("dry", -12.0)
		return
	if film_left <= 0:
		toy.sfx("dry", -4.0)
		toy.show_toast("Out of film.")
		return
	busy = true
	film_left -= 1
	advance_left = advance_time
	var used_flash := flash_enabled and flash_on and flash_charge >= 1.0

	if hip:
		capture_cam.global_transform = hip_transform(true)
		capture_cam.fov = hip_fov
	else:
		capture_cam.global_transform = rig.camera.global_transform
		var fv := deg_to_rad(rig.camera.fov)
		capture_cam.fov = rad_to_deg(2.0 * atan(frame_fraction * tan(fv * 0.5)))
	capture_cam.cull_mask = 0xFFFFF if vision_on_film else (0xFFFFF & ~2)
	capture_cam.attributes = attrs if (focus_enabled and not hip) else null
	var shake: float = rig.look_speed + sway_speed
	if hip:
		shake += rig.horizontal_speed() * 8.0

	if used_flash:
		flash_charge = 0.0
		flash_light.global_position = capture_cam.global_position + (-capture_cam.global_transform.basis.z) * 0.3
		flash_light.light_energy = flash_energy
		flash_light.omni_range = flash_range
		flash_light.visible = true
		toy.sfx("pop", -4.0)
		flash_fired.emit()
	toy.sfx("shutter", -3.0 if not hip else -10.0, randf_range(0.96, 1.04))

	capture_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var img := capture_vp.get_texture().get_image()
	var results := PhotoEval.evaluate(capture_cam, Vector2(capture_size), rig.get_world_3d().direct_space_state, toy.subjects(), {
		"exclude": [rig.get_rid()],
		"flash": used_flash,
		"flash_range": flash_range,
		"light_mult": toy.refs.get("light_mult", 1.0),
		"focus": focus_enabled and not hip,
		"focus_near": focus_near(),
		"focus_far": focus_far(),
		"shake": shake,
		"vision_on_film": vision_on_film,
	})
	if used_flash:
		await get_tree().create_timer(flash_hold).timeout
		flash_light.visible = false
		flash_ended.emit()
		if flash_on:
			toy.sfx("charge", -16.0)

	var blur_len := clampf((shake - 6.0) / 450.0, 0.0, 0.03)
	var photo := {
		"index": film_total - film_left,
		"texture": ImageTexture.create_from_image(img) if img else null,
		"results": results,
		"text": PhotoEval.describe(results),
		"tag": PhotoEval.journal_tag(results),
		"hip": hip,
		"flash": used_flash,
		"blur": Vector2.from_angle(randf() * TAU) * blur_len,
		"seed": randf() * 100.0,
		"develop": 0.0 if develop_required else 1.0,
		"developed": not develop_required,
		"leak": 0.0,
		"mats": [],
	}
	photos.append(photo)
	_roll_hip_error()
	busy = false
	shot.emit(photo)
	await get_tree().create_timer(0.12).timeout
	if film_left > 0:
		toy.sfx("advance", -9.0, randf_range(0.95, 1.05))


func reset_film() -> void:
	film_left = film_total
	photos.clear()
	flash_charge = 1.0
