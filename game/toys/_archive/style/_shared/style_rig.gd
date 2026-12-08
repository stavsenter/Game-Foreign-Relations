extends Node
## PS1 style toy: renders the test street into a low-res SubViewport, then
## upscales it with nearest filtering through the post shader.
##
## Controls: WASD move, mouse look, Shift run, 1-4 switch look, V vision (dose),
## P screenshot to art/style/look_test/screens/, H hide text, Esc release mouse / quit.
## Command line (after --): --shots=<dir> renders every look from fixed views and quits.

const Profiles := preload("res://toys/_archive/style/_shared/profiles.gd")
const TexGen := preload("res://toys/_archive/style/_shared/tex_gen.gd")
const Street := preload("res://toys/_archive/style/_shared/street_builder.gd")
const WORLD_SHADER := preload("res://toys/_archive/style/_shared/ps1_world.gdshader")
const POST_SHADER := preload("res://toys/_archive/style/_shared/ps1_post.gdshader")
const ORDER := ["a_faithful", "b_fog_grime", "c_vhs_tape", "d_state_red"]
const MAX_LIGHTS := 8

@export var start_profile: String = "a_faithful"

var profiles: Dictionary
var cur := ""
var sub: SubViewport
var cam: Camera3D
var env: Environment
var screen: TextureRect
var post_mat: ShaderMaterial
var hud: Label
var mats: Dictionary = {}
var lights: Array = []
var dose := 0.0
var dose_target := 0.0
var yaw := 0.0
var pitch := 0.0
var bob_t := 0.0
var t := 0.0
var shot_dir := ""
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 7
	profiles = Profiles.all()
	_build_pipeline()
	_build_world()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shot_dir = a.substr(8)
		elif a.begins_with("--profile="):
			start_profile = a.substr(10)
	apply_profile(start_profile)
	cam.position = Vector3(0.5, 1.65, 4.0)
	if shot_dir != "":
		hud.visible = false
		_run_shots()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _build_pipeline() -> void:
	sub = SubViewport.new()
	sub.size = Vector2i(320, 240)
	sub.msaa_3d = Viewport.MSAA_DISABLED
	sub.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sub)
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	we.environment = env
	sub.add_child(we)
	cam = Camera3D.new()
	cam.fov = 70.0
	cam.near = 0.05
	cam.far = 160.0
	sub.add_child(cam)
	cam.current = true

	var layer := CanvasLayer.new()
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(bg)
	screen = TextureRect.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.texture = sub.get_texture()
	post_mat = ShaderMaterial.new()
	post_mat.shader = POST_SHADER
	screen.material = post_mat
	layer.add_child(screen)
	hud = Label.new()
	hud.position = Vector2(14, 10)
	hud.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	hud.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
	hud.add_theme_font_size_override("font_size", 16)
	layer.add_child(hud)


func _build_world() -> void:
	var tex := TexGen.make_all()
	for key in tex:
		var m := ShaderMaterial.new()
		m.shader = WORLD_SHADER
		m.set_shader_parameter("albedo_tex", tex[key])
		mats[key] = m
	var root3d := Node3D.new()
	sub.add_child(root3d)
	lights = Street.new().build(root3d, mats)


func apply_profile(pname: String) -> void:
	if not profiles.has(pname):
		pname = ORDER[0]
	cur = pname
	var p: Dictionary = profiles[pname]
	sub.size = p.res
	env.background_color = p.fog_color
	for m in mats.values():
		m.set_shader_parameter("snap_res", p.snap)
		m.set_shader_parameter("affine", p.affine)
		m.set_shader_parameter("light_steps", p.light_steps)
		m.set_shader_parameter("ambient", p.ambient)
		m.set_shader_parameter("sun_dir", p.sun_dir)
		m.set_shader_parameter("sun_color", p.sun_color)
		m.set_shader_parameter("fog_color", p.fog_color)
		m.set_shader_parameter("fog_start", p.fog_start)
		m.set_shader_parameter("fog_end", p.fog_end)
		m.set_shader_parameter("glow_pierce", p.glow_pierce)
	post_mat.set_shader_parameter("internal_res", Vector2(p.res))
	post_mat.set_shader_parameter("color_levels", p.levels)
	post_mat.set_shader_parameter("dither", p.dither)
	var pal := PackedVector3Array()
	for c in p.palette:
		pal.append(Vector3(c.r, c.g, c.b))
	var n := pal.size()
	while pal.size() < 16:
		pal.append(Vector3.ZERO)
	post_mat.set_shader_parameter("use_palette", n > 0)
	post_mat.set_shader_parameter("palette", pal)
	post_mat.set_shader_parameter("palette_size", n)
	post_mat.set_shader_parameter("palette_spread", p.palette_spread)
	post_mat.set_shader_parameter("saturation", p.saturation)
	post_mat.set_shader_parameter("red_keep", p.red_keep)
	post_mat.set_shader_parameter("contrast", p.contrast)
	post_mat.set_shader_parameter("brightness", p.brightness)
	post_mat.set_shader_parameter("tint", Vector3(p.tint.r, p.tint.g, p.tint.b))
	post_mat.set_shader_parameter("scanlines", p.scanlines)
	post_mat.set_shader_parameter("chroma", p.chroma)
	post_mat.set_shader_parameter("noise", p.noise)
	post_mat.set_shader_parameter("vignette", p.vignette)
	hud.text = "%s   %dx%d\n%s\n1-4 switch look · V vision · WASD + mouse · Shift run · P screenshot · H hide" % [p.label, p.res.x, p.res.y, p.desc]


func _process(delta: float) -> void:
	t += delta
	dose = move_toward(dose, dose_target, delta * 0.35)
	if shot_dir == "":
		_move(delta)
	_update_lights()
	for m in mats.values():
		m.set_shader_parameter("dose", dose)
	post_mat.set_shader_parameter("dose", dose)


func _update_lights() -> void:
	var pos := PackedVector4Array()
	var col := PackedVector4Array()
	var mul: float = profiles[cur].lamp_mul
	for L in lights:
		var e: float = L.energy
		if L.flicker == "fire":
			e *= 0.8 + 0.2 * sin(t * 13.0) * sin(t * 7.3 + 1.0) + rng.randf() * 0.1
		elif L.flicker == "bad":
			if fmod(t, 4.0) > 3.1 and rng.randf() < 0.6:
				e *= 0.1
		if L.kind == "lamp":
			e *= mul
		var c: Color = L.color
		pos.append(Vector4(L.pos.x, L.pos.y, L.pos.z, L.range))
		col.append(Vector4(c.r, c.g, c.b, e))
	var count := pos.size()
	while pos.size() < MAX_LIGHTS:
		pos.append(Vector4(0, -100, 0, 0.01))
		col.append(Vector4.ZERO)
	for m in mats.values():
		m.set_shader_parameter("light_pos", pos)
		m.set_shader_parameter("light_col", col)
		m.set_shader_parameter("light_count", mini(count, MAX_LIGHTS))


func _move(delta: float) -> void:
	var dir := Vector3.ZERO
	if Input.is_key_pressed(KEY_W): dir.z -= 1
	if Input.is_key_pressed(KEY_S): dir.z += 1
	if Input.is_key_pressed(KEY_A): dir.x -= 1
	if Input.is_key_pressed(KEY_D): dir.x += 1
	var speed := 5.5 if Input.is_key_pressed(KEY_SHIFT) else 3.0
	var v := Basis(Vector3.UP, yaw) * dir.normalized() * speed
	cam.position += v * delta
	cam.position.x = clampf(cam.position.x, -9.5, 9.5)
	cam.position.z = clampf(cam.position.z, -70.0, 12.0)
	if dir != Vector3.ZERO:
		bob_t += delta * speed * 2.4
	cam.position.y = 1.65 + sin(bob_t) * 0.035
	cam.rotation = Vector3(pitch, yaw, 0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * 0.0025
		pitch = clampf(pitch - event.relative.y * 0.0025, -1.4, 1.4)
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1, KEY_2, KEY_3, KEY_4:
				apply_profile(ORDER[event.keycode - KEY_1])
			KEY_V:
				dose_target = 0.0 if dose_target > 0.5 else 1.0
			KEY_H:
				hud.visible = not hud.visible
			KEY_P:
				_save_screenshot()
			KEY_ESCAPE:
				if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
					Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				else:
					get_tree().quit()


func _save_screenshot() -> void:
	var dir := ProjectSettings.globalize_path("res://").path_join("../art/style/look_test/screens")
	DirAccess.make_dir_recursive_absolute(dir)
	var img := get_viewport().get_texture().get_image()
	var path := dir.path_join("%s_%s.png" % [cur, Time.get_datetime_string_from_system().replace(":", "-")])
	img.save_png(path)
	print("Saved ", path)


func _run_shots() -> void:
	var views := {
		"street": [Vector3(0.5, 1.65, 4.0), Vector3(0, 2.5, -40)],
		"checkpoint": [Vector3(-0.5, 1.65, -15.5), Vector3(-3.5, 1.3, -23)],
		"posters": [Vector3(6.4, 1.65, 1.0), Vector3(10, 1.6, -5.5)],
		"statue": [Vector3(1.5, 1.65, -49), Vector3(0, 6.5, -62)],
	}
	DirAccess.make_dir_recursive_absolute(shot_dir)
	for pname in ORDER:
		apply_profile(pname)
		for vname in views:
			var doses := [0.0, 1.0] if vname == "statue" else [0.0]
			for d in doses:
				dose = d
				dose_target = d
				cam.position = views[vname][0]
				cam.look_at(views[vname][1])
				for i in 10:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var img := get_viewport().get_texture().get_image()
				img.resize(640, 480, Image.INTERPOLATE_NEAREST)
				var suffix := "_vision" if d > 0.0 else ""
				img.save_png(shot_dir.path_join("%s__%s%s.png" % [pname, vname, suffix]))
	get_tree().quit()
