## RUN: the 3D manhunt, the current best version of the manhunt toys so Stav can judge it in a run.
## It is toys/manhunt/b_hide_spots unchanged underneath (street.gd: hunters patrol, chase on sight
## and search; people point and call out; a follower tails and reports you; noise; crouch behind cars
## and bins; hide in recesses; doors into helpful, harmful or dangerous houses, the dangerous one a
## cat-and-mouse house with a slasher; no hiding in view; caught = a last-chance page).
## The run adds: the NPC thread's character candidates as the people (placeholder cast), the run's
## night/day, journal (Tab), murmur in its danger voice when someone calls out, the manhunt grade,
## a placeholder WAY ON marker that leads back to the text, and real run endings for the last chance.
## 2026-12-09: now the manhunt BY EAR (toys/manhunt/e_by_ear, Stav's answers in the "Improve the manhunt"
## thread): hunters heard not seen (boots, radios, dogs; clear close, a blur far), a dog on your scent
## trail, a whistle that pulls everyone in, and several open exits (any WAY OUT leads back to the text).
extends "res://toys/manhunt/_shared/by_ear.gd"

const EXIT: Vector3 = EXITS[0]   # kept for tools/tests/run_sim.gd; every WAY OUT works
const CAST := {"HUNTER": ["soldier_1_rifle", "soldier_2_guard"], "PERSON": ["npc_1_worker", "npc_2_gray_citizen"],
	"FOLLOWER": ["npc_2_gray_citizen"], "SLASHER": ["slasher_1_host"]}

var journal: JournalBoard
var _cast_i := {}
var _left := false
var _shout: AudioStreamPlayer
var _shout_rng := RandomNumberGenerator.new()


func _setup_variant() -> void:
	RunState.ensure_loaded()
	use_hide_spots = true
	night = RunState.is_night()
	LettersVoice.warm(1.0)


func _ready() -> void:
	super._ready()
	yaw = yaw_to(player.global_position, Vector3.ZERO)   # the toy spawns facing a wall; start looking up the street
	_shout = AudioStreamPlayer.new()
	_shout.volume_db = -7.0
	add_child(_shout)
	Mood.attach(self)
	journal = JournalBoard.attach(self)
	journal.capture_mouse_on_close = true
	say_broadcast("[PLACEHOLDER BROADCAST] The foreign reporter is missing. %d planes left at the airport." % RunState.flights_left())


func _help() -> void:
	help.text = "WASD · Shift run · C/Ctrl crouch · E hide / door / leave · Tab journal · Esc menu   (manhunt by ear: listen for boots, radios, dogs · reach any WAY OUT)"


## People are the NPC thread's candidates (placeholder cast) instead of grey capsules.
func _body(pos: Vector3, _col: Color, label: String) -> CharacterBody3D:
	var key := label.split(" ")[0]
	var ids: Array = CAST.get(key, ["npc_1_worker"])
	var i: int = _cast_i.get(key, 0)
	_cast_i[key] = i + 1
	var b := CharacterBody3D.new()
	b.position = pos
	b.collision_layer = 2
	b.collision_mask = 1
	var cs := CollisionShape3D.new()
	var sh := CapsuleShape3D.new()
	sh.radius = 0.3
	sh.height = 1.8
	cs.shape = sh
	cs.position.y = 0.9
	b.add_child(cs)
	var look := CharacterModel.make(ids[i % ids.size()])
	look.follow = b
	look.run_above = 2.6
	b.add_child(look)
	b.set_meta("look", look)
	add_child(b)
	return b


func _airport(_dt: float) -> void:
	pass   # planes follow the run's clock (RunState), not the toy's timer


## Any WAY OUT gets you through (Stav: any way out of the area).
func _exit_reached(_e: Vector3) -> void:
	_left = true
	RunState.advance(RunState.STREET_MINUTES)
	RunState.node = RunState.street_to if RunState.street_to != "" else "hub_a"
	_to_text()


## Someone sees you, points and calls out: their shout is the murmur in its danger voice (Stav).
func say(text: String) -> void:
	super.say(text)
	if text.contains("calls out") or text.contains("same man again"):
		_murmur("[PLACEHOLDER SHOUT] THERE HE IS")


func _murmur(line: String) -> void:
	var known := RunState.known_words()
	for i in line.length():
		var s := LettersVoice.sound(line, i, known, 1.0)
		if s:
			get_tree().create_timer(i / LettersVoice.CHARS_PER_SEC).timeout.connect(func():
				_shout.stream = s
				_shout.pitch_scale = LettersVoice.pitch(0.9, 1.0, _shout_rng)
				_shout.play())


func _caught(h: Dictionary) -> void:
	var look: CharacterModel = h.body.get_meta("look")
	if look:
		look.grab()
	paused = true
	await get_tree().create_timer(0.7).timeout
	super._caught(h)


func _outcome(o: String, h: Dictionary) -> void:
	var look: CharacterModel = h.body.get_meta("look")
	if look:
		look.release()
	match o:
		"escape":
			RunState.advance(15)
			super._outcome(o, h)
		"labor":
			RunState.node = "end_labor"
			_to_text()
		"killed":
			RunState.node = "end_death"
			_to_text()


func _to_text() -> void:
	paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/decisions/decision_screen.tscn")


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and not paused and not journal.visible:
		yaw -= e.relative.x * 0.0025
		pitch = clamp(pitch - e.relative.y * 0.0025, -1.3, 1.3)
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	match e.physical_keycode:
		KEY_TAB, KEY_J:
			journal.toggle()
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if journal.visible else Input.MOUSE_MODE_CAPTURED
		KEY_ESCAPE:
			if journal.visible:
				journal.toggle()
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				return
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn")
		KEY_E:
			if not paused and not journal.visible:
				_interact()
