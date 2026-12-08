## BAR / STATES: the reporter in a gray-box bar, built from Stav's answers:
##  - how moving feels changes with state: injury, fear, the manhunt  (keys 1-4, numbers are placeholders)
##  - actions he named: talk to patrons, order a drink, investigate clues, run (chases), hide,
##    hands visible when holding/using things, a patron who turns violent, caught -> text choice.
## Every number and every bit of text is a PLACEHOLDER for Stav to tune or replace.
## F2 opens the tuning panel; "Save" writes tuning.json next to this script.
extends CharacterBody3D

const U := preload("res://toys/_shared/toy_util.gd")
const HudScript := preload("res://toys/movement/_shared/mv_hud.gd")
const SynthScript := preload("res://toys/movement/_shared/synth.gd")
const TUNING_PATH := "res://toys/movement/bar_states/tuning.json"

## Placeholder feel per state. Stav tunes these in the F2 panel.
var states := {
	"normal": {"walk": 2.4, "run": 4.2, "accel": 10.0, "bob": 0.03, "sway": 0.02, "roll": 0.0, "limp": 0.0, "look_lag": 0.0, "breath": 0.004, "fov": 70.0},
	"injured": {"walk": 1.6, "run": 2.6, "accel": 4.0, "bob": 0.05, "sway": 0.04, "roll": 0.03, "limp": 0.6, "look_lag": 0.08, "breath": 0.008, "fov": 70.0},
	"afraid": {"walk": 2.6, "run": 4.6, "accel": 14.0, "bob": 0.03, "sway": 0.015, "roll": 0.0, "limp": 0.0, "look_lag": 0.0, "breath": 0.015, "fov": 66.0},
	"hunted": {"walk": 2.8, "run": 5.0, "accel": 14.0, "bob": 0.045, "sway": 0.03, "roll": 0.015, "limp": 0.0, "look_lag": 0.0, "breath": 0.02, "fov": 74.0},
}
const STATE_ORDER := ["normal", "injured", "afraid", "hunted"]
const PARAM_RANGES := {
	"walk": [0.5, 5.0], "run": [0.5, 8.0], "accel": [1.0, 30.0], "bob": [0.0, 0.12], "sway": [0.0, 0.1],
	"roll": [0.0, 0.08], "limp": [0.0, 1.0], "look_lag": [0.0, 0.3], "breath": [0.0, 0.05], "fov": [50.0, 90.0],
}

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
var hands: Node3D
var held_mesh: MeshInstance3D
var prompt: Label
var choice_layer: CanvasLayer
var tune_layer: CanvasLayer
var tune_box: VBoxContainer

var yaw := 0.0
var pitch := 0.0
var shown_yaw := 0.0
var shown_pitch := 0.0
var crouching := false
var crouch_blend := 0.0
var hidden := false            ## read by patrons
var busy := false              ## a text choice or tuning panel is open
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
	_build_hands()
	_build_prompt()
	hud.set_help("Bar / states (gray box, placeholders)",
		"1 normal · 2 injured · 3 afraid · 4 hunted\nShift run · Ctrl/C crouch (hide in booths, back room)\nE talk / order at counter / pick up clue / put back\nRight mouse: inspect held clue (mouse turns it)\nLeft mouse: sip held drink · G put down\nP make patron 3 violent (placeholder trigger)\nF2 tuning panel · R reset · F1 hide help · Esc toy box")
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
	if _key(e, KEY_F2):
		_toggle_tuning()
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
			yaw -= e.relative.x * mouse_sens
			pitch = clamp(pitch - e.relative.y * mouse_sens, -1.45, 1.45)
		return
	for i in 4:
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
		state = "hunted"
		hud.message("[PLACEHOLDER] a patron turns violent", 2.0)
	elif _key(e, KEY_R):
		_reset()
	elif _key(e, KEY_F1):
		hud.toggle_help()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and held == "glass":
		sip_t = 1.0
		steps.breath(0.3, 0.4, true)

# --- movement ---------------------------------------------------------------

func S(key: String) -> float:
	return float(states[state][key])

func _physics_process(delta: float) -> void:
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
	var running := Input.is_physical_key_pressed(KEY_SHIFT) and not crouching and not busy
	var speed := S("run") if running else S("walk")
	if crouching:
		speed = S("walk") * 0.5
	inspecting = held == "clue" and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not busy
	if inspecting:
		speed *= 0.3
	# limp: the injured step pushes less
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
	var lag := S("look_lag")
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
	camera.rotation.z = -sin(PI * phase) * S("roll") * ratio
	camera.fov = lerp(camera.fov, S("fov"), 1.0 - exp(-5.0 * delta))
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
	looked_at = null if busy else _look_target()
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
		_show_choice("[PLACEHOLDER] Talking to %s" % looked_at.get_meta("label"),
			"[Conversation text goes here. Stav writes it.]",
			["[choice 1]", "[choice 2]", "[leave]"], func(_i): pass)
	elif kind == "bar":
		_show_choice("[PLACEHOLDER] At the counter", "[What the bartender says. Stav writes it.]",
			["[order a drink]", "[leave]"], func(i):
				if i == 0:
					_hold("glass", null))
	elif kind == "clue" and held == "":
		_hold("clue", looked_at)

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
	hands.visible = true

func _put_down() -> void:
	if held == "":
		return
	if held_source:
		held_source.visible = true
		(held_source as CollisionObject3D).collision_layer = 1
	held = ""
	held_source = null
	hands.visible = false

func _on_caught(p: Node) -> void:
	if busy:
		return
	_show_choice("[PLACEHOLDER] Caught", "[Being caught cuts to a text choice. Stav writes what happens.]",
		["[choice 1]", "[choice 2]"], func(_i):
			p.calm_down()
			_reset())

func _reset() -> void:
	global_transform = spawn
	velocity = Vector3.ZERO
	yaw = rotation.y
	pitch = 0.0
	shown_yaw = yaw
	state = "normal"
	_put_down()
	for p in get_tree().get_nodes_in_group("bar_violent"):
		if p.hostile:
			p.calm_down()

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

# --- UI: prompt, text choice, tuning ----------------------------------------

func _build_prompt() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	prompt = U.label("", 18)
	prompt.set_anchors_preset(Control.PRESET_CENTER)
	prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt.autowrap_mode = TextServer.AUTOWRAP_OFF
	prompt.position = Vector2(0, 40)
	layer.add_child(prompt)

func _show_choice(title: String, body: String, options: Array, on_pick: Callable) -> void:
	busy = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	choice_layer = CanvasLayer.new()
	choice_layer.layer = 20
	add_child(choice_layer)
	U.bg(_full(choice_layer), Color(0.05, 0.045, 0.04, 0.96))
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(620, 0)
	box.position = Vector2(-310, -160)
	box.add_theme_constant_override("separation", 12)
	choice_layer.add_child(box)
	box.add_child(U.label(title, 24, U.RED))
	box.add_child(U.label(body, 18))
	for i in options.size():
		var b := U.button("%d. %s" % [i + 1, options[i]], 19)
		b.pressed.connect(func():
			choice_layer.queue_free()
			busy = false
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			on_pick.call(i))
		box.add_child(b)

func _full(parent: Node) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c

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
	tune_box.add_child(U.label("TUNING · state: %s (1-4 buttons below) · F2 close" % state, 16))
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
