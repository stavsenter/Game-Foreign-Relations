## RUN SKELETON: the one 3D scene. A gray-box bar in first person.
## Talk to patrons (speech text over the 3D scene with babble blips, no voice acting),
## order a drink, leave by the door. Every action costs time; the manhunt can start here.
## Reuses the camera toys' first-person rig. Everything is a labeled gray box.
extends Node3D

const Rig := preload("res://toys/camera/_shared/fp_rig.gd")
const Sfx := preload("res://toys/camera/_shared/sfx.gd")
const GLYPHS := "ЖѮŦҨϞΞΨЊЂ§¤ʘФЩ"

var rig: CharacterBody3D
var _hud_clock: Label
var _hud_prompt: Label
var _hud_note: Label
var _journal: JournalOverlay
var _focus: Node = null
var _step_player: AudioStreamPlayer
var _blip: AudioStreamWAV
var _note_t := 0.0
var _bar: Dictionary


func _ready() -> void:
	RunState.ensure_loaded()
	_bar = RunState.data().bar
	_build_room()
	rig = Rig.new()
	add_child(rig)
	rig.teleport(Transform3D(Basis.IDENTITY, Vector3(0, 0, 3.6)))
	_step_player = AudioStreamPlayer.new()
	_step_player.stream = Sfx.step()
	_step_player.volume_db = -14.0
	add_child(_step_player)
	rig.footstep.connect(_on_step)
	_blip = _make_blip()
	_build_hud()
	Mood.attach(self)
	_journal = JournalOverlay.attach(self)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_step() -> void:
	_step_player.pitch_scale = randf_range(0.9, 1.1)
	_step_player.play()


# ---------------------------------------------------------------- room
func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	return m


func _box(size: Vector3, pos: Vector3, c: Color, solid := true) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.position = pos
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(c)
	b.add_child(mi)
	if solid:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		b.add_child(cs)
	add_child(b)
	return b


func _tag(parent: Node3D, text: String, y: float) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = Vector3(0, y, 0)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 32
	l.fixed_size = true
	l.pixel_size = 0.0006
	l.modulate = Color(1, 1, 1, 0.7)
	parent.add_child(l)
	return l


func _person(pos: Vector3, label: String, data: Dictionary) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.position = pos
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.3
	cm.height = 1.7
	mi.mesh = cm
	mi.position.y = 0.85
	mi.material_override = _mat(Color(0.45, 0.45, 0.47))
	b.add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := CapsuleShape3D.new()
	sh.radius = 0.3
	sh.height = 1.7
	cs.shape = sh
	cs.position.y = 0.85
	b.add_child(cs)
	_tag(b, label, 1.95)
	var speech := _tag(b, "", 2.3)
	speech.font_size = 40
	speech.fixed_size = true
	speech.pixel_size = 0.0007
	speech.no_depth_test = true
	speech.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	speech.modulate = Color(1, 0.97, 0.85)
	speech.outline_size = 12
	speech.width = 900
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.set_meta("speech", speech)
	var voice := AudioStreamPlayer3D.new()
	voice.position.y = 1.6
	b.add_child(voice)
	b.set_meta("voice", voice)
	b.set_meta("interact", data)
	add_child(b)
	return b


func _build_room() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.05, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.48, 0.44)
	env.ambient_light_energy = 0.6
	env.fog_enabled = true
	env.fog_light_color = Color(0.2, 0.19, 0.17)
	env.fog_density = 0.04
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	for p in [Vector3(-3, 2.6, 0), Vector3(3, 2.6, -1)]:
		var o := OmniLight3D.new()
		o.position = p
		o.omni_range = 8.0
		o.light_energy = 1.4
		o.light_color = Color(1.0, 0.85, 0.6)
		add_child(o)

	var g := Color(0.35, 0.34, 0.32)
	_box(Vector3(14, 0.2, 10), Vector3(0, -0.1, 0), Color(0.25, 0.24, 0.22))   # floor
	_box(Vector3(14, 0.2, 10), Vector3(0, 3.1, 0), Color(0.2, 0.2, 0.2))       # ceiling
	_box(Vector3(14, 3, 0.2), Vector3(0, 1.5, -5), g)
	_box(Vector3(14, 3, 0.2), Vector3(0, 1.5, 5), g)
	_box(Vector3(0.2, 3, 10), Vector3(-7, 1.5, 0), g)
	_box(Vector3(0.2, 3, 10), Vector3(7, 1.5, 0), g)
	var counter := _box(Vector3(6, 1.1, 0.8), Vector3(0, 0.55, -3.2), Color(0.3, 0.26, 0.22))
	_tag(counter, "COUNTER", 0.75)
	for t in [Vector3(-4, 0.4, 0), Vector3(4, 0.4, 0.5), Vector3(-1, 0.4, 1.5)]:
		_box(Vector3(1.2, 0.8, 1.2), t, Color(0.32, 0.29, 0.25))

	_person(Vector3(0, 0, -4.2), "BARTENDER", {"kind": "bartender"})
	var pats: Array = _bar.patrons
	var spots := [Vector3(-4, 0, 1.0), Vector3(4, 0, -0.5), Vector3(-1, 0, 2.5)]
	for i in pats.size():
		_person(spots[i], str(pats[i].name), {"kind": "patron", "i": i})

	var door := _box(Vector3(1.4, 2.4, 0.3), Vector3(0, 1.2, 4.9), Color(0.18, 0.16, 0.14))
	door.set_meta("interact", {"kind": "door"})
	_tag(door, "DOOR", 1.5)


# ---------------------------------------------------------------- HUD
func _build_hud() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 70
	add_child(cl)
	_hud_clock = _hud_label(cl, Vector2(24, 16), 18)
	_hud_prompt = _hud_label(cl, Vector2(440, 560), 22)
	_hud_prompt.size.x = 400
	_hud_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_note = _hud_label(cl, Vector2(24, 50), 20)
	_hud_note.add_theme_color_override("font_color", Color(0.9, 0.3, 0.25))
	var help := _hud_label(cl, Vector2(24, 920), 14)
	help.text = "WASD move · mouse look · E talk/use · Tab journal · Esc main menu   (gray-box placeholder bar)"
	var dot := ColorRect.new()
	dot.color = Color(1, 1, 1, 0.6)
	dot.size = Vector2(4, 4)
	dot.position = Vector2(638, 478)
	cl.add_child(dot)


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


# ---------------------------------------------------------------- loop
func _process(dt: float) -> void:
	_hud_clock.text = "RUN %d    %s" % [RunState.run, RunState.clock_text()]
	if RunState.just_declared:
		RunState.just_declared = false
		_note("[PLACEHOLDER BROADCAST] You have been declared missing.", 5.0)
	_note_t -= dt
	if _note_t <= 0.0:
		_hud_note.text = ""
	_focus = _look_target()
	_hud_prompt.text = _prompt_for(_focus) if not _journal.visible else ""


func _note(t: String, secs: float) -> void:
	_hud_note.text = t
	_note_t = secs


func _look_target() -> Node:
	var cam: Camera3D = rig.camera
	var from := cam.global_position
	var to := from - cam.global_transform.basis.z * 2.6
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = [rig.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit and hit.collider.has_meta("interact"):
		return hit.collider
	return null


func _prompt_for(n: Node) -> String:
	if n == null:
		return ""
	match n.get_meta("interact").kind:
		"door": return "E: leave the bar"
		"bartender": return "E: order a drink (%d min)" % _bar.drink_minutes
		_: return "E: talk (%d min)" % _bar.talk_minutes


func _use(n: Node) -> void:
	var d: Dictionary = n.get_meta("interact")
	match d.kind:
		"door":
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_tree().change_scene_to_file("res://scenes/decisions/decision_screen.tscn")
		"bartender":
			RunState.advance(int(_bar.drink_minutes))
			_say(n, str(_bar.bartender_line))
		"patron":
			var p: Dictionary = _bar.patrons[d.i]
			RunState.advance(int(_bar.talk_minutes))
			_say(n, str(p.line))
			if RunState.learn(str(p.get("learn", ""))):
				_note("Journal: " + RunState.knowledge_text(p.learn), 4.0)


## Speech text over the 3D scene, scrambled by how little the journal knows,
## revealed letter by letter with a babble blip per letter.
func _say(n: Node, line: String) -> void:
	var l: Label3D = n.get_meta("speech")
	var v: AudioStreamPlayer3D = n.get_meta("voice")
	var shown := _scramble(line, RunState.clarity(), line.hash())
	l.text = ""
	var tw := create_tween()
	for i in shown.length():
		tw.tween_callback(func():
			l.text = shown.substr(0, i + 1)
			if shown[i] != " " and i % 2 == 0:
				v.stream = _blip
				v.pitch_scale = randf_range(0.8, 1.3)
				v.play())
		tw.tween_interval(0.035)
	tw.tween_interval(3.0)
	tw.tween_callback(func(): l.text = "")


static func _scramble(line: String, clarity: float, seed_val: int) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var out := ""
	for ch in line:
		if ch == " " or rng.randf() < clarity:
			out += ch
		else:
			out += GLYPHS[rng.randi() % GLYPHS.length()]
	return out


func _make_blip() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.06)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var s := (1.0 if sin(TAU * 220.0 * t) > 0.0 else -1.0) * 0.25 * exp(-t * 40.0)
		data.encode_s16(i * 2, int(s * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rig.look(e.relative)
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	match e.physical_keycode:
		KEY_E:
			if _focus and not _journal.visible:
				_use(_focus)
		KEY_TAB, KEY_J:
			_journal.toggle()
			rig.input_enabled = not _journal.visible
		KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn")
