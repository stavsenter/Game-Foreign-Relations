## ART TOY: the bar changing with the player's choices. Built from Stav's answers (docs/notes/art_bar.md):
##  - all four kinds of change: who's there, the room's condition, the hidden rooms, the manhunt mood.
##  - raid in two stages: DURING = soldiers among the patrons lined up against the wall, chairs knocked
##    over, bottles smashed, grey and red; soldiers burn papers/film in the hidden rooms and look for you.
##    AFTER = wrecked and empty, portrait untouched.
##  - you can sneak through the raid. Sneaking shows the "something wrong": the portrait hangs crooked and
##    its face is subtly different; move it to find a hole dug in the wall with a locked metal box and a
##    cheap 4-digit combination padlock. The number needs more clues; what's inside is a mystery for now.
## Placeholders (not decided by Stav): soldier/patron looks (NPC thread), what "some gone"/"replaced"
## and "third room filled" look like, soldier sight numbers, the portrait's face.
extends "res://toys/art/bar_blockout/bar_blockout.gd"

const FLOOR := -3.4
const STAGES := ["normal night", "RAID (soldiers here)", "after the raid (wrecked, empty)"]
const WHO := ["everyone", "some gone", "some replaced"]
const ROOM := ["as is", "broken", "boarded up", "cleaned out"]
const HIDDEN := ["as is", "third room filled", "smugglers' room emptied", "both"]

var stage := 0
var who := 0
var room := 0
var hidden := 0

var nodes := {}            # name -> Node3D from the glb
var orig := {}             # Node3D -> Transform3D
var state_root: Node3D
var lights_normal: Array = []
var lights_raid: Array = []
var tex_wood: Texture2D
var tex_standin: Texture2D
var m_soldier: ShaderMaterial
var m_band: ShaderMaterial
var m_grey: ShaderMaterial
var m_shard: ShaderMaterial
var m_paper: ShaderMaterial
var m_fire: ShaderMaterial
var m_hole: ShaderMaterial
var m_steel: ShaderMaterial
var m_wood: ShaderMaterial
var m_canvas_wrong: ShaderMaterial

var soldiers: Array = []   # {node, kind, base_yaw, pts, i, pause, door}
var flames: Array = []
var suspicion := 0.0
var spotted_t := 0.0
var crouched := false
var portrait_moved := false
var hole_nodes: Array = []
var lock_open := false
var lock_digits := [0, 0, 0, 0]
var lock_sel := 0
var lock_msg := ""

var state_hud: Label
var prompt: Label
var lock_ui: Label
var flash: ColorRect
var focus := ""


func B(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, z, -y)


func _ready() -> void:
	super._ready()
	var cs := rig.get_child(0) as CollisionShape3D
	(cs.shape as CapsuleShape3D).height = 1.5
	cs.position.y = 0.75
	(cs.shape as CapsuleShape3D).radius = 0.24
	_collect(bar_root)
	lights_normal = lights.duplicate()
	tex_wood = _tex_of("counter_plank_0")
	tex_standin = _tex_of("standin_barman")
	m_soldier = _mat(_solid(Color(0.24, 0.27, 0.18)))
	m_band = _mat(_solid(Color(0.75, 0.08, 0.06)))
	m_grey = _mat(tex_standin)
	m_shard = _mat(_solid(Color(0.15, 0.3, 0.18)))
	m_paper = _mat(_solid(Color(0.75, 0.72, 0.62)))
	m_fire = _mat(_solid(Color(1.0, 0.35, 0.12)), true)
	m_hole = _mat(_solid(Color(0.05, 0.035, 0.025)))
	m_steel = _mat(_solid(Color(0.38, 0.4, 0.42)))
	m_wood = _mat(tex_wood)
	m_canvas_wrong = _mat(_solid(Color(0.86, 0.7, 0.66)))  # stand-in for "the face is subtly different"
	_build_raid_lights()
	_build_ui()
	hud.text = "BAR · STATES   (Stav's answers; grey/olive figures are stand-ins)\nWASD + mouse · Shift run · Ctrl sneak · E interact · Tab jump to the stairs · H hide · Esc menu"
	_apply()


# ------------------------------------------------------------------ setup helpers
func _collect(n: Node) -> void:
	if n is MeshInstance3D or (n is Node3D and not n is StaticBody3D and not n is CollisionShape3D):
		nodes[String(n.name)] = n
		orig[n] = (n as Node3D).transform
	for c in n.get_children():
		_collect(c)


func _tex_of(name: String) -> Texture2D:
	var mi := nodes.get(name) as MeshInstance3D
	if mi == null:
		return _solid(Color.GRAY)
	var m := mi.get_surface_override_material(0) as ShaderMaterial
	return m.get_shader_parameter("albedo_tex") if m else _solid(Color.GRAY)


func _solid(c: Color) -> ImageTexture:
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(c)
	return ImageTexture.create_from_image(img)


func _mat(tex: Texture2D, emissive := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = WORLD_SHADER
	m.set_shader_parameter("albedo_tex", tex)
	m.set_shader_parameter("snap_res", Vector2(res))
	m.set_shader_parameter("affine", 1.0)
	if emissive:
		m.set_shader_parameter("emission", 1.0)
	mats.append(m)
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, yaw := 0.0, solid := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = yaw
	parent.add_child(mi)
	if solid:
		solidify(mi)
	return mi


func _figure(pos: Vector3, yaw: float, h: float, body: Material, soldier := false) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	state_root.add_child(n)
	var s := h / 1.7
	_box(n, Vector3(0.28, 0.9 * s, 0.18), Vector3(0, 0.45 * s, 0), body)
	_box(n, Vector3(0.38, 0.55 * s, 0.22), Vector3(0, 1.15 * s, 0), body)
	_box(n, Vector3(0.2, 0.24 * s, 0.2), Vector3(0, 1.56 * s, 0), body)
	if soldier:
		_box(n, Vector3(0.24, 0.07, 0.3), Vector3(0, 1.7 * s, -0.04), body)        # cap, brim forward (-Z)
		_box(n, Vector3(0.06, 0.1, 0.24), Vector3(-0.21, 1.22 * s, 0), m_band)    # red armband
		_box(n, Vector3(0.06, 0.06, 0.7), Vector3(0.22, 1.05 * s, -0.2), m_steel)  # rifle
	return n


func _yaw_to(d: Vector3) -> float:
	return atan2(-d.x, -d.z)


func _present(n: Node3D, on: bool) -> void:
	if n == null:
		return
	n.visible = on
	for c in n.get_children():
		if c is StaticBody3D:
			(c as StaticBody3D).collision_layer = 1 if on else 0


func _named(prefixes: Array) -> Array:
	var out := []
	for k in nodes:
		if not nodes[k] is MeshInstance3D:
			continue
		for p in prefixes:
			if String(k).begins_with(p):
				out.append(nodes[k])
				break
	return out


## Rotate a group of glb parts (their vertices are in world space) about their shared center,
## then drop them onto the floor.
func _tip(parts: Array, axis: Vector3, angle: float, yaw: float, to_floor := true) -> void:
	var box := AABB()
	var first := true
	for p in parts:
		var a: AABB = (p as Node3D).global_transform * (p as MeshInstance3D).get_aabb()
		box = a if first else box.merge(a)
		first = false
	var c := box.get_center()
	var b := Basis(Vector3.UP, yaw) * Basis(axis.normalized(), angle)
	var xf := Transform3D(b, c - b * c)
	if to_floor:
		var a2 := xf * box
		xf.origin.y += FLOOR - a2.position.y
	for p in parts:
		(p as Node3D).transform = xf * orig[p]


func _build_raid_lights() -> void:
	var fires := {"light_candle_gamb_0": B(11.0, 3.0, FLOOR + 0.35), "light_candle_smug_0": B(7.1, -1.0, FLOOR + 0.35)}
	for L in lights_normal:
		var key := String((L.node as Node).name)
		if fires.has(key):
			var mk := Node3D.new()
			sub.add_child(mk)
			mk.global_position = fires[key]
			lights_raid.append({"node": mk, "color": Color(1.0, 0.42, 0.18), "power": 0.95, "radius": 3.6, "flicker": 0.35, "seed": L.seed})
		else:
			lights_raid.append(L)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	state_hud = U.label("", 15)
	state_hud.position = Vector2(14, 64)
	state_hud.size = Vector2(900, 120)
	state_hud.add_theme_color_override("font_shadow_color", Color.BLACK)
	layer.add_child(state_hud)
	prompt = U.label("", 20)
	prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.position = Vector2(-300, -120)
	prompt.size = Vector2(600, 40)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.anchor_left = 0.5
	prompt.anchor_right = 0.5
	prompt.anchor_top = 1.0
	prompt.anchor_bottom = 1.0
	prompt.add_theme_color_override("font_shadow_color", Color.BLACK)
	layer.add_child(prompt)
	lock_ui = U.label("", 30)
	lock_ui.set_anchors_preset(Control.PRESET_CENTER)
	lock_ui.anchor_left = 0.5
	lock_ui.anchor_right = 0.5
	lock_ui.anchor_top = 0.5
	lock_ui.anchor_bottom = 0.5
	lock_ui.position = Vector2(-300, -80)
	lock_ui.size = Vector2(600, 200)
	lock_ui.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lock_ui.add_theme_color_override("font_shadow_color", Color.BLACK)
	lock_ui.visible = false
	layer.add_child(lock_ui)
	flash = ColorRect.new()
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.color = Color(0.6, 0.0, 0.0, 0.0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(flash)


# ------------------------------------------------------------------ states
func _apply() -> void:
	# reset to the bar as built
	for n in orig:
		(n as Node3D).transform = orig[n]
		_present(n, true)
	if state_root:
		state_root.queue_free()
	state_root = Node3D.new()
	sub.add_child(state_root)
	soldiers.clear()
	flames.clear()
	hole_nodes.clear()
	suspicion = 0.0
	portrait_moved = false
	lock_open = false
	lock_ui.visible = false
	lights = lights_normal
	var canvas := nodes.get("portrait_canvas") as MeshInstance3D
	canvas.material_override = null
	_grade(0.0)

	var r := room
	if stage > 0:
		r = 1   # the raid leaves the room broken
	match r:
		1: _room_broken()
		2: _room_boarded()
		3: _room_cleaned()
	if hidden == 1 or hidden == 3:
		_third_room_filled()
	if hidden == 2 or hidden == 3:
		for n in _named(["smug_crate", "smug_bottle", "smug_film", "smug_candle", "standin_smug"]):
			_present(n, false)

	if stage == 0:
		_who_changes()
	else:
		for n in _named(["standin_"]):
			_present(n, false)
	if stage == 1:
		_raid()
	_build_hole()
	_update_state_hud()


func _grade(h: float) -> void:
	# The raid uses the manhunt grade from the style toys: grey and red.
	post_mat.set_shader_parameter("saturation", lerpf(1.0, 0.0, h))
	post_mat.set_shader_parameter("red_keep", h)
	post_mat.set_shader_parameter("contrast", lerpf(1.0, 1.25, h))
	post_mat.set_shader_parameter("brightness", lerpf(0.0, -0.02, h))
	post_mat.set_shader_parameter("vignette", lerpf(0.35, 0.5, h))


func _room_broken() -> void:
	# chairs knocked over
	var i := 0
	for c in _named(["chair_", "gamb_chair_"]):
		var ax := Vector3(1, 0, 0) if i % 2 == 0 else Vector3(0, 0, 1)
		_tip([c], ax, deg_to_rad(88.0 + (i * 37) % 10), deg_to_rad((i * 53) % 360))
		i += 1
	# two tables tipped over
	for ti in [1, 4]:
		_tip(_named(["table_%d_" % ti]), Vector3(1, 0, 0), deg_to_rad(80.0), deg_to_rad(ti * 40.0))
	# bottles smashed: gone, shards on the floor
	var k := 0
	for b in _named(["counter_bottle", "table_bottle", "alley_bottle"]):
		var p: Vector3 = ((b as Node3D).global_transform * (b as MeshInstance3D).get_aabb()).get_center()
		_present(b, false)
		var fy := FLOOR if p.y < -1.0 else 0.0
		for s in 5:
			var off := Vector3(sin(k * 1.7 + s * 2.3), 0, cos(k * 2.9 + s * 1.3)) * (0.15 + 0.06 * s)
			_box(state_root, Vector3(0.05, 0.012, 0.03), Vector3(p.x, fy + 0.008, p.z) + off, m_shard, s * 0.9)
		k += 1


func _room_boarded() -> void:
	# planks nailed across the three hidden-room gaps
	for z in [0.45, 0.95, 1.45]:
		var tilt := 0.06 * sin(z * 9.0)
		var g := _box(state_root, Vector3(0.04, 0.13, 1.15), B(8.62, 4.0, FLOOR + z), m_wood, 0.0, true)
		g.rotation.x = tilt
		for cx in [6.65, 2.75]:
			var s := _box(state_root, Vector3(1.0, 0.13, 0.04), B(cx, 1.68, FLOOR + z), m_wood, 0.0, true)
			s.rotation.z = tilt


func _room_cleaned() -> void:
	for n in _named(["chair_", "table_", "counter_bottle", "standin_main", "standin_kid"]):
		_present(n, false)


func _third_room_filled() -> void:
	# What fills the third room isn't decided yet: grey boxes and a question mark.
	_box(state_root, Vector3(0.6, 0.5, 0.6), B(3.4, -0.7, FLOOR + 0.25), m_grey, 0.2, true)
	_box(state_root, Vector3(0.5, 0.9, 0.5), B(4.3, -0.5, FLOOR + 0.45), m_grey, -0.3, true)
	var l := Label3D.new()
	l.text = "?\n(third room: not decided)"
	l.font_size = 48
	l.pixel_size = 0.004
	l.modulate = Color(0.8, 0.75, 0.6)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = B(3.8, -0.2, FLOOR + 1.3)
	state_root.add_child(l)


func _who_changes() -> void:
	if who == 1:
		for nm in ["standin_main_1", "standin_kid_1", "standin_alley_1", "standin_gamb_0", "standin_main_3"]:
			_present(nodes.get(nm), false)
	elif who == 2:
		var heights := [1.85, 1.5, 1.75, 1.6, 1.9]
		var i := 0
		for nm in ["standin_main_0", "standin_main_1", "standin_main_3", "standin_alley_0", "standin_gamb_1"]:
			var n := nodes.get(nm) as MeshInstance3D
			if n == null:
				continue
			var c := (n.global_transform * n.get_aabb()).get_center()
			_present(n, false)
			var fy := FLOOR if c.y < -1.0 else 0.0
			_figure(Vector3(c.x, fy, c.z), i * 1.3, heights[i], m_grey)
			i += 1


func _raid() -> void:
	_grade(1.0)
	lights = lights_raid
	# patrons lined up against the north wall, facing it
	var line := [[6.2, 1.7], [6.7, 1.35], [7.2, 1.75], [7.7, 1.65], [8.2, 1.3]]
	for p in line:
		_figure(B(p[0], 5.92, FLOOR), 0.0, p[1], m_grey)
	# guard watching the line (back half-turned to the gambling room)
	var g := _figure(B(7.0, 4.65, FLOOR), _yaw_to(B(0.45, 0.89, 0)), 1.8, m_soldier, true)
	soldiers.append({"node": g, "kind": "guard", "base": g.rotation.y, "phase": 0.0})
	# patrol in front of the counter, looking for you
	var pts := [B(3.7, 5.0, FLOOR), B(3.7, 2.6, FLOOR), B(5.3, 3.7, FLOOR)]
	var p0 := _figure(pts[0], 0.0, 1.78, m_soldier, true)
	soldiers.append({"node": p0, "kind": "patrol", "pts": pts, "i": 1, "pause": 0.0, "base": 0.0})
	# soldiers burning papers and film in the hidden rooms
	_fire(B(11.0, 3.0, FLOOR))
	var sg := _figure(B(10.3, 3.6, FLOOR), _yaw_to(B(0.7, -0.6, 0)), 1.75, m_soldier, true)
	soldiers.append({"node": sg, "kind": "burner", "base": sg.rotation.y, "door": _yaw_to(B(-1, 0.3, 0)), "phase": 0.0})
	_fire(B(7.1, -1.0, FLOOR))
	var ss := _figure(B(6.4, -0.4, FLOOR), _yaw_to(B(0.7, -0.6, 0)), 1.8, m_soldier, true)
	soldiers.append({"node": ss, "kind": "burner", "base": ss.rotation.y, "door": _yaw_to(B(0.6, 1.0, 0)), "phase": 4.0})
	# the portrait looks wrong: crooked, and the face is subtly different (stand-in tint)
	_tip(_named(["portrait_frame", "portrait_canvas"]), Vector3(1, 0, 0), deg_to_rad(5.0), 0.0, false)
	(nodes.get("portrait_canvas") as MeshInstance3D).material_override = m_canvas_wrong


func _fire(at: Vector3) -> void:
	_box(state_root, Vector3(0.45, 0.06, 0.35), at + Vector3(0, 0.03, 0), m_paper, 0.4)
	_box(state_root, Vector3(0.05, 0.04, 0.12), at + Vector3(0.18, 0.02, 0.2), m_paper, 1.1)  # a film roll
	for i in 3:
		var f := _box(state_root, Vector3(0.12, 0.25, 0.12), at + Vector3((i - 1) * 0.1, 0.17, (i % 2) * 0.06), m_fire, i * 0.7)
		flames.append(f)


## The hole behind the portrait (always there, only seen once the portrait is moved).
func _build_hole() -> void:
	var c := B(1.83, 3.9, FLOOR + 1.52)
	hole_nodes.append(_box(state_root, Vector3(0.03, 0.42, 0.44), c, m_hole))
	hole_nodes.append(_box(state_root, Vector3(0.1, 0.22, 0.3), c + Vector3(0.06, -0.08, 0), m_steel))       # metal box
	hole_nodes.append(_box(state_root, Vector3(0.03, 0.06, 0.05), c + Vector3(0.125, -0.12, 0), m_steel))    # padlock body
	hole_nodes.append(_box(state_root, Vector3(0.02, 0.04, 0.01), c + Vector3(0.125, -0.07, 0), m_steel))    # shackle
	for h in hole_nodes:
		h.visible = false


func _move_portrait() -> void:
	portrait_moved = true
	var parts := _named(["portrait_frame", "portrait_canvas"])
	for p in parts:
		(p as Node3D).transform = orig[p]
	# taken down and leaned against the wall beside the counter
	var box := AABB()
	var first := true
	for p in parts:
		var a: AABB = (p as Node3D).global_transform * (p as MeshInstance3D).get_aabb()
		box = a if first else box.merge(a)
		first = false
	var cen := box.get_center()
	var b := Basis(Vector3(0, 0, 1), deg_to_rad(-12.0))
	var xf := Transform3D(b, cen - b * cen)
	var a2 := xf * box
	xf.origin += Vector3(0.12, FLOOR - a2.position.y, 0.85)
	for p in parts:
		(p as Node3D).transform = xf * orig[p]
	for h in hole_nodes:
		h.visible = true


# ------------------------------------------------------------------ per frame
func _process(dt: float) -> void:
	super._process(dt)
	if rig == null:
		return
	crouched = Input.is_physical_key_pressed(KEY_CTRL) and rig.input_enabled
	rig.eye_height = move_toward(rig.eye_height, 0.95 if crouched else 1.62, dt * 4.0)
	rig.move_mult = 0.45 if crouched else 1.0
	for f in flames:
		(f as Node3D).scale.y = 0.7 + 0.5 * abs(sin(t * 9.0 + (f as Node3D).position.x * 7.0))
	_soldiers(dt)
	_focus()
	if spotted_t > 0.0:
		spotted_t -= dt
		flash.color.a = clampf(spotted_t, 0.0, 0.55)
		if spotted_t <= 0.0:
			prompt.text = ""
	else:
		flash.color.a = 0.0


func _soldiers(dt: float) -> void:
	if soldiers.is_empty():
		return
	var head: Vector3 = rig.global_position + Vector3(0, rig.eye_height, 0)
	var seen := false
	var close := false
	for s in soldiers:
		var n: Node3D = s.node
		var target: float = s.base
		match s.kind:
			"guard":
				target = s.base + 0.45 * sin(t * 0.4)
			"burner":
				# every so often they turn to the doorway, looking for you
				target = s.door if fmod(t + s.phase, 9.0) < 2.5 else s.base
			"patrol":
				if suspicion > 0.25:
					var d := head - n.global_position
					target = _yaw_to(Vector3(d.x, 0, d.z))
				elif s.pause > 0.0:
					s.pause -= dt
					target = n.rotation.y
				else:
					var wp: Vector3 = s.pts[s.i]
					var to := wp - n.position
					to.y = 0.0
					if to.length() < 0.05:
						s.i = (s.i + 1) % s.pts.size()
						s.pause = 1.6
						target = n.rotation.y
					else:
						n.position += to.normalized() * minf(0.9 * dt, to.length())
						target = _yaw_to(to)
		n.rotation.y = lerp_angle(n.rotation.y, target, 1.0 - exp(-5.0 * dt))
		# sight: closer when you sneak, almost nothing when the bulb is out
		var eye := n.global_position + Vector3(0, 1.55, 0)
		var d := head - eye
		var dist := d.length()
		var reach := 6.0
		if crouched:
			reach *= 0.5
		if outage_t > 0.0:
			reach = minf(reach, 1.8)
		var fwd := -n.global_transform.basis.z
		var flat := Vector3(d.x, 0, d.z)
		if dist < reach and flat.length() > 0.01 and rad_to_deg(fwd.angle_to(flat)) < 55.0:
			var q := PhysicsRayQueryParameters3D.create(eye, head)
			q.exclude = [rig.get_rid()]
			var hit := rig.get_world_3d().direct_space_state.intersect_ray(q)
			if hit.is_empty():
				seen = true
				close = close or dist < 2.5
	if spotted_t > 0.0:
		return
	if seen:
		suspicion += dt * (1.8 if close else 0.9)
	else:
		suspicion = maxf(0.0, suspicion - dt * 0.4)
	if suspicion >= 1.0:
		_spotted()


func _spotted() -> void:
	suspicion = 0.0
	spotted_t = 1.6
	prompt.text = "SPOTTED. They were looking for you."
	lock_open = false
	lock_ui.visible = false
	rig.input_enabled = true
	_to_stairs()


func _to_stairs() -> void:
	rig.teleport(Transform3D(Basis(Vector3.UP, deg_to_rad(-90.0)), B(1.0, 9.6, 0.25)))


func _focus() -> void:
	focus = ""
	if lock_open or spotted_t > 0.0:
		return
	var cam: Camera3D = rig.camera
	var o := cam.global_position
	var dir := -cam.global_transform.basis.z
	var targets := {}
	if stage == 1 and not portrait_moved:
		targets["portrait"] = B(1.87, 3.9, FLOOR + 1.55)
	if portrait_moved:
		targets["padlock"] = B(1.95, 3.9, FLOOR + 1.4)
	for k in targets:
		var v: Vector3 = targets[k] - o
		var along := v.dot(dir)
		if along > 0.0 and along < 2.4 and (v - dir * along).length() < 0.35:
			focus = k
	match focus:
		"portrait":
			prompt.text = "Something is wrong with the portrait.   E · move it"
		"padlock":
			prompt.text = "A metal box with a 4-digit padlock.   E · try a number"
		_:
			if spotted_t <= 0.0:
				prompt.text = ""


func _update_state_hud() -> void:
	var s := "1 · bar: %s\n" % STAGES[stage]
	s += "2 · who's there: %s%s\n" % [WHO[who], "" if stage == 0 else "  (raid: patrons lined up / gone)"]
	s += "3 · room: %s%s\n" % [ROOM[room], "" if stage == 0 else "  (raid: broken)"]
	s += "4 · hidden rooms: %s" % HIDDEN[hidden]
	state_hud.text = s


func _lock_text() -> void:
	var row := ""
	for i in 4:
		row += ("[%d]" if i == lock_sel else " %d ") % lock_digits[i]
	lock_ui.text = "PADLOCK\n%s\n%s\n←/→ pick a wheel · ↑/↓ roll · Enter try · Esc step back" % [row, lock_msg]


func _unhandled_input(e: InputEvent) -> void:
	if lock_open and e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_ESCAPE:
				lock_open = false
				lock_ui.visible = false
				rig.input_enabled = true
			KEY_LEFT:
				lock_sel = (lock_sel + 3) % 4
			KEY_RIGHT:
				lock_sel = (lock_sel + 1) % 4
			KEY_UP:
				lock_digits[lock_sel] = (lock_digits[lock_sel] + 1) % 10
			KEY_DOWN:
				lock_digits[lock_sel] = (lock_digits[lock_sel] + 9) % 10
			KEY_ENTER, KEY_KP_ENTER:
				# The number comes from clues found elsewhere; none exist yet, so it never opens.
				lock_msg = "It doesn't open. You need more clues."
		_lock_text()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_1:
				stage = (stage + 1) % STAGES.size()
				_apply()
			KEY_2:
				who = (who + 1) % WHO.size()
				_apply()
			KEY_3:
				room = (room + 1) % ROOM.size()
				_apply()
			KEY_4:
				hidden = (hidden + 1) % HIDDEN.size()
				_apply()
			KEY_TAB:
				_to_stairs()
			KEY_E:
				if focus == "portrait":
					_move_portrait()
				elif focus == "padlock":
					lock_open = true
					lock_msg = ""
					lock_ui.visible = true
					rig.input_enabled = false
					_lock_text()
	super._unhandled_input(e)


# ------------------------------------------------------------------ screenshots (--shots=<dir>)
func _run_shots() -> void:
	next_outage = 9999.0
	await get_tree().process_frame
	await get_tree().process_frame
	var shots := [
		["normal", 0, 0, 0, 0, B(5.25, 6.0, FLOOR), -145.0, -6.0, false],
		["raid_main", 1, 0, 0, 0, B(5.25, 6.0, FLOOR), -145.0, -6.0, false],
		["raid_line", 1, 0, 0, 0, B(4.6, 3.3, FLOOR), -60.0, -4.0, false],
		["raid_gambling", 1, 0, 0, 0, B(8.3, 4.0, FLOOR), -90.0, -8.0, false],
		["raid_portrait", 1, 0, 0, 0, B(2.3, 5.2, FLOOR), 160.0, 0.0, false],
		["raid_safe", 1, 0, 0, 0, B(2.3, 5.2, FLOOR), 160.0, 0.0, true],
		["after", 2, 0, 0, 0, B(5.25, 6.0, FLOOR), -145.0, -6.0, false],
		["boarded", 0, 0, 2, 3, B(5.5, 3.0, FLOOR), 160.0, -8.0, false],
	]
	for s in shots:
		stage = s[1]
		who = s[2]
		room = s[3]
		hidden = s[4]
		_apply()
		for i in 3:
			await get_tree().process_frame
		rig.teleport(Transform3D(Basis.IDENTITY, s[5]))
		rig.nudge(s[6], s[7])
		if s[8]:
			_move_portrait()
		for i in 20:
			await get_tree().process_frame
		suspicion = 0.0
		get_viewport().get_texture().get_image().save_png(shot_dir.path_join("states_%s.png" % s[0]))
	get_tree().quit()
