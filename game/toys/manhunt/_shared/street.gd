## Shared gray-box sandbox for the 3D manhunt toys.
## Built only from Stav's answers: the reporter has been DECLARED MISSING, so the MANHUNT is on and the
## AIRPORT is clearing of planes; danger is read from the world (people's reactions, followers,
## broadcasts) with NO meter; 3D has CHASES and HIDING; caught by a chaser ➜ a text last chance.
## Every number, line of text and layout here is a placeholder for tuning.
extends Node3D

const LastChance := preload("res://toys/manhunt/_shared/last_chance.gd")
const MENU := "res://toys/toy_menu.tscn"

const BLOCK := 8.0
const PITCH := 12.0           # block + street width
const N := 4                  # blocks per side
const STREETS := [-6.0, 6.0, 18.0, 30.0, 42.0]
const PRESETS := [
	{"name": "1 · slow hunters", "patrol": 1.4, "chase": 3.2, "search_time": 10.0},
	{"name": "2 · medium hunters", "patrol": 1.7, "chase": 3.9, "search_time": 16.0},
	{"name": "3 · fast hunters", "patrol": 2.0, "chase": 4.6, "search_time": 24.0},
]

# Variant switches.
var use_hide_spots := true

var preset := 1
var night := true
var player: CharacterBody3D
var cam: Camera3D
var yaw := 0.0
var pitch := 0.0
var hunters: Array = []   # {body, light, state, target, last_seen, t}
var people: Array = []    # {body, target, cd}
var follower: Dictionary = {}
var spots: Array = []     # Vector3 positions of hide spots
var hidden_in := -1
var seen_entering := false
var planes := 6
var plane_t := 0.0
var caught := false
var env: Environment
var sun: DirectionalLight3D
var ui: CanvasLayer
var broadcast: Label
var sub: Label
var help: Label
var rng := RandomNumberGenerator.new()
var hidden_t := 0.0

func _ready() -> void:
	rng.seed = 11
	_setup_variant()
	_world()
	_ui()
	_spawn()
	_set_night(night)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	say_broadcast("[Broadcast placeholder: the foreign reporter is declared missing. The manhunt starts.]")

func _setup_variant() -> void: pass

# ---------- world ----------
func _world() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.fog_enabled = true
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	add_child(sun)
	_static_box(Vector3(18, -0.05, 18), Vector3(60, 0.1, 60), Color(0.3, 0.29, 0.27))
	for i in N:
		for j in N:
			var h := 5.0 + float((i * 7 + j * 3) % 4)
			_static_box(Vector3(i * PITCH, h / 2.0, j * PITCH), Vector3(BLOCK, h, BLOCK), Color(0.42, 0.4, 0.37).darkened(0.08 * ((i + j) % 3)))
	for w in [[Vector3(18, 3, -9), Vector3(60, 6, 1)], [Vector3(18, 3, 45), Vector3(60, 6, 1)],
			[Vector3(-9, 3, 18), Vector3(1, 6, 60)], [Vector3(45, 3, 18), Vector3(1, 6, 60)]]:
		_static_box(w[0], w[1], Color(0.36, 0.35, 0.33))
	# Hide spots: doorway recesses on block faces (marked, placeholder).
	for i in N:
		for j in N:
			if (i + j) % 2 == 0:
				var p := Vector3(i * PITCH + BLOCK / 2.0 + 0.45, 0, j * PITCH + (1.5 if i % 2 == 0 else -1.5))
				spots.append(p)
				if use_hide_spots:
					var d := MeshInstance3D.new()
					var bm := BoxMesh.new(); bm.size = Vector3(0.1, 2.2, 1.2)
					d.mesh = bm
					d.position = p + Vector3(-0.42, 1.1, 0)
					d.material_override = mat(Color(0.06, 0.05, 0.05))
					add_child(d)
					var lb := Label3D.new()
					lb.text = "HIDE"
					lb.position = p + Vector3(-0.3, 2.5, 0)
					lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
					lb.modulate = Color(0.8, 0.8, 0.7, 0.6)
					lb.font_size = 40
					add_child(lb)

func _static_box(p: Vector3, s: Vector3, c: Color) -> void:
	var b := StaticBody3D.new()
	b.position = p
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = s
	m.mesh = bm
	m.material_override = mat(c)
	b.add_child(m)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new(); sh.size = s
	cs.shape = sh
	b.add_child(cs)
	add_child(b)

func mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	return m

func _body(pos: Vector3, col: Color, layer: int, label: String) -> CharacterBody3D:
	var b := CharacterBody3D.new()
	b.position = pos
	b.collision_layer = layer
	b.collision_mask = 1
	var m := MeshInstance3D.new()
	var cm := CapsuleMesh.new(); cm.radius = 0.3; cm.height = 1.8
	m.mesh = cm; m.position.y = 0.9
	m.material_override = mat(col)
	b.add_child(m)
	var cs := CollisionShape3D.new()
	var sh := CapsuleShape3D.new(); sh.radius = 0.3; sh.height = 1.8
	cs.shape = sh; cs.position.y = 0.9
	b.add_child(cs)
	var lb := Label3D.new()
	lb.text = label
	lb.position.y = 2.2
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.font_size = 32
	lb.modulate = Color(1, 1, 1, 0.55)
	b.add_child(lb)
	add_child(b)
	return b

func _spawn() -> void:
	player = CharacterBody3D.new()
	player.position = Vector3(-6, 0, -6)
	player.collision_layer = 4
	player.collision_mask = 1
	var cs := CollisionShape3D.new()
	var sh := CapsuleShape3D.new(); sh.radius = 0.3; sh.height = 1.7
	cs.shape = sh; cs.position.y = 0.85
	player.add_child(cs)
	cam = Camera3D.new()
	cam.position.y = 1.62
	cam.fov = 72
	player.add_child(cam)
	add_child(player)
	for p in [Vector3(30, 0, 30), Vector3(42, 0, 6), Vector3(6, 0, 42)]:
		var b := _body(p, Color(0.28, 0.32, 0.22), 2, "HUNTER")
		var torch := SpotLight3D.new()
		torch.position = Vector3(0, 1.5, -0.3)
		torch.spot_range = 14
		torch.spot_angle = 24
		torch.light_energy = 3
		torch.light_color = Color(1, 0.92, 0.75)
		b.add_child(torch)
		hunters.append({"body": b, "light": torch, "state": "patrol", "target": _rand_cross(), "last_seen": Vector3.ZERO, "t": 0.0})
	for i in 4:
		var b := _body(_rand_cross(), Color(0.3, 0.29, 0.3), 2, "PERSON")
		people.append({"body": b, "target": _rand_cross(), "cd": 0.0})
	var f := _body(Vector3(42, 0, 42), Color(0.16, 0.16, 0.17), 2, "FOLLOWER")
	follower = {"body": f, "tailing": false, "lost_t": 0.0, "report_t": 0.0, "target": _rand_cross()}

func _rand_cross() -> Vector3:
	return Vector3(STREETS[rng.randi() % STREETS.size()], 0, STREETS[rng.randi() % STREETS.size()])

func _set_night(on: bool) -> void:
	night = on
	env.background_color = Color(0.03, 0.03, 0.05) if on else Color(0.45, 0.45, 0.43)
	env.fog_light_color = env.background_color
	env.fog_density = 0.05 if on else 0.025
	env.ambient_light_color = Color(0.25, 0.27, 0.35) if on else Color(0.6, 0.58, 0.55)
	env.ambient_light_energy = 0.25 if on else 0.7
	sun.light_energy = 0.05 if on else 0.6
	for h in hunters:
		h.light.visible = on

# ---------- ui ----------
func _ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	broadcast = _label(16, Color(0.9, 0.85, 0.7))
	broadcast.set_anchors_preset(Control.PRESET_TOP_WIDE)
	broadcast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	broadcast.offset_top = 14; broadcast.offset_left = 60; broadcast.offset_right = -60
	ui.add_child(broadcast)
	sub = _label(18, Color(0.95, 0.95, 0.9))
	sub.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.offset_top = -100; sub.offset_bottom = -60
	ui.add_child(sub)
	help = _label(13, Color(0.6, 0.58, 0.53))
	help.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	help.offset_top = -30; help.offset_left = 12
	ui.add_child(help)
	_help()

func _help() -> void:
	help.text = "WASD · Shift run%s · N day/night · 1-3 hunter speed (%s) · R restart · Esc toy box" % [
		" · E hide / leave hiding spot" if use_hide_spots else "", PRESETS[preset].name]

func _label(size: int, c: Color) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	return l

func say_broadcast(t: String) -> void:
	broadcast.text = t
	broadcast.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(6.0)
	tw.tween_property(broadcast, "modulate:a", 0.35, 2.0)

func say(t: String) -> void:
	sub.text = t
	sub.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(2.5)
	tw.tween_property(sub, "modulate:a", 0.0, 1.0)

# ---------- simulation ----------
func _physics_process(dt: float) -> void:
	if caught:
		return
	_move_player(dt)
	_airport(dt)
	var p := player.global_position
	for h in hunters:
		_hunter(h, dt, p)
	for pe in people:
		_person(pe, dt, p)
	_follower(dt, p)

func _move_player(dt: float) -> void:
	cam.rotation.x = pitch
	player.rotation.y = yaw
	if hidden_in >= 0:
		hidden_t += dt
		return
	var dir := Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W): dir.z -= 1
	if Input.is_physical_key_pressed(KEY_S): dir.z += 1
	if Input.is_physical_key_pressed(KEY_A): dir.x -= 1
	if Input.is_physical_key_pressed(KEY_D): dir.x += 1
	var speed := 4.4 if Input.is_physical_key_pressed(KEY_SHIFT) else 2.6
	var v := dir.normalized().rotated(Vector3.UP, yaw) * speed
	player.velocity = Vector3(v.x, -9.8, v.z)
	player.move_and_slide()

func _airport(dt: float) -> void:
	if planes <= 0:
		return
	plane_t += dt
	if plane_t > 40.0:  # placeholder pace
		plane_t = 0.0
		planes -= 1
		if planes > 0:
			say_broadcast("[Placeholder: a plane leaves the airport. %d left on the apron.]" % planes)
		else:
			say_broadcast("[Placeholder: the last plane has left. The airport is empty.]")

func sees(from: Vector3, fwd: Vector3, target: Vector3, rng_m: float, fov_deg: float) -> bool:
	var to := target - from
	if to.length() > rng_m:
		return false
	if fov_deg < 180.0 and rad_to_deg(Vector3(fwd.x, 0, fwd.z).normalized().angle_to(Vector3(to.x, 0, to.z).normalized())) > fov_deg:
		return false
	var q := PhysicsRayQueryParameters3D.create(from, target, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func player_visible_to(from: Vector3, fwd: Vector3, rng_m: float, fov_deg: float) -> bool:
	if hidden_in >= 0:
		return false
	return sees(from, fwd, player.global_position + Vector3(0, 1.5, 0), rng_m, fov_deg)

func _go(b: CharacterBody3D, target: Vector3, speed: float) -> bool:
	var d := target - b.global_position
	d.y = 0
	if d.length() < 0.6:
		return true
	b.velocity = Vector3(d.normalized().x * speed, -9.8, d.normalized().z * speed)
	b.move_and_slide()
	b.rotation.y = atan2(-d.x, -d.z)
	return false

func _hunter(h: Dictionary, dt: float, p: Vector3) -> void:
	var b: CharacterBody3D = h.body
	var eye := b.global_position + Vector3(0, 1.6, 0)
	var fwd := -b.global_transform.basis.z
	var rng_m := 11.0 if night else 20.0
	var see := player_visible_to(eye, fwd, rng_m, 55.0)
	var ps: Dictionary = PRESETS[preset]
	# Hiding in a spot: only found if a hunter saw you go in and walks right up to it.
	if hidden_in >= 0 and seen_entering and b.global_position.distance_to(spots[hidden_in]) < 2.0:
		_caught()
		return
	if see:
		if h.state != "chase":
			say("[A whistle. Then running footsteps.]")
		h.state = "chase"
		h.last_seen = p
		h.t = 0.0
	match h.state:
		"patrol":
			if _go(b, h.target, ps.patrol):
				h.target = _rand_cross()
		"chase":
			if see:
				_go(b, p, ps.chase)
				if b.global_position.distance_to(p) < 1.2:
					_caught()
			else:
				if _go(b, h.last_seen, ps.chase):
					h.state = "search"
					h.t = 0.0
					h.target = h.last_seen + Vector3(rng.randf_range(-8, 8), 0, rng.randf_range(-8, 8))
		"search":
			h.t += dt
			if _go(b, h.target, ps.patrol * 1.2):
				h.target = h.last_seen + Vector3(rng.randf_range(-10, 10), 0, rng.randf_range(-10, 10))
				b.rotation.y += rng.randf_range(-1.5, 1.5)
			if h.t > ps.search_time:
				h.state = "patrol"
				h.target = _rand_cross()

func alert_hunters(pos: Vector3) -> void:
	for h in hunters:
		if h.state != "chase" and h.body.global_position.distance_to(pos) < 30.0:
			h.state = "search"
			h.last_seen = pos
			h.target = pos
			h.t = 0.0

func _person(pe: Dictionary, dt: float, p: Vector3) -> void:
	var b: CharacterBody3D = pe.body
	pe.cd -= dt
	var eye := b.global_position + Vector3(0, 1.6, 0)
	if pe.cd <= 0.0 and player_visible_to(eye, Vector3.FORWARD, 9.0, 180.0):
		pe.cd = 12.0
		var to := p - b.global_position
		b.rotation.y = atan2(-to.x, -to.z)
		say("[Placeholder reaction: someone sees you, points, and calls out.]")
		alert_hunters(p)
		return
	if pe.cd > 9.0:
		return  # stands and points for a moment
	if _go(b, pe.target, 1.1):
		pe.target = _rand_cross()

func _follower(dt: float, p: Vector3) -> void:
	var b: CharacterBody3D = follower.body
	var eye := b.global_position + Vector3(0, 1.6, 0)
	var see := player_visible_to(eye, -b.global_transform.basis.z, 16.0, 70.0)
	if not follower.tailing:
		if see:
			follower.tailing = true
			say("[Placeholder: the same man again. He's been behind you for a while.]")
		elif _go(b, follower.target, 1.3):
			follower.target = _rand_cross()
		return
	if see:
		follower.lost_t = 0.0
		follower.last = p
		if b.global_position.distance_to(p) > 8.0:
			_go(b, p, 2.4)
		else:
			var to := p - b.global_position
			b.rotation.y = atan2(-to.x, -to.z)
	else:
		follower.lost_t += dt
		_go(b, follower.get("last", p), 2.8)
		if follower.lost_t > 6.0:
			follower.tailing = false
			follower.target = _rand_cross()
	follower.report_t += dt
	if follower.tailing and follower.report_t > 10.0:
		follower.report_t = 0.0
		alert_hunters(p)

func _toggle_hide() -> void:
	if hidden_in >= 0:
		player.global_position = spots[hidden_in] + Vector3(1.0, 0, 0)
		hidden_in = -1
		seen_entering = false
		return
	for i in spots.size():
		if player.global_position.distance_to(spots[i]) < 1.8:
			# Was anyone watching you go in?
			seen_entering = false
			for h in hunters:
				var b: CharacterBody3D = h.body
				if player_visible_to(b.global_position + Vector3(0, 1.6, 0), -b.global_transform.basis.z, 11.0 if night else 20.0, 55.0):
					seen_entering = true
			player.global_position = spots[i] + Vector3(-0.2, 0, 0)
			yaw = PI / 2  # look out of the doorway
			hidden_in = i
			hidden_t = 0.0
			for h in hunters:
				if h.state == "chase":
					h.state = "search"
					h.t = 0.0
			return

func _caught() -> void:
	caught = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var lc := LastChance.new()
	lc.chosen.connect(func(o): _outcome(o, lc))
	add_child(lc)

func _outcome(o: String, lc: Node) -> void:
	lc.queue_free()
	match o:
		"escape":
			caught = false
			hidden_in = -1
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			for h in hunters:
				h.state = "search"
				h.t = 0.0
				h.body.global_position = Vector3(STREETS[rng.randi() % 5], 0, STREETS[rng.randi() % 5])
			say("[Placeholder: you got away. For now.]")
		"labor":
			_end("SENTENCED · placeholder: the labor camp section would start here. The run ends after it.")
		"killed":
			_end("KILLED · placeholder. The run is over.")

func _end(t: String) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.02, 0.95)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(dim)
	var l := _label(22, Color(0.85, 0.8, 0.7))
	l.text = t + "\n\nR: back to the start · Esc: toy box"
	l.set_anchors_preset(Control.PRESET_CENTER)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(800, 0)
	l.position = Vector2(-400, -40)
	dim.add_child(l)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and not caught:
		yaw -= e.relative.x * 0.0025
		pitch = clamp(pitch - e.relative.y * 0.0025, -1.3, 1.3)
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_ESCAPE:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				get_tree().change_scene_to_file(MENU)
			KEY_R:
				get_tree().reload_current_scene()
			KEY_N:
				if not caught: _set_night(not night)
			KEY_E:
				if use_hide_spots and not caught: _toggle_hide()
			KEY_1, KEY_2, KEY_3:
				if not caught:
					preset = e.physical_keycode - KEY_1
					_help()
