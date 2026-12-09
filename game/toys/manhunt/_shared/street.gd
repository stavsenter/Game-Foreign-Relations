## Shared gray-box sandbox for the 3D manhunt toys.
## Built only from Stav's answers: the reporter has been DECLARED MISSING, so the MANHUNT is on and the
## AIRPORT is clearing of planes; danger is read from the world (people's reactions, followers,
## broadcasts) with NO meter; 3D has CHASES and HIDING; caught by a chaser ➜ a text last chance.
## Round 2 (Stav's feedback): hiding spots are VARIED, a doorway may open into SOMEONE'S HOUSE (helpful
## or harmful), the house of somebody DANGEROUS becomes a CAT-AND-MOUSE game (trapped with a slasher),
## and you can CROUCH behind cover like CARS and TRASH BINS.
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
# The house interior is built far from the streets and teleported to.
const HOUSE := Vector3(200, 0, 0)
const ROOM := 6.0
const HOUSE_H := 2.8
const STAND_EYE := 1.62
const CROUCH_EYE := 0.9

# Variant switches.
var use_hide_spots := true    # recesses + doors in the street
var start_in_house := false

var preset := 1
var night := true
var player: CharacterBody3D
var cam: Camera3D
var yaw := 0.0
var pitch := 0.0
var crouched := false
var eye_y := STAND_EYE
var hunters: Array = []   # street hunters: {body, light, state, target, last_seen, t}
var slasher: Dictionary = {}
var people: Array = []
var follower: Dictionary = {}
var spots: Array = []     # {pos, kind: recess|door|closet, outcome (doors), face (look-out yaw)}
var hidden_in := -1
var in_house := false
var house_door := -1      # the street door you came in by
var house_exit := Vector3.ZERO
var exit_label: Label3D
var planes := 6
var plane_t := 0.0
var paused := false       # a page is open or the run ended
var env: Environment
var sun: DirectionalLight3D
var house_lights: Array = []
var ui: CanvasLayer
var broadcast: Label
var sub: Label
var help: Label
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = Time.get_ticks_usec()
	_setup_variant()
	_world()
	_house()
	_ui()
	_spawn()
	_set_night(night)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if start_in_house:
		_enter_house(-1)
	else:
		say_broadcast("[Broadcast placeholder: the foreign reporter is declared missing. The manhunt starts.]")

func _setup_variant() -> void: pass

# ---------- street ----------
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
	static_box(Vector3(18, -0.05, 18), Vector3(60, 0.1, 60), Color(0.3, 0.29, 0.27))
	for i in N:
		for j in N:
			var h := 5.0 + float((i * 7 + j * 3) % 4)
			static_box(Vector3(i * PITCH, h / 2.0, j * PITCH), Vector3(BLOCK, h, BLOCK), Color(0.42, 0.4, 0.37).darkened(0.08 * ((i + j) % 3)))
	for w in [[Vector3(18, 3, -9), Vector3(60, 6, 1)], [Vector3(18, 3, 45), Vector3(60, 6, 1)],
			[Vector3(-9, 3, 18), Vector3(1, 6, 60)], [Vector3(45, 3, 18), Vector3(1, 6, 60)]]:
		static_box(w[0], w[1], Color(0.36, 0.35, 0.33))
	# Cover to crouch behind: parked cars and trash bins along the streets.
	for k in 14:
		var along := rng.randf_range(-4.0, 44.0)
		var street: float = STREETS[rng.randi() % STREETS.size()]
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var vertical := rng.randf() < 0.5
		var p := Vector3(street + side * 1.2, 0, along) if vertical else Vector3(along, 0, street + side * 1.2)
		if _in_block(p):
			continue
		if k % 2 == 0:
			var size := Vector3(1.8, 1.4, 4.0) if vertical else Vector3(4.0, 1.4, 1.8)
			static_box(p + Vector3(0, 0.7, 0), size, Color(0.24, 0.27, 0.3), "CAR")
		else:
			static_box(p + Vector3(0, 0.55, 0), Vector3(0.9, 1.1, 0.9), Color(0.22, 0.25, 0.2), "BIN")
	# Doorways on block faces. Some are plain recesses to hide in, some are doors into houses.
	if not use_hide_spots:
		return
	var kinds := ["help", "harm", "danger"]
	for i in N:
		for j in N:
			for side in [1.0, -1.0]:
				if (i + j + int(side > 0)) % 2 == 1:
					continue
				var p := Vector3(i * PITCH + side * (BLOCK / 2.0 + 0.45), 0, j * PITCH + rng.randf_range(-2.5, 2.5))
				var is_door := rng.randf() < 0.55
				var spot := {"pos": p, "kind": "door" if is_door else "recess", "face": (-PI / 2 if side > 0 else PI / 2)}
				if is_door:
					spot.outcome = kinds[rng.randi() % kinds.size()]
				spots.append(spot)
				_marker(p + Vector3(-side * 0.42, 1.1, 0), Vector3(0.1, 2.2, 1.2),
					Color(0.2, 0.13, 0.08) if is_door else Color(0.06, 0.05, 0.05), "DOOR ?" if is_door else "HIDE")

func _in_block(p: Vector3) -> bool:
	for i in N:
		for j in N:
			if abs(p.x - i * PITCH) < BLOCK / 2.0 + 0.6 and abs(p.z - j * PITCH) < BLOCK / 2.0 + 0.6:
				return true
	return false

func _marker(p: Vector3, s: Vector3, c: Color, label: String) -> void:
	var d := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = s
	d.mesh = bm
	d.position = p
	d.material_override = mat(c)
	add_child(d)
	tag(p + Vector3(0, s.y / 2.0 + 0.4, 0), label, 0.6)

func tag(p: Vector3, text: String, alpha := 0.55, size := 40) -> Label3D:
	var lb := Label3D.new()
	lb.text = text
	lb.position = p
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.modulate = Color(0.85, 0.85, 0.75, alpha)
	lb.font_size = size
	add_child(lb)
	return lb

func static_box(p: Vector3, s: Vector3, c: Color, label := "") -> void:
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
	if label != "":
		tag(p + Vector3(0, s.y / 2.0 + 0.3, 0), label, 0.4, 28)

func mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	return m

# ---------- the dangerous house (cat and mouse) ----------
func _house() -> void:
	# 3x3 rooms with doorway gaps; a locked front door; furniture to crouch behind; closets to hide in.
	var o := HOUSE
	var size := ROOM * 3.0
	var wall := Color(0.33, 0.3, 0.26)
	static_box(o + Vector3(size / 2, -0.05, size / 2), Vector3(size, 0.1, size), Color(0.22, 0.17, 0.13))
	static_box(o + Vector3(size / 2, HOUSE_H + 0.05, size / 2), Vector3(size, 0.1, size), Color(0.2, 0.19, 0.17))
	for k in 4:
		var t := k * ROOM
		if k == 0 or k == 3:
			static_box(o + Vector3(t, HOUSE_H / 2, size / 2), Vector3(0.15, HOUSE_H, size), wall)
			static_box(o + Vector3(size / 2, HOUSE_H / 2, t), Vector3(size, HOUSE_H, 0.15), wall)
		else:
			_gapped_wall(o, t, true, wall)
			_gapped_wall(o, t, false, wall)
	_marker(o + Vector3(ROOM * 1.5, 1.1, 0.1), Vector3(1.2, 2.2, 0.1), Color(0.2, 0.13, 0.08), "LOCKED")
	var furn := [[Vector3(1.5, 0.5, 2), Vector3(2.0, 1.0, 1.0), "TABLE"], [Vector3(4.2, 0.35, 4.3), Vector3(1.4, 0.7, 2.2), "BED"],
		[Vector3(9, 0.6, 3), Vector3(1.8, 1.2, 0.8), "SOFA"], [Vector3(15, 0.5, 2), Vector3(1.0, 1.0, 2.0), "BOXES"],
		[Vector3(3, 0.6, 9), Vector3(2.4, 1.2, 0.9), "COUNTER"], [Vector3(10, 0.5, 8.5), Vector3(1.2, 1.0, 1.2), "CRATES"],
		[Vector3(14.5, 0.35, 10), Vector3(2.2, 0.7, 1.4), "BED"], [Vector3(4, 0.5, 15), Vector3(1.6, 1.0, 1.0), "TABLE"],
		[Vector3(9.5, 0.6, 14.5), Vector3(0.9, 1.2, 2.4), "SHELF"]]
	for f in furn:
		static_box(o + f[0], f[1], Color(0.3, 0.24, 0.18), f[2])
	for c in [Vector3(5.4, 0, 0.8), Vector3(11.2, 0, 7.0), Vector3(0.6, 0, 13.0), Vector3(17.4, 0, 16.5)]:
		spots.append({"pos": o + c, "kind": "closet", "face": yaw_to(o + c, o + Vector3(9, 0, 9))})
		_marker(o + c + Vector3(0, 1.1, 0), Vector3(0.9, 2.2, 0.9), Color(0.15, 0.11, 0.08), "CLOSET")
	for r in [Vector3(3, 2.5, 3), Vector3(9, 2.5, 9), Vector3(15, 2.5, 15), Vector3(3, 2.5, 15)]:
		var l := OmniLight3D.new()
		l.position = o + r
		l.light_color = Color(1, 0.75, 0.45)
		l.light_energy = 0.7
		l.omni_range = 5.5
		add_child(l)
		house_lights.append(l)
	exit_label = tag(Vector3.ZERO, "WAY OUT", 0.9, 44)
	exit_label.visible = false

func _gapped_wall(o: Vector3, t: float, along_z: bool, c: Color) -> void:
	# An inner wall with one doorway gap per room.
	for r in 3:
		var a := r * ROOM
		var gap_at := a + ROOM * (0.3 if (r + int(t)) % 2 == 0 else 0.7)
		var seg1 := gap_at - 0.6 - a
		var seg2 := a + ROOM - (gap_at + 0.6)
		if along_z:
			static_box(o + Vector3(t, HOUSE_H / 2, a + seg1 / 2), Vector3(0.15, HOUSE_H, seg1), c)
			static_box(o + Vector3(t, HOUSE_H / 2, a + ROOM - seg2 / 2), Vector3(0.15, HOUSE_H, seg2), c)
		else:
			static_box(o + Vector3(a + seg1 / 2, HOUSE_H / 2, t), Vector3(seg1, HOUSE_H, 0.15), c)
			static_box(o + Vector3(a + ROOM - seg2 / 2, HOUSE_H / 2, t), Vector3(seg2, HOUSE_H, 0.15), c)

func _rand_room() -> Vector3:
	return HOUSE + Vector3((rng.randi() % 3 + 0.5) * ROOM, 0, (rng.randi() % 3 + 0.5) * ROOM)

func _enter_house(door: int) -> void:
	in_house = true
	house_door = door
	hidden_in = -1
	player.global_position = HOUSE + Vector3(ROOM * 1.5, 0, 1.2)
	yaw = PI  # facing into the house
	# The way out is somewhere in the far rooms; you have to find it.
	var far := [Vector3(0.3, 0, ROOM * 2.5), Vector3(ROOM * 3 - 0.3, 0, ROOM * 2.5), Vector3(ROOM * 1.5, 0, ROOM * 3 - 0.3), Vector3(ROOM * 3 - 0.3, 0, ROOM * 0.5)]
	house_exit = HOUSE + far[rng.randi() % far.size()]
	exit_label.position = house_exit + Vector3(0, 1.5, 0)
	slasher.body.global_position = _rand_room()
	while slasher.body.global_position.distance_to(player.global_position) < ROOM * 1.5:
		slasher.body.global_position = _rand_room()
	slasher.state = "patrol"
	slasher.target = _rand_room()
	env.background_color = Color(0.01, 0.01, 0.01)
	env.fog_light_color = env.background_color
	env.ambient_light_energy = 0.12
	sun.visible = false
	say("[Placeholder: the door locks behind you. Someone is home.]")

func _leave_house() -> void:
	in_house = false
	exit_label.visible = false
	var back: Vector3 = spots[house_door].pos if house_door >= 0 else Vector3(-6, 0, -6)
	player.global_position = back + Vector3(0.0, 0, 2.5)
	sun.visible = true
	_set_night(night)
	say("[Placeholder: you're out. Somewhere on the other side of the block.]")

# ---------- people ----------
func _body(pos: Vector3, col: Color, label: String) -> CharacterBody3D:
	var b := CharacterBody3D.new()
	b.position = pos
	b.collision_layer = 2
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
	var sh := CapsuleShape3D.new(); sh.radius = 0.3; sh.height = 0.85
	cs.shape = sh; cs.position.y = 0.45  # short body so crouching fits behind cover
	player.add_child(cs)
	cam = Camera3D.new()
	cam.position.y = STAND_EYE
	cam.fov = 72
	player.add_child(cam)
	add_child(player)
	for p in [Vector3(30, 0, 30), Vector3(42, 0, 6), Vector3(6, 0, 42)]:
		hunters.append(_make_hunter(p, Color(0.28, 0.32, 0.22), "HUNTER", true))
	slasher = _make_hunter(HOUSE + Vector3(15, 0, 15), Color(0.2, 0.06, 0.05), "SLASHER (placeholder)", false)
	for i in 4:
		var b := _body(_rand_cross(), Color(0.3, 0.29, 0.3), "PERSON")
		people.append({"body": b, "target": _rand_cross(), "cd": 0.0})
	var f := _body(Vector3(42, 0, 42), Color(0.16, 0.16, 0.17), "FOLLOWER")
	follower = {"body": f, "tailing": false, "lost_t": 0.0, "report_t": 0.0, "target": _rand_cross()}

func _make_hunter(p: Vector3, c: Color, label: String, torch_on: bool) -> Dictionary:
	var b := _body(p, c, label)
	var torch := SpotLight3D.new()
	torch.position = Vector3(0, 1.5, -0.3)
	torch.spot_range = 14
	torch.spot_angle = 24
	torch.light_energy = 3
	torch.light_color = Color(1, 0.92, 0.75)
	torch.visible = torch_on
	b.add_child(torch)
	return {"body": b, "light": torch, "state": "patrol", "target": p, "last_seen": Vector3.ZERO, "t": 0.0}

func _rand_cross() -> Vector3:
	return Vector3(STREETS[rng.randi() % STREETS.size()], 0, STREETS[rng.randi() % STREETS.size()])

func _set_night(on: bool) -> void:
	night = on
	if in_house:
		return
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
	help.text = "WASD · Shift run · C crouch%s · N day/night · 1-3 hunter speed (%s) · R restart · Esc toy box" % [
		" · E hide / door / leave" if use_hide_spots else "", PRESETS[preset].name]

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
	if paused:
		return
	_move_player(dt)
	var p := player.global_position
	if in_house:
		_hunter(slasher, dt, p, {"patrol": 1.2, "chase": 3.5, "search_time": 14.0, "sight": 9.0, "fov": 60.0, "roam": _rand_room})
		_noise(dt, p, [slasher])
		exit_label.visible = p.distance_to(house_exit) < 4.0
		return
	_airport(dt)
	var ps: Dictionary = PRESETS[preset]
	var cfg := {"patrol": ps.patrol, "chase": ps.chase, "search_time": ps.search_time,
		"sight": 11.0 if night else 20.0, "fov": 55.0, "roam": _rand_cross}
	for h in hunters:
		_hunter(h, dt, p, cfg)
	_noise(dt, p, hunters)
	for pe in people:
		_person(pe, dt, p)
	_follower(dt, p)

func _move_player(dt: float) -> void:
	var want_crouch := Input.is_physical_key_pressed(KEY_C) or Input.is_physical_key_pressed(KEY_CTRL)
	crouched = want_crouch or _blocked_above()
	eye_y = lerp(eye_y, CROUCH_EYE if crouched else STAND_EYE, 12.0 * dt)
	cam.position.y = eye_y
	cam.rotation.x = pitch
	player.rotation.y = yaw
	if hidden_in >= 0:
		return
	var dir := Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W): dir.z -= 1
	if Input.is_physical_key_pressed(KEY_S): dir.z += 1
	if Input.is_physical_key_pressed(KEY_A): dir.x -= 1
	if Input.is_physical_key_pressed(KEY_D): dir.x += 1
	var running := Input.is_physical_key_pressed(KEY_SHIFT) and not crouched and dir != Vector3.ZERO
	var speed := 1.3 if crouched else (4.4 if running else 2.6)
	player.set_meta("running", running)
	player.set_meta("moving", dir != Vector3.ZERO)
	var v := dir.normalized().rotated(Vector3.UP, yaw) * speed
	player.velocity = Vector3(v.x, -9.8, v.z)
	player.move_and_slide()

func _blocked_above() -> bool:
	return false

func fwd(y: float) -> Vector3:
	return Vector3(-sin(y), 0, -cos(y))

func yaw_to(from: Vector3, to: Vector3) -> float:
	var d := to - from
	return atan2(-d.x, -d.z)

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

## Hunters aim at your head: crouching behind a car or bin puts your head below the cover.
func player_visible_to(from: Vector3, fwd: Vector3, rng_m: float, fov_deg: float) -> bool:
	if hidden_in >= 0:
		return false
	return sees(from, fwd, player.global_position + Vector3(0, eye_y - 0.05, 0), rng_m, fov_deg)

func _go(b: CharacterBody3D, target: Vector3, speed: float) -> bool:
	var d := target - b.global_position
	d.y = 0
	if d.length() < 0.6:
		return true
	var dir := d.normalized()
	# Crude steering: when blocked (furniture, corners), slide sideways for a moment.
	var detour: float = b.get_meta("detour", 0.0)
	if detour != 0.0:
		dir = dir.rotated(Vector3.UP, sign(detour) * 1.3)
		detour = move_toward(detour, 0.0, get_physics_process_delta_time()) if abs(detour) > 0.02 else 0.0
		b.set_meta("detour", detour)
	b.velocity = Vector3(dir.x * speed, -9.8, dir.z * speed)
	b.move_and_slide()
	b.rotation.y = atan2(-dir.x, -dir.z)
	if detour == 0.0 and b.get_real_velocity().length() < 0.3 * speed:
		b.set_meta("detour", 0.7 * (1.0 if rng.randf() < 0.5 else -1.0))
	return false

func _hunter(h: Dictionary, dt: float, p: Vector3, cfg: Dictionary) -> void:
	var b: CharacterBody3D = h.body
	var eye := b.global_position + Vector3(0, 1.6, 0)
	var see := player_visible_to(eye, -b.global_transform.basis.z, cfg.sight, cfg.fov)
	# Stav: you can't hide right in front of a hunter. Mid-chase, ducking behind cover doesn't
	# count: you have to break his line of sight first (he still sees where your standing head would be).
	if not see and h.state == "chase" and hidden_in < 0:
		see = sees(eye, -b.global_transform.basis.z, player.global_position + Vector3(0, STAND_EYE, 0), cfg.sight, cfg.fov)
	if see:
		if h.state != "chase":
			say("[A whistle. Then running footsteps.]" if not in_house else "[Placeholder: heavy footsteps, coming fast.]")
		h.state = "chase"
		h.last_seen = p
		h.t = 0.0
	match h.state:
		"patrol":
			h.t += dt
			if _go(b, h.target, cfg.patrol) or h.t > 15.0:
				h.target = cfg.roam.call()
				h.t = 0.0
		"chase":
			if see:
				_go(b, p, cfg.chase)
				if b.global_position.distance_to(p) < 1.2:
					_caught(h)
			elif _go(b, h.last_seen, cfg.chase):
				h.state = "search"
				h.t = 0.0
				h.target = h.last_seen + Vector3(rng.randf_range(-5, 5), 0, rng.randf_range(-5, 5))
		"search":
			h.t += dt
			if _go(b, h.target, cfg.patrol * 1.2):
				h.target = h.last_seen + Vector3(rng.randf_range(-8, 8), 0, rng.randf_range(-8, 8))
				b.rotation.y += rng.randf_range(-1.5, 1.5)
			if h.t > cfg.search_time:
				h.state = "patrol"
				h.target = cfg.roam.call()

## Noise (Stav): running draws attention, crouching does less. Placeholder radii in metres.
const NOISE := {"run": 14.0, "walk": 6.0, "crouch": 2.0}
var noise_say_cd := 0.0

func noise_radius() -> float:
	if hidden_in >= 0 or not player.get_meta("moving", false):
		return 0.0
	if crouched:
		return NOISE.crouch
	return NOISE.run if player.get_meta("running", false) else NOISE.walk

func _noise(dt: float, p: Vector3, listeners: Array) -> void:
	noise_say_cd -= dt
	var r := noise_radius()
	if r <= 0.0:
		return
	for h in listeners:
		if h.state == "chase" or h.body.global_position.distance_to(p) > r:
			continue
		var first: bool = h.state != "search" or h.last_seen.distance_to(p) > 3.0
		h.state = "search"
		h.last_seen = p
		h.target = p
		h.t = 0.0
		if first:
			var to: Vector3 = p - h.body.global_position
			h.body.rotation.y = atan2(-to.x, -to.z)
			if noise_say_cd <= 0.0:
				noise_say_cd = 3.0
				say("[Placeholder: footsteps stop. Someone heard you.]")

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
	if pe.cd <= 0.0 and player_visible_to(b.global_position + Vector3(0, 1.6, 0), Vector3.FORWARD, 9.0, 180.0):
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
	var see := player_visible_to(b.global_position + Vector3(0, 1.6, 0), -b.global_transform.basis.z, 16.0, 70.0)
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

# ---------- E: hide, doors, leaving ----------
## True if any hunter (or the slasher) can see you right now, standing or crouched.
func _watched() -> bool:
	var watchers: Array = [slasher] if in_house else hunters
	for h in watchers:
		var b: CharacterBody3D = h.body
		var eye := b.global_position + Vector3(0, 1.6, 0)
		var rng_m := 9.0 if in_house else (11.0 if night else 20.0)
		if sees(eye, -b.global_transform.basis.z, player.global_position + Vector3(0, eye_y - 0.05, 0), rng_m, 60.0):
			return true
		if h.state == "chase" and sees(eye, -b.global_transform.basis.z, player.global_position + Vector3(0, STAND_EYE, 0), rng_m, 60.0):
			return true
	return false

func _interact() -> void:
	if hidden_in >= 0:
		var s: Dictionary = spots[hidden_in]
		player.global_position = s.pos + fwd(s.face) * 1.0
		hidden_in = -1
		return
	var p := player.global_position
	if in_house and p.distance_to(house_exit) < 1.8:
		_leave_house()
		return
	for i in spots.size():
		var s: Dictionary = spots[i]
		if p.distance_to(s.pos) > 1.8:
			continue
		if s.kind == "door":
			if _watched():
				say("[Placeholder: not with him looking right at you. Break his line of sight first.]")
				return
			_door(i)
			return
		# Hide (recess or closet), but never right in front of a hunter.
		if _watched():
			say("[Placeholder: not with him looking right at you. Break his line of sight first.]")
			return
		var watchers: Array = [slasher] if in_house else hunters
		player.global_position = s.pos
		yaw = s.face
		hidden_in = i
		for h in watchers:
			if h.state == "chase":
				h.state = "search"
				h.t = 0.0
		return

func _door(i: int) -> void:
	var s: Dictionary = spots[i]
	var lc := LastChance.new()
	match s.outcome:
		"help":
			lc.title = "A DOOR · SOMEONE'S HOUSE"
			lc.text = "[Placeholder: the door opens into someone's home. They help you.]"
			lc.options = [["[Placeholder: wait inside until it's quiet]", "hide_safe"]]
		"harm":
			lc.title = "A DOOR · SOMEONE'S HOUSE"
			lc.text = "[Placeholder: the door opens into someone's home. They give you away.]"
			lc.options = [["[Placeholder: run back out]", "exposed"]]
		"danger":
			lc.title = "A DOOR · SOMEONE'S HOUSE"
			lc.text = "[Placeholder: the door opens into the home of somebody dangerous. It closes behind you.]"
			lc.options = [["[Placeholder: go further in]", "trapped"]]
	_page(lc, func(o): _door_outcome(o, i))

func _door_outcome(o: String, i: int) -> void:
	var s: Dictionary = spots[i]
	match o:
		"hide_safe":
			for h in hunters:
				h.state = "patrol"
				h.target = _rand_cross()
			follower.tailing = false
			say("[Placeholder: when you step out, the street is quiet.]")
		"exposed":
			player.global_position = s.pos + fwd(s.face) * 1.2
			alert_hunters(s.pos)
			say("[Placeholder: someone inside is shouting out of the window.]")
		"trapped":
			_enter_house(i)

func _page(lc: Node, on_choice: Callable) -> void:
	paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	lc.chosen.connect(func(o):
		lc.queue_free()
		paused = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		on_choice.call(o))
	add_child(lc)

func _caught(h: Dictionary) -> void:
	var lc := LastChance.new()
	if in_house:
		lc.options = [["[Placeholder choice that gets you away]", "escape"], ["[Placeholder choice: killed]", "killed"]]
	_page(lc, func(o): _outcome(o, h))

func _outcome(o: String, h: Dictionary) -> void:
	hidden_in = -1
	match o:
		"escape":
			if in_house:
				slasher.body.global_position = _rand_room()
				slasher.state = "search"
				slasher.last_seen = slasher.body.global_position
				slasher.t = 0.0
			else:
				for hh in hunters:
					hh.state = "search"
					hh.t = 0.0
					hh.body.global_position = _rand_cross()
			say("[Placeholder: you got away. For now.]")
		"labor":
			_end("SENTENCED · placeholder: the labor camp section would start here. The run ends after it.")
		"killed":
			_end("KILLED · placeholder. The run is over.")

func _end(t: String) -> void:
	paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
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
	if e is InputEventMouseMotion and not paused:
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
				if not paused: _set_night(not night)
			KEY_E:
				if not paused: _interact()
			KEY_1, KEY_2, KEY_3:
				if not paused:
					preset = e.physical_keycode - KEY_1
					_help()
