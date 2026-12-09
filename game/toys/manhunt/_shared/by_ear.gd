## Manhunt BY EAR: toy B's streets (all its hiding, doors and houses kept, Stav 2026-12-09) plus
## Stav's answers from the "Improve the manhunt" thread, 2026-12-09:
##  1. The manhunt isn't scary or tense enough.
##  2. The fear comes from NOT KNOWING WHERE THE HUNTERS ARE.
##  3. You know they're near by SOUND: boots, radios, dogs.
##  4. CLOSE sounds are clear (you can pinpoint them), FAR sounds are a BLUR (only a warning).
##  5. DOGS TRACK YOUR SCENT TRAIL: they follow exactly where you walked; hide too long and they find you.
##  6. The trail CAN'T BE BROKEN: you can only outpace the dogs.
##  7. The goal is ANY WAY OUT of the area: several exits, pick one by ear, away from the hunt.
##  8. The exits stay OPEN; the hunt between you and them is the danger.
##  9. A hunter who SPOTS you WHISTLES, and EVERY hunter and dog converges on you.
## 10. Hiding: everything as in toy B; the dogs are added on top.
## Every number, sound and line of text is a placeholder for tuning.
extends "res://toys/manhunt/_shared/street.gd"

const Sounds := preload("res://toys/manhunt/_shared/hunt_sounds.gd")

## Exits: gaps at the ends of the streets, on three sides away from the start (placeholder layout).
const EXITS := [Vector3(43.6, 0, 18), Vector3(18, 0, 43.6), Vector3(-8.2, 0, 30), Vector3(30, 0, -8.2)]
const NEAR := 12.0            # closer than this a sound is clear; further it blurs (answer 4)
const BLUR_MAX := 26.0        # how far a far sound can seem to drift from where it really is
const CRUMB_STEP := 1.0       # scent: one crumb per metre you move (answer 5)
const DOG_TRACK := 3.2        # on the trail: faster than your walk (2.6), slower than your run (4.4) (answer 6)
const DOG_RUSH := 4.1         # after a whistle the dogs race up your trail (answer 9)
const DOG_FIND := 2.5         # a dog this close at the end of your trail has found you
const WHISTLE_CD := 5.0

# Variant switches.
var dog_count := 1
var dog_release := [10.0, 25.0, 40.0]   # seconds after the start each dog is put on your trail
var torches := true                     # hunters carry torches at night (a light you can see)
var show_labels := false                # gray-box labels over hunters (off: you hear them, not read them)
var fog_scale := 1.0

var crumbs: Array = []                   # your scent trail, oldest first
var dogs: Array = []                     # {body, i, state, t, release, emitter, bark_t, pant_t, last_bark}
var emitters := {}                       # body -> {player, offset, goal, retarget, step_d, last, radio_t}
var whistle_cd := 0.0
var found_spot := -1                     # a dog found you hiding here; a hunter who gets here pulls you out
var t_run := 0.0
var _boots: Array = []
var _radios: Array = []
var _barks: Array = []
var _pant: AudioStreamWAV
var _whistle: AudioStreamWAV
var _exited := false


func _ready() -> void:
	for k in 6:
		_boots.append(Sounds.boot(100 + k))
	for k in 5:
		_radios.append(Sounds.radio(200 + k))
	for k in 4:
		_barks.append(Sounds.bark(300 + k))
	_pant = Sounds.pant(400)
	_whistle = Sounds.whistle()
	super._ready()
	crumbs.append(player.global_position)
	for e in EXITS:
		_marker(e + Vector3(0, 1.2, 0), Vector3(1.4, 2.4, 1.4), Color(0.02, 0.02, 0.02), "WAY OUT")
	for h in hunters:
		_emitter(h.body)
	for k in dog_count:
		_spawn_dog(k)


func _help() -> void:
	help.text = "WASD · Shift run · C crouch · E hide / door / leave · N day/night · 1-3 hunter speed (%s) · R restart · Esc toy box   ·   listen: boots, radios, dogs · reach any WAY OUT" % PRESETS[preset].name


## Hunters lose their gray-box labels: you hear them before you know where they are.
func _body(pos: Vector3, col: Color, label: String) -> CharacterBody3D:
	var b := super._body(pos, col, label)
	if not show_labels and (label == "HUNTER"):
		for c in b.get_children():
			if c is Label3D:
				c.queue_free()
	return b


func _set_night(on: bool) -> void:
	super._set_night(on)
	if in_house:
		return
	env.fog_density *= fog_scale
	if not torches:
		for h in hunters:
			h.light.visible = false


# ---------- sound: clear up close, a blur far away ----------
func _emitter(body: Node3D) -> Dictionary:
	var a := AudioStreamPlayer3D.new()
	a.unit_size = 6.0
	a.max_distance = 75.0
	a.max_polyphony = 4
	a.attenuation_filter_cutoff_hz = 1400.0   # far sounds lose their edge (muffled)
	a.attenuation_filter_db = -30.0
	add_child(a)
	a.global_position = body.global_position
	var e := {"player": a, "offset": Vector3.ZERO, "goal": Vector3.ZERO, "retarget": 0.0,
		"step_d": 0.0, "last": body.global_position, "radio_t": rng.randf_range(3.0, 9.0)}
	emitters[body] = e
	return e


## Answer 4: within NEAR the sound sits exactly on the hunter and pans hard. Further away it
## drifts around his real spot and the panning flattens, so you only know "somewhere over there".
func _place_emitter(body: Node3D, dt: float) -> void:
	var e: Dictionary = emitters[body]
	var a: AudioStreamPlayer3D = e.player
	var d := body.global_position.distance_to(player.global_position)
	var blur: float = clamp((d - NEAR) / 30.0, 0.0, 1.0)
	e.retarget -= dt
	if e.retarget <= 0.0:
		e.retarget = rng.randf_range(2.0, 4.5)
		var ang := rng.randf() * TAU
		e.goal = Vector3(cos(ang), 0, sin(ang)) * BLUR_MAX * blur
	e.offset = e.offset.lerp(e.goal * (1.0 if blur > 0.0 else 0.0), clamp(dt * 0.6, 0.0, 1.0))
	if blur <= 0.0:
		e.offset = e.offset.lerp(Vector3.ZERO, clamp(dt * 4.0, 0.0, 1.0))
	a.global_position = body.global_position + Vector3(0, 1.2, 0) + e.offset
	a.panning_strength = lerp(1.0, 0.15, blur)


func _play(body: Node3D, stream: AudioStream, db := 0.0, pitch_v := 1.0) -> void:
	if not emitters.has(body):
		return
	var a: AudioStreamPlayer3D = emitters[body].player
	a.stream = stream
	a.volume_db = db
	a.pitch_scale = pitch_v
	a.play()


func _hunter_sounds(h: Dictionary, dt: float) -> void:
	var b: CharacterBody3D = h.body
	var e: Dictionary = emitters[b]
	var moved := Vector2(b.global_position.x - e.last.x, b.global_position.z - e.last.z).length()
	e.last = b.global_position
	e.step_d += moved
	var stride := 1.5 if h.state == "chase" else 0.85
	if e.step_d > stride:
		e.step_d = 0.0
		_play(b, _boots[rng.randi() % _boots.size()], 2.0 if h.state == "chase" else -2.0, rng.randf_range(0.9, 1.1))
	e.radio_t -= dt
	if e.radio_t <= 0.0:
		e.radio_t = rng.randf_range(4.0, 9.0) if h.state != "patrol" else rng.randf_range(8.0, 16.0)
		_play(b, _radios[rng.randi() % _radios.size()], 0.0, rng.randf_range(0.95, 1.05))


# ---------- the whistle: everyone converges (answer 9) ----------
func _hunter(h: Dictionary, dt: float, p: Vector3, cfg: Dictionary) -> void:
	var was: String = h.state
	super._hunter(h, dt, p, cfg)
	if in_house or not hunters.has(h):
		return
	if was != "chase" and h.state == "chase" and whistle_cd <= 0.0:
		_whistle_from(h, p)


func _whistle_from(h: Dictionary, p: Vector3) -> void:
	whistle_cd = WHISTLE_CD
	_play(h.body, _whistle, 6.0)
	for o in hunters:
		if o == h:
			continue
		o.state = "chase"
		o.last_seen = p
		o.t = 0.0
	for d in dogs:
		if d.state != "kennel":
			d.state = "rush"


# ---------- dogs on your scent trail (answers 5, 6) ----------
func _spawn_dog(k: int) -> void:
	var b := CharacterBody3D.new()
	b.collision_layer = 2
	b.collision_mask = 1
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.35, 0.6, 0.95)
	m.mesh = bm
	m.position.y = 0.3
	m.material_override = mat(Color(0.13, 0.11, 0.09))
	b.add_child(m)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.35, 0.6, 0.8)
	cs.shape = sh
	cs.position.y = 0.3
	b.add_child(cs)
	if show_labels:
		var lb := Label3D.new()
		lb.text = "DOG"
		lb.position.y = 1.0
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.modulate = Color(1, 1, 1, 0.55)
		b.add_child(lb)
	add_child(b)
	# The handler lets the dog go where your trail starts.
	b.global_position = crumbs[0] + Vector3(0, 0, -2.0)
	b.visible = false
	b.process_mode = Node.PROCESS_MODE_DISABLED
	var rel: float = dog_release[min(k, dog_release.size() - 1)]
	var d := {"body": b, "i": 0, "state": "kennel", "t": 0.0, "release": rel,
		"bark_t": 0.0, "pant_t": 0.0}
	dogs.append(d)
	_emitter(b)


func _record_scent(p: Vector3) -> void:
	if in_house:
		return
	if p.distance_to(crumbs[crumbs.size() - 1]) >= CRUMB_STEP:
		crumbs.append(p)


func _dog(d: Dictionary, dt: float, p: Vector3) -> void:
	var b: CharacterBody3D = d.body
	if d.state == "kennel":
		if t_run < d.release:
			return
		d.state = "track"
		b.visible = true
		b.process_mode = Node.PROCESS_MODE_INHERIT
		_play(b, _barks[0], 4.0)
		say("[Placeholder: far off, dogs. They've been given your scent.]")
	# Shortcut: if a later part of your trail is right here (you doubled back), skip ahead.
	var last: int = crumbs.size() - 1
	for j in range(min(last, d.i + 12), d.i, -1):
		if b.global_position.distance_to(crumbs[j]) < 1.4:
			d.i = j
			break
	var speed := DOG_RUSH if d.state == "rush" else DOG_TRACK
	var end_dist := b.global_position.distance_to(p)
	if d.i >= last and end_dist < DOG_FIND:
		_dog_found(d, p)
		var to := p - b.global_position
		b.rotation.y = atan2(-to.x, -to.z)
	else:
		if d.state == "found":
			d.state = "track"
		if _go(b, crumbs[d.i], speed) and d.i < last:
			d.i += 1
	# Voice: panting on the trail, barking when it's close or racing in.
	d.bark_t -= dt
	d.pant_t -= dt
	if d.state == "found" or d.state == "rush":
		if d.bark_t <= 0.0:
			d.bark_t = rng.randf_range(0.35, 0.7)
			_play(b, _barks[rng.randi() % _barks.size()], 6.0, rng.randf_range(0.95, 1.08))
	elif end_dist < 14.0:
		if d.bark_t <= 0.0:
			d.bark_t = rng.randf_range(1.2, 2.4)
			_play(b, _barks[rng.randi() % _barks.size()], 3.0, rng.randf_range(0.95, 1.08))
	elif d.bark_t <= 0.0 and d.pant_t <= 0.0:
		d.bark_t = rng.randf_range(3.0, 6.0)
		d.pant_t = 1.0
		_play(b, _barks[rng.randi() % _barks.size()] if rng.randf() < 0.6 else _pant, 2.0)


## A dog at the end of your trail: it bays, and the hunters come to it (answer 9). If you're hiding
## there, the spot is given away: the first hunter to reach it pulls you out (answer 5).
func _dog_found(d: Dictionary, p: Vector3) -> void:
	if d.state == "found":
		return
	d.state = "found"
	if hidden_in >= 0:
		found_spot = hidden_in
	say("[Placeholder: the dog has found you. It won't stop barking.]")
	for h in hunters:
		h.state = "chase"
		h.last_seen = p
		h.t = 0.0
	for o in dogs:
		if o != d and o.state == "track":
			o.state = "rush"


func _physics_process(dt: float) -> void:
	super._physics_process(dt)
	if paused or in_house:
		return
	t_run += dt
	whistle_cd -= dt
	var p := player.global_position
	_record_scent(p)
	for h in hunters:
		_hunter_sounds(h, dt)
		_place_emitter(h.body, dt)
	for d in dogs:
		_dog(d, dt, p)
		_place_emitter(d.body, dt)
	# Found while hiding: a hunter who reaches the spot drags you out.
	if found_spot >= 0:
		if hidden_in != found_spot:
			found_spot = -1
		else:
			var sp: Vector3 = spots[found_spot].pos
			for h in hunters:
				if h.body.global_position.distance_to(sp) < 1.8:
					found_spot = -1
					hidden_in = -1
					_caught(h)
					return
	if not _exited:
		for e in EXITS:
			if Vector2(p.x - e.x, p.z - e.z).length() < 1.6:
				_exited = true
				_exit_reached(e)
				return


## Answer 7: any exit gets you out of the area.
func _exit_reached(_e: Vector3) -> void:
	_end("OUT · placeholder: you got out of the area. The text would carry on from here.")


## Escaping a catch or leaving the house: the dogs stay on your trail (it can't be broken).
func _outcome(o: String, h: Dictionary) -> void:
	super._outcome(o, h)
	if o == "escape":
		# You got away, so the dogs lost ground, but they are still on your trail.
		var back: int = max(0, crumbs.size() - 1 - 30)
		for d in dogs:
			if d.state != "kennel":
				d.state = "track"
				d.i = back
				d.body.global_position = crumbs[back]
