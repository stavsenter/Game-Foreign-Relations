extends Node3D
## Journal toy 3 · Opening the notebook in 3D.
## Built only from Stav's answers (2026-12-08): the journal is a physical notebook; opening
## it in 3D spaces is slightly dangerous if someone happens to be watching; it can be
## confiscated in searches and is evidence against you; then you either go back and get it,
## or it's sold to the regime and starts the manhunt; you lose access until you get it back.
## Reuses the camera toys' first-person rig and placeholder soldier. Everything is a gray box.
## Numbers (how long he must watch, how long until it's sold) are placeholders for tuning.

const U := preload("res://toys/_shared/toy_util.gd")
const Rig := preload("res://toys/camera/_shared/fp_rig.gd")
const Guard := preload("res://toys/camera/_shared/guard.gd")

# Presets change only how long the soldier must see you reading before he searches you.
const PRESETS := [
	{"name": "1 · Searched at a glance", "watch": 0.4},
	{"name": "2 · Searched after a moment", "watch": 1.5},
	{"name": "3 · Searched after a long look", "watch": 3.0},
]
const SOLD_AFTER := 90.0          # placeholder seconds until a confiscated notebook is sold
const POST := Vector3(9, 0, -12)  # where the confiscated notebook ends up (placeholder)

var preset := 1
var can_walk_reading := false
var rig
var guard
var book_prop: Node3D

var reading := false
var have_book := true
var watched := 0.0
var sold_in := 0.0
var over := false

var hud: Control
var book_ui: PanelContainer
var status: Label
var banner: Label
var help: Label


func _ready() -> void:
	_build_room()
	rig = Rig.new()
	add_child(rig)
	rig.teleport(Transform3D(Basis(), Vector3(0, 0.05, 8)))
	_build_ui()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# ---------------------------------------------------------------- room (placeholders)

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, c: Color, collide := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(c)
	mi.position = pos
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


func _tag(parent: Node3D, text: String, y: float, c: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 28
	l.pixel_size = 0.005
	l.modulate = c
	l.position.y = y
	parent.add_child(l)
	return l


func _build_room() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.2, 0.2, 0.22)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.6, 0.62)
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.light_energy = 0.8
	add_child(sun)

	var gray := Color(0.45, 0.45, 0.45)
	_box(self, Vector3(30, 0.2, 30), Vector3(0, -0.1, -3), Color(0.32, 0.32, 0.32))
	_box(self, Vector3(30, 4, 0.5), Vector3(0, 2, -18), gray)
	_box(self, Vector3(30, 4, 0.5), Vector3(0, 2, 12), gray)
	_box(self, Vector3(0.5, 4, 30), Vector3(-15, 2, -3), gray)
	_box(self, Vector3(0.5, 4, 30), Vector3(15, 2, -3), gray)
	# cover to read behind
	_box(self, Vector3(3, 2.2, 0.6), Vector3(-4, 1.1, 0), gray)
	_box(self, Vector3(0.6, 2.2, 3), Vector3(5, 1.1, 2), gray)
	_box(self, Vector3(4, 2.2, 0.6), Vector3(2, 1.1, -6), gray)

	var post := Node3D.new()
	post.position = POST
	add_child(post)
	_box(post, Vector3(1.4, 0.9, 0.8), Vector3(0, 0.45, 0), Color(0.4, 0.33, 0.25))
	_tag(post, "GUARD POST (placeholder)", 1.6, Color(0.9, 0.85, 0.6))
	book_prop = Node3D.new()
	book_prop.position = Vector3(0, 0.95, 0)
	post.add_child(book_prop)
	_box(book_prop, Vector3(0.3, 0.06, 0.22), Vector3.ZERO, Color(0.15, 0.12, 0.1), false)
	_tag(book_prop, "YOUR NOTEBOOK", 0.35, Color(1, 0.5, 0.4))
	book_prop.visible = false

	guard = Guard.new()
	add_child(guard)
	guard.position = Vector3(8, 0, -10)
	guard.points = [Vector3(8, 0, -10), Vector3(-8, 0, -10), Vector3(-8, 0, 4), Vector3(8, 0, 6)]
	var ab := AnimatableBody3D.new()
	ab.sync_to_physics = false
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	ab.add_child(cs)
	guard.add_child(ab)
	guard.body = ab
	_box(guard, Vector3(0.6, 1.8, 0.4), Vector3(0, 0.9, 0), Color(0.3, 0.33, 0.25), false)
	_box(guard, Vector3(0.2, 0.15, 0.3), Vector3(0, 1.6, -0.25), Color(0.1, 0.1, 0.1), false)
	_tag(guard, "SOLDIER (placeholder)", 2.3, Color(0.9, 0.5, 0.4))
	var mark := Label3D.new()
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.font_size = 96
	mark.pixel_size = 0.004
	mark.modulate = Color(1, 0.25, 0.15)
	mark.position.y = 2.7
	mark.no_depth_test = true
	guard.add_child(mark)
	guard.mark = mark


# ---------------------------------------------------------------- UI

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud)

	book_ui = PanelContainer.new()
	book_ui.anchor_left = 0.2
	book_ui.anchor_right = 0.8
	book_ui.anchor_top = 0.45
	book_ui.anchor_bottom = 1.0
	book_ui.offset_bottom = 40
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.84, 0.81, 0.72)
	sb.border_color = Color(0.3, 0.26, 0.2)
	sb.set_border_width_all(6)
	sb.set_content_margin_all(24)
	book_ui.add_theme_stylebox_override("panel", sb)
	var bl := U.label("NOTEBOOK (placeholder page)\n\nYou're reading. Your eyes are on the page, not on the room.\n\nTab: close it.", 20, Color(0.12, 0.11, 0.1))
	book_ui.add_child(bl)
	book_ui.visible = false
	hud.add_child(book_ui)

	status = U.label("", 16)
	status.position = Vector2(16, 12)
	status.custom_minimum_size.x = 700
	hud.add_child(status)
	banner = U.label("", 26, U.RED)
	banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner.offset_top = 120
	banner.offset_left = -420
	banner.offset_right = 420
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(banner)
	help = U.label("WASD move · Shift run · Tab open/close the notebook · E pick up · 1-3 how fast he searches you · T walking while reading on/off · R restart · F1 hide help · Esc menu", 14, U.DIM)
	help.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	help.offset_top = -30
	help.offset_left = 16
	hud.add_child(help)


# ---------------------------------------------------------------- input

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rig.look(event.relative)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.physical_keycode:
		KEY_ESCAPE:
			U.back_to_menu(get_tree())
		KEY_F1:
			help.visible = not help.visible
		KEY_1, KEY_2, KEY_3:
			preset = event.physical_keycode - KEY_1
		KEY_TAB:
			_toggle_book()
		KEY_E:
			_try_pick_up()
		KEY_R:
			get_tree().reload_current_scene()
		KEY_T:
			can_walk_reading = not can_walk_reading


func _toggle_book() -> void:
	if over:
		return
	if not have_book:
		_flash("You don't have the notebook.")
		return
	reading = not reading
	book_ui.visible = reading


func _try_pick_up() -> void:
	if over or have_book or rig.global_position.distance_to(POST) > 2.2:
		return
	if _seen():
		_searched("Caught taking it back. Searched again.")
		return
	have_book = true
	book_prop.visible = false
	over = true
	banner.text = "You got the notebook back.\n\nR: restart"


func _seen() -> bool:
	return guard.can_see(rig.camera.global_position, get_world_3d().direct_space_state, [rig.get_rid()])


func _searched(why: String) -> void:
	reading = false
	book_ui.visible = false
	have_book = false
	watched = 0.0
	sold_in = SOLD_AFTER
	book_prop.visible = true
	guard.alert = 1.0
	guard.look_at_target(rig, 3.0)
	_flash("%s\nThe notebook is confiscated. It's evidence against you.\nGet it back before it's sold to the regime." % why)


func _flash(t: String) -> void:
	banner.text = t
	var tw := create_tween()
	tw.tween_interval(4.0)
	tw.tween_callback(func():
		if not over:
			banner.text = "")


# ---------------------------------------------------------------- loop

func _process(dt: float) -> void:
	rig.move_mult = 0.0 if (reading and not can_walk_reading) else 1.0
	if not over and reading:
		if _seen():
			watched += dt
			guard.look_at_target(rig, 0.5)
			guard.alert = clampf(watched / PRESETS[preset].watch, 0.0, 1.0)
			if watched >= PRESETS[preset].watch:
				_searched("He saw you reading it. Searched.")
		else:
			watched = maxf(0.0, watched - dt)
	elif not reading:
		watched = maxf(0.0, watched - dt)
	if not over and not have_book:
		sold_in -= dt
		if sold_in <= 0.0:
			over = true
			banner.text = "SOLD TO THE REGIME.\nThe manhunt starts.\n\nR: restart"
	var lines := [PRESETS[preset].name + "  (placeholder)"]
	lines.append("Walking while reading: %s  (T)" % ("yes" if can_walk_reading else "no"))
	if have_book:
		lines.append("Notebook: " + ("OPEN" if reading else "in your pocket"))
		if reading and watched > 0.0:
			lines.append("He's watching you read...")
	else:
		lines.append("Notebook: CONFISCATED. At the guard post. Sold in %d s (placeholder)" % ceili(sold_in))
		if rig.global_position.distance_to(POST) < 2.2 and not over:
			lines.append("E: take it back")
	status.text = "\n".join(lines)
