## CROUCH / HIDE
## Ctrl or C to crouch (T switches hold/toggle). Crouching is slow and quiet, gets you under the
## table and through the crawl vent. E near the locker on the west wall climbs in: you watch the
## room through the slits. The Watcher only notices you as much as you're exposed.
extends "res://toys/_archive/movement/_shared/mv_player_base.gd"

@export var walk_speed := 2.6
@export var crouch_speed := 1.15
@export var crouch_eye := 0.85
@export var stand_height := 1.75
@export var crouch_height := 0.95
@export var crouch_rate := 7.0

var hold_to_crouch := true
var crouch_toggled := false
var crouching := false
var crouch_blend := 0.0
var in_locker := false
var locker: Node3D
var locker_yaw := 0.0
var exposure := 1.0
var awareness := 0.0
var spotted_t := 0.0
var bob := 0.0
var shape: CapsuleShape3D
var col: CollisionShape3D
var watcher: Node3D
var zones: Array[Node] = []

func _toy_ready() -> void:
	toy_title = "Crouch / hide"
	toy_help = "Ctrl or C crouch · T hold/toggle\nE / F use locker (west wall)\nHide under the table, crawl the vent,\nwatch the Watcher from the dark."
	col = $Collision
	shape = col.shape
	watcher = get_tree().get_first_node_in_group("mv_watcher")
	locker = get_tree().get_first_node_in_group("mv_locker")
	zones = get_tree().get_nodes_in_group("mv_hide_zone")

func _toy_input(event: InputEvent) -> void:
	if C.key_pressed(event, KEY_T):
		hold_to_crouch = not hold_to_crouch
		crouch_toggled = false
		hud.message("Crouch: " + ("hold" if hold_to_crouch else "toggle"), 1.5)
	elif event.is_action_pressed("mv_crouch") and not hold_to_crouch:
		crouch_toggled = not crouch_toggled
	elif event.is_action_pressed("mv_interact"):
		_try_locker()

func _toy_reset() -> void:
	if in_locker:
		_exit_locker()

# --- crouch -----------------------------------------------------------------

func _wants_crouch() -> bool:
	return Input.is_action_pressed("mv_crouch") if hold_to_crouch else crouch_toggled

func _can_stand() -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = shape.radius - 0.02
	cap.height = stand_height
	q.shape = cap
	q.transform = Transform3D(Basis(), global_position + Vector3(0, stand_height / 2.0 + 0.02, 0))
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

func _set_height(h: float) -> void:
	shape.height = h
	col.position.y = h / 2.0

func _toy_physics(delta: float) -> void:
	if in_locker:
		_update_watcher(delta)
		return
	var want := _wants_crouch()
	if want:
		crouching = true
	elif crouching and _can_stand():
		crouching = false
	_set_height(crouch_height if crouching else stand_height)
	var speed := crouch_speed if crouching else walk_speed
	drive(wish_dir() * speed, 10.0, delta)
	if track_steps(0.5 if crouching else 0.75, delta):
		steps.step(0.3 if crouching else 0.8, 1.15 if crouching else 1.0)
	_update_watcher(delta)

func _toy_process(delta: float) -> void:
	if in_locker:
		head.position = Vector3(0, eye_height, 0)
		camera.position = Vector3(0, sin(Time.get_ticks_msec() / 1000.0 * 1.3) * 0.004, 0)
		camera.rotation = Vector3.ZERO
	else:
		crouch_blend = damp(crouch_blend, 1.0 if crouching else 0.0, crouch_rate, delta)
		head.position = Vector3(0, lerpf(eye_height, crouch_eye, crouch_blend), 0)
		var ratio: float = clamp(hspeed() / walk_speed, 0.0, 1.0)
		bob += delta * hspeed() * (5.5 if crouching else 4.2)
		camera.position = Vector3(cos(bob * 0.5) * 0.02 * ratio, sin(bob) * 0.03 * ratio, 0)
		camera.rotation = Vector3(0, 0, sin(bob * 0.5) * 0.01 * ratio * (2.0 if crouching else 1.0))
	camera.fov = damp(camera.fov, base_fov - 6.0 * crouch_blend, 6.0, delta)

	var where := _hide_label()
	hud.set_bar("exposed", exposure, true, U.INK)
	hud.set_bar("seen", awareness, true, Color(0.9, 0.2, 0.15) if awareness > 0.6 else U.DIM)
	hud.set_vignette(0.2 + 0.35 * (1.0 - exposure) + 0.4 * awareness)
	hud.set_stats("%s · %s\n%s\nspeed %.1f m/s" % ["crouched" if crouching else "standing",
		"hold" if hold_to_crouch else "toggle", where, hspeed()])

# --- hiding -----------------------------------------------------------------

func _hide_label() -> String:
	if in_locker:
		return "in the locker"
	for z in zones:
		var a := z as Area3D
		if a.overlaps_body(self):
			if a.get_meta("needs_crouch") and not crouching:
				continue
			return a.name.to_snake_case().replace("_", " ")
	return "in the open"

func _exposure() -> float:
	if in_locker:
		return 0.05
	var e := 0.55 if crouching else 1.0
	for z in zones:
		var a := z as Area3D
		if a.overlaps_body(self):
			if a.get_meta("needs_crouch") and not crouching:
				continue
			e = min(e, float(a.get_meta("visibility")))
	return e

func _update_watcher(delta: float) -> void:
	exposure = damp(exposure, _exposure(), 6.0, delta)
	if watcher == null:
		return
	var ex: Array[RID] = [get_rid()]
	var seen_parts := 0
	for p in player_points():
		if watcher.sees(p, ex):
			seen_parts += 1
	var gain := seen_parts / 3.0 * 1.6 * exposure
	if spotted_t > 0.0:
		spotted_t -= delta
		if spotted_t <= 0.0:
			awareness = 0.0
	elif gain > 0.01:
		awareness = min(1.0, awareness + gain * delta)
		if awareness >= 1.0:
			spotted_t = 2.5
			hud.message("IT SAW YOU", 2.5)
	else:
		awareness = max(0.0, awareness - 0.2 * delta)
	watcher.alert = awareness
	watcher.focus = global_position

func _try_locker() -> void:
	if locker == null:
		return
	if in_locker:
		_exit_locker()
		return
	var front: Vector3 = locker.get_meta("front")
	if global_position.distance_to(front) < 1.6:
		in_locker = true
		crouching = false
		crouch_blend = 0.0
		_set_height(stand_height)
		col.disabled = true
		velocity = Vector3.ZERO
		global_position = locker.get_meta("inside")
		locker_yaw = locker.get_meta("yaw")
		yaw = locker_yaw
		pitch = 0.0
		steps.step(0.6, 0.6, 0.5)
	else:
		hud.message("Nothing to use here", 1.0)

func _exit_locker() -> void:
	in_locker = false
	col.disabled = false
	global_position = locker.get_meta("front")
	steps.step(0.6, 0.6, 0.5)

func _on_look(d: Vector2) -> void:
	super._on_look(d)
	if in_locker:
		yaw = clamp(wrapf(yaw - locker_yaw, -PI, PI), -0.6, 0.6) + locker_yaw
		pitch = clamp(pitch, -0.35, 0.35)
