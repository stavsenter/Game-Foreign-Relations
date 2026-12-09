extends Node3D
## Camera toy 1 · SLR focus and wind.
## Built only from Stav's answers (2026-12-08):
##   an old film SLR; manual focus and winding are fiddly steps that cost precious seconds;
##   a photo is good or bad depending on what's in frame; landmarks are fine to shoot,
##   soldiers and misery are forbidden; photos are viewed in the journal.
## Everything in the room is a labeled gray-box placeholder. Numbers are placeholders for tuning.

const U := preload("res://toys/_shared/toy_util.gd")
const Rig := preload("res://toys/camera/_shared/fp_rig.gd")
const Guard := preload("res://toys/camera/_shared/guard.gd")
const Sfx := preload("res://toys/camera/_shared/sfx.gd")

# Presets change only how fiddly focusing and winding are.
# Stav, 2026-12-08: "make it slower and a bit more difficult" -> all three are slower than v1
# (v1 was 0.35 / 0.9 / 1.6 s winding, 0.25 / 0.10 / 0.05 focus steps), default is 2.
const PRESETS := [
	{"name": "1 · Slow", "focus_step": 0.08, "wind_time": 1.4},
	{"name": "2 · Slower", "focus_step": 0.05, "wind_time": 2.0},
	{"name": "3 · Hardest", "focus_step": 0.035, "wind_time": 2.8},
]
const FILM := 12                 # placeholder count
const VIEWFINDER_FOV := 46.0
const FRAME_FRACTION := 0.8      # frame height as a share of the screen
const RAISE_SPEED := 3.2         # v1: 5.0
const SHARP_NEAR := 0.87         # in focus between these multiples of the focus distance (v1: 0.8 .. 1.25)
const SHARP_FAR := 1.15
# Quick time event while winding (Stav: "press spacebar again to wind faster"):
# a marked zone appears on the winding bar; let go of Space and press it again
# while the bar is inside the zone, and the rest winds QTE_BOOST times faster.
const QTE_WIDTH := 0.14
const QTE_BOOST := 3.0
const JAM_SLOW := 0.5            # a missed tap jams the film: the rest winds at half speed
# Stav (2026-12-09): the green zone is always near the start, towards the middle, never at the end.
const ZONE_MIN := 0.15
const ZONE_MAX_END := 0.55       # the zone never reaches past this point of the bar
# Erratic winding (all placeholder numbers). Fear = the "afraid" state (key 3), shared with the movement toy;
# what makes the reporter afraid in the real game is still Stav's call.
const ERRATIC_CALM := 0.9        # how far the wind speed swings around its average
const ERRATIC_AFRAID := 1.6
const QTE_WIDTH_AFRAID := 0.07   # the green zone shrinks when afraid
const ZONE_DRIFT_AFRAID := 0.12  # and slides back and forth
const HITCH_RATE_AFRAID := 1.3   # hitches per second where the lever catches
# View shake per state, copied from the movement toy (movement/bar_states/bar_player.gd)
# so both toys feel the same: tremor + random jolts, 4x worse through the viewfinder.
const STATES := ["normal", "injured", "afraid"]
const STATE_SHAKE := {"normal": 0.05, "injured": 0.15, "afraid": 0.85}
const VIEWFINDER_SHAKE_MULT := 4.0
const CAPTURE_SIZE := Vector2i(360, 240)

var preset := 1
var rig
var guard
var subjects: Array = []
var sounds := {}

var raise_t := 0.0
var focus_distance := 10.0
var wound := true
var wind_progress := 0.0
var film_left := FILM
var photos: Array = []
var busy := false
var raise_clock := 0.0           # seconds since the camera started coming up
var last_cost := ""
var last_result := ""
var _wind_ticks := 0
var qte_start := 0.25            # where the zone begins on the winding bar (0..1)
var qte_state := ""              # "" waiting, "hit", "missed"
var _space_was_down := false
var winding := false             # the bar is filling on its own
var state := "normal"            # normal / injured / afraid, keys 1-3 like the movement toy
var fear := 0.0                  # 1 when afraid: harder winding
var _shake_t := 0.0
var _jolt := Vector2.ZERO
var _next_jolt := 0.0
var qte_base := 0.25
var _wind_t := 0.0
var _hitch := 0.0
var _wind_noise := FastNoiseLite.new()


func qte_w() -> float:
	return lerpf(QTE_WIDTH, QTE_WIDTH_AFRAID, fear)

var attrs := CameraAttributesPractical.new()
var capture_vp: SubViewport
var capture_cam: Camera3D

var overlay: Control
var status: Label
var result_label: Label
var help: Label
var journal: PanelContainer
var journal_grid: GridContainer


func _ready() -> void:
	sounds = Sfx.all()
	_build_room()
	rig = Rig.new()
	add_child(rig)
	rig.teleport(Transform3D(Basis(), Vector3(0, 0.05, 7)))
	rig.walk_speed = 2.6
	rig.idle_sway = 0.0
	capture_vp = SubViewport.new()
	capture_vp.size = CAPTURE_SIZE
	capture_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(capture_vp)
	capture_cam = Camera3D.new()
	capture_cam.current = true
	capture_cam.near = 0.05
	capture_vp.add_child(capture_cam)
	_build_ui()
	_apply_preset(2)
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


func _tag(parent: Node3D, text: String, y: float, c: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 64
	l.pixel_size = 0.004
	l.modulate = c
	l.outline_size = 10
	l.position.y = y
	parent.add_child(l)


func _subject(root: Node3D, label: String, forbidden: bool, aabb: AABB) -> void:
	root.set_meta("label", label)
	root.set_meta("forbidden", forbidden)
	root.set_meta("aabb", aabb)
	var bodies: Array = []
	for c in root.find_children("*", "CollisionObject3D", true, false):
		bodies.append(c)
	root.set_meta("bodies", bodies)
	subjects.append(root)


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
	_box(self, Vector3(3, 2.5, 0.5), Vector3(4, 1.25, -1), gray)   # something to frame around

	var landmark := Node3D.new()
	landmark.position = Vector3(0, 0, -13)
	add_child(landmark)
	_box(landmark, Vector3(2, 5, 2), Vector3(0, 2.5, 0), Color(0.55, 0.5, 0.4))
	_tag(landmark, "LANDMARK (placeholder)", 5.6, Color(0.9, 0.85, 0.6))
	_subject(landmark, "LANDMARK", false, AABB(Vector3(-1, 0, -1), Vector3(2, 5, 2)))

	var misery := Node3D.new()
	misery.position = Vector3(-6, 0, -4)
	add_child(misery)
	_box(misery, Vector3(1.6, 0.5, 0.8), Vector3(0, 0.25, 0), Color(0.35, 0.3, 0.28))
	_tag(misery, "MISERY (placeholder)", 1.2, Color(0.9, 0.5, 0.4))
	_subject(misery, "MISERY", true, AABB(Vector3(-0.8, 0, -0.4), Vector3(1.6, 0.5, 0.8)))

	guard = Guard.new()
	add_child(guard)
	guard.position = Vector3(5, 0, -8)
	guard.points = [Vector3(5, 0, -8), Vector3(-4, 0, -8)]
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
	_box(guard, Vector3(0.2, 0.15, 0.3), Vector3(0, 1.6, -0.25), Color(0.1, 0.1, 0.1), false)  # shows which way he faces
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
	_subject(guard, "SOLDIER", true, AABB(Vector3(-0.35, 0, -0.3), Vector3(0.7, 1.9, 0.6)))
	guard.set_meta("bodies", [ab])
	_extra_room()


# ---------------------------------------------------------------- UI

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw_overlay)
	layer.add_child(overlay)

	status = U.label("", 18)
	status.position = Vector2(20, 0)
	status.anchor_top = 1.0
	status.anchor_bottom = 1.0
	status.offset_top = -90
	status.size = Vector2(900, 80)
	layer.add_child(status)

	result_label = U.label("", 18)
	result_label.position = Vector2(20, 20)
	result_label.size = Vector2(700, 200)
	layer.add_child(result_label)

	help = U.label("", 15, U.DIM)
	help.anchor_left = 1.0
	help.anchor_right = 1.0
	help.offset_left = -400
	help.offset_top = 20
	help.size = Vector2(380, 300)
	help.text = "SLR FOCUS AND WIND (all placeholders)\n\n" \
		+ "Right mouse (hold): raise the camera\n" \
		+ "Mouse wheel: turn the focus ring\n" \
		+ "Left click: shoot\n" \
		+ "Space: start winding the film on\n" \
		+ "   Space again in the green zone: faster (miss: it jams)\n" \
		+ "Tab (hold): journal page with your photos\n" \
		+ "1 normal · 2 injured · 3 afraid (as in the movement toy)\n" \
		+ "P: how fiddly focus and winding are (3 presets)\n" \
		+ "WASD, mouse: move, look\n" \
		+ "F1: hide this · Esc: toy box"
	layer.add_child(help)

	journal = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.86, 0.83, 0.74)
	sb.set_content_margin_all(18)
	journal.add_theme_stylebox_override("panel", sb)
	journal.set_anchors_preset(Control.PRESET_CENTER)
	journal.position = Vector2(-560, -400)
	journal.custom_minimum_size = Vector2(1120, 800)
	journal.visible = false
	layer.add_child(journal)
	var jv := VBoxContainer.new()
	journal.add_child(jv)
	jv.add_child(U.label("JOURNAL (placeholder page)", 22, Color(0.15, 0.12, 0.1)))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	jv.add_child(scroll)
	journal_grid = GridContainer.new()
	journal_grid.columns = 4
	journal_grid.add_theme_constant_override("h_separation", 14)
	journal_grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(journal_grid)


func _rebuild_journal() -> void:
	for c in journal_grid.get_children():
		c.queue_free()
	if photos.is_empty():
		journal_grid.add_child(U.label("No photos yet.", 16, Color(0.2, 0.18, 0.15)))
		return
	for p in photos:
		var cell := VBoxContainer.new()
		var tr := TextureRect.new()
		tr.texture = p["texture"]
		tr.custom_minimum_size = Vector2(255, 170)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cell.add_child(tr)
		var l := U.label("#%d\n%s" % [p["index"], p["text"]], 13, Color(0.15, 0.12, 0.1))
		l.custom_minimum_size.x = 255
		cell.add_child(l)
		journal_grid.add_child(cell)


func _frame_rect() -> Rect2:
	var S := overlay.size
	var fh := S.y * FRAME_FRACTION
	var fw := fh * 1.5
	return Rect2((S - Vector2(fw, fh)) * 0.5, Vector2(fw, fh))


func _draw_overlay() -> void:
	var S := overlay.size
	var font := overlay.get_theme_default_font()
	if raise_t > 0.01:
		_draw_viewfinder(S, font)
	if not wound:
		_draw_wind_bar(S, font)


## Winding bar with the quick time event zone, drawn over everything while the film isn't wound.
func _draw_wind_bar(S: Vector2, font: Font) -> void:
	var bw := 300.0
	var bp := Vector2(S.x * 0.5 - bw * 0.5, S.y * 0.5 + 140)
	overlay.draw_rect(Rect2(bp - Vector2(6, 30), Vector2(bw + 12, 46)), Color(0, 0, 0, 0.5))
	overlay.draw_rect(Rect2(bp, Vector2(bw, 12)), Color(1, 1, 1, 0.15))
	var zone_col := Color(0.5, 0.9, 0.5, 0.55)
	if qte_state == "missed":
		zone_col = Color(0.9, 0.3, 0.25, 0.4)
	elif qte_state == "hit":
		zone_col = Color(0.5, 1.0, 0.5, 0.9)
	overlay.draw_rect(Rect2(bp + Vector2(bw * qte_start, -3), Vector2(bw * qte_w(), 18)), zone_col)
	overlay.draw_rect(Rect2(bp, Vector2(bw * wind_progress, 12)), Color(0.95, 0.85, 0.55))
	var msg := "press SPACE to wind"
	if winding:
		msg = "SPACE in the green = faster"
	if qte_state == "hit":
		msg = "faster!"
	elif qte_state == "missed":
		msg = "jammed: winding slower"
	overlay.draw_string(font, bp + Vector2(0, -10), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.8))


func _draw_viewfinder(S: Vector2, font: Font) -> void:
	var a := raise_t
	var r := _frame_rect()
	var col := Color(0, 0, 0, a)
	overlay.draw_rect(Rect2(0, 0, S.x, r.position.y), col)
	overlay.draw_rect(Rect2(0, r.end.y, S.x, S.y - r.end.y), col)
	overlay.draw_rect(Rect2(0, r.position.y, r.position.x, r.size.y), col)
	overlay.draw_rect(Rect2(r.end.x, r.position.y, S.x - r.end.x, r.size.y), col)
	overlay.draw_rect(r, Color(1, 1, 1, 0.2 * a), false, 2.0)
	# focus distance scale, log 0.8 m .. 40 m
	var box := Rect2(r.position.x + r.size.x * 0.2, r.end.y + 14, r.size.x * 0.6, 22)
	var to_x := func(d: float) -> float:
		return box.position.x + box.size.x * clampf(log(d / 0.8) / log(40.0 / 0.8), 0.0, 1.0)
	overlay.draw_rect(box, Color(1, 1, 1, 0.08 * a))
	for d in [1.0, 2.0, 3.0, 5.0, 10.0, 20.0]:
		var x: float = to_x.call(d)
		overlay.draw_line(Vector2(x, box.position.y), Vector2(x, box.position.y + 6), Color(1, 1, 1, 0.6 * a), 1.0)
		overlay.draw_string(font, Vector2(x - 6, box.end.y - 1), str(int(d)), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.6 * a))
	var fx: float = to_x.call(focus_distance)
	overlay.draw_line(Vector2(fx, box.position.y - 4), Vector2(fx, box.end.y + 4), Color(1, 0.5, 0.2, a), 2.0)
	overlay.draw_string(font, Vector2(box.end.x + 10, box.end.y - 4), "%.1f m" % focus_distance, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 0.9, 0.6, a))
	overlay.draw_string(font, Vector2(r.position.x, r.end.y + 34), "%02d left%s" % [film_left, "" if wound else "  ·  NOT WOUND"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.95, 0.85, 0.55, a))
	overlay.draw_string(font, Vector2(r.end.x - 120, r.end.y + 34), "%.1f s" % raise_clock, HORIZONTAL_ALIGNMENT_RIGHT, 120, 18, Color(0.95, 0.85, 0.55, a))


# ---------------------------------------------------------------- input and update

func _apply_preset(i: int) -> void:
	preset = i
	_show_result("Preset %s" % PRESETS[i - 1]["name"])


func _show_result(t: String) -> void:
	last_result = t
	result_label.text = t


func _sfx(key: String, db := 0.0, pitch := 1.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = sounds[key]
	p.volume_db = db
	p.pitch_scale = pitch
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rig.look(event.relative)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE:
				U.back_to_menu(get_tree())
			KEY_F1:
				help.visible = not help.visible
			KEY_1, KEY_2, KEY_3:
				# same keys and states as the movement toy (movement/bar_states)
				state = STATES[event.physical_keycode - KEY_1]
				fear = 1.0 if state == "afraid" else 0.0
				_show_result(state.to_upper())
			KEY_P:
				_apply_preset(preset % PRESETS.size() + 1)
	elif event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			_shoot()
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_turn_focus(1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_turn_focus(-1)


func _turn_focus(dir: int) -> void:
	if raise_t < 0.5:
		return
	var step: float = PRESETS[preset - 1]["focus_step"]
	focus_distance = clampf(focus_distance * (1.0 + step * dir), 0.8, 40.0)
	_sfx("tick", -14.0, 1.0 + randf() * 0.2)


## Same tremor + jolt formula as the movement toy, so photos are hard to take when afraid.
func _apply_shake(dt: float) -> void:
	_shake_t += dt
	var t := _shake_t
	var shake: float = STATE_SHAKE[state]
	var amp := shake * 0.012 * (1.0 + (VIEWFINDER_SHAKE_MULT - 1.0) * raise_t)
	var tremor := Vector2(sin(t * 7.3) + 0.6 * sin(t * 13.1 + 1.0) + 0.3 * sin(t * 23.7),
		sin(t * 6.1 + 2.0) + 0.6 * sin(t * 11.9) + 0.3 * sin(t * 19.3 + 0.5)) * amp
	_next_jolt -= dt
	if _next_jolt <= 0.0:
		_next_jolt = randf_range(0.3, 1.2)
		if randf() < shake:
			_jolt += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * amp * 3.0
	_jolt = _jolt.lerp(Vector2.ZERO, 1.0 - exp(-6.0 * dt))
	var s := tremor + _jolt
	rig.extra_rot = Vector3(rad_to_deg(s.y), rad_to_deg(s.x), 0.0)


func _process(dt: float) -> void:
	var want := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if want and raise_t == 0.0:
		raise_clock = 0.0
	raise_t = move_toward(raise_t, 1.0 if want else 0.0, dt * RAISE_SPEED)
	if raise_t > 0.0:
		raise_clock += dt
	var e := raise_t * raise_t * (3.0 - 2.0 * raise_t)
	_apply_shake(dt)
	rig.fov_override = VIEWFINDER_FOV
	rig.fov_blend = e
	rig.sens_mult = lerpf(1.0, VIEWFINDER_FOV / rig.base_fov, e)
	rig.move_mult = lerpf(1.0, 0.45, e)

	# live focus blur through the viewfinder
	attrs.dof_blur_far_enabled = raise_t > 0.05
	attrs.dof_blur_near_enabled = raise_t > 0.05
	attrs.dof_blur_far_distance = focus_distance * SHARP_FAR
	attrs.dof_blur_far_transition = maxf(0.4, focus_distance * 0.3)
	attrs.dof_blur_near_distance = maxf(0.1, focus_distance * SHARP_NEAR)
	attrs.dof_blur_near_transition = maxf(0.15, focus_distance * 0.2)
	attrs.dof_blur_amount = 0.2 * e
	rig.camera.attributes = attrs

	# winding, like Gears of War's active reload (Stav, 2026-12-08):
	# tap Space once and the bar fills on its own; tap again inside the green zone to
	# finish faster; tap outside it and the film jams, so the rest winds slower.
	var space_down := Input.is_physical_key_pressed(KEY_SPACE)
	var tapped := space_down and not _space_was_down
	_space_was_down = space_down
	# Stav: "make it more erratic ... difficult under duress, also when afraid it should be even harder".
	# The bar surges and stalls unevenly; afraid = rougher, with hitches, a narrower zone that drifts.
	if not wound and winding and qte_state == "":
		qte_start = clampf(qte_base + sin(_wind_t * 3.1) * ZONE_DRIFT_AFRAID * fear, ZONE_MIN, ZONE_MAX_END - qte_w())
	if not wound and tapped:
		if not winding:
			winding = true
			_wind_t = 0.0
			_sfx("tick", -8.0, 0.8)
		elif qte_state == "":
			var in_zone := wind_progress >= qte_start and wind_progress <= qte_start + qte_w()
			qte_state = "hit" if in_zone else "missed"
			_sfx("tick", -4.0, 1.6 if in_zone else 0.5)
	if not wound and winding:
		_wind_t += dt
		var wt: float = PRESETS[preset - 1]["wind_time"]
		if qte_state == "hit":
			wt /= QTE_BOOST
		elif qte_state == "missed":
			wt /= JAM_SLOW
		# erratic speed: smooth noise surges and stalls
		var amp := lerpf(ERRATIC_CALM, ERRATIC_AFRAID, fear)
		var freq := lerpf(2.5, 5.0, fear)
		var n := clampf(_wind_noise.get_noise_1d(_wind_t * freq) * 2.0, -1.0, 1.0)
		var mult := maxf(0.25, 1.0 + n * amp)   # never fully stops except in a hitch
		# afraid: sudden hitches where the lever catches
		if _hitch > 0.0:
			_hitch -= dt
			mult = 0.0
		elif fear > 0.0 and randf() < HITCH_RATE_AFRAID * fear * dt:
			_hitch = randf_range(0.15, 0.4)
			_sfx("dry", -12.0, 0.7)
		wind_progress = minf(1.0, wind_progress + dt / wt * mult)
		var ticks := int(wind_progress * 4.0)
		if ticks > _wind_ticks:
			_wind_ticks = ticks
			_sfx("tick", -10.0, 0.7)
		if wind_progress >= 1.0:
			wound = true
			winding = false
			_sfx("advance", -8.0)

	journal.visible = Input.is_physical_key_pressed(KEY_TAB)
	status.visible = raise_t < 0.1          # the viewfinder strip shows film and winding instead
	help.modulate.a = 1.0 - raise_t
	status.text = "%s%s   ·   film left %d   ·   %s\n%s" % [
		PRESETS[preset - 1]["name"], "   ·   " + state.to_upper(), film_left,
		"wound" if wound else ("winding..." if winding else "NOT WOUND (press Space)"), last_cost]
	overlay.queue_redraw()


# ---------------------------------------------------------------- shooting

func _shoot() -> void:
	if busy or raise_t < 0.9:
		return
	if film_left <= 0:
		_sfx("dry", -4.0)
		_show_result("Out of film.")
		return
	if not wound:
		_sfx("dry", -8.0)
		return
	busy = true
	var cost := raise_clock
	film_left -= 1
	wound = false
	wind_progress = 0.0
	_wind_ticks = 0
	qte_state = ""
	winding = false
	qte_base = randf_range(ZONE_MIN, ZONE_MAX_END - QTE_WIDTH)
	qte_start = qte_base
	_hitch = 0.0
	_wind_noise.seed = randi()
	capture_cam.global_transform = rig.camera.global_transform
	var fv := deg_to_rad(rig.camera.fov)
	capture_cam.fov = rad_to_deg(2.0 * atan(FRAME_FRACTION * tan(fv * 0.5)))
	capture_cam.attributes = attrs
	_sfx("shutter", -3.0)
	capture_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var img := capture_vp.get_texture().get_image()
	var lines := _judge()
	var seen: bool = guard.can_see(rig.camera.global_position, get_world_3d().direct_space_state, [rig.get_rid()])
	var forbidden_in_frame: PackedStringArray = []
	for r in lines:
		if r["forbidden"]:
			forbidden_in_frame.append(r["label"])
	var text := ""
	for r in lines:
		text += "%s: %d%% in frame, %s%s\n" % [r["label"], r["in_frame"], "in focus" if r["sharp"] else "out of focus", "  (forbidden)" if r["forbidden"] else ""]
	if lines.is_empty():
		text = "Nothing in frame.\n"
	if seen:
		if forbidden_in_frame.is_empty():
			text += "The soldier saw you take a photo.\n"
		else:
			text += "SEEN by the soldier photographing: %s\n" % ", ".join(forbidden_in_frame)
			guard.look_at_target(rig, 3.0)
			guard.alert = 1.0
			_sfx("alert", -6.0)
	text += _after_photo(lines)
	var index := photos.size() + 1
	photos.append({"index": index, "texture": ImageTexture.create_from_image(img) if img else null, "text": text.strip_edges()})
	_rebuild_journal()
	last_cost = "Last photo took %.1f s from raising the camera to the shutter." % cost
	_show_result("Photo #%d\n%s" % [index, text])
	busy = false


## Hooks for toys that extend this one.
func _extra_room() -> void:
	pass


func _after_photo(_lines: Array) -> String:
	return ""


## What's in frame, how much of it, and whether it's in focus. Facts only, no score.
func _judge() -> Array:
	var out: Array = []
	var frame := Rect2(Vector2.ZERO, Vector2(CAPTURE_SIZE))
	var space := get_world_3d().direct_space_state
	var cam_pos := capture_cam.global_position
	for s in subjects:
		var aabb: AABB = s.get_meta("aabb")
		var xf: Transform3D = s.global_transform
		var minp := Vector2(INF, INF)
		var maxp := Vector2(-INF, -INF)
		var any_front := false
		for i in 8:
			var c := xf * aabb.get_endpoint(i)
			if capture_cam.is_position_behind(c):
				continue
			any_front = true
			var p := capture_cam.unproject_position(c)
			minp = minp.min(p)
			maxp = maxp.max(p)
		if not any_front:
			continue
		var rect := Rect2(minp, maxp - minp)
		if rect.get_area() <= 0.01:
			continue
		var in_frame := rect.intersection(frame).get_area() / rect.get_area()
		if in_frame < 0.05:
			continue
		var center := xf * aabb.get_center()
		var q := PhysicsRayQueryParameters3D.create(cam_pos, center)
		var ex: Array[RID] = [rig.get_rid()]
		q.exclude = ex
		var hit := space.intersect_ray(q)
		var bodies: Array = s.get_meta("bodies")
		var hidden := not hit.is_empty() and not bodies.has(hit["collider"]) and cam_pos.distance_to(hit["position"]) < cam_pos.distance_to(center) - 0.1
		if hidden:
			continue
		var d := cam_pos.distance_to(center)
		var sharp := d >= focus_distance * SHARP_NEAR and d <= focus_distance * SHARP_FAR
		out.append({"label": s.get_meta("label"), "forbidden": s.get_meta("forbidden"), "in_frame": int(round(in_frame * 100.0)), "sharp": sharp})
	return out
