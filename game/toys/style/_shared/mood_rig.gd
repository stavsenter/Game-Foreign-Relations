extends Node
## Style toy: calm (sun-bleached) vs manhunt (grey and red), rendered PS1-style.
## Each variant scene sets the jank level and how the switch happens.
##
## Controls: M switch calm / manhunt · WASD + mouse · Shift run · P screenshot · H hide text · Esc menu
## Command line (after --): --shots=<dir> renders fixed views in both moods and quits.

const U := preload("res://toys/_shared/toy_util.gd")
const TexGen := preload("res://toys/style/_shared/tex_gen.gd")
const Geo := preload("res://toys/style/_shared/geo.gd")
const Moods := preload("res://toys/style/_shared/moods.gd")
const WORLD_SHADER := preload("res://toys/style/_shared/ps1_world.gdshader")
const POST_SHADER := preload("res://toys/style/_shared/ps1_post.gdshader")
const MAX_LIGHTS := 8
## Faded pastels for the art-deco row (placeholder shades until Stav picks colors).
const TINTS := {"deco_pink": Color(1.0, 0.78, 0.76), "deco_mint": Color(0.76, 0.95, 0.84), "deco_blue": Color(0.76, 0.87, 1.0)}

@export var title := "Calm vs manhunt"
@export_multiline var about := ""
## "cut" = instant, "drain" = color drains and fog rolls in over transition_time, "siren" = instant with flashing red.
@export var transition := "cut"
@export var transition_time := 4.0
@export var res := Vector2i(320, 240)
@export var snap := Vector2(320, 240)
@export var affine := 1.0
@export var color_levels := 32.0
@export var dither := 1.0
@export var grain := 0.0

var sub: SubViewport
var cam: Camera3D
var env: Environment
var post_mat: ShaderMaterial
var hud: Label
var mats: Dictionary = {}
var sirens: Array = []
var hunt := 0.0
var hunt_target := 0.0
var t := 0.0
var yaw := 0.0
var pitch := 0.0
var bob_t := 0.0
var shot_dir := ""


func _ready() -> void:
	_build_pipeline()
	var tex := TexGen.make_all()
	for key in tex:
		var m := ShaderMaterial.new()
		m.shader = WORLD_SHADER
		m.set_shader_parameter("albedo_tex", tex[key])
		m.set_shader_parameter("snap_res", snap)
		m.set_shader_parameter("affine", affine)
		m.set_shader_parameter("tint", TINTS.get(key, Color.WHITE))
		mats[key] = m
	var root3d := Node3D.new()
	sub.add_child(root3d)
	sirens = Geo.new().build(root3d, mats)
	post_mat.set_shader_parameter("internal_res", Vector2(res))
	post_mat.set_shader_parameter("color_levels", color_levels)
	post_mat.set_shader_parameter("dither", dither)
	post_mat.set_shader_parameter("noise", grain)
	post_mat.set_shader_parameter("use_palette", false)
	cam.position = Vector3(1.5, 1.65, 8.0)
	_apply_mood()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shot_dir = a.substr(8)
	if shot_dir != "":
		hud.visible = false
		_run_shots()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_update_hud()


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
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	we.environment = env
	sub.add_child(we)
	cam = Camera3D.new()
	cam.fov = 70.0
	cam.near = 0.05
	cam.far = 400.0
	sub.add_child(cam)
	cam.current = true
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
	screen.material = post_mat
	layer.add_child(screen)
	hud = U.label("", 16)
	hud.position = Vector2(14, 10)
	hud.size = Vector2(900, 80)
	hud.add_theme_color_override("font_shadow_color", Color.BLACK)
	layer.add_child(hud)


func _update_hud() -> void:
	var mood := "MANHUNT" if hunt_target > 0.5 else "CALM"
	hud.text = "%s   [%s]\n%s\nM switch mood · WASD + mouse · Shift run · P screenshot · H hide · Esc menu" % [title, mood, about]


func _process(delta: float) -> void:
	t += delta
	if transition == "drain":
		hunt = move_toward(hunt, hunt_target, delta / maxf(transition_time, 0.01))
	else:
		hunt = hunt_target
	if shot_dir == "":
		_move(delta)
	_apply_mood()


func _apply_mood() -> void:
	var m := Moods.blend(hunt)
	var flash := 1.0
	if transition == "siren":
		flash = 0.25 + 0.75 * pow(0.5 + 0.5 * sin(t * 7.0), 3.0)
	env.background_color = m.fog_color
	var pos := PackedVector4Array()
	var col := PackedVector4Array()
	for s in sirens:
		var c: Color = s.color
		pos.append(Vector4(s.pos.x, s.pos.y, s.pos.z, s.range))
		col.append(Vector4(c.r, c.g, c.b, s.energy * m.siren * flash))
	while pos.size() < MAX_LIGHTS:
		pos.append(Vector4(0, -100, 0, 0.01))
		col.append(Vector4.ZERO)
	for key in mats:
		var mat: ShaderMaterial = mats[key]
		mat.set_shader_parameter("ambient", m.ambient)
		mat.set_shader_parameter("sun_color", m.sun_color)
		mat.set_shader_parameter("sun_dir", m.sun_dir)
		mat.set_shader_parameter("fog_color", m.fog_color)
		mat.set_shader_parameter("fog_start", m.fog_start)
		mat.set_shader_parameter("fog_end", m.fog_end)
		mat.set_shader_parameter("light_pos", pos)
		mat.set_shader_parameter("light_col", col)
		mat.set_shader_parameter("light_count", mini(sirens.size(), MAX_LIGHTS))
	var siren_on: float = m.siren * flash
	mats["siren"].set_shader_parameter("tint", Color(0.25, 0.25, 0.25).lerp(Color.WHITE, siren_on))
	post_mat.set_shader_parameter("saturation", m.saturation)
	post_mat.set_shader_parameter("red_keep", m.red_keep)
	post_mat.set_shader_parameter("contrast", m.contrast)
	post_mat.set_shader_parameter("brightness", m.brightness)
	post_mat.set_shader_parameter("tint", Vector3(m.tint.r, m.tint.g, m.tint.b))
	post_mat.set_shader_parameter("vignette", m.vignette)


func _move(delta: float) -> void:
	var dir := Vector3.ZERO
	if Input.is_key_pressed(KEY_W): dir.z -= 1
	if Input.is_key_pressed(KEY_S): dir.z += 1
	if Input.is_key_pressed(KEY_A): dir.x -= 1
	if Input.is_key_pressed(KEY_D): dir.x += 1
	var speed := 6.0 if Input.is_key_pressed(KEY_SHIFT) else 3.2
	cam.position += Basis(Vector3.UP, yaw) * dir.normalized() * speed * delta
	cam.position.x = clampf(cam.position.x, -11.5, 11.5)
	cam.position.z = clampf(cam.position.z, -69.0, 14.0)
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
			KEY_M:
				hunt_target = 0.0 if hunt_target > 0.5 else 1.0
				_update_hud()
			KEY_H:
				hud.visible = not hud.visible
			KEY_P:
				var dir := ProjectSettings.globalize_path("res://").path_join("../art/style/screens")
				DirAccess.make_dir_recursive_absolute(dir)
				var stamp := Time.get_datetime_string_from_system().replace(":", "-")
				get_viewport().get_texture().get_image().save_png(dir.path_join("%s_%s.png" % [name, stamp]))
			KEY_ESCAPE:
				U.back_to_menu(get_tree())


func _run_shots() -> void:
	var views := {
		"boulevard": [Vector3(1.5, 1.65, 8.0), Vector3(0, 4, -50)],
		"deco": [Vector3(4.5, 1.65, -4.0), Vector3(12, 6, -18)],
		"seafront": [Vector3(-3, 1.65, -52), Vector3(-16, 7, -80)],
		"people": [Vector3(-5.5, 1.65, -9.0), Vector3(-10, 1.3, -15)],
	}
	DirAccess.make_dir_recursive_absolute(shot_dir)
	var variant := scene_file_path.get_file().get_basename()
	for vname in views:
		for h in [0.0, 1.0]:
			hunt = h
			hunt_target = h
			t = 0.2
			cam.position = views[vname][0]
			cam.look_at(views[vname][1])
			for i in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.resize(640, 480, Image.INTERPOLATE_NEAREST)
			img.save_png(shot_dir.path_join("%s__%s__%s.png" % [variant, vname, "manhunt" if h > 0.5 else "calm"]))
	get_tree().quit()
