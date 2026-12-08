## Vision B: the world shifts while you look away. Photos mostly show the truth, but not always.
extends "res://toys/_archive/vision/room.gd"

var figure: MeshInstance3D
var portrait_wrong := false
var bust_turned := false
var door_open := false
var figure_on := false
var cooldown := 3.0
var rng := RandomNumberGenerator.new()
var real_portrait_col := Color(0.55, 0.22, 0.16)
var whisper: Label

func _setup_variant() -> void:
	rng.seed = 9
	figure = MeshInstance3D.new()
	var cm := CapsuleMesh.new(); cm.radius = 0.25; cm.height = 1.9; cm.radial_segments = 6; cm.rings = 2
	figure.mesh = cm
	figure.position = Vector3(0.3, 0.95, -13.8)
	figure.material_override = mat(Color(0.04, 0.04, 0.04))
	figure.visible = false
	add_child(figure)
	whisper = U.label("", 18, Color(0.8, 0.75, 0.6))
	whisper.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	whisper.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	whisper.offset_top = -70
	ui.add_child(whisper)

func _dose_changed(d: int) -> void:
	if d == 0:
		_reset()

func _reset() -> void:
	portrait_wrong = false; bust_turned = false; door_open = false; figure_on = false
	_apply()

func _apply() -> void:
	(portrait.material_override as StandardMaterial3D).albedo_color = Color(0.12, 0.12, 0.14) if portrait_wrong else real_portrait_col
	portrait.scale = Vector3(1, 1.35, 1) if portrait_wrong else Vector3.ONE
	door_frame.visible = door_open
	figure.visible = figure_on

func _feedback(delta: float) -> void:
	# The bust always turns to face you once it has "woken", but only moves while unwatched.
	if bust_turned and not facing(bust_head.global_position, 50):
		var to := cam.global_position - bust_head.global_position
		bust_head.rotation.y = lerp_angle(bust_head.rotation.y, atan2(to.x, to.z), 4.0 * delta)
	if dose == 0:
		return
	cooldown -= delta * dose
	if cooldown > 0:
		return
	cooldown = rng.randf_range(4.0, 8.0)
	# Pick a change whose spot is out of view right now.
	var options := []
	if not portrait_wrong and not facing(portrait.global_position, 45): options.append("portrait")
	if not bust_turned and not facing(bust_head.global_position, 50): options.append("bust")
	if dose >= 2 and not door_open and not facing(door_frame.global_position, 50): options.append("door")
	if dose >= 2 and not facing(figure.global_position, 45): options.append("figure")
	if options.is_empty():
		return
	match options[rng.randi() % options.size()]:
		"portrait": portrait_wrong = true
		"bust": bust_turned = true
		"door": door_open = true
		"figure":
			figure_on = not figure_on
			if figure_on and dose >= 3:
				figure.position.z = rng.randf_range(-13.8, -6.0)
	_apply()
	if dose >= 3 and rng.randf() < 0.5:
		whisper.text = ["(someone says your name, correctly pronounced)", "(a radio somewhere plays the anthem, slowed down)", "(the cup is full again)"][rng.randi() % 3]
		whisper.modulate.a = 1.0
		create_tween().tween_property(whisper, "modulate:a", 0.0, 3.0)

func _vision_off(off: bool) -> void:
	if off:
		# The camera shows the truth... except at dose 3, where the figure sometimes stays in the photo.
		var keep_figure := dose >= 3 and figure_on and rng.randf() < 0.35
		(portrait.material_override as StandardMaterial3D).albedo_color = real_portrait_col
		portrait.scale = Vector3.ONE
		door_frame.visible = false
		figure.visible = keep_figure
		bust_head.set_meta("r", bust_head.rotation.y)
		bust_head.rotation.y = PI / 2
	else:
		bust_head.rotation.y = bust_head.get_meta("r", PI / 2)
		_apply()
