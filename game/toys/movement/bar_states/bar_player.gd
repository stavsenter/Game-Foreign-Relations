## BAR / STATES: the reporter in a gray-box bar, built from Stav's answers:
##  - how moving feels changes with state: normal, injured, afraid (keys 1-3, numbers are placeholders).
##    Fear shakes hard, and the shake is worst through the camera viewfinder (Stav, round 2).
##  - talk: the NPC babbles (letters murmur), the line types out at the bottom, then a multiple
##    choice appears near the bottom while the bar stays visible (Stav: "like in Fallout 3").
##  - caught by the violent patron: he holds you up in front of him, deciding what to do with you
##    (let you go, choke you out, turn you in); a multiple choice action comes up there.
##  - also: order a drink, investigate clues, run, hide, hands visible when holding things.
## Every number and every bit of text is a PLACEHOLDER for Stav to tune or replace.
## F2 opens the tuning panel; "Save" writes tuning.json next to this script.
extends CharacterBody3D

const U := preload("res://toys/_shared/toy_util.gd")
const HudScript := preload("res://toys/movement/_shared/mv_hud.gd")
const SynthScript := preload("res://toys/movement/_shared/synth.gd")
const Voice := preload("res://scripts/systems/letters_voice.gd")
const TUNING_PATH := "res://toys/movement/bar_states/tuning.json"

## Placeholder feel per state. Stav tunes these in the F2 panel.
var states := {
	"normal": {"walk": 2.4, "run": 4.2, "accel": 10.0, "bob": 0.03, "sway": 0.02, "roll": 0.0, "limp": 0.0, "look_lag": 0.0, "breath": 0.004, "fov": 70.0, "shake": 0.05},
	"injured": {"walk": 1.6, "run": 2.6, "accel": 4.0, "bob": 0.05, "sway": 0.04, "roll": 0.03, "limp": 0.6, "look_lag": 0.08, "breath": 0.008, "fov": 70.0, "shake": 0.15},
	"afraid": {"walk": 2.6, "run": 4.6, "accel": 14.0, "bob": 0.03, "sway": 0.015, "roll": 0.0, "limp": 0.0, "look_lag": 0.0, "breath": 0.015, "fov": 66.0, "shake": 0.85},
}
const STATE_ORDER := ["normal", "injured", "afraid"]
const PARAM_RANGES := {
	"walk": [0.5, 5.0], "run": [0.5, 8.0], "accel": [1.0, 30.0], "bob": [0.0, 0.12], "sway": [0.0, 0.1],
	"roll": [0.0, 0.08], "limp": [0.0, 1.0], "look_lag": [0.0, 0.3], "breath": [0.0, 0.05], "fov": [50.0, 90.0],
	"shake": [0.0, 1.0],
}
const VIEWFINDER_FOV := 32.0
const VIEWFINDER_SHAKE_MULT := 4.0   ## how much worse the shake is through the viewfinder (placeholder)
const TALK_FOV := 48.0

var state := "normal"
var mouse_sens := 0.0022
var eye_stand := 1.6
var eye_crouch := 0.95
var gravity := 9.8

var head: Node3D
var camera: Camera3D
var col: CollisionShape3D
var shape: CapsuleShape3D
var hud
var steps
var voice_player: AudioStreamPlayer
var hands: Node3D
var held_mesh: MeshInstance3D
var prompt: Label
var tune_layer: CanvasLayer
var tune_box: VBoxContainer
# talk UI
var talk_layer: CanvasLayer
var talk_panel: PanelContainer
var talk_name: Label
var talk_text: Label
var talk_choices: VBoxContainer
var talk_target: Node3D
var talk_line := ""
var talk_chars := 0.0
var talk_options: Array = []
var talk_pick: Callable
var talk_pitch := 1.0
# photo UI
var vf_layer: CanvasLayer
var vf_frame: Control
var flash: ColorRect
var thumb: TextureRect
var thumb_t := 0.0

var yaw := 0.0
var pitch := 0.0
var shown_yaw := 0.0
var shown_pitch := 0.0
var crouching := false
var crouch_blend := 0.0
var hidden := false            ## read by patrons
var busy := false              ## talking, held, or tuning panel open
var talking := false
var phase := 0.0
var t := 0.0
var stride_acc := 0.0
var held := ""                 ## "", "glass", "clue"
var held_source: Node3D
var held_spin := Vector2.ZERO
var inspecting := false
var sip_t := 0.0
var spawn: Transform3D
var looked_at: Node3D
var raised := 0.0              ## 0..1 camera up to the eye
var shake_now := Vector2.ZERO  ## current tremor (radians)
var jolt := Vector2.ZERO
var next_jolt := 0.0
# being held by a patron
var holder: Node3D
var fade := 0.0
var fade_target := 0.0

func _ready() -> void:
	head = $Head
	camera = $Head/Camera
	col = $Collision
	shape = col.shape
	camera.current = true
	yaw = rotation.y
	shown_yaw = yaw
	spawn = global_transform
	_load_tuning()
	hud = HudScript.new()
	add_child(hud)
	steps = SynthScript.new()
	add_child(steps)
	voice_player = AudioStreamPlayer.new()
	voice_player.volume_db = -6.0
	voice_player.max_polyphony = 4
	add_child(voice_player)
	_build_hands()
	_build_prompt()
	_build_talk_ui()
	_build_viewfinder()
	hud.set_help("Bar / states (gray box, placeholders)",
		"1 normal · 2 injured · 3 afraid\nShift run · Ctrl/C crouch (hide in booths, back room)\nE talk / pick up clue / put back\nHold Q raise camera · Left mouse take picture\nRight mouse: inspect held clue (mouse turns it)\nLeft mouse: sip held drink · G put down\nP make patron 3 violent (placeholder trigger)\nF2 tuning panel · R reset · F1 hide help · Esc toy box")
	for p in get_tree().get_nodes_in_group("bar_violent"):
		p.caught_player.connect(_on_caught.bind(p))
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# --- input ------------------------------------------------------------------

func _key(e: InputEvent, k: Key) -> bool:
	return e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == k

func _unhandled_input(e: InputEvent) -> void:
	if _key(e, KEY_ESCAPE):
		U.back_to_menu(get_tree())
		return
	if _key(e, KEY_F2) and not talking and holder == null:
		_toggle_tuning()
		return
	if talking:
		# number keys pick a choice once it's on screen; any key/click skips the typing
		if talk_choices.visible:
			for i in talk_options.size():
				if _key(e, KEY_1 + i):
					_pick(i)
					return
		elif (e is InputEventKey and e.pressed and not e.echo) or (e is InputEventMouseButton and e.pressed):
			talk_chars = talk_line.length()
		return
	if busy:
		return
	if e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if inspecting:
			held_spin += e.relative * 0.01
		else:
			var sens := mouse_sens * (0.5 if raised > 0.5 else 1.0)
			yaw -= e.relative.x * sens
			pitch = clamp(pitch - e.relative.y * sens, -1.45, 1.45)
		return
	for i in STATE_ORDER.size():
		if _key(e, KEY_1 + i):
			state = STATE_ORDER[i]
			hud.message(state.to_upper(), 1.2)
	if _key(e, KEY_E) or _key(e, KEY_F):
		_interact()
	elif _key(e, KEY_G):
		_put_down()
	elif _key(e, KEY_P):
		for p in get_tree().get_nodes_in_group("bar_violent"):
			p.make_hostile(self)
		hud.message("[PLACEHOLDER] a patron turns violent", 2.0)
	elif _key(e, KEY_R):
		_reset()
	elif _key(e, KEY_F1):
		hud.toggle_help()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if raised > 0.85:
			_take_picture()
		elif held == "glass":
			sip_t = 1.0
			steps.breath(0.3, 0.4, true)

# --- movement ---------------------------------------------------------------

func S(key: String) -> float:
	return float(states[state].get(key, 0.0))

func _physics_process(delta: float) -> void:
	if holder:
		_hold_physics(delta)
		return
	var dir := Vector3.ZERO
	if not busy:
		var v := Vector2.ZERO
		if Input.is_physical_key_pressed(KEY_W): v.y -= 1
		if Input.is_physical_key_pressed(KEY_S): v.y += 1
		if Input.is_physical_key_pressed(KEY_A): v.x -= 1
		if Input.is_physical_key_pressed(KEY_D): v.x += 1
		dir = global_transform.basis * Vector3(v.x, 0, v.y).limit_length(1.0)
	var want_crouch := not busy and (Input.is_physical_key_pressed(KEY_CTRL) or Input.is_physical_key_pressed(KEY_C))
	if want_crouch:
		crouching = true
	elif crouching and _can_stand():
		crouching = false
	var h := 1.0 if crouching else 1.75
	shape.height = h
	col.position.y = h / 2.0
	var running := Input.is_physical_key_pressed(KEY_SHIFT) and not crouching and not busy and raised < 0.1
	var speed := S("run") if running else S("walk")
	if crouching:
		speed = S("walk") * 0.5
	if raised > 0.1:
		speed *= 0.4
	inspecting = held == "clue" and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not busy
	if inspecting:
		speed *= 0.3
	var frac := fmod(phase, 1.0)
	if phase >= 1.0:
		speed *= 1.0 - S("limp") * 0.6 * sin(PI * frac)
	var hv := Vector3(velocity.x, 0, velocity.z).move_toward(dir * speed, S("accel") * delta)
	velocity.x = hv.x
	velocity.z = hv.z
	velocity.y = 0.0 if is_on_floor() else velocity.y - gravity * delta
	move_and_slide()

	var hs := hv.length()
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
	cap.radius = 0.33
	cap.height = 1.75
	q.shape = cap
	q.transform = Transform3D(Basis(), global_position + Vector3(0, 0.9, 0))
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

func _in_hide_zone() -> bool:
	for z in get_tree().get_nodes_in_group("bar_hide_zone"):
		if (z as Area3D).overlaps_body(self):
			return true
	return false

# --- camera feel ------------------------------------------------------------

func _process(delta: float) -> void:
	t += delta
	var want_raise := Input.is_physical_key_pressed(KEY_Q) and not busy and held == ""
	raised = move_toward(raised, 1.0 if want_raise else 0.0, delta * 3.0)

	# where the view points: the mouse, or the face of whoever we're talking to / held by
	var face_target: Node3D = holder if holder else (talk_target if talking else null)
	if face_target:
		var eye_pos: Vector3 = face_target.call("eye") if face_target.has_method("eye") else face_target.global_position + Vector3(0, 1.5, 0)
		var to := eye_pos - camera.global_position
		yaw = atan2(-to.x, -to.z)
		pitch = clamp(atan2(to.y, Vector2(to.x, to.z).length()), -1.2, 1.2)
	var lag := S("look_lag")
	if face_target:
		lag = 0.25
	if lag <= 0.001:
		shown_yaw = yaw
		shown_pitch = pitch
	else:
		var k := 1.0 - exp(-delta / lag)
		shown_yaw = lerp_angle(shown_yaw, yaw, k)
		shown_pitch = lerp(shown_pitch, pitch, k)
	rotation.y = shown_yaw
	head.rotation.x = shown_pitch
	crouch_blend = lerp(crouch_blend, 1.0 if crouching else 0.0, 1.0 - exp(-8.0 * delta))
	head.position.y = lerp(eye_stand, eye_crouch, crouch_blend)

	var ratio: float = clamp(Vector2(velocity.x, velocity.z).length() / max(S("walk"), 0.1), 0.0, 1.6)
	var frac := fmod(phase, 1.0)
	var bob := S("bob") * (1.0 + S("limp") * (1.0 if phase >= 1.0 else 0.0))
	var y := (sin(PI * frac) - 1.0) * bob * ratio
	var x := sin(PI * phase) * S("sway") * ratio
	var breath_speed := 1.5 + S("breath") * 120.0
	y += sin(t * breath_speed) * S("breath")
	camera.position = Vector3(x, y, 0)

	# shake: a constant tremor plus random jolts, scaled by the state, much worse in the viewfinder
	var shake := S("shake")
	if holder:
		shake = max(shake, 0.6)
	var amp := shake * 0.012 * (1.0 + (VIEWFINDER_SHAKE_MULT - 1.0) * raised)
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

	var fov := S("fov")
	if talking or holder:
		fov = TALK_FOV
	fov = lerp(fov, VIEWFINDER_FOV, raised)
	camera.fov = lerp(camera.fov, fov, 1.0 - exp(-6.0 * delta))
	vf_frame.visible = raised > 0.6
	hands.visible = held != "" and raised < 0.3 and not talking

	fade = move_toward(fade, fade_target, delta * 0.6)
	hud.set_tint(Color(0, 0, 0, fade))
	flash.color.a = move_toward(flash.color.a, 0.0, delta * 4.0)
	if thumb_t > 0.0:
		thumb_t -= delta
		thumb.visible = thumb_t > 0.0

	hud.suppress_hint = busy
	_update_talk(delta)
	_update_hands(delta)
	_update_prompt()
	hud.set_stats("state: %s\nspeed %.1f m/s\n%s%s" % [state, Vector2(velocity.x, velocity.z).length(),
		"crouched" if crouching else "standing", "  · HIDDEN" if hidden else ""])

# --- interaction ------------------------------------------------------------

func _look_target() -> Node3D:
	var from := camera.global_position
	var to := from - camera.global_transform.basis.z * 2.3
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return null
	var c: Object = hit["collider"]
	if c is Node3D and c.has_meta("interact"):
		return c
	return null

func _update_prompt() -> void:
	looked_at = null if (busy or raised > 0.3) else _look_target()
	if looked_at == null:
		prompt.text = ""
		return
	var kind: String = looked_at.get_meta("interact")
	var verb: String = {"talk": "E  talk to", "bar": "E  order a drink at", "clue": "E  pick up"}.get(kind, "E")
	if kind == "clue" and held != "":
		verb = "hands full:"
	prompt.text = "%s %s" % [verb, looked_at.get_meta("label")]

func _interact() -> void:
	if held == "clue":  # E again puts the clue back
		_put_down()
		return
	if looked_at == null:
		return
	var kind: String = looked_at.get_meta("interact")
	if kind == "talk":
		_talk(looked_at, looked_at.get_meta("label"),
			"[Placeholder line. Stav writes what this person says.]",
			["[choice 1]", "[choice 2]", "[leave]"], func(_i): pass)
	elif kind == "bar":
		var bartender := _bartender()
		_talk(bartender if bartender else looked_at, "the bartender",
			"[Placeholder line. Stav writes what the bartender says.]",
			["[order a drink]", "[leave]"], func(i):
				if i == 0:
					_hold("glass", null))
	elif kind == "clue" and held == "":
		_hold("clue", looked_at)

func _bartender() -> Node3D:
	for p in get_tree().get_nodes_in_group("bar_patron"):
		if str(p.get_meta("label")) == "the bartender":
			return p
	return null

func _hold(kind: String, source: Node3D) -> void:
	if held != "":
		_put_down()
	held = kind
	held_source = source
	held_spin = Vector2.ZERO
	if source:
		source.visible = false
		(source as CollisionObject3D).collision_layer = 0
	var m: Mesh
	if kind == "glass":
		var cm := CylinderMesh.new()
		cm.top_radius = 0.035
		cm.bottom_radius = 0.03
		cm.height = 0.11
		cm.radial_segments = 8
		m = cm
		held_mesh.material_override = _mat(Color(0.6, 0.55, 0.35))
	else:
		var bm := BoxMesh.new()
		bm.size = Vector3(0.14, 0.03, 0.1)
		m = bm
		held_mesh.material_override = _mat(Color(0.75, 0.72, 0.6))
	held_mesh.mesh = m

func _put_down() -> void:
	if held == "":
		return
	if held_source:
		held_source.visible = true
		(held_source as CollisionObject3D).collision_layer = 1
	held = ""
	held_source = null

func _reset() -> void:
	holder = null
	col.disabled = false
	fade_target = 0.0
	fade = 0.0
	global_transform = spawn
	velocity = Vector3.ZERO
	yaw = rotation.y
	pitch = 0.0
	shown_yaw = yaw
	state = "normal"
	busy = false
	_put_down()
	if talking:
		_end_talk()
	for p in get_tree().get_nodes_in_group("bar_violent"):
		p.calm_down()

# --- talking (Fallout 3 style: world stays visible, subtitle + choices at the bottom) ---

func _build_talk_ui() -> void:
	talk_layer = CanvasLayer.new()
	talk_layer.layer = 15
	add_child(talk_layer)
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
	talk_layer.add_child(talk_panel)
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

func _talk(target: Node3D, who: String, line: String, options: Array, on_pick: Callable) -> void:
	talking = true
	busy = true
	talk_target = target
	talk_line = line
	talk_chars = 0.0
	talk_options = options
	talk_pick = on_pick
	talk_pitch = float(target.get_meta("voice_pitch", 1.0)) if target else 1.0
	talk_name.text = who.to_upper()
	talk_text.text = line
	talk_text.visible_characters = 0
	for c in talk_choices.get_children():
		c.queue_free()
	for i in options.size():
		var b := U.button("%d. %s" % [i + 1, options[i]], 18)
		b.pressed.connect(_pick.bind(i))
		talk_choices.add_child(b)
	talk_choices.visible = false
	talk_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _update_talk(delta: float) -> void:
	if not talking:
		return
	var before := int(talk_chars)
	talk_chars = min(talk_chars + delta * Voice.CHARS_PER_SEC, float(talk_line.length()))
	var now := int(talk_chars)
	if now > before:
		var w := Voice.sound(talk_line, now - 1, {})   # nothing learned yet: all garbled
		if w and now - before == 1:
			voice_player.stream = w
			voice_player.pitch_scale = talk_pitch
			voice_player.play()
	talk_text.visible_characters = now
	if now >= talk_line.length() and not talk_choices.visible:
		talk_choices.visible = true

func _pick(i: int) -> void:
	var cb := talk_pick
	_end_talk()
	if cb.is_valid():
		cb.call(i)

func _end_talk() -> void:
	talking = false
	talk_target = null
	talk_panel.visible = false
	if holder == null:
		busy = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# --- caught: held up in front of the patron while he decides ----------------

func _on_caught(p: Node) -> void:
	if holder or talking:
		return
	holder = p
	busy = true
	crouching = false
	_put_down()
	raised = 0.0
	p.start_holding()
	col.disabled = true
	velocity = Vector3.ZERO
	steps.step(1.3, 0.7, 0.8)
	steps.breath(0.8, 0.5, true)
	_talk(p, "[patron placeholder 3]",
		"[Placeholder: he holds you up and decides what to do with you.]",
		["[action 1]", "[action 2]", "[action 3]"], _held_choice.bind(p))

func _hold_physics(_delta: float) -> void:
	# dangle in front of him, a bit off the ground, swaying with his grip
	var fwd: Vector3 = -holder.global_transform.basis.z
	var sway := Vector3(sin(t * 2.3) * 0.05, 0.15 + sin(t * 3.1) * 0.03, 0)
	global_position = holder.global_position + fwd * 0.75 + holder.global_transform.basis * sway

func _held_choice(_i: int, p: Node) -> void:
	# PLACEHOLDER: how the player's action affects his decision isn't decided yet, so he picks at random.
	var outcomes := ["let you go", "choke you out", "turn you in"]
	var o: String = outcomes[randi() % 3]
	hud.message("[PLACEHOLDER] He decides to %s" % o, 3.0)
	if o == "let you go":
		var back: Vector3 = p.global_transform.basis.z
		holder = null
		col.disabled = false
		global_position = p.global_position + back * -1.3
		global_position.y = 0.05
		busy = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_tree().create_timer(1.0).timeout.connect(func(): p.calm_down())
	else:
		fade_target = 1.0
		if o == "choke you out":
			for k in 3:
				get_tree().create_timer(k * 0.7).timeout.connect(func(): steps.breath(0.9 - k * 0.25, 0.5, true))
		get_tree().create_timer(2.2).timeout.connect(func():
			_reset()
			hud.message("[PLACEHOLDER] after: %s" % o, 2.5))

# --- taking pictures (placeholder camera so fear's shake can be felt through a viewfinder) ---

func _build_viewfinder() -> void:
	vf_layer = CanvasLayer.new()
	vf_layer.layer = 12
	add_child(vf_layer)
	vf_frame = Control.new()
	vf_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	vf_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vf_layer.add_child(vf_frame)
	# black mask around a 3:2 window, plus corner marks
	for r in [[0.0, 0.0, 1.0, 0.12], [0.0, 0.88, 1.0, 0.12], [0.0, 0.12, 0.1, 0.76], [0.9, 0.12, 0.1, 0.76]]:
		var c := ColorRect.new()
		c.color = Color(0, 0, 0, 0.92)
		c.anchor_left = r[0]
		c.anchor_top = r[1]
		c.anchor_right = r[0] + r[2]
		c.anchor_bottom = r[1] + r[3]
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vf_frame.add_child(c)
	var mark := U.label("+", 28, Color(1, 1, 1, 0.5))
	mark.set_anchors_preset(Control.PRESET_CENTER)
	mark.grow_horizontal = Control.GROW_DIRECTION_BOTH
	mark.grow_vertical = Control.GROW_DIRECTION_BOTH
	vf_frame.add_child(mark)
	vf_frame.visible = false
	flash = ColorRect.new()
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.color = Color(1, 1, 1, 0)
	vf_layer.add_child(flash)
	thumb = TextureRect.new()
	thumb.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	thumb.offset_left = -300
	thumb.offset_top = -220
	thumb.offset_right = -20
	thumb.offset_bottom = -33
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb.visible = false
	vf_layer.add_child(thumb)

func _take_picture() -> void:
	steps.step(0.5, 2.2)
	var img := get_viewport().get_texture().get_image()
	if img:
		thumb.texture = ImageTexture.create_from_image(img)
		thumb.visible = true
		thumb_t = 2.5
	flash.color.a = 0.6
	hud.message("shake at the shutter: %.0f%%" % (shake_now.length() / 0.02 * 100.0), 2.0)

# --- hands ------------------------------------------------------------------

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
		var s := sin(PI * clamp(sip_t, 0.0, 1.0))
		target = target.lerp(Vector3(0, -0.06, -0.18), s)
		rot.x = s * 0.9
	target += camera.position * 0.5
	hands.position = hands.position.lerp(target, 1.0 - exp(-12.0 * delta))
	held_mesh.rotation = held_mesh.rotation.lerp(rot, 1.0 - exp(-12.0 * delta))
	hands.rotation.x = lerp(hands.rotation.x, rot.x if sip_t > 0.0 else 0.0, 1.0 - exp(-12.0 * delta))

# --- UI: prompt, tuning ---------------------------------------------------------

func _build_prompt() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	prompt = U.label("", 18)
	prompt.set_anchors_preset(Control.PRESET_CENTER)
	prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt.autowrap_mode = TextServer.AUTOWRAP_OFF
	prompt.offset_top = 40
	prompt.offset_bottom = 40
	layer.add_child(prompt)

func _toggle_tuning() -> void:
	if tune_layer:
		tune_layer.queue_free()
		tune_layer = null
		busy = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if busy:
		return
	busy = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	tune_layer = CanvasLayer.new()
	tune_layer.layer = 20
	add_child(tune_layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(20, 20)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.8)
	sb.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", sb)
	tune_layer.add_child(panel)
	tune_box = VBoxContainer.new()
	panel.add_child(tune_box)
	_fill_tuning()

func _fill_tuning() -> void:
	for c in tune_box.get_children():
		c.queue_free()
	tune_box.add_child(U.label("TUNING · state: %s · F2 close" % state, 16))
	var row := HBoxContainer.new()
	for s in STATE_ORDER:
		var b := U.button(("[%s]" if s == state else "%s") % s, 15)
		b.pressed.connect(func():
			state = s
			_fill_tuning())
		row.add_child(b)
	tune_box.add_child(row)
	for key in PARAM_RANGES:
		var r: Array = PARAM_RANGES[key]
		var line := HBoxContainer.new()
		var name_l := U.label(key, 14, U.DIM)
		name_l.custom_minimum_size.x = 90
		name_l.autowrap_mode = TextServer.AUTOWRAP_OFF
		line.add_child(name_l)
		var sl := HSlider.new()
		sl.min_value = r[0]
		sl.max_value = r[1]
		sl.step = (float(r[1]) - float(r[0])) / 200.0
		sl.value = S(key)
		sl.custom_minimum_size.x = 260
		var val_l := U.label("%.3f" % S(key), 14)
		val_l.autowrap_mode = TextServer.AUTOWRAP_OFF
		sl.value_changed.connect(func(v):
			states[state][key] = v
			val_l.text = "%.3f" % v)
		line.add_child(sl)
		line.add_child(val_l)
		tune_box.add_child(line)
	var save := U.button("Save to tuning.json", 16)
	save.pressed.connect(func():
		var f := FileAccess.open(TUNING_PATH, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(states, "\t"))
			hud.message("Saved", 1.0)
		else:
			hud.message("Could not save", 1.5))
	tune_box.add_child(save)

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
