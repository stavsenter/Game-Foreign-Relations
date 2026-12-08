## Shared sandbox for the suspicion toys: a plaza with a portrait, a lawn, sweeping soldiers and wandering people.
## Rules are only enforced when someone sees you. Variants override the feedback hooks at the bottom.
extends Node3D

const U := preload("res://toys/_shared/toy_util.gd")

const RULES := {
	"run": {"name": "Running in the square", "rate": 14.0,
		"lesson": "Nobody runs here. Running means you're guilty of something."},
	"lawn": {"name": "Walking on the Leader's lawn", "rate": 10.0,
		"lesson": "The grass belongs to the Leader. Even the pigeons walk around it."},
	"photo": {"name": "Pointing a camera at a soldier", "once": 30.0,
		"lesson": "Never point the camera at a uniform."},
	"no_bow": {"name": "Passing the portrait without bowing", "once": 25.0,
		"lesson": "Bow when you pass the portrait. Everyone does. Now I know why."},
}
const TIER_NAMES := ["Unseen", "Noticed", "Watched", "Wanted"]
const PORTRAIT_ZONE := Vector3(0, 0, -11)
const SOLDIER_RANGE := 16.0
const SOLDIER_FOV := 50.0  # degrees, half-angle
const CIV_RANGE := 6.0

var suspicion := 0.0
var blame := {}
var cam: Camera3D
var yaw := 0.0
var pitch := 0.0
var soldiers: Array = []  # {node, base, phase, speed}
var civs: Array = []  # {node, target, speed}
var seen_soldiers := 0
var seen_civs := 0
var in_zone := false
var bowed := false
var bow_t := 0.0
var raised := false
var photo_fired := false
var running := false
var on_lawn := false
var caught := false
var ui: CanvasLayer
var rulebook: Label
var viewfinder: Panel
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 7
	_build_world()
	_build_base_ui()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_setup_variant()

# ---------- world ----------
func _build_world() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.42, 0.42, 0.4)
	e.ambient_light_color = Color(0.6, 0.58, 0.55)
	e.ambient_light_energy = 0.7
	e.fog_enabled = true
	e.fog_light_color = Color(0.42, 0.42, 0.4)
	e.fog_density = 0.03
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 20, 0)
	sun.light_energy = 0.6
	add_child(sun)
	box(Vector3(0, -0.05, 0), Vector3(44, 0.1, 44), Color(0.36, 0.35, 0.33))
	box(Vector3(10, 0.02, 0), Vector3(6, 0.06, 6), Color(0.22, 0.34, 0.18))  # the lawn
	box(Vector3(0, 3.5, -16), Vector3(4, 7, 0.4), Color(0.3, 0.28, 0.26))  # portrait wall
	box(Vector3(0, 4.5, -15.75), Vector3(2.4, 3, 0.1), Color(0.55, 0.2, 0.15))  # the portrait
	for x in [-20, 20]:
		box(Vector3(x, 4, 0), Vector3(2, 8, 44), Color(0.4, 0.39, 0.37))
	box(Vector3(0, 4, 20), Vector3(44, 8, 2), Color(0.4, 0.39, 0.37))
	for p in [[Vector3(-8, 0, -12), 0.6], [Vector3(14, 0, -8), 2.4], [Vector3(-12, 0, 10), -1.0]]:
		var s := Node3D.new()
		s.position = p[0]
		s.rotation.y = p[1]
		var body := MeshInstance3D.new()
		var cap := CapsuleMesh.new(); cap.radius = 0.32; cap.height = 1.85
		body.mesh = cap; body.position.y = 0.92
		body.material_override = mat(Color(0.28, 0.33, 0.22))
		s.add_child(body)
		var visor := MeshInstance3D.new()
		var vb := BoxMesh.new(); vb.size = Vector3(0.5, 0.08, 0.35)
		visor.mesh = vb; visor.position = Vector3(0, 1.82, -0.2)
		visor.material_override = mat(Color(0.2, 0.22, 0.15))
		s.add_child(visor)
		add_child(s)
		soldiers.append({"node": s, "base": p[1], "phase": rng.randf() * TAU, "speed": rng.randf_range(0.25, 0.45)})
	for i in 9:
		var c := MeshInstance3D.new()
		var cm := CapsuleMesh.new(); cm.radius = 0.28; cm.height = 1.7
		c.mesh = cm
		c.material_override = mat(Color(0.25, 0.25, 0.27).lerp(Color(0.4, 0.36, 0.3), rng.randf()))
		c.position = Vector3(rng.randf_range(-15, 15), 0.85, rng.randf_range(-12, 15))
		add_child(c)
		civs.append({"node": c, "target": _rand_spot(), "speed": rng.randf_range(0.8, 1.3), "mode": "walk"})
	cam = Camera3D.new()
	cam.position = Vector3(0, 1.65, 14)
	cam.fov = 72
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

func _rand_spot() -> Vector3:
	return Vector3(rng.randf_range(-16, 16), 0.85, rng.randf_range(-12, 17))

func _build_base_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	var help := U.label("WASD walk · Shift run · hold RMB raise camera · B bow · Tab rulebook (toy only) · Esc toy box", 14, U.DIM)
	help.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	help.position = Vector2(14, get_viewport().get_visible_rect().size.y - 28)
	ui.add_child(help)
	rulebook = U.label("THE RULEBOOK (the player never sees this)\n", 15)
	for r in RULES.values():
		rulebook.text += "• " + r.name + "\n"
	rulebook.text += "\nRules only count when someone sees you.\nSoldiers see far in a cone; people see you up close."
	rulebook.position = Vector2(20, 90)
	rulebook.visible = false
	ui.add_child(rulebook)
	viewfinder = Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = Color(0.9, 0.9, 0.85, 0.8)
	sb.set_border_width_all(2)
	viewfinder.add_theme_stylebox_override("panel", sb)
	viewfinder.set_anchors_preset(Control.PRESET_FULL_RECT)
	viewfinder.offset_left = 140; viewfinder.offset_right = -140; viewfinder.offset_top = 110; viewfinder.offset_bottom = -110
	viewfinder.visible = false
	viewfinder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(viewfinder)

# ---------- simulation ----------
func _process(delta: float) -> void:
	if caught:
		return
	_move_player(delta)
	_move_soldiers(delta)
	_move_civs(delta)
	_count_witnesses()
	_check_rules(delta)
	if seen_soldiers == 0 and seen_civs == 0 and tier() < 2 and not running and not on_lawn:
		suspicion = max(0.0, suspicion - 1.5 * delta)
	_feedback(delta)
	if suspicion >= 100.0:
		_catch()

func tier() -> int:
	return 3 if suspicion >= 80 else (2 if suspicion >= 50 else (1 if suspicion >= 25 else 0))

func _move_player(delta: float) -> void:
	var dir := Vector3.ZERO
	if Input.is_key_pressed(KEY_W): dir.z -= 1
	if Input.is_key_pressed(KEY_S): dir.z += 1
	if Input.is_key_pressed(KEY_A): dir.x -= 1
	if Input.is_key_pressed(KEY_D): dir.x += 1
	running = Input.is_key_pressed(KEY_SHIFT) and dir != Vector3.ZERO and not raised
	var speed := 6.5 if running else (1.4 if raised else 3.0)
	cam.position += dir.normalized().rotated(Vector3.UP, yaw) * speed * delta
	cam.position.x = clamp(cam.position.x, -18.5, 18.5)
	cam.position.z = clamp(cam.position.z, -14.5, 18.5)
	raised = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	viewfinder.visible = raised
	cam.fov = lerp(cam.fov, 45.0 if raised else 72.0, 10 * delta)
	if not raised:
		photo_fired = false
	bow_t = max(0.0, bow_t - delta)
	var dip := sin(bow_t / 0.8 * PI) * 0.6 if bow_t > 0 else 0.0
	cam.rotation = Vector3(pitch - dip, yaw, 0)
	cam.position.y = 1.65 - dip * 0.35
	var p := cam.position
	on_lawn = p.x > 7 and p.x < 13 and p.z > -3 and p.z < 3

func _move_soldiers(delta: float) -> void:
	for s in soldiers:
		s.phase += delta * s.speed
		s.node.rotation.y = s.base + sin(s.phase) * 0.9

func _move_civs(delta: float) -> void:
	for c in civs:
		var n: Node3D = c.node
		if c.mode == "stare":
			var to := cam.position - n.position
			n.rotation.y = atan2(-to.x, -to.z)
			continue
		var target: Vector3 = c.target
		if c.mode == "flee":
			var away := (n.position - cam.position)
			away.y = 0
			target = n.position + away.normalized() * 3.0
		var d := target - n.position
		d.y = 0
		if d.length() < 0.5 and c.mode == "walk":
			c.target = _rand_spot()
		else:
			n.position += d.normalized() * c.speed * (1.8 if c.mode == "flee" else 1.0) * delta
			n.position.x = clamp(n.position.x, -18, 18)
			n.position.z = clamp(n.position.z, -14, 18)
			n.rotation.y = atan2(-d.x, -d.z)

func soldier_sees(s: Dictionary) -> bool:
	var n: Node3D = s.node
	var to := cam.position - (n.position + Vector3(0, 1.7, 0))
	if to.length() > SOLDIER_RANGE:
		return false
	var fwd := -n.global_transform.basis.z
	return rad_to_deg(fwd.angle_to(Vector3(to.x, 0, to.z).normalized())) < SOLDIER_FOV

func _count_witnesses() -> void:
	seen_soldiers = 0
	for s in soldiers:
		if soldier_sees(s):
			seen_soldiers += 1
	seen_civs = 0
	for c in civs:
		if c.node.position.distance_to(Vector3(cam.position.x, 0.85, cam.position.z)) < CIV_RANGE:
			seen_civs += 1

func _witness_weight() -> float:
	if seen_soldiers > 0:
		return 1.0
	return 0.35 if seen_civs > 0 else 0.0

func _check_rules(delta: float) -> void:
	var w := _witness_weight()
	if running and w > 0:
		_apply("run", RULES.run.rate * w * delta)
	if on_lawn and w > 0:
		_apply("lawn", RULES.lawn.rate * w * delta)
	if raised and not photo_fired and seen_soldiers > 0:
		for s in soldiers:
			var to: Vector3 = s.node.position + Vector3(0, 1, 0) - cam.position
			if to.length() < 22 and rad_to_deg((-cam.global_transform.basis.z).angle_to(to.normalized())) < 18:
				photo_fired = true
				_apply("photo", RULES.photo.once)
				break
	var near := Vector2(cam.position.x - PORTRAIT_ZONE.x, cam.position.z - PORTRAIT_ZONE.z).length() < 4.0
	if near and not in_zone:
		in_zone = true
		bowed = false
		_on_zone(true)
	elif not near and in_zone:
		in_zone = false
		_on_zone(false)
		if not bowed and w > 0:
			_apply("no_bow", RULES.no_bow.once)

func _apply(rule: String, amount: float) -> void:
	suspicion = min(100.0, suspicion + amount)
	blame[rule] = blame.get(rule, 0.0) + amount
	_on_rule(rule, amount)

func _catch() -> void:
	caught = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var dark := ColorRect.new()
	dark.color = Color(0.04, 0.03, 0.03, 0.92)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(dark)
	var t := U.rich(22)
	t.set_anchors_preset(Control.PRESET_CENTER)
	t.custom_minimum_size = Vector2(760, 0)
	t.position = Vector2(-380, -160)
	var lines := "[color=#b8382e][b]ARRESTED[/b][/color]\n\nA hand on the back of your neck. Nobody in the square looks up.\n\n[i]The journal writes:[/i]\n"
	var keys := blame.keys()
	keys.sort_custom(func(a, b): return blame[a] > blame[b])
	for k in keys:
		lines += "• Learned: " + RULES[k].lesson + "\n"
	lines += "\n[color=#7d786c]R: back to the crash · Esc: toy box[/color]"
	t.text = lines
	dark.add_child(t)
	_on_caught()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		U.back_to_menu(get_tree())
		return
	if e is InputEventMouseMotion and not caught:
		yaw -= e.relative.x * 0.0025
		pitch = clamp(pitch - e.relative.y * 0.0025, -1.2, 1.2)
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_TAB: rulebook.visible = not rulebook.visible
			KEY_B:
				bow_t = 0.8
				if in_zone:
					bowed = true
			KEY_R:
				if caught:
					get_tree().reload_current_scene()

# ---------- hooks for variants ----------
func _setup_variant() -> void: pass
func _feedback(_delta: float) -> void: pass
func _on_rule(_rule: String, _amount: float) -> void: pass
func _on_zone(_entered: bool) -> void: pass
func _on_caught() -> void: pass
