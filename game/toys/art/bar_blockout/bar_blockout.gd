## ART TOY: the run-down bar, first Blender blockout, walkable in first person.
## Built only from Stav's answers (docs/notes/art_bar.md). Model: assets/models/environments/bar.glb,
## source art/blender/environments/bar.blend (+ bar_build.py).
## Rendered through the PS1 pipeline from the style toys (low-res, vertex light, snapping, dither).
## People are grey stand-ins; character design happens in the NPC thread.
extends Node

const U := preload("res://toys/_shared/toy_util.gd")
const Rig := preload("res://toys/camera/_shared/fp_rig.gd")
const WORLD_SHADER := preload("res://toys/style/_shared/ps1_world.gdshader")
const POST_SHADER := preload("res://toys/style/_shared/ps1_post.gdshader")
const BAR := "res://assets/models/environments/bar.glb"
const MAX_LIGHTS := 8
const NO_COLLIDE := ["cloth", "line", "poster", "puddle", "flame", "bulb", "wire", "bottle", "film", "die", "lamp"]
const SELF_LIT := ["bulb", "flame", "lamp_glass", "lamp_cold"]

## Fallback light settings by name, used if the glTF extras don't come through.
const LIGHT_DEFAULTS := {
	"light_street": [Color(1.0, 0.82, 0.55), 0.7, 9.0, 0.15],
	"light_stair_spill": [Color(1.0, 0.6, 0.3), 0.25, 3.0, 0.0],
	"light_bulb": [Color(1.0, 0.72, 0.42), 1.0, 6.5, 0.0],
	"light_candle": [Color(1.0, 0.63, 0.3), 0.4, 2.4, 0.25],
}

var res := Vector2i(320, 240)
var sub: SubViewport
var env: Environment
var rig: CharacterBody3D
var post_mat: ShaderMaterial
var hud: Label
var mats: Array[ShaderMaterial] = []
var lights: Array = []   # {pos, color, power, radius, flicker, seed}
var t := 0.0
var shot_dir := ""
var bar_root: Node3D
var bulb_mat: ShaderMaterial
var outage_t := 0.0       # Stav: the bulb cuts out for a second now and then; black except the portrait
var next_outage := 6.0


func _ready() -> void:
	_build_pipeline()
	var root: Node3D = (load(BAR) as PackedScene).instantiate()
	bar_root = root
	sub.add_child(root)
	var cache := {}
	_convert(root, cache)
	var spawn := root.find_child("spawn", true, false) as Node3D
	rig = Rig.new()
	rig.walk_speed = 2.0
	var cs0 := rig.get_child(0) as CollisionShape3D
	(cs0.shape as CapsuleShape3D).radius = 0.24  # room to squeeze between the chairs
	(cs0.shape as CapsuleShape3D).height = 1.5   # fits under the low doorways
	cs0.position.y = 0.75
	rig.run_speed = 3.4
	sub.add_child(rig)
	var sp := (spawn.global_position if spawn else Vector3(0, 0, 1.5)) + Vector3(0, 0.25, 0)
	rig.teleport(Transform3D(Basis.IDENTITY, sp))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shot_dir = a.substr(8)
	if shot_dir != "":
		hud.visible = false
		_run_shots()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _build_pipeline() -> void:
	sub = SubViewport.new()
	sub.size = res
	sub.msaa_3d = Viewport.MSAA_DISABLED
	sub.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sub)
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.012, 0.02)
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	we.environment = env
	sub.add_child(we)
	var layer := CanvasLayer.new()
	add_child(layer)
	U.bg(layer, Color.BLACK)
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
	hud = U.label("BAR · first blockout   (from Stav's answers; people are grey stand-ins)\nWASD + mouse · Shift run · H hide text · Esc menu", 16)
	hud.position = Vector2(14, 10)
	hud.size = Vector2(1000, 80)
	hud.add_theme_color_override("font_shadow_color", Color.BLACK)
	layer.add_child(hud)


## Swap the imported materials for the PS1 shader, add collision, read light markers.
func _convert(n: Node, cache: Dictionary) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		var lname := String(mi.name).to_lower()
		for s in mi.mesh.get_surface_count():
			var src := mi.get_active_material(s)
			if not cache.has(src):
				var m := ShaderMaterial.new()
				m.shader = WORLD_SHADER
				var tex: Texture2D = null
				var mname := ""
				if src is BaseMaterial3D:
					tex = (src as BaseMaterial3D).albedo_texture
					mname = src.resource_name.to_lower()
				m.set_shader_parameter("albedo_tex", tex)
				m.set_shader_parameter("snap_res", Vector2(res))
				m.set_shader_parameter("affine", 1.0)
				for k in SELF_LIT:
					if mname.begins_with(k):
						m.set_shader_parameter("emission", 1.0)
				if mname.begins_with("bulb"):
					bulb_mat = m
				cache[src] = m
				mats.append(m)
			mi.set_surface_override_material(s, cache[src])
		var solid := true
		for k in NO_COLLIDE:
			if lname.contains(k):
				solid = false
		if solid:
			solidify(mi)
	elif n is Node3D and String(n.name).begins_with("light_"):
		var key := String(n.name)
		var d: Array = LIGHT_DEFAULTS.get(key, LIGHT_DEFAULTS["light_candle"])
		var col: Color = d[0]
		var power: float = d[1]
		var radius: float = d[2]
		var flicker: float = d[3]
		var ex = n.get_meta("extras", null)
		if ex is Dictionary and ex.has("light_power"):
			col = Color(ex.light_r, ex.light_g, ex.light_b)
			power = ex.light_power
			radius = ex.light_radius
			flicker = ex.light_flicker
		lights.append({"node": n, "color": col, "power": power, "radius": radius, "flicker": flicker, "seed": lights.size() * 3.7})
	for c in n.get_children():
		_convert(c, cache)


func _process(dt: float) -> void:
	t += dt
	# underground: no moonlight, closer black fog; alley: faint cold moon, longer fog
	var under := 1.0 - clampf((rig.global_position.y + 1.4) / 1.2, 0.0, 1.0) if rig else 0.0
	var ambient := Color(0.06, 0.06, 0.08).lerp(Color(0.035, 0.03, 0.03), under)
	var sun := Color(0.05, 0.06, 0.09).lerp(Color.BLACK, under)
	var fog_start := lerpf(5.0, 2.5, under)
	var fog_end := lerpf(26.0, 14.0, under)
	next_outage -= dt
	if next_outage <= 0.0:
		outage_t = randf_range(0.8, 1.4)
		next_outage = randf_range(9.0, 20.0)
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
		m.set_shader_parameter("fog_start", fog_start)
		m.set_shader_parameter("fog_end", fog_end)
		m.set_shader_parameter("light_pos", pos)
		m.set_shader_parameter("light_col", colv)
		m.set_shader_parameter("light_count", mini(lights.size(), MAX_LIGHTS))


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rig.look(e.relative)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_ESCAPE:
				U.back_to_menu(get_tree())
			KEY_H:
				hud.visible = not hud.visible


## Screenshots for checking the look without playing: --shots=<dir>
func _run_shots() -> void:
	next_outage = 9999.0
	var spots := [
		["alley", Vector3(0, 0, 1.0), 0.0, -3.0],
		["stairs", Vector3(0.6, 0, -9.6), -90.0, -15.0],
		["main_room", Vector3(5.25, -3.4, -5.6), 160.0, -6.0],
		["counter", Vector3(6.5, -3.4, -4.6), 80.0, -6.0],
		["gambling", Vector3(8.2, -3.4, -4.0), -90.0, -8.0],
		["smugglers", Vector3(6.95, -3.4, -2.0), 180.0, -10.0],
	]
	for s in spots:
		rig.teleport(Transform3D(Basis.IDENTITY, s[1]))
		rig.nudge(s[2], s[3])
		for i in 20:
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.save_png(shot_dir.path_join("bar_%s.png" % s[0]))
	rig.teleport(Transform3D(Basis.IDENTITY, Vector3(6.5, -3.4, -4.6)))
	rig.nudge(80.0, -6.0)
	outage_t = 99.0
	for i in 20:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(shot_dir.path_join("bar_counter_dark.png"))
	get_tree().quit()


## Trimesh collision that blocks from both sides, so nothing can slip into a floor or wall slab.
func solidify(mi: MeshInstance3D) -> void:
	mi.create_trimesh_collision()
	for c in mi.get_children():
		if c is StaticBody3D:
			for cs in c.get_children():
				if cs is CollisionShape3D and cs.shape is ConcavePolygonShape3D:
					(cs.shape as ConcavePolygonShape3D).backface_collision = true
