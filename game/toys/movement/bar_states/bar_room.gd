@tool
## Gray-box BAR (Stav's test room: run-down bar, patrons, bartender, clues).
## Everything here is gray-box placeholder: sizes, layout, lights. No real content.
##
## Top view, north is -Z. Spawn at the south end facing north.
##   North wall: the counter with the bartender behind it.
##   Middle: four tables with seated patrons. One is the patron who can turn violent.
##   West wall: high-backed booths (crouch in them to hide).
##   East: a doorway into a dark back room with crates (another place to hide).
extends Node3D

const PatronScript := preload("res://toys/movement/bar_states/patron.gd")

var mat_floor: StandardMaterial3D
var mat_wall: StandardMaterial3D
var mat_wood: StandardMaterial3D
var mat_dark: StandardMaterial3D
var _flicker: OmniLight3D
var _t := 0.0

func _ready() -> void:
	if get_child_count() > 0:
		return
	mat_floor = _checker(Color(0.27, 0.25, 0.22), Color(0.22, 0.2, 0.18), 4.0)
	mat_wall = _checker(Color(0.36, 0.34, 0.3), Color(0.32, 0.3, 0.27), 2.0)
	mat_wood = _checker(Color(0.33, 0.22, 0.14), Color(0.29, 0.19, 0.12), 8.0)
	mat_dark = _flat(Color(0.12, 0.11, 0.1))
	_environment()
	_shell()
	_counter()
	_tables()
	_booths()
	_back_room()
	_lights()

func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _flicker == null:
		return
	_t += delta
	_flicker.light_energy = 0.8 if sin(_t * 19.0) * sin(_t * 5.1 + 1.0) > -0.8 else 0.1

# --- helpers ----------------------------------------------------------------

func box(size: Vector3, pos: Vector3, mat: Material, collide := true) -> CSGBox3D:
	var b := CSGBox3D.new()
	b.size = size
	b.position = pos
	b.material = mat
	b.use_collision = collide
	add_child(b)
	return b

func interactable(size: Vector3, pos: Vector3, mat: Material, kind: String, label: String) -> StaticBody3D:
	var s := StaticBody3D.new()
	s.position = pos
	s.set_meta("interact", kind)
	s.set_meta("label", label)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size.max(Vector3(0.3, 0.2, 0.3))  # small clues still easy to aim at
	cs.shape = sh
	s.add_child(cs)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.material_override = mat
	s.add_child(m)
	add_child(s)
	return s

func hide_zone(size: Vector3, pos: Vector3) -> void:
	var a := Area3D.new()
	a.position = pos
	a.add_to_group("bar_hide_zone")
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	a.add_child(cs)
	add_child(a)

func patron(pos: Vector3, yaw_deg: float, seated: bool, label: String, can_turn_violent := false) -> CharacterBody3D:
	var p := CharacterBody3D.new()
	p.set_script(PatronScript)
	p.position = pos
	p.rotation_degrees.y = yaw_deg
	p.set_meta("interact", "talk")
	p.set_meta("label", label)
	p.set_meta("voice_pitch", 0.8 + 0.1 * get_tree_patron_count())
	p.set("seated", seated)
	if can_turn_violent:
		p.add_to_group("bar_violent")
	p.add_to_group("bar_patron")
	add_child(p)
	return p

func get_tree_patron_count() -> int:
	var n := 0
	for c in get_children():
		if c.has_meta("voice_pitch"):
			n += 1
	return n

func omni(pos: Vector3, energy: float, range_: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = Color(1.0, 0.78, 0.5)
	l.light_energy = energy
	l.omni_range = range_
	l.omni_attenuation = 1.3
	l.shadow_enabled = true
	add_child(l)
	box(Vector3(0.18, 0.12, 0.18), pos + Vector3(0, 0.15, 0), _flat(Color(1.0, 0.8, 0.5), 3.0), false)
	return l

# --- the bar ----------------------------------------------------------------

func _environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.018, 0.016)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.3, 0.26)
	env.ambient_light_energy = 0.5
	env.fog_enabled = true
	env.fog_light_color = Color(0.07, 0.06, 0.05)
	env.fog_density = 0.06
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)

func _shell() -> void:
	# main room x -7..5, z -5..5; back room x 5..8, z -5..1
	box(Vector3(15.4, 0.2, 10.4), Vector3(0.5, -0.1, 0), mat_floor)
	box(Vector3(15.4, 0.2, 10.4), Vector3(0.5, 3.1, 0), mat_wall)
	box(Vector3(15.4, 3.0, 0.3), Vector3(0.5, 1.5, -5.15), mat_wall)
	box(Vector3(15.4, 3.0, 0.3), Vector3(0.5, 1.5, 5.15), mat_wall)
	box(Vector3(0.3, 3.0, 10.4), Vector3(-7.15, 1.5, 0), mat_wall)
	box(Vector3(0.3, 3.0, 10.4), Vector3(8.15, 1.5, 0), mat_wall)
	# wall between bar and back room (x = 5), doorway at z -2..-1
	box(Vector3(0.25, 3.0, 3.0), Vector3(5, 1.5, -3.5), mat_wall)
	box(Vector3(0.25, 0.8, 1.0), Vector3(5, 2.6, -1.5), mat_wall)
	box(Vector3(0.25, 3.0, 4.0), Vector3(5, 1.5, 1.0), mat_wall)
	# back room south wall at z = 3 (back room is x 5..8, z -5..3)
	box(Vector3(3.0, 3.0, 0.25), Vector3(6.6, 1.5, 3.0), mat_wall)

func _counter() -> void:
	# counter you order at (interact "bar")
	interactable(Vector3(7.0, 1.1, 0.6), Vector3(-0.5, 0.55, -3.4), mat_wood, "bar", "the counter (order a drink)")
	# shelves behind
	box(Vector3(7.0, 2.2, 0.3), Vector3(-0.5, 1.1, -4.85), mat_dark)
	box(Vector3(0.6, 1.1, 1.4), Vector3(-4.3, 0.55, -4.2), mat_wood)  # counter end
	patron(Vector3(0.0, 0.0, -4.3), 0.0, false, "the bartender")
	for x in [-3.0, -1.8, -0.6, 0.6, 1.8]:
		box(Vector3(0.35, 0.75, 0.35), Vector3(x, 0.375, -2.7), mat_dark)
	# a clue on the counter
	interactable(Vector3(0.16, 0.04, 0.12), Vector3(2.2, 1.12, -3.35), _flat(Color(0.75, 0.72, 0.6)), "clue", "[clue placeholder A]")

func _tables() -> void:
	var tables := [Vector2(-3.0, 0.0), Vector2(0.8, 0.6), Vector2(3.4, -0.6), Vector2(-0.8, 3.0)]
	for i in tables.size():
		var t: Vector2 = tables[i]
		box(Vector3(1.1, 0.06, 1.1), Vector3(t.x, 0.76, t.y), mat_wood)
		box(Vector3(0.12, 0.73, 0.12), Vector3(t.x, 0.365, t.y), mat_wood)
		box(Vector3(0.4, 0.45, 0.4), Vector3(t.x - 0.8, 0.225, t.y), mat_dark)
		box(Vector3(0.4, 0.45, 0.4), Vector3(t.x + 0.8, 0.225, t.y), mat_dark)
	patron(Vector3(-3.8, 0.0, 0.0), -90.0, true, "[patron placeholder 1]")
	patron(Vector3(1.6, 0.0, 0.6), 90.0, true, "[patron placeholder 2]")
	patron(Vector3(4.2, 0.0, -0.6), 90.0, true, "[patron placeholder 3, can turn violent]", true)
	patron(Vector3(-1.6, 0.0, 3.0), -90.0, true, "[patron placeholder 4]")
	interactable(Vector3(0.12, 0.03, 0.18), Vector3(-2.8, 0.8, 0.2), _flat(Color(0.75, 0.72, 0.6)), "clue", "[clue placeholder B]")

func _booths() -> void:
	# high-backed booths on the west wall: crouch inside to hide
	for z in [-2.5, 0.5, 3.5]:
		box(Vector3(1.6, 1.4, 0.15), Vector3(-6.3, 0.7, z - 1.0), mat_wood)
		box(Vector3(1.6, 1.4, 0.15), Vector3(-6.3, 0.7, z + 1.0), mat_wood)
		box(Vector3(1.6, 0.45, 0.4), Vector3(-6.3, 0.225, z - 0.75), mat_wood)
		box(Vector3(1.6, 0.45, 0.4), Vector3(-6.3, 0.225, z + 0.75), mat_wood)
		box(Vector3(0.7, 0.06, 0.8), Vector3(-6.5, 0.74, z), mat_wood)
		hide_zone(Vector3(1.6, 1.2, 1.8), Vector3(-6.3, 0.6, z))

func _back_room() -> void:
	for p in [Vector3(7.4, 0.4, -4.4), Vector3(6.6, 0.4, -4.4), Vector3(7.4, 1.2, -4.4), Vector3(7.5, 0.4, 0.5), Vector3(7.5, 0.4, 1.5)]:
		box(Vector3(0.8, 0.8, 0.8), p, mat_wood)
	hide_zone(Vector3(1.2, 1.2, 2.0), Vector3(7.3, 0.6, 1.0))
	interactable(Vector3(0.2, 0.05, 0.2), Vector3(6.6, 0.83, -4.4), _flat(Color(0.75, 0.72, 0.6)), "clue", "[clue placeholder C]")

func _lights() -> void:
	omni(Vector3(-0.5, 2.8, -3.0), 1.1, 6.0)
	omni(Vector3(-2.0, 2.8, 1.5), 0.8, 6.0)
	omni(Vector3(2.5, 2.8, 1.0), 0.7, 5.0)
	_flicker = omni(Vector3(6.6, 2.8, -1.5), 0.8, 4.0)

func _checker(a: Color, b: Color, per_m: float) -> StandardMaterial3D:
	var img := Image.create(16, 16, false, Image.FORMAT_RGB8)
	for y in 16:
		for x in 16:
			var c := b if ((x / 8) + (y / 8)) % 2 == 1 else a
			img.set_pixel(x, y, c.darkened((hash(Vector2i(x, y)) % 100) / 100.0 * 0.08))
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * (per_m / 2.0)
	m.roughness = 1.0
	return m

func _flat(c: Color, emission := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emission
	return m
