extends RefCounted
## Builds the shared test courtyard in code: a fogged dusk square with the Leader's statue,
## a propaganda poster, the overturned car, a patrolling soldier, sodium lamps, an alley
## and a darkroom shed. Grey box art on purpose: the toys are about feel, not looks.
##
## opts:
##   night: bool            darker, fewer lamps (flash toy)
##   guard: bool            default true
##   vision: String         "none" | "film_only" | "flash_only" | "visible"
##   vision_pos: Vector3    where the tall figure stands
##   darkroom: bool         build the darkroom shed

const Guard := preload("res://toys/camera/_shared/guard.gd")

static var _grime_tex: NoiseTexture2D


static func grime() -> NoiseTexture2D:
	if _grime_tex == null:
		var n := FastNoiseLite.new()
		n.frequency = 0.09
		n.fractal_octaves = 3
		var g := Gradient.new()
		g.set_color(0, Color(0.5, 0.48, 0.45))
		g.set_color(1, Color(1.0, 1.0, 1.0))
		_grime_tex = NoiseTexture2D.new()
		_grime_tex.width = 64
		_grime_tex.height = 64
		_grime_tex.seamless = true
		_grime_tex.noise = n
		_grime_tex.color_ramp = g
	return _grime_tex


static func mat(color: Color, dirty := true, emission := Color(0, 0, 0)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.roughness = 0.95
	if dirty:
		m.albedo_texture = grime()
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.35, 0.35, 0.35)
	if emission != Color(0, 0, 0):
		m.emission_enabled = true
		m.emission = emission
	return m


static func unlit(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


static func box(parent: Node3D, size: Vector3, pos: Vector3, m: Material, rot_deg := Vector3.ZERO, collide := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	# subdivide so per-vertex lamp light makes blocky PS1 pools
	bm.subdivide_width = clampi(int(size.x), 0, 24)
	bm.subdivide_height = clampi(int(size.y), 0, 24)
	bm.subdivide_depth = clampi(int(size.z), 0, 24)
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	if collide:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		sb.add_child(cs)
		mi.add_child(sb)
	return mi


static func cyl(parent: Node3D, radius: float, height: float, pos: Vector3, m: Material, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 8
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


## Marks a node as something the camera can photograph and the eye can notice.
static func subject(root: Node3D, label: String, kind: String, aabb: AABB, lit: float, min_size: float, detail: String) -> void:
	root.add_to_group("photo_subject")
	root.set_meta("label", label)
	root.set_meta("kind", kind)
	root.set_meta("aabb", aabb)
	root.set_meta("lit", lit)
	root.set_meta("min_size", min_size)
	root.set_meta("detail", detail)
	var bodies: Array = []
	for c in root.find_children("*", "CollisionObject3D", true, false):
		bodies.append(c)
	root.set_meta("bodies", bodies)


static func build(world: Node3D, opts: Dictionary) -> Dictionary:
	var night: bool = opts.get("night", false)
	var refs := {"subjects": [], "lamps": [], "light_mult": 0.35 if night else 1.0}

	# --- sky, fog, ambient ---
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.035, 0.045) if night else Color(0.17, 0.18, 0.2)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.4, 0.45, 0.55)
	env.ambient_light_energy = 0.08 if night else 0.5
	env.fog_enabled = true
	env.fog_light_color = env.background_color
	env.fog_density = 0.075 if night else 0.04
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	refs["env"] = env

	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.6, 0.65, 0.85)
	moon.light_energy = 0.06 if night else 0.4
	moon.rotation_degrees = Vector3(-38.0, 28.0, 0.0)
	world.add_child(moon)

	var concrete := mat(Color(0.42, 0.41, 0.39))
	var dark_concrete := mat(Color(0.27, 0.26, 0.25))
	var ground := mat(Color(0.24, 0.23, 0.22))

	# --- ground and walls ---
	box(world, Vector3(44, 0.2, 52), Vector3(0, -0.1, -10), ground)
	box(world, Vector3(6, 8, 30), Vector3(-15, 4, -7), concrete)
	box(world, Vector3(6, 7, 30), Vector3(15, 3.5, -7), concrete)
	box(world, Vector3(21, 6, 2), Vector3(-4.5, 3, -23), dark_concrete)   # back wall, left of alley
	box(world, Vector3(5, 6, 2), Vector3(12.5, 3, -23), dark_concrete)    # back wall, right of alley
	box(world, Vector3(30, 6, 2), Vector3(0, 3, 9), dark_concrete)        # wall behind spawn
	# the alley behind the square
	box(world, Vector3(1, 6, 12), Vector3(5.5, 3, -29), dark_concrete)
	box(world, Vector3(1, 6, 12), Vector3(10.5, 3, -29), dark_concrete)
	box(world, Vector3(6, 6, 1), Vector3(8, 3, -35), dark_concrete)

	# windows: most dark, a few lit (somebody is always watching)
	var win_dark := mat(Color(0.05, 0.05, 0.06), false)
	var win_lit := mat(Color(0.3, 0.25, 0.1), false, Color(0.9, 0.7, 0.35))
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for side in [-1.0, 1.0]:
		for z in range(-19, 6, 3):
			for y in [2.2, 4.8]:
				var lit_win := rng.randf() < 0.18
				box(world, Vector3(0.06, 1.0, 0.8), Vector3(side * 11.97, y, float(z)), win_lit if lit_win else win_dark, Vector3.ZERO, false)

	# --- the Leader's statue ---
	var statue := Node3D.new()
	statue.name = "Statue"
	statue.position = Vector3(0, 0, -17)
	world.add_child(statue)
	var bronze := mat(Color(0.3, 0.26, 0.19))
	box(statue, Vector3(2.4, 1.6, 2.4), Vector3(0, 0.8, 0), dark_concrete)
	box(statue, Vector3(1.0, 1.8, 0.6), Vector3(0, 2.5, 0), bronze)
	box(statue, Vector3(0.5, 0.55, 0.5), Vector3(0, 3.7, 0), bronze)
	box(statue, Vector3(0.25, 1.1, 0.25), Vector3(-0.7, 3.75, 0), bronze, Vector3(0, 0, 25))
	box(statue, Vector3(0.25, 1.0, 0.25), Vector3(0.6, 2.4, 0), bronze, Vector3(0, 0, 8))
	var spot := SpotLight3D.new()
	spot.light_color = Color(1.0, 0.85, 0.6)
	spot.light_energy = 6.0
	spot.spot_range = 9.0
	spot.spot_angle = 28.0
	world.add_child(spot)
	spot.look_at_from_position(Vector3(0, 0.3, -13.5), Vector3(0, 3.0, -17), Vector3.UP)
	subject(statue, "The Leader's statue", "proof", AABB(Vector3(-1.2, 0, -1.2), Vector3(2.4, 4.1, 2.4)), 0.8, 0.05,
		"His left hand is raised. Every other statue I've seen uses the right.")
	refs["subjects"].append(statue)

	# --- propaganda poster on the right wall ---
	var poster := Node3D.new()
	poster.name = "Poster"
	poster.position = Vector3(11.94, 0, -6)
	world.add_child(poster)
	box(poster, Vector3(0.05, 2.2, 1.6), Vector3(0, 2.3, 0), mat(Color(0.55, 0.07, 0.05)), Vector3.ZERO, false)
	box(poster, Vector3(0.07, 0.75, 0.6), Vector3(-0.01, 2.75, 0), mat(Color(0.75, 0.6, 0.45)), Vector3.ZERO, false)
	box(poster, Vector3(0.07, 0.12, 1.3), Vector3(-0.01, 1.55, 0), mat(Color(0.9, 0.82, 0.6)), Vector3.ZERO, false)
	var glyphs := Label3D.new()
	glyphs.text = "ΞΔΠ · ЖΨΛ"
	glyphs.font_size = 48
	glyphs.pixel_size = 0.005
	glyphs.modulate = Color(0.95, 0.85, 0.6)
	glyphs.position = Vector3(-0.06, 1.9, 0)
	glyphs.rotation_degrees = Vector3(0, -90, 0)
	poster.add_child(glyphs)
	var wall_hit := StaticBody3D.new()   # so rays can tell the poster from the wall
	var wcs := CollisionShape3D.new()
	var wsh := BoxShape3D.new()
	wsh.size = Vector3(0.08, 2.2, 1.6)
	wcs.shape = wsh
	wcs.position = Vector3(-0.02, 2.3, 0)
	wall_hit.add_child(wcs)
	poster.add_child(wall_hit)
	subject(poster, "Propaganda poster", "proof", AABB(Vector3(-0.1, 1.2, -0.8), Vector3(0.2, 2.2, 1.6)), 0.55, 0.03,
		"The face was scratched out and painted back in. Twice. Different faces.")
	refs["subjects"].append(poster)

	# --- the overturned car (ours) ---
	var car := Node3D.new()
	car.name = "Car"
	car.position = Vector3(-6, 0, -9)
	car.rotation_degrees = Vector3(0, 25, 0)
	world.add_child(car)
	var paint := mat(Color(0.2, 0.27, 0.34))
	box(car, Vector3(2.2, 0.7, 1.6), Vector3(0.1, 0.35, 0), mat(Color(0.12, 0.13, 0.14)))
	box(car, Vector3(4.2, 0.9, 1.8), Vector3(0, 1.15, 0), paint)
	box(car, Vector3(1.4, 0.05, 1.2), Vector3(1.2, 1.62, 0), mat(Color(0.05, 0.04, 0.04), false), Vector3.ZERO, false)
	var tire := mat(Color(0.07, 0.07, 0.07), false)
	for wx in [-1.4, 1.4]:
		for wz in [-0.8, 0.8]:
			cyl(car, 0.38, 0.25, Vector3(wx, 1.75, wz), tire, Vector3(90, 0, 0))
	subject(car, "The overturned car", "proof", AABB(Vector3(-2.3, 0, -1.1), Vector3(4.6, 2.1, 2.2)), 0.35, 0.04,
		"Bullet holes along the driver's side. They knew where the driver would sit.")
	refs["subjects"].append(car)

	# --- lamps ---
	var lamp_spots := [Vector3(9.8, 0, -5), Vector3(-9.8, 0, -11), Vector3(-3.5, 0, 2), Vector3(4, 0, -14)]
	var pole_mat := mat(Color(0.15, 0.15, 0.15))
	var bulb := mat(Color(1, 0.7, 0.4), false, Color(1.0, 0.65, 0.3))
	for i in lamp_spots.size():
		if night and i != 0:
			continue
		var p: Vector3 = lamp_spots[i]
		box(world, Vector3(0.15, 4.2, 0.15), p + Vector3(0, 2.1, 0), pole_mat)
		box(world, Vector3(0.35, 0.18, 0.35), p + Vector3(0, 4.15, 0), bulb, Vector3.ZERO, false)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.62, 0.3)
		l.light_energy = 2.2
		l.omni_range = 8.5
		l.omni_attenuation = 1.3
		l.position = p + Vector3(0, 3.9, 0)
		l.set_meta("base", 2.2)
		l.set_meta("flicker", i == 0 or i == 3)
		world.add_child(l)
		refs["lamps"].append(l)
	if night:
		spot.light_energy = 3.0

	# --- the soldier ---
	if opts.get("guard", true):
		var g := Guard.new()
		g.name = "Soldier"
		world.add_child(g)
		g.position = Vector3(7, 0, -11)
		g.points = [Vector3(7, 0, -11), Vector3(-3, 0, -11), Vector3(-3, 0, -4), Vector3(7, 0, -4)]
		var olive := mat(Color(0.25, 0.28, 0.18))
		var ab := AnimatableBody3D.new()
		ab.sync_to_physics = false
		var gcs := CollisionShape3D.new()
		var gcap := CapsuleShape3D.new()
		gcap.radius = 0.3
		gcap.height = 1.85
		gcs.shape = gcap
		gcs.position.y = 0.925
		ab.add_child(gcs)
		g.add_child(ab)
		g.body = ab
		box(g, Vector3(0.6, 0.85, 0.36), Vector3(0, 1.2, 0), olive, Vector3.ZERO, false)
		box(g, Vector3(0.5, 0.8, 0.3), Vector3(0, 0.4, 0), mat(Color(0.18, 0.2, 0.13)), Vector3.ZERO, false)
		box(g, Vector3(0.32, 0.34, 0.32), Vector3(0, 1.8, 0), mat(Color(0.6, 0.48, 0.38)), Vector3.ZERO, false)
		box(g, Vector3(0.42, 0.1, 0.46), Vector3(0, 2.0, -0.04), olive, Vector3.ZERO, false)
		box(g, Vector3(0.06, 0.06, 0.9), Vector3(0.36, 1.3, -0.2), mat(Color(0.1, 0.08, 0.06)), Vector3(-20, 0, 0), false)
		var mark := Label3D.new()
		mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		mark.font_size = 96
		mark.pixel_size = 0.004
		mark.modulate = Color(1, 0.25, 0.15)
		mark.outline_size = 12
		mark.position = Vector3(0, 2.5, 0)
		mark.no_depth_test = true
		g.add_child(mark)
		g.mark = mark
		subject(g, "A soldier", "proof", AABB(Vector3(-0.35, 0, -0.3), Vector3(0.7, 2.1, 0.6)), 0.15 if night else 0.55, 0.012,
			"His boots don't match. One of them is a woman's.")
		g.set_meta("bodies", [ab])
		refs["subjects"].append(g)
		refs["guard"] = g

	# --- the tall figure (ambiguous: hallucination or real) ---
	var vmode: String = opts.get("vision", "none")
	if vmode != "none":
		var fig := Node3D.new()
		fig.name = "TallFigure"
		fig.position = opts.get("vision_pos", Vector3(8, 0, -26))
		world.add_child(fig)
		var black := unlit(Color(0.015, 0.012, 0.012))
		var parts: Array[MeshInstance3D] = []
		parts.append(box(fig, Vector3(0.36, 2.0, 0.24), Vector3(0, 1.9, 0), black, Vector3.ZERO, false))
		parts.append(box(fig, Vector3(0.12, 1.0, 0.12), Vector3(-0.13, 0.5, 0), black, Vector3.ZERO, false))
		parts.append(box(fig, Vector3(0.12, 1.0, 0.12), Vector3(0.13, 0.5, 0), black, Vector3.ZERO, false))
		parts.append(box(fig, Vector3(0.09, 1.7, 0.09), Vector3(-0.26, 1.7, 0), black, Vector3(0, 0, -4), false))
		parts.append(box(fig, Vector3(0.09, 1.7, 0.09), Vector3(0.26, 1.7, 0), black, Vector3(0, 0, 4), false))
		parts.append(box(fig, Vector3(0.26, 0.5, 0.26), Vector3(0, 3.15, 0), black, Vector3.ZERO, false))
		parts.append(box(fig, Vector3(0.05, 0.03, 0.02), Vector3(-0.06, 3.2, -0.14), unlit(Color(0.85, 0.82, 0.7)), Vector3.ZERO, false))
		parts.append(box(fig, Vector3(0.05, 0.03, 0.02), Vector3(0.06, 3.2, -0.14), unlit(Color(0.85, 0.82, 0.7)), Vector3.ZERO, false))
		if vmode == "film_only":
			for p in parts:
				p.layers = 2
		elif vmode == "flash_only":
			fig.visible = false
		subject(fig, "Something tall", "vision", AABB(Vector3(-0.45, 0, -0.3), Vector3(0.9, 3.45, 0.6)), 1.0, 0.004,
			"There is nothing in the alley. I keep checking. Nothing tall.")
		fig.set_meta("film_only", vmode == "film_only")
		refs["subjects"].append(fig)
		refs["vision"] = fig

	# --- the darkroom shed ---
	if opts.get("darkroom", false):
		var shed := Node3D.new()
		shed.name = "Darkroom"
		shed.position = Vector3(-9.6, 0, 3.4)
		world.add_child(shed)
		var tin := mat(Color(0.3, 0.29, 0.26))
		box(shed, Vector3(0.15, 2.6, 2.4), Vector3(-1.1, 1.3, 0), tin)
		box(shed, Vector3(2.35, 2.6, 0.15), Vector3(0, 1.3, -1.15), tin)
		box(shed, Vector3(2.35, 2.6, 0.15), Vector3(0, 1.3, 1.15), tin)
		box(shed, Vector3(2.5, 0.12, 2.5), Vector3(0, 2.66, 0), tin)
		box(shed, Vector3(0.9, 0.9, 0.6), Vector3(-0.6, 0.45, 0), mat(Color(0.15, 0.12, 0.1)))
		var red := OmniLight3D.new()
		red.light_color = Color(1.0, 0.08, 0.04)
		red.light_energy = 1.8
		red.omni_range = 3.5
		red.position = Vector3(-0.3, 2.2, 0)
		shed.add_child(red)
		var shed_sign := Label3D.new()
		shed_sign.text = "ФОТО · PHOTO"
		shed_sign.font_size = 40
		shed_sign.pixel_size = 0.005
		shed_sign.modulate = Color(0.9, 0.3, 0.2)
		shed_sign.position = Vector3(1.25, 2.4, 0)
		shed_sign.rotation_degrees = Vector3(0, 90, 0)
		shed.add_child(shed_sign)
		var area := Area3D.new()
		var acs := CollisionShape3D.new()
		var ash := BoxShape3D.new()
		ash.size = Vector3(2.1, 2.4, 2.1)
		acs.shape = ash
		acs.position = Vector3(0, 1.2, 0)
		area.add_child(acs)
		shed.add_child(area)
		refs["darkroom"] = area

	refs["spawn"] = Transform3D(Basis(), Vector3(0, 0.05, 5))
	return refs
