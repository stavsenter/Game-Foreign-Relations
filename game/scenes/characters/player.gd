## RUN: the reporter in first person. Built from the toys Stav picked:
##  - movement toy (toys/movement/bar_states): states normal / injured / afraid change how moving feels
##    (tuning from the toy's tuning.json), crouch, hide, hands visible when holding something,
##    Fallout 3 style talk (world stays visible, typed line and choices at the bottom), being held up
##    by a violent patron while a choice comes up. Fear shakes hard, 4x worse through the viewfinder.
##  - SLR camera (toys/camera/slr_focus_wind): hold right mouse to raise, wheel focuses (slow, narrow
##    sharp band), left click shoots, Space winds the film like an active reload: Space again in the
##    green zone = faster, miss = jam. Erratic, harder when afraid. Green zone always in 15-55% (Stav).
##    Photos go to the journal as polaroids. Soldiers and misery are forbidden subjects (Stav).
##  - speech is the letters murmur: learned words clear, the rest a soft murmur, darker in danger.
## Every number and line of text is a placeholder for Stav to tune or write.
extends CharacterBody3D

signal photo_taken(lines: Array, seen_by: Node)

const U := preload("res://toys/_shared/toy_util.gd")
const SynthScript := preload("res://toys/movement/_shared/synth.gd")
const Sfx := preload("res://toys/camera/_shared/sfx.gd")
const TUNING_PATH := "res://toys/movement/bar_states/tuning.json"

## Placeholder feel per state, overwritten by the movement toy's tuning.json if Stav saved one.
var states := {
	"normal": {"walk": 2.4, "run": 4.2, "accel": 10.0, "bob": 0.03, "sway": 0.02, "roll": 0.0, "limp": 0.0, "look_lag": 0.0, "breath": 0.004, "fov": 70.0, "shake": 0.05},
	"injured": {"walk": 1.6, "run": 2.6, "accel": 4.0, "bob": 0.05, "sway": 0.04, "roll": 0.03, "limp": 0.6, "look_lag": 0.08, "breath": 0.008, "fov": 70.0, "shake": 0.15},
	"afraid": {"walk": 2.6, "run": 4.6, "accel": 14.0, "bob": 0.03, "sway": 0.015, "roll": 0.0, "limp": 0.0, "look_lag": 0.0, "breath": 0.015, "fov": 66.0, "shake": 0.85},
}
const STATE_ORDER := ["normal", "injured", "afraid"]
const VIEWFINDER_SHAKE_MULT := 4.0
const TALK_FOV := 48.0
const STAND_H := 1.5      # capsule fits the bar's 1.75 m doorways (art thread fix)
const CROUCH_H := 0.95
const RADIUS := 0.24

# --- SLR (placeholders, from the camera toy's default preset "2 · Slower") ---
const FOCUS_STEP := 0.05
const WIND_TIME := 2.0
const FILM := 12
const VIEWFINDER_FOV := 46.0
const FRAME_FRACTION := 0.8
const RAISE_SPEED := 3.2
const SHARP_NEAR := 0.87
const SHARP_FAR := 1.15
const QTE_WIDTH := 0.14
const QTE_BOOST := 3.0
const JAM_SLOW := 0.5
const ZONE_MIN := 0.15        # Stav (2026-12-09): the green zone is always between 15% and 55%
const ZONE_MAX_END := 0.55
const ERRATIC_CALM := 0.9
const ERRATIC_AFRAID := 1.6
const QTE_WIDTH_AFRAID := 0.07
const ZONE_DRIFT_AFRAID := 0.12
const HITCH_RATE_AFRAID := 1.3
const CAPTURE_SIZE := Vector2i(360, 240)

var ui: Node                  ## where the UI layers go (outside the low-res 3D viewport)
var on_use: Callable          ## called with the looked-at node when E is pressed on it
var state := "normal"
var mouse_sens := 0.0022
var eye_stand := 1.6
var eye_crouch := 0.9
var input_enabled := true

var head: Node3D
var camera: Camera3D
var col: CollisionShape3D
var shape: CapsuleShape3D
var steps
var sounds := {}
var voice_players: Array = []
var hands: Node3D
var held_mesh: MeshInstance3D
var prompt: Label
var toast: Label
var help: Label
var help_on := true   # F1; hidden anyway while talking so the talk box is readable
var overlay: Control
var flash: ColorRect
var fade_rect: ColorRect
var thumb: TextureRect
var thumb_t := 0.0
var toast_t := 0.0
# talk
var talk_panel: PanelContainer
var talk_name: Label
var talk_text: Label
var talk_choices: VBoxContainer
var talk_target: Node3D
var talk_line := ""
var talk_shown := ""
var talk_chars := 0.0
var talk_options: Array = []
var talk_pick: Callable
var talk_pitch := 1.0
var talk_danger := 0.0
var talk_known := {}
var rng := RandomNumberGenerator.new()

var yaw := 0.0
var pitch := 0.0
var shown_yaw := 0.0
var shown_pitch := 0.0
var crouching := false
var crouch_blend := 0.0
var hidden := false
var talking := false
var phase := 0.0
var t := 0.0
var stride_acc := 0.0
var held := ""                ## "", "glass", "clue"
var held_source: Node3D
var held_spin := Vector2.ZERO
var inspecting := false
var sip_t := 0.0
var looked_at: Node3D
var shake_now := Vector2.ZERO
var jolt := Vector2.ZERO
var next_jolt := 0.0
var holder: Node3D            ## a patron holding you up
var fade := 0.0
var fade_target := 0.0
var noise := 0.0              ## how loud you are right now (0 still, 1 running)

# SLR state
var raise_t := 0.0
var raise_clock := 0.0
var focus_distance := 10.0
var wound := true
var wind_progress := 0.0
var film_left := FILM
var winding := false
var qte_base := 0.25
var qte_start := 0.25
var qte_state := ""
var _space_was_down := false
var _wind_t := 0.0
var _hitch := 0.0
var _wind_ticks := 0
var _wind_noise := FastNoiseLite.new()
var _shooting := false
var attrs := CameraAttributesPractical.new()
var capture_vp: SubViewport
var capture_cam: Camera3D


func _init() -> void:
	col = CollisionShape3D.new()
	shape = CapsuleShape3D.new()
	shape.radius = RADIUS
	shape.height = STAND_H
	col.shape = shape
	col.position.y = STAND_H / 2.0
	add_child(col)
	head = Node3D.new()
	head.name = "Head"
	head.position.y = eye_stand
	add_child(head)
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.near = 0.04
	camera.far = 120.0
	camera.current = true
	head.add_child(camera)
	floor_snap_length = 0.3


func _ready() -> void:
	if ui == null:
		ui = self
	state = RunState.player_state
	yaw = rotation.y
	shown_yaw = yaw
	_load_tuning()
	sounds = Sfx.all()
	steps = SynthScript.new()
	add_child(steps)
	for i in 4:
		var vp := AudioStreamPlayer.new()
		vp.volume_db = -6.0
		add_child(vp)
		voice_players.append(vp)
	capture_vp = SubViewport.new()
	capture_vp.size = CAPTURE_SIZE
	capture_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(capture_vp)
	capture_cam = Camera3D.new()
	capture_cam.current = true
	capture_cam.near = 0.05
	capture_vp.add_child(capture_cam)
	_wind_noise.seed = randi()
	_build_hands()
	_build_ui()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func teleport(xf: Transform3D) -> void:
	global_transform = Transform3D(Basis.IDENTITY, xf.origin)
	velocity = Vector3.ZERO
	yaw = xf.basis.get_euler().y
	shown_yaw = yaw
	pitch = 0.0
	shown_pitch = 0.0
	rotation.y = yaw


func busy() -> bool:
	return talking or holder != null or not input_enabled


# ------------------------------------------------------------------ input
func _key(e: InputEvent, k: Key) -> bool:
	return e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == k


func _unhandled_input(e: InputEvent) -> void:
	if talking:
		if talk_choices.visible:
			for i in talk_options.size():
				if _key(e, KEY_1 + i):
					_pick(i)
					get_viewport().set_input_as_handled()
					return
		elif (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode != KEY_ESCAPE and e.physical_keycode != KEY_TAB) or (e is InputEventMouseButton and e.pressed):
			talk_chars = talk_line.length()
		return
	if not input_enabled or holder:
		return
	if e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if inspecting:
			held_spin += e.relative * 0.01
		else:
			var sens := mouse_sens * lerpf(1.0, VIEWFINDER_FOV / 70.0, raise_t)
			yaw -= e.relative.x * sens
			pitch = clampf(pitch - e.relative.y * sens, -1.45, 1.45)
		return
	for i in STATE_ORDER.size():
		if _key(e, KEY_1 + i):   # test keys: what makes the reporter injured or afraid is Stav's call
			state = STATE_ORDER[i]
			RunState.player_state = state
			show_toast("[test] state: " + state.to_upper(), 1.2)
	if _key(e, KEY_E) or _key(e, KEY_F):
		_interact()
	elif _key(e, KEY_G):
		put_down()
	elif _key(e, KEY_F1):
		help_on = not help_on
	elif e is InputEventMouseButton and e.pressed:
		match e.button_index:
			MOUSE_BUTTON_LEFT:
				if raise_t > 0.9:
					_shoot()
				elif held == "glass":
					sip_t = 1.0
					steps.breath(0.3, 0.4, true)
			MOUSE_BUTTON_WHEEL_UP:
				_turn_focus(1)
			MOUSE_BUTTON_WHEEL_DOWN:
				_turn_focus(-1)


# ------------------------------------------------------------------ movement
func S(key: String) -> float:
	return float(states[state].get(key, 0.0))


func _physics_process(delta: float) -> void:
	if holder:
		_hold_physics()
		return
	var dir := Vector3.ZERO
	var free := not busy()
	if free:
		var v := Vector2.ZERO
		if Input.is_physical_key_pressed(KEY_W): v.y -= 1
		if Input.is_physical_key_pressed(KEY_S): v.y += 1
		if Input.is_physical_key_pressed(KEY_A): v.x -= 1
		if Input.is_physical_key_pressed(KEY_D): v.x += 1
		dir = global_transform.basis * Vector3(v.x, 0, v.y).limit_length(1.0)
	var want_crouch := free and (Input.is_physical_key_pressed(KEY_CTRL) or Input.is_physical_key_pressed(KEY_C))
	if want_crouch:
		crouching = true
	elif crouching and _can_stand():
		crouching = false
	var h := CROUCH_H if crouching else STAND_H
	shape.height = h
	col.position.y = h / 2.0
	var running := free and Input.is_physical_key_pressed(KEY_SHIFT) and not crouching and raise_t < 0.1
	var speed := S("run") if running else S("walk")
	if crouching:
		speed = S("walk") * 0.5
	speed *= lerpf(1.0, 0.4, raise_t)
	inspecting = held == "clue" and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and free
	if inspecting:
		speed *= 0.3
	if phase >= 1.0:
		speed *= 1.0 - S("limp") * 0.6 * sin(PI * fmod(phase, 1.0))
	var hv := Vector3(velocity.x, 0, velocity.z).move_toward(dir * speed, S("accel") * delta)
	velocity.x = hv.x
	velocity.z = hv.z
	velocity.y = -0.5 if is_on_floor() else velocity.y - 9.8 * delta
	move_and_slide()
	var hs := hv.length()
	noise = 0.0 if hs < 0.2 else (0.15 if crouching else (1.0 if running else 0.45))
	if hs > 0.1:
		var adv := hs * delta / 0.75
		if phase >= 1.0:
			adv *= 1.0 - 0.45 * S("limp")
		phase = fmod(phase + adv, 2.0)
		stride_acc += hs * delta
		if stride_acc > 0.75:
			stride_acc = 0.0
			steps.step(0.35 if crouching else (1.1 if running else 0.75), 1.0, S("limp") * 0.6 if phase < 1.0 else 0.0)
	hidden = crouching and _in_hide_zone()


func _can_stand() -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = RADIUS
	cap.height = STAND_H - 0.1
	q.shape = cap
	q.transform = Transform3D(Basis(), global_position + Vector3(0, STAND_H / 2.0 + 0.08, 0))
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _in_hide_zone() -> bool:
	for z in get_tree().get_nodes_in_group("hide_zone"):
		if (z as Area3D).overlaps_body(self):
			return true
	return false


func eye_position() -> Vector3:
	return camera.global_position


# ------------------------------------------------------------------ view and per-frame
func _process(delta: float) -> void:
	t += delta
	_update_camera_slr(delta)
	var face_target: Node3D = holder if holder else (talk_target if talking else null)
	if face_target:
		var eye_pos: Vector3 = face_target.call("eye") if face_target.has_method("eye") else face_target.global_position + Vector3(0, 1.5, 0)
		var to := eye_pos - camera.global_position
		yaw = atan2(-to.x, -to.z)
		pitch = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -1.2, 1.2)
	var lag := 0.25 if face_target else S("look_lag")
	if lag <= 0.001:
		shown_yaw = yaw
		shown_pitch = pitch
	else:
		var k := 1.0 - exp(-delta / lag)
		shown_yaw = lerp_angle(shown_yaw, yaw, k)
		shown_pitch = lerpf(shown_pitch, pitch, k)
	rotation.y = shown_yaw
	head.rotation.x = shown_pitch
	crouch_blend = lerpf(crouch_blend, 1.0 if crouching else 0.0, 1.0 - exp(-8.0 * delta))
	head.position.y = lerpf(eye_stand, eye_crouch, crouch_blend)

	var ratio := clampf(Vector2(velocity.x, velocity.z).length() / maxf(S("walk"), 0.1), 0.0, 1.6)
	var frac := fmod(phase, 1.0)
	var bob := S("bob") * (1.0 + S("limp") * (1.0 if phase >= 1.0 else 0.0))
	var y := (sin(PI * frac) - 1.0) * bob * ratio
	var x := sin(PI * phase) * S("sway") * ratio
	y += sin(t * (1.5 + S("breath") * 120.0)) * S("breath")
	camera.position = Vector3(x, y, 0)

	# shake: tremor plus random jolts by state, much worse through the viewfinder (Stav)
	var shake := S("shake")
	if holder:
		shake = maxf(shake, 0.6)
	var amp := shake * 0.012 * (1.0 + (VIEWFINDER_SHAKE_MULT - 1.0) * raise_t)
	var tremor := Vector2(sin(t * 7.3) + 0.6 * sin(t * 13.1 + 1.0) + 0.3 * sin(t * 23.7),
		sin(t * 6.1 + 2.0) + 0.6 * sin(t * 11.9) + 0.3 * sin(t * 19.3 + 0.5)) * amp
	next_jolt -= delta
	if next_jolt <= 0.0:
		next_jolt = randf_range(0.3, 1.2)
		if randf() < shake:
			jolt += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * amp * 3.0
	jolt = jolt.lerp(Vector2.ZERO, 1.0 - exp(-6.0 * delta))
	shake_now = tremor + jolt
	camera.rotation = Vector3(shake_now.y, shake_now.x, -sin(PI * phase) * S("roll") * ratio)

	var e := raise_t * raise_t * (3.0 - 2.0 * raise_t)
	var fov := TALK_FOV if (talking or holder) else S("fov")
	fov = lerpf(fov, VIEWFINDER_FOV, e)
	camera.fov = lerpf(camera.fov, fov, 1.0 - exp(-10.0 * delta))
	hands.visible = held != "" and raise_t < 0.3 and not talking
	help.visible = help_on and not talking and holder == null

	fade = move_toward(fade, fade_target, delta * 0.6)
	fade_rect.color.a = fade
	flash.color.a = move_toward(flash.color.a, 0.0, delta * 4.0)
	if thumb_t > 0.0:
		thumb_t -= delta
		thumb.visible = thumb_t > 0.0
	if toast_t > 0.0:
		toast_t -= delta
		if toast_t <= 0.0:
			toast.text = ""
	_update_talk(delta)
	_update_hands(delta)
	_update_prompt()
	overlay.queue_redraw()


# ------------------------------------------------------------------ interaction
func _look_target() -> Node3D:
	var from := camera.global_position
	var q := PhysicsRayQueryParameters3D.create(from, from - camera.global_transform.basis.z * 2.4)
	q.exclude = [get_rid()]
	q.collide_with_areas = true
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return null
	var c: Object = hit["collider"]
	while c is Node and not (c as Node).has_meta("interact"):
		c = (c as Node).get_parent()
		if c == null or c is Viewport:
			return null
	return c as Node3D


func _update_prompt() -> void:
	looked_at = null if (busy() or raise_t > 0.3) else _look_target()
	if looked_at == null:
		prompt.text = ""
		return
	var kind: String = looked_at.get_meta("interact")
	var p: String = looked_at.get_meta("prompt", "E")
	if kind == "clue":
		p = "E  pick up " + str(looked_at.get_meta("label", "")) if held == "" else "hands full (G put down)"
	prompt.text = p


func _interact() -> void:
	if held == "clue":
		put_down()
		return
	if looked_at == null:
		return
	if looked_at.get_meta("interact") == "clue" and held == "":
		hold("clue", looked_at)
	elif on_use.is_valid():
		on_use.call(looked_at)


func hold(kind: String, source: Node3D) -> void:
	if held != "":
		put_down()
	held = kind
	held_source = source
	held_spin = Vector2.ZERO
	if source:
		source.visible = false
		if source is CollisionObject3D:
			(source as CollisionObject3D).collision_layer = 0
	if kind == "glass":
		var cm := CylinderMesh.new()
		cm.top_radius = 0.035
		cm.bottom_radius = 0.03
		cm.height = 0.11
		cm.radial_segments = 8
		held_mesh.mesh = cm
		held_mesh.material_override = _mat(Color(0.6, 0.55, 0.35))
	else:
		var bm := BoxMesh.new()
		bm.size = Vector3(0.14, 0.03, 0.1)
		held_mesh.mesh = bm
		held_mesh.material_override = _mat(Color(0.75, 0.72, 0.6))


func put_down() -> void:
	if held == "":
		return
	if held_source:
		held_source.visible = true
		if held_source is CollisionObject3D:
			(held_source as CollisionObject3D).collision_layer = 1
	held = ""
	held_source = null


func show_toast(text: String, secs := 3.0) -> void:
	toast.text = text
	toast_t = secs


# ------------------------------------------------------------------ talk (Fallout 3 style)
## Shows a line typed out at the bottom with the letters murmur, then the choices.
## Learned words show and sound clear; the rest is a soft murmur (darker with danger).
func talk(target: Node3D, who: String, line: String, options: Array, on_pick: Callable, voice_pitch := 1.0, danger := 0.0) -> void:
	talking = true
	talk_target = target
	talk_line = line
	talk_known = RunState.known_words()
	talk_shown = LettersVoice.garble_text(line, talk_known)
	talk_chars = 0.0
	talk_options = options
	talk_pick = on_pick
	talk_pitch = voice_pitch
	talk_danger = danger
	talk_name.text = who.to_upper()
	talk_text.text = talk_shown
	talk_text.visible_characters = 0
	for c in talk_choices.get_children():
		c.queue_free()
	for i in options.size():
		var b := U.button("%d. %s" % [i + 1, options[i]], 18)
		b.pressed.connect(_pick.bind(i))
		talk_choices.add_child(b)
	talk_choices.visible = false
	talk_panel.visible = true
	raise_t = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _update_talk(delta: float) -> void:
	if not talking:
		return
	var before := int(talk_chars)
	talk_chars = minf(talk_chars + delta * LettersVoice.CHARS_PER_SEC, float(talk_line.length()))
	var now := int(talk_chars)
	if now > before and now - before == 1:
		var w := LettersVoice.sound(talk_line, now - 1, talk_known, talk_danger)
		if w:
			var vp: AudioStreamPlayer = voice_players[now % voice_players.size()]
			vp.stream = w
			vp.pitch_scale = LettersVoice.pitch(talk_pitch, talk_danger, rng)
			vp.volume_db = -6.0 - talk_danger
			vp.play()
	talk_text.visible_characters = now
	if now >= talk_line.length() and not talk_choices.visible:
		talk_choices.visible = true


func _pick(i: int) -> void:
	var cb := talk_pick
	end_talk()
	if cb.is_valid():
		cb.call(i)


func end_talk() -> void:
	talking = false
	talk_target = null
	talk_panel.visible = false
	if holder == null:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# ------------------------------------------------------------------ held up by a patron
func held_by(p: Node3D) -> void:
	holder = p
	crouching = false
	put_down()
	raise_t = 0.0
	col.disabled = true
	velocity = Vector3.ZERO
	steps.step(1.3, 0.7, 0.8)
	steps.breath(0.8, 0.5, true)


func release(at: Vector3) -> void:
	holder = null
	col.disabled = false
	global_position = at
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _hold_physics() -> void:
	var fwd: Vector3 = -holder.global_transform.basis.z
	var sway := Vector3(sin(t * 2.3) * 0.05, 0.15 + sin(t * 3.1) * 0.03, 0)
	global_position = holder.global_position + fwd * 0.75 + holder.global_transform.basis * sway


# ------------------------------------------------------------------ SLR camera
func _update_camera_slr(dt: float) -> void:
	var want := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED \
		and not busy() and held != "clue"
	if want and raise_t == 0.0:
		raise_clock = 0.0
	raise_t = move_toward(raise_t, 1.0 if want else 0.0, dt * RAISE_SPEED)
	if raise_t > 0.0:
		raise_clock += dt
	var e := raise_t * raise_t * (3.0 - 2.0 * raise_t)
	attrs.dof_blur_far_enabled = raise_t > 0.05
	attrs.dof_blur_near_enabled = raise_t > 0.05
	attrs.dof_blur_far_distance = focus_distance * SHARP_FAR
	attrs.dof_blur_far_transition = maxf(0.4, focus_distance * 0.3)
	attrs.dof_blur_near_distance = maxf(0.1, focus_distance * SHARP_NEAR)
	attrs.dof_blur_near_transition = maxf(0.15, focus_distance * 0.2)
	attrs.dof_blur_amount = 0.2 * e
	camera.attributes = attrs

	var fear := 1.0 if state == "afraid" else 0.0
	var space_down := Input.is_physical_key_pressed(KEY_SPACE) and not busy()
	var tapped := space_down and not _space_was_down
	_space_was_down = space_down
	if not wound and winding and qte_state == "":
		qte_start = clampf(qte_base + sin(_wind_t * 3.1) * ZONE_DRIFT_AFRAID * fear, ZONE_MIN, ZONE_MAX_END - qte_w())
	if not wound and tapped:
		if not winding:
			winding = true
			_wind_t = 0.0
			_sfx("tick", -8.0, 0.8)
		elif qte_state == "":
			var in_zone := wind_progress >= qte_start and wind_progress <= qte_start + qte_w()
			qte_state = "hit" if in_zone else "missed"
			_sfx("tick", -4.0, 1.6 if in_zone else 0.5)
	if not wound and winding:
		_wind_t += dt
		var wt := WIND_TIME
		if qte_state == "hit":
			wt /= QTE_BOOST
		elif qte_state == "missed":
			wt /= JAM_SLOW
		var amp := lerpf(ERRATIC_CALM, ERRATIC_AFRAID, fear)
		var n := clampf(_wind_noise.get_noise_1d(_wind_t * lerpf(2.5, 5.0, fear)) * 2.0, -1.0, 1.0)
		var mult := maxf(0.25, 1.0 + n * amp)
		if _hitch > 0.0:
			_hitch -= dt
			mult = 0.0
		elif fear > 0.0 and randf() < HITCH_RATE_AFRAID * fear * dt:
			_hitch = randf_range(0.15, 0.4)
			_sfx("dry", -12.0, 0.7)
		wind_progress = minf(1.0, wind_progress + dt / wt * mult)
		var ticks := int(wind_progress * 4.0)
		if ticks > _wind_ticks:
			_wind_ticks = ticks
			_sfx("tick", -10.0, 0.7)
		if wind_progress >= 1.0:
			wound = true
			winding = false
			_sfx("advance", -8.0)


func qte_w() -> float:
	return lerpf(QTE_WIDTH, QTE_WIDTH_AFRAID, 1.0 if state == "afraid" else 0.0)


func _turn_focus(dir: int) -> void:
	if raise_t < 0.5:
		return
	focus_distance = clampf(focus_distance * (1.0 + FOCUS_STEP * dir), 0.8, 40.0)
	_sfx("tick", -14.0, 1.0 + randf() * 0.2)


func _sfx(key: String, db := 0.0, p := 1.0) -> void:
	if not sounds.has(key):
		return
	var a := AudioStreamPlayer.new()
	a.stream = sounds[key]
	a.volume_db = db
	a.pitch_scale = p
	add_child(a)
	a.play()
	a.finished.connect(a.queue_free)


func _shoot() -> void:
	if _shooting or raise_t < 0.9:
		return
	if film_left <= 0:
		_sfx("dry", -4.0)
		show_toast("Out of film.", 2.0)
		return
	if not wound:
		_sfx("dry", -8.0)
		return
	_shooting = true
	var cost := raise_clock
	film_left -= 1
	wound = false
	wind_progress = 0.0
	_wind_ticks = 0
	qte_state = ""
	winding = false
	qte_base = randf_range(ZONE_MIN, ZONE_MAX_END - QTE_WIDTH)
	qte_start = qte_base
	_hitch = 0.0
	_wind_noise.seed = randi()
	capture_cam.global_transform = camera.global_transform
	capture_cam.fov = rad_to_deg(2.0 * atan(FRAME_FRACTION * tan(deg_to_rad(camera.fov) * 0.5)))
	capture_cam.attributes = attrs
	capture_cam.cull_mask = camera.cull_mask
	_sfx("shutter", -3.0)
	flash.color.a = 0.5
	capture_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var img := capture_vp.get_texture().get_image()
	var lines := _judge()
	var text := ""
	for r in lines:
		text += "%s, %s%s. " % [r.label, "in focus" if r.sharp else "out of focus", " (forbidden)" if r.forbidden else ""]
	if lines.is_empty():
		text = "Nothing in particular. "
	text += "(%.1f s)" % cost
	RunState.add_photo(img, text.strip_edges())
	if img:
		thumb.texture = ImageTexture.create_from_image(img)
		thumb.visible = true
		thumb_t = 2.5
	show_toast("Photo in the journal: " + text, 3.5)
	photo_taken.emit(lines, null)
	_shooting = false


## What's in frame and whether it's in focus. Subjects: nodes in group "photo_subject" with
## meta "label" and "forbidden" (Stav: soldiers and misery are forbidden, landmarks are fine).
func _judge() -> Array:
	var out: Array = []
	var frame := Rect2(Vector2.ZERO, Vector2(CAPTURE_SIZE))
	var space := get_world_3d().direct_space_state
	var cam_pos := capture_cam.global_position
	for s in get_tree().get_nodes_in_group("photo_subject"):
		if not (s as Node3D).is_visible_in_tree():
			continue
		var box := _world_aabb(s)
		if box.size == Vector3.ZERO:
			continue
		var minp := Vector2(INF, INF)
		var maxp := Vector2(-INF, -INF)
		var any_front := false
		for i in 8:
			var c := box.get_endpoint(i)
			if capture_cam.is_position_behind(c):
				continue
			any_front = true
			var p := capture_cam.unproject_position(c) * (Vector2(CAPTURE_SIZE) / Vector2(capture_vp.size))
			minp = minp.min(p)
			maxp = maxp.max(p)
		if not any_front:
			continue
		var rect := Rect2(minp, maxp - minp)
		if rect.get_area() <= 0.01 or rect.intersection(frame).get_area() / rect.get_area() < 0.1:
			continue
		var center := box.get_center()
		var q := PhysicsRayQueryParameters3D.create(cam_pos, center)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		if not hit.is_empty() and not _is_part_of(hit.collider, s) and cam_pos.distance_to(hit.position) < cam_pos.distance_to(center) - 0.3:
			continue
		var d := cam_pos.distance_to(center)
		out.append({"label": str(s.get_meta("label", "someone")), "forbidden": bool(s.get_meta("forbidden", false)),
			"sharp": d >= focus_distance * SHARP_NEAR and d <= focus_distance * SHARP_FAR, "node": s})
	return out


func _is_part_of(n: Object, root: Node) -> bool:
	var c := n as Node
	while c:
		if c == root:
			return true
		c = c.get_parent()
	return false


func _world_aabb(n: Node) -> AABB:
	var box := AABB()
	var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var a := mi.global_transform * mi.get_aabb()
		box = a if first else box.merge(a)
		first = false
	if n is MeshInstance3D:
		var a2 := (n as MeshInstance3D).global_transform * (n as MeshInstance3D).get_aabb()
		box = a2 if first else box.merge(a2)
	return box


# ------------------------------------------------------------------ UI
func _layer(l: int) -> CanvasLayer:
	var c := CanvasLayer.new()
	c.layer = l
	ui.add_child(c)
	return c


func _build_ui() -> void:
	var base := _layer(12)
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw_overlay)
	base.add_child(overlay)
	prompt = U.label("", 18)
	prompt.set_anchors_preset(Control.PRESET_CENTER)
	prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt.autowrap_mode = TextServer.AUTOWRAP_OFF
	prompt.offset_top = 40
	prompt.offset_bottom = 40
	prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	prompt.add_theme_constant_override("outline_size", 6)
	base.add_child(prompt)
	toast = U.label("", 17)
	toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast.offset_top = 60
	toast.custom_minimum_size.x = 900
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_theme_color_override("font_outline_color", Color.BLACK)
	toast.add_theme_constant_override("outline_size", 6)
	base.add_child(toast)
	help = U.label("WASD · Shift run · Ctrl/C crouch & sneak · E use / talk · G put down\n" +
		"Hold right mouse: raise the camera · wheel focus · left click shoot\n" +
		"Space: wind the film (Space again in the green = faster, miss = jam)\n" +
		"Tab journal · Esc menu · F1 hide this · (test) 1 normal 2 injured 3 afraid", 13, U.DIM)
	help.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	help.offset_left = 14
	help.offset_top = -86
	help.custom_minimum_size.x = 640
	help.add_theme_color_override("font_outline_color", Color.BLACK)
	help.add_theme_constant_override("outline_size", 4)
	base.add_child(help)
	flash = ColorRect.new()
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.color = Color(1, 1, 1, 0)
	base.add_child(flash)
	thumb = TextureRect.new()
	thumb.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	thumb.offset_left = -300
	thumb.offset_top = -220
	thumb.offset_right = -20
	thumb.offset_bottom = -33
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb.visible = false
	base.add_child(thumb)
	fade_rect = ColorRect.new()
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.color = Color(0, 0, 0, 0)
	base.add_child(fade_rect)

	var tl := _layer(15)
	talk_panel = PanelContainer.new()
	talk_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	talk_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	talk_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	talk_panel.custom_minimum_size = Vector2(760, 0)
	talk_panel.offset_left = -380
	talk_panel.offset_right = 380
	talk_panel.offset_top = -40
	talk_panel.offset_bottom = -40
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.55)
	sb.set_content_margin_all(14)
	talk_panel.add_theme_stylebox_override("panel", sb)
	tl.add_child(talk_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	talk_panel.add_child(v)
	talk_name = U.label("", 15, U.DIM)
	v.add_child(talk_name)
	talk_text = U.label("", 20)
	talk_text.custom_minimum_size.x = 730
	v.add_child(talk_text)
	talk_choices = VBoxContainer.new()
	talk_choices.add_theme_constant_override("separation", 2)
	v.add_child(talk_choices)
	talk_panel.visible = false


func _frame_rect() -> Rect2:
	var S2 := overlay.size
	var fh := S2.y * FRAME_FRACTION
	var fw := fh * 1.5
	return Rect2((S2 - Vector2(fw, fh)) * 0.5, Vector2(fw, fh))


func _draw_overlay() -> void:
	var S2 := overlay.size
	var font := overlay.get_theme_default_font()
	if raise_t > 0.01:
		var a := raise_t
		var r := _frame_rect()
		var c := Color(0, 0, 0, a)
		overlay.draw_rect(Rect2(0, 0, S2.x, r.position.y), c)
		overlay.draw_rect(Rect2(0, r.end.y, S2.x, S2.y - r.end.y), c)
		overlay.draw_rect(Rect2(0, r.position.y, r.position.x, r.size.y), c)
		overlay.draw_rect(Rect2(r.end.x, r.position.y, S2.x - r.end.x, r.size.y), c)
		overlay.draw_rect(r, Color(1, 1, 1, 0.2 * a), false, 2.0)
		var box := Rect2(r.position.x + r.size.x * 0.2, r.end.y + 14, r.size.x * 0.6, 22)
		var to_x := func(d: float) -> float:
			return box.position.x + box.size.x * clampf(log(d / 0.8) / log(40.0 / 0.8), 0.0, 1.0)
		overlay.draw_rect(box, Color(1, 1, 1, 0.08 * a))
		for d in [1.0, 2.0, 3.0, 5.0, 10.0, 20.0]:
			var x: float = to_x.call(d)
			overlay.draw_line(Vector2(x, box.position.y), Vector2(x, box.position.y + 6), Color(1, 1, 1, 0.6 * a), 1.0)
			overlay.draw_string(font, Vector2(x - 6, box.end.y - 1), str(int(d)), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.6 * a))
		var fx: float = to_x.call(focus_distance)
		overlay.draw_line(Vector2(fx, box.position.y - 4), Vector2(fx, box.end.y + 4), Color(1, 0.5, 0.2, a), 2.0)
		overlay.draw_string(font, Vector2(box.end.x + 10, box.end.y - 4), "%.1f m" % focus_distance, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 0.9, 0.6, a))
		overlay.draw_string(font, Vector2(r.position.x, r.end.y + 34), "%02d left%s" % [film_left, "" if wound else "  ·  NOT WOUND"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.95, 0.85, 0.55, a))
	if not wound:
		var bw := 300.0
		var bp := Vector2(S2.x * 0.5 - bw * 0.5, S2.y * 0.5 + 140)
		overlay.draw_rect(Rect2(bp - Vector2(6, 30), Vector2(bw + 12, 46)), Color(0, 0, 0, 0.5))
		overlay.draw_rect(Rect2(bp, Vector2(bw, 12)), Color(1, 1, 1, 0.15))
		var zone_col := Color(0.5, 0.9, 0.5, 0.55)
		if qte_state == "missed":
			zone_col = Color(0.9, 0.3, 0.25, 0.4)
		elif qte_state == "hit":
			zone_col = Color(0.5, 1.0, 0.5, 0.9)
		overlay.draw_rect(Rect2(bp + Vector2(bw * qte_start, -3), Vector2(bw * qte_w(), 18)), zone_col)
		overlay.draw_rect(Rect2(bp, Vector2(bw * wind_progress, 12)), Color(0.95, 0.85, 0.55))
		var msg := "press SPACE to wind"
		if winding:
			msg = "SPACE in the green = faster"
		if qte_state == "hit":
			msg = "faster!"
		elif qte_state == "missed":
			msg = "jammed: winding slower"
		overlay.draw_string(font, bp + Vector2(0, -10), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.8))
	if raise_t < 0.05 and not talking:
		overlay.draw_rect(Rect2(S2 * 0.5 - Vector2(2, 2), Vector2(4, 4)), Color(1, 1, 1, 0.5))


# ------------------------------------------------------------------ hands
func _build_hands() -> void:
	hands = Node3D.new()
	hands.position = Vector3(0, -0.24, -0.42)
	camera.add_child(hands)
	var skin := _mat(Color(0.55, 0.45, 0.38))
	for side in [-1.0, 1.0]:
		var hnd := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.07, 0.05, 0.14)
		hnd.mesh = bm
		hnd.material_override = skin
		hnd.position = Vector3(side * 0.07, -0.02, 0.03)
		hnd.rotation_degrees = Vector3(10, -side * 15, side * 20)
		hands.add_child(hnd)
		var arm := MeshInstance3D.new()
		var am := BoxMesh.new()
		am.size = Vector3(0.08, 0.08, 0.35)
		arm.mesh = am
		arm.material_override = _mat(Color(0.2, 0.2, 0.22))
		arm.position = Vector3(side * 0.12, -0.06, 0.25)
		arm.rotation_degrees = Vector3(10, -side * 15, 0)
		hands.add_child(arm)
	held_mesh = MeshInstance3D.new()
	held_mesh.position = Vector3(0, 0.03, -0.02)
	hands.add_child(held_mesh)
	hands.visible = false


func _update_hands(delta: float) -> void:
	if not hands.visible:
		return
	var target := Vector3(0, -0.24, -0.42)
	var rot := Vector3.ZERO
	if inspecting:
		target = Vector3(0, -0.12, -0.3)
		rot = Vector3(held_spin.y, held_spin.x, 0)
	if sip_t > 0.0:
		sip_t -= delta * 1.5
		var s := sin(PI * clampf(sip_t, 0.0, 1.0))
		target = target.lerp(Vector3(0, -0.06, -0.18), s)
		rot.x = s * 0.9
	target += camera.position * 0.5
	hands.position = hands.position.lerp(target, 1.0 - exp(-12.0 * delta))
	held_mesh.rotation = held_mesh.rotation.lerp(rot, 1.0 - exp(-12.0 * delta))


func _load_tuning() -> void:
	if not FileAccess.file_exists(TUNING_PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(TUNING_PATH))
	if data is Dictionary:
		for s in data:
			if states.has(s) and data[s] is Dictionary:
				for k in data[s]:
					states[s][k] = float(data[s][k])


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	return m
