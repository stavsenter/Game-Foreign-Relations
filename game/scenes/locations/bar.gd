## RUN: the run-down bar, the run's 3D scene. Baseline = the art thread's bar blockout + bar states toy
## (toys/art/bar_blockout, toys/art/bar_states), from Stav's answers (docs/notes/art_bar.md):
##  - night only; alley with a weak streetlight, bent concrete stairs down, dug main room, warm weak bulb
##    that cuts out for a second now and then (black except the portrait); the Leader's portrait above
##    the counter in a black official frame under its own cold white light; three candlelit hidden rooms.
##  - the bar reflects the manhunt in two stages: RAID (soldiers, patrons lined up against the wall,
##    chairs knocked over, bottles smashed, grey and red, soldiers burning papers and film in the hidden
##    rooms and looking for you), then AFTER (wrecked and empty, portrait untouched).
##  - you can sneak through the raid (crouch; soldiers see less, almost nothing when the bulb is out).
##    During the raid the portrait hangs crooked with a subtly different face; move it to find a hole
##    with a metal box and a 4-digit padlock that needs more clues (contents a mystery).
## People are the NPC thread's character candidates (placeholder cast). Player = the movement + SLR
## camera toys (scenes/characters/player.gd). Speech = letters murmur. Every text is a placeholder.
extends Node3D

const WORLD_SHADER := preload("res://toys/style/_shared/ps1_world.gdshader")
const POST_SHADER := preload("res://toys/style/_shared/ps1_post.gdshader")
const PlayerScript := preload("res://scenes/characters/player.gd")
const LastChance := preload("res://toys/manhunt/_shared/last_chance.gd")
const BAR := "res://assets/models/environments/bar.glb"
const MAX_LIGHTS := 8
const NO_COLLIDE := ["cloth", "line", "poster", "puddle", "flame", "bulb", "wire", "bottle", "film", "die", "lamp"]
const SELF_LIT := ["bulb", "flame", "lamp_glass", "lamp_cold"]
const LIGHT_DEFAULTS := {
	"light_street": [Color(1.0, 0.82, 0.55), 0.7, 9.0, 0.15],
	"light_stair_spill": [Color(1.0, 0.6, 0.3), 0.25, 3.0, 0.0],
	"light_bulb": [Color(1.0, 0.72, 0.42), 1.0, 6.5, 0.0],
	"light_candle": [Color(1.0, 0.63, 0.3), 0.4, 2.4, 0.25],
}
const FLOOR := -3.4
## The blockout's stand-ins (from art/blender/environments/bar_build.py): blender yaw (deg), sitting, height.
## Each becomes a character candidate. Cast = PLACEHOLDER (the NPC thread's candidates aren't canon yet).
const STANDINS := {
	"standin_alley_0": [-90.0, true, 1.7, "npc_2_gray_citizen"],
	"standin_alley_1": [-120.0, false, 1.7, "npc_1_worker"],
	"standin_alley_2": [90.0, true, 1.7, "npc_1_worker"],
	"standin_barman": [-90.0, false, 1.7, "npc_1_worker"],
	"standin_main_0": [180.0, true, 1.7, "npc_2_gray_citizen"],
	"standin_main_1": [10.0, true, 1.7, "npc_1_worker"],
	"standin_main_2": [90.0, false, 1.7, "npc_2_gray_citizen"],
	"standin_kid_0": [20.0, false, 1.35, "npc_1_worker"],
	"standin_kid_1": [200.0, false, 1.3, "npc_2_gray_citizen"],
	"standin_main_3": [220.0, true, 1.7, "npc_2_gray_citizen"],
	"standin_gamb_0": [90.0, true, 1.7, "npc_1_worker"],
	"standin_gamb_1": [180.0, true, 1.7, "npc_2_gray_citizen"],
	"standin_smug_0": [140.0, false, 1.7, "npc_1_worker"],
}

var res := Vector2i(320, 240)
var sub: SubViewport
var env: Environment
var post_mat: ShaderMaterial
var mats: Array[ShaderMaterial] = []
var lights: Array = []
var lights_normal: Array = []
var lights_raid: Array = []
var t := 0.0
var bar_root: Node3D
var bulb_mat: ShaderMaterial
var outage_t := 0.0
var next_outage := 6.0
var nodes := {}
var orig := {}
var state_root: Node3D
var stage := 0
var player
var people := {}          # stand-in name -> Npc
var talkers := {}         # Npc -> {kind, data}
var soldiers: Array = []  # {npc, kind, base, door, phase}
var flames: Array = []
var hole_nodes: Array = []
var suspicion := 0.0
var spotted := false
var portrait_moved := false
var lock_open := false
var lock_digits := [0, 0, 0, 0]
var lock_sel := 0
var lock_msg := ""
var wrong_twins := false
var m_soldier_tex: Texture2D
var m_paper: ShaderMaterial
var m_fire: ShaderMaterial
var m_shard: ShaderMaterial
var m_hole: ShaderMaterial
var m_steel: ShaderMaterial
var m_canvas_wrong: ShaderMaterial
var clock: Label
var note: Label
var lock_ui: Label
var debug: Label
var note_t := 0.0
var journal: JournalBoard
var _bar: Dictionary
var _paging := false


func B(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, z, -y)


func _ready() -> void:
	RunState.ensure_loaded()
	_bar = RunState.data().bar
	if RunState.manhunt():
		RunState.bar_visits_in_manhunt += 1
	stage = RunState.bar_stage()
	LettersVoice.warm(RunState.danger())
	_build_pipeline()
	bar_root = (load(BAR) as PackedScene).instantiate()
	sub.add_child(bar_root)
	_convert(bar_root, {})
	_collect(bar_root)
	lights_normal = lights.duplicate()
	m_paper = _mat(_solid(Color(0.75, 0.72, 0.62)))
	m_fire = _mat(_solid(Color(1.0, 0.35, 0.12)), true)
	m_shard = _mat(_solid(Color(0.15, 0.3, 0.18)))
	m_hole = _mat(_solid(Color(0.05, 0.035, 0.025)))
	m_steel = _mat(_solid(Color(0.38, 0.4, 0.42)))
	m_canvas_wrong = _mat(_solid(Color(0.86, 0.7, 0.66)))  # stand-in for "the face is subtly different"
	_build_raid_lights()
	state_root = Node3D.new()
	sub.add_child(state_root)

	player = PlayerScript.new()
	player.ui = self
	player.on_use = _use
	sub.add_child(player)
	var spawn := bar_root.find_child("spawn", true, false) as Node3D
	var sp := (spawn.global_position if spawn else Vector3(0, 0, 1.5)) + Vector3(0, 0.25, 0)
	player.teleport(Transform3D(Basis.IDENTITY, sp))
	player.photo_taken.connect(_on_photo)

	_build_hud()
	_build_exit(sp)
	_people()
	_apply_stage()
	journal = JournalBoard.attach(self)
	journal.capture_mouse_on_close = true


# ------------------------------------------------------------------ PS1 pipeline (from the art toy)
func _build_pipeline() -> void:
	sub = SubViewport.new()
	sub.size = res
	sub.msaa_3d = Viewport.MSAA_DISABLED
	sub.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sub.audio_listener_enable_3d = true
	add_child(sub)
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.012, 0.02)
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	we.environment = env
	sub.add_child(we)
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	var screen := TextureRect.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.texture = sub.get_texture()
	post_mat = ShaderMaterial.new()
	post_mat.shader = POST_SHADER
	post_mat.set_shader_parameter("internal_res", Vector2(res))
	post_mat.set_shader_parameter("color_levels", 32.0)
	post_mat.set_shader_parameter("dither", 1.0)
	post_mat.set_shader_parameter("noise", 0.05)
	post_mat.set_shader_parameter("vignette", 0.35)
	post_mat.set_shader_parameter("use_palette", false)
	screen.material = post_mat
	layer.add_child(screen)


## Swap imported materials for the PS1 shader, add collision, read light markers.
func _convert(n: Node, cache: Dictionary, collide := true) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		var lname := String(mi.name).to_lower()
		for s in mi.mesh.get_surface_count():
			var src := mi.get_active_material(s)
			if not cache.has(src):
				var tex: Texture2D = null
				var mname := ""
				if src is BaseMaterial3D:
					tex = (src as BaseMaterial3D).albedo_texture
					mname = src.resource_name.to_lower()
				var m := _mat(tex)
				for k in SELF_LIT:
					if mname.begins_with(k):
						m.set_shader_parameter("emission", 1.0)
				if mname.begins_with("bulb"):
					bulb_mat = m
				cache[src] = m
			mi.set_surface_override_material(s, cache[src])
		if collide:
			var solid := true
			for k in NO_COLLIDE:
				if lname.contains(k):
					solid = false
			if solid:
				solidify(mi)
	elif n is Node3D and String(n.name).begins_with("light_"):
		var key := String(n.name)
		var d: Array = LIGHT_DEFAULTS.get(key, LIGHT_DEFAULTS["light_candle"])
		var L := {"node": n, "color": d[0], "power": d[1], "radius": d[2], "flicker": d[3], "seed": lights.size() * 3.7}
		var ex = n.get_meta("extras", null)
		if ex is Dictionary and ex.has("light_power"):
			L.color = Color(ex.light_r, ex.light_g, ex.light_b)
			L.power = ex.light_power
			L.radius = ex.light_radius
			L.flicker = ex.light_flicker
		lights.append(L)
	for c in n.get_children():
		_convert(c, cache, collide)


## Trimesh collision that blocks from both sides (art thread fix for walking through slabs).
func solidify(mi: MeshInstance3D) -> void:
	mi.create_trimesh_collision()
	for c in mi.get_children():
		if c is StaticBody3D:
			for cs in c.get_children():
				if cs is CollisionShape3D and cs.shape is ConcavePolygonShape3D:
					(cs.shape as ConcavePolygonShape3D).backface_collision = true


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


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, yaw := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = yaw
	parent.add_child(mi)
	return mi


func _collect(n: Node) -> void:
	if n is Node3D and not n is StaticBody3D and not n is CollisionShape3D:
		nodes[String(n.name)] = n
		orig[n] = (n as Node3D).transform
	for c in n.get_children():
		_collect(c)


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


func _tip(parts: Array, axis: Vector3, angle: float, yaw: float, to_floor := true) -> void:
	if parts.is_empty():
		return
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


# ------------------------------------------------------------------ people
func _people() -> void:
	var talk_spots := {}
	for i in _bar.patrons.size():
		talk_spots[str(_bar.patrons[i].get("spot", ""))] = i
	for nm in STANDINS:
		var s: Array = STANDINS[nm]
		var mi := nodes.get(nm) as MeshInstance3D
		if mi == null:
			continue
		var box := mi.global_transform * mi.get_aabb()
		_present(mi, false)
		var floor_y := box.position.y
		var at := Vector3(box.get_center().x, floor_y, box.get_center().z)
		var sitting: bool = s[1]
		if sitting:
			# the seated stand-in's box reaches forward to the knees; the body sits back over the chair
			at -= Vector3(-sin(deg_to_rad(s[0])), 0, -cos(deg_to_rad(s[0]))) * 0.15
		var npc := Npc.make(s[3], at, deg_to_rad(s[0]), sitting, float(s[2]) / 1.7)
		state_root.get_parent().add_child(npc)
		_convert(npc.look, {}, false)
		npc.add_to_group("photo_subject")
		npc.set_meta("label", "a patron")
		people[nm] = npc
		if nm == "standin_barman":
			npc.set_meta("interact", "talk")
			npc.set_meta("prompt", "E  order a drink (%d min)" % int(_bar.drink_minutes))
			npc.set_meta("label", "the bartender")
			talkers[npc] = {"kind": "bartender"}
		elif talk_spots.has(nm.trim_prefix("standin_")):
			var i: int = talk_spots[nm.trim_prefix("standin_")]
			var p: Dictionary = _bar.patrons[i]
			npc.set_meta("interact", "talk")
			npc.set_meta("prompt", "E  talk to %s (%d min)" % [str(p.name), int(_bar.talk_minutes)])
			talkers[npc] = {"kind": "patron", "i": i}
			npc.caught_player.connect(_on_caught.bind(npc))


func _redress_people() -> void:
	for nm in people:
		var npc: Npc = people[nm]
		npc.look.set_wrong(wrong_twins)
		_convert(npc.look, {}, false)


# ------------------------------------------------------------------ stage (normal / raid / after)
func _apply_stage() -> void:
	lights = lights_normal
	_grade(1.0 if RunState.manhunt() else 0.0)   # the manhunt look: grey and red (Stav)
	if stage >= 1:
		_room_broken()
		for nm in people:
			_present(people[nm], false)
			(people[nm] as Npc).process_mode = Node.PROCESS_MODE_DISABLED
	if stage == 1:
		_raid()
	_build_hole()
	_update_debug()


func _grade(h: float) -> void:
	post_mat.set_shader_parameter("saturation", lerpf(1.0, 0.0, h))
	post_mat.set_shader_parameter("red_keep", h)
	post_mat.set_shader_parameter("contrast", lerpf(1.0, 1.25, h))
	post_mat.set_shader_parameter("brightness", lerpf(0.0, -0.02, h))
	post_mat.set_shader_parameter("vignette", lerpf(0.35, 0.5, h))


func _build_raid_lights() -> void:
	var fires := {"light_candle_gamb_0": B(11.0, 3.0, FLOOR + 0.35), "light_candle_smug_0": B(7.1, -1.0, FLOOR + 0.35)}
	for L in lights_normal:
		var key := String((L.node as Node).name)
		if fires.has(key):
			var mk := Node3D.new()
			sub.add_child(mk)
			mk.position = fires[key]
			lights_raid.append({"node": mk, "color": Color(1.0, 0.42, 0.18), "power": 0.95, "radius": 3.6, "flicker": 0.35, "seed": L.seed})
		else:
			lights_raid.append(L)


func _room_broken() -> void:
	var i := 0
	for c in _named(["chair_", "gamb_chair_"]):
		var ax := Vector3(1, 0, 0) if i % 2 == 0 else Vector3(0, 0, 1)
		_tip([c], ax, deg_to_rad(88.0 + (i * 37) % 10), deg_to_rad((i * 53) % 360))
		i += 1
	for ti in [1, 4]:
		_tip(_named(["table_%d_" % ti]), Vector3(1, 0, 0), deg_to_rad(80.0), deg_to_rad(ti * 40.0))
	var k := 0
	for b in _named(["counter_bottle", "table_bottle", "alley_bottle"]):
		var p: Vector3 = ((b as Node3D).global_transform * (b as MeshInstance3D).get_aabb()).get_center()
		_present(b, false)
		var fy := FLOOR if p.y < -1.0 else 0.0
		for s in 5:
			var off := Vector3(sin(k * 1.7 + s * 2.3), 0, cos(k * 2.9 + s * 1.3)) * (0.15 + 0.06 * s)
			_box(state_root, Vector3(0.05, 0.012, 0.03), Vector3(p.x, fy + 0.008, p.z) + off, m_shard, s * 0.9)
		k += 1


func _figure(char_id: String, at: Vector3, yaw: float, label: String, forbidden := false) -> Npc:
	var npc := Npc.make(char_id, at, yaw)
	state_root.add_child(npc)
	_convert(npc.look, {}, false)
	npc.add_to_group("photo_subject")
	npc.set_meta("label", label)
	npc.set_meta("forbidden", forbidden)
	return npc


func _yaw_to(d: Vector3) -> float:
	return atan2(-d.x, -d.z)


func _raid() -> void:
	_grade(1.0)
	lights = lights_raid
	# patrons lined up against the north wall, facing it (Stav)
	var line := [[6.2, 1.0], [6.7, 0.8], [7.2, 1.0], [7.7, 0.95], [8.2, 0.78]]
	var ids := ["npc_1_worker", "npc_2_gray_citizen"]
	for i in line.size():
		_figure(ids[i % 2], B(line[i][0], 5.92, FLOOR), 0.0, "patrons lined up").look.scale = Vector3.ONE * float(line[i][1])
	# soldiers (Stav: forbidden to photograph). Placeholder cast: the soldier and guard candidates.
	var g := _figure("soldier_2_guard", B(7.0, 4.65, FLOOR), _yaw_to(B(0.45, 0.89, 0)), "a soldier", true)
	soldiers.append({"npc": g, "kind": "guard", "base": g.rotation.y, "phase": 0.0})
	var p0 := _figure("soldier_1_rifle", B(3.7, 5.0, FLOOR), 0.0, "a soldier", true)
	p0.mode = "patrol"
	p0.points = [B(3.7, 5.0, FLOOR), B(3.7, 2.6, FLOOR), B(5.3, 3.7, FLOOR)]
	soldiers.append({"npc": p0, "kind": "patrol"})
	_fire(B(11.0, 3.0, FLOOR))
	var sg := _figure("soldier_1_rifle", B(10.3, 3.6, FLOOR), _yaw_to(B(0.7, -0.6, 0)), "a soldier burning papers", true)
	soldiers.append({"npc": sg, "kind": "burner", "base": sg.rotation.y, "door": _yaw_to(B(-1, 0.3, 0)), "phase": 0.0})
	_fire(B(7.1, -1.0, FLOOR))
	var ss := _figure("soldier_2_guard", B(6.4, -0.4, FLOOR), _yaw_to(B(0.7, -0.6, 0)), "a soldier burning film", true)
	soldiers.append({"npc": ss, "kind": "burner", "base": ss.rotation.y, "door": _yaw_to(B(0.6, 1.0, 0)), "phase": 4.0})
	# the portrait looks wrong: crooked, and the face is subtly different (stand-in tint)
	_tip(_named(["portrait_frame", "portrait_canvas"]), Vector3(1, 0, 0), deg_to_rad(5.0), 0.0, false)
	var canvas := nodes.get("portrait_canvas") as MeshInstance3D
	if canvas:
		canvas.material_override = m_canvas_wrong
		var pa := Area3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.3, 0.9, 0.8)
		cs.shape = bs
		pa.add_child(cs)
		pa.position = B(1.87, 3.9, FLOOR + 1.55)
		pa.set_meta("interact", "portrait")
		pa.set_meta("prompt", "Something is wrong with the portrait.   E  move it")
		state_root.add_child(pa)


func _fire(at: Vector3) -> void:
	_box(state_root, Vector3(0.45, 0.06, 0.35), at + Vector3(0, 0.03, 0), m_paper, 0.4)
	_box(state_root, Vector3(0.05, 0.04, 0.12), at + Vector3(0.18, 0.02, 0.2), m_paper, 1.1)
	for i in 3:
		flames.append(_box(state_root, Vector3(0.12, 0.25, 0.12), at + Vector3((i - 1) * 0.1, 0.17, (i % 2) * 0.06), m_fire, i * 0.7))


func _build_hole() -> void:
	var c := B(1.83, 3.9, FLOOR + 1.52)
	hole_nodes.append(_box(state_root, Vector3(0.03, 0.42, 0.44), c, m_hole))
	hole_nodes.append(_box(state_root, Vector3(0.1, 0.22, 0.3), c + Vector3(0.06, -0.08, 0), m_steel))
	hole_nodes.append(_box(state_root, Vector3(0.03, 0.06, 0.05), c + Vector3(0.125, -0.12, 0), m_steel))
	hole_nodes.append(_box(state_root, Vector3(0.02, 0.04, 0.01), c + Vector3(0.125, -0.07, 0), m_steel))
	for h in hole_nodes:
		h.visible = false


func _move_portrait() -> void:
	portrait_moved = true
	var parts := _named(["portrait_frame", "portrait_canvas"])
	for p in parts:
		(p as Node3D).transform = orig[p]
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
	for c in state_root.get_children():
		if c is Area3D and c.get_meta("interact", "") == "portrait":
			c.set_meta("interact", "padlock")
			c.set_meta("prompt", "A metal box with a 4-digit padlock.   E  try a number")
			c.position = B(1.95, 3.9, FLOOR + 1.4)


# ------------------------------------------------------------------ per frame
func _process(dt: float) -> void:
	t += dt
	_lights(dt)
	for f in flames:
		(f as Node3D).scale.y = 0.7 + 0.5 * absf(sin(t * 9.0 + (f as Node3D).position.x * 7.0))
	_soldiers(dt)
	clock.text = "RUN %d    %s  %s%s" % [RunState.run, RunState.clock_text(), "night" if RunState.is_night() else "day",
		"    MANHUNT" if RunState.manhunt() else ""]
	note_t -= dt
	if note_t <= 0.0:
		note.text = ""


func _lights(dt: float) -> void:
	var under := 1.0 - clampf((player.global_position.y + 1.4) / 1.2, 0.0, 1.0)
	var ambient := Color(0.06, 0.06, 0.08).lerp(Color(0.035, 0.03, 0.03), under)
	var sun := Color(0.05, 0.06, 0.09).lerp(Color.BLACK, under)
	next_outage -= dt
	if next_outage <= 0.0:
		outage_t = randf_range(0.8, 1.4)
		next_outage = randf_range(9.0, 20.0)   # Stav: cuts out for a second now and then
	outage_t = maxf(outage_t - dt, 0.0)
	var dark := outage_t > 0.0
	if dark:
		ambient = ambient.lerp(Color(0.004, 0.004, 0.006), under)
	if bulb_mat:
		bulb_mat.set_shader_parameter("tint", Color(0.12, 0.1, 0.08) if dark else Color.WHITE)
	var pos := PackedVector4Array()
	var colv := PackedVector4Array()
	for L in lights:
		var p: Vector3 = (L.node as Node3D).global_position
		var f: float = L.flicker
		var k := 1.0 - f * (0.5 + 0.5 * sin(t * 13.0 + L.seed) * sin(t * 7.3 + L.seed * 2.0))
		if f > 0.1 and fmod(t + L.seed, 4.3) < 0.06:
			k *= 0.4
		if dark and String(L.node.name) in ["light_bulb", "light_stair_spill"]:
			k = 0.0
		var c: Color = L.color
		pos.append(Vector4(p.x, p.y, p.z, L.radius))
		colv.append(Vector4(c.r, c.g, c.b, L.power * k))
	while pos.size() < MAX_LIGHTS:
		pos.append(Vector4(0, -100, 0, 0.01))
		colv.append(Vector4.ZERO)
	for m in mats:
		m.set_shader_parameter("ambient", ambient)
		m.set_shader_parameter("sun_color", sun)
		m.set_shader_parameter("sun_dir", Vector3(0.3, -1.0, 0.4))
		m.set_shader_parameter("fog_color", Color(0.01, 0.012, 0.02))
		m.set_shader_parameter("fog_start", lerpf(5.0, 2.5, under))
		m.set_shader_parameter("fog_end", lerpf(26.0, 14.0, under))
		m.set_shader_parameter("light_pos", pos)
		m.set_shader_parameter("light_col", colv)
		m.set_shader_parameter("light_count", mini(lights.size(), MAX_LIGHTS))


## Soldier sight (art toy): closer when you sneak, almost nothing when the bulb is out. Placeholders.
func _soldiers(dt: float) -> void:
	if soldiers.is_empty() or spotted or _paging:
		return
	var head: Vector3 = player.eye_position()
	var seen := false
	var close := false
	for s in soldiers:
		var npc: Npc = s.npc
		match s.kind:
			"guard":
				npc.target_yaw = s.base + 0.45 * sin(t * 0.4)
			"burner":
				npc.target_yaw = s.door if fmod(t + s.phase, 9.0) < 2.5 else s.base
			"patrol":
				if suspicion > 0.25:
					var d := head - npc.global_position
					npc.mode = "still"
					npc.target_yaw = _yaw_to(Vector3(d.x, 0, d.z))
				else:
					npc.mode = "patrol"
		var eye := npc.eye()
		var d2 := head - eye
		var dist := d2.length()
		var reach := 6.0
		if player.crouching:
			reach *= 0.5
		if outage_t > 0.0:
			reach = minf(reach, 1.8)
		var fwd := -npc.global_transform.basis.z
		var flat := Vector3(d2.x, 0, d2.z)
		if dist < reach and flat.length() > 0.01 and rad_to_deg(fwd.angle_to(flat)) < 55.0:
			var q := PhysicsRayQueryParameters3D.create(eye, head)
			q.exclude = [player.get_rid(), npc.get_rid()]
			if player.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
				seen = true
				close = close or dist < 2.5
	if seen:
		suspicion += dt * (1.8 if close else 0.9)
	else:
		suspicion = maxf(0.0, suspicion - dt * 0.4)
	if suspicion >= 1.0:
		_spotted()


## Spotted in the raid = caught (Stav: being caught cuts to a text choice, a last chance).
func _spotted() -> void:
	spotted = true
	_note("SPOTTED. They were looking for you.", 3.0)
	_last_chance()


func _last_chance() -> void:
	_paging = true
	player.input_enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var lc := LastChance.new()
	lc.chosen.connect(_last_chance_picked.bind(lc))
	add_child(lc)


func _last_chance_picked(o: String, lc: Node) -> void:
	lc.queue_free()
	_paging = false
	match o:
		"escape":
			RunState.advance(20)
			_leave()
		"labor":
			_end("end_labor")
		"killed":
			_end("end_death")


func _end(node_id: String) -> void:
	RunState.node = node_id
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/decisions/decision_screen.tscn")


func _leave() -> void:
	RunState.node = "hub_a"   # where the bar's way out leads back to
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/decisions/decision_screen.tscn")


# ------------------------------------------------------------------ using things
func _use(n: Node3D) -> void:
	var kind: String = n.get_meta("interact")
	match kind:
		"exit":
			_leave()
		"portrait":
			_move_portrait()
		"padlock":
			lock_open = true
			lock_msg = ""
			lock_ui.visible = true
			player.input_enabled = false
			_lock_text()
		"talk":
			_talk(n as Npc)


func _talk(npc: Npc) -> void:
	var info: Dictionary = talkers.get(npc, {})
	var danger := RunState.danger()
	if info.get("kind") == "bartender":
		player.talk(npc, "the bartender", str(_bar.bartender_line), ["[PLACEHOLDER] order a drink", "[leave]"],
			_bartender_pick, float(_bar.get("bartender_pitch", 1.0)), danger)
		return
	var p: Dictionary = _bar.patrons[info.i]
	RunState.advance(int(_bar.talk_minutes))
	var options := ["[PLACEHOLDER choice 1]", "[leave]"]
	if p.get("violent_test", false):
		options.insert(1, "(test) make him violent (what really sets him off is Stav's call)")
	player.talk(npc, str(p.name), str(p.line), options, _patron_pick.bind(npc, options),
		float(p.get("pitch", 1.0)), danger)


func _bartender_pick(i: int) -> void:
	if i == 0:
		RunState.advance(int(_bar.drink_minutes))
		player.hold("glass", null)


func _patron_pick(i: int, npc: Npc, options: Array) -> void:
	var p: Dictionary = _bar.patrons[talkers[npc].i]
	if RunState.learn(str(p.get("learn", ""))):
		_note("Journal: " + RunState.knowledge_text(p.learn), 4.0)
	if str(options[i]).begins_with("(test) make him violent"):
		npc.make_violent(player)


## The violent patron (movement toy): he holds you up in front of him while you choose.
## How your action affects his decision isn't decided yet, so he picks at random (placeholder).
func _on_caught(npc: Npc) -> void:
	if player.holder or player.talking:
		return
	npc.start_holding()
	player.held_by(npc)
	var p: Dictionary = _bar.patrons[talkers[npc].i]
	player.talk(npc, str(p.name), "[PLACEHOLDER] He holds you up and decides what to do with you.",
		["[action 1]", "[action 2]", "[action 3]"], _held_pick.bind(npc), float(p.get("pitch", 1.0)), RunState.danger())


func _held_pick(_i: int, npc: Npc) -> void:
	var outcomes := ["let you go", "choke you out", "turn you in"]
	var o: String = outcomes[randi() % 3]
	_note("[PLACEHOLDER] He decides to %s." % o, 3.0)
	if o == "let you go":
		player.release(npc.global_position + npc.global_transform.basis.z * 1.3 + Vector3(0, 0.1, 0))
		get_tree().create_timer(1.0).timeout.connect(npc.calm_down)
		return
	player.fade_target = 1.0
	await get_tree().create_timer(2.2).timeout
	RunState.advance(60)
	if o == "turn you in":
		_end("caught")
		return
	player.fade_target = 0.0
	player.fade = 0.0
	npc.calm_down()
	player.release(player.global_position)
	_note("[PLACEHOLDER] You wake up later. (1 hour passed)", 4.0)


func _on_photo(lines: Array, _seen) -> void:
	RunState.advance(1)
	# Stav: soldiers and misery are forbidden. A soldier who sees you photograph = spotted at once.
	if stage == 1:
		for s in soldiers:
			var npc: Npc = s.npc
			var d: Vector3 = player.eye_position() - npc.eye()
			if d.length() < 6.0 and rad_to_deg((-npc.global_transform.basis.z).angle_to(Vector3(d.x, 0, d.z))) < 55.0:
				suspicion = 1.0


func _lock_text() -> void:
	var row := ""
	for i in 4:
		row += ("[%d]" if i == lock_sel else " %d ") % lock_digits[i]
	lock_ui.text = "PADLOCK\n%s\n%s\n←/→ pick a wheel · ↑/↓ roll · Enter try · Esc step back" % [row, lock_msg]


func _note(s: String, secs: float) -> void:
	note.text = s
	note_t = secs


func _update_debug() -> void:
	debug.text = "DEBUG (F3 hides): bar stage %s · F6 swap to the wrong twins (test; when they show is Stav's call)" % ["normal night", "RAID", "after the raid"][stage]


# ------------------------------------------------------------------ HUD, exit
func _build_hud() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 20
	add_child(cl)
	clock = _hud_label(cl, Vector2(24, 16), 18)
	note = _hud_label(cl, Vector2(24, 50), 20)
	note.add_theme_color_override("font_color", Color(0.9, 0.3, 0.25))
	debug = _hud_label(cl, Vector2(24, 930), 13)
	debug.add_theme_color_override("font_color", Color(0.55, 0.75, 0.55))
	lock_ui = _hud_label(cl, Vector2(340, 380), 30)
	lock_ui.size = Vector2(600, 200)
	lock_ui.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lock_ui.visible = false


func _hud_label(cl: CanvasLayer, pos: Vector2, size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = Vector2(1200, 30)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(0.9, 0.88, 0.8))
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	cl.add_child(l)
	return l


## The way back out to the street: behind you where you came down the alley (placeholder marker).
func _build_exit(sp: Vector3) -> void:
	var a := Area3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.4, 2.4, 0.6)
	cs.shape = bs
	a.add_child(cs)
	a.position = sp + Vector3(0, 1.0, 1.2)
	a.set_meta("interact", "exit")
	a.set_meta("prompt", "E  leave the bar (back to the street)")
	sub.add_child(a)


func _input(e: InputEvent) -> void:
	# The 3D world lives in a low-res SubViewport drawn by a TextureRect, which does not pass
	# input on by itself: hand keys and mouse to the player in there.
	if lock_open or _paging or (journal and journal.visible):
		return
	if e is InputEventKey and (e.physical_keycode == KEY_TAB or e.physical_keycode == KEY_ESCAPE):
		return
	sub.push_input(e)


func _unhandled_input(e: InputEvent) -> void:
	if lock_open and e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_ESCAPE:
				lock_open = false
				lock_ui.visible = false
				player.input_enabled = true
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
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	match e.physical_keycode:
		KEY_TAB, KEY_J:
			if not _paging:
				_toggle_journal()
		KEY_F3:
			debug.visible = not debug.visible
		KEY_F6:
			wrong_twins = not wrong_twins
			_redress_people()
		KEY_ESCAPE:
			if journal.visible:
				_toggle_journal()
				return
			if _paging or player.talking:
				return
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn")


func _toggle_journal() -> void:
	journal.toggle()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if journal.visible else Input.MOUSE_MODE_CAPTURED
