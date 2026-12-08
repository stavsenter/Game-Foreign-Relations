## CAUTIOUS LEAN / PEEK
## Q/E lean around a door frame (the head moves, the body stays hidden), Alt for careful steps,
## right mouse to stare. The Watcher in the north room sweeps toward the doorway: if it sees your
## body you're spotted fast; if it only catches your head it takes longer. Footsteps make noise.
extends "res://toys/_archive/movement/_shared/mv_player_base.gd"

@export var walk_speed := 2.6
@export var careful_speed := 1.1
@export var lean_distance := 0.45
@export var lean_roll_deg := 12.0
@export var lean_speed := 9.0
@export var focus_fov := 50.0

var hold_to_lean := true
var careful_toggle := false
var lean := 0.0          ## -1..1 input
var lean_amount := 0.0   ## smoothed, metres
var noise := 0.0
var awareness := 0.0
var spotted_t := 0.0
var bob := 0.0
var watcher: Node3D

func _toy_ready() -> void:
	toy_title = "Cautious lean / peek"
	toy_help = "Q / E lean · Alt careful steps (Z toggles)\nRight mouse stare · T hold/toggle lean\nPeek through the north doorway.\nDon't let the Watcher see your body."
	watcher = get_tree().get_first_node_in_group("mv_watcher")

func _toy_input(event: InputEvent) -> void:
	if C.key_pressed(event, KEY_T):
		hold_to_lean = not hold_to_lean
		lean = 0.0
		hud.message("Lean: " + ("hold" if hold_to_lean else "toggle"), 1.5)
	elif C.key_pressed(event, KEY_Z):
		careful_toggle = not careful_toggle
		hud.message("Careful steps " + ("on" if careful_toggle else "off"), 1.5)
	elif not hold_to_lean:
		if event.is_action_pressed("mv_lean_left"):
			lean = 0.0 if lean < 0.0 else -1.0
		elif event.is_action_pressed("mv_lean_right"):
			lean = 0.0 if lean > 0.0 else 1.0

func _careful() -> bool:
	return careful_toggle != Input.is_action_pressed("mv_slow")

func _toy_physics(delta: float) -> void:
	if hold_to_lean:
		lean = Input.get_axis("mv_lean_left", "mv_lean_right")
	var speed := careful_speed if _careful() else walk_speed
	speed *= 1.0 - 0.55 * abs(lean_amount) / lean_distance
	drive(wish_dir() * speed, 10.0, delta)
	if track_steps(0.55 if _careful() else 0.75, delta):
		var loud := 0.15 if _careful() else 0.6
		noise = min(1.0, noise + loud)
		steps.step(0.3 if _careful() else 0.85, 1.1 if _careful() else 1.0)
	noise = move_toward(noise, 0.0, delta * 0.5)
	_update_watcher(delta)

## Lean target clamped by a ray so the head never pokes through a wall.
func _lean_target() -> float:
	var want := lean * lean_distance
	if is_zero_approx(want):
		return 0.0
	var origin := global_position + Vector3(0, eye_height, 0)
	var side := global_transform.basis.x * signf(want)
	var q := PhysicsRayQueryParameters3D.create(origin, origin + side * (absf(want) + 0.2))
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return want
	var free_dist: float = max(0.0, origin.distance_to(hit["position"]) - 0.2)
	return signf(want) * minf(absf(want), free_dist)

func _toy_process(delta: float) -> void:
	lean_amount = damp(lean_amount, _lean_target(), lean_speed, delta)
	var k := lean_amount / lean_distance
	head.position = Vector3(lean_amount, eye_height - abs(k) * 0.06, 0)
	var ratio: float = clamp(hspeed() / walk_speed, 0.0, 1.0)
	bob += delta * hspeed() * 4.0
	var y := sin(bob) * 0.025 * ratio
	camera.position = Vector3(cos(bob * 0.5) * 0.015 * ratio, y, 0)
	camera.rotation.z = -k * deg_to_rad(lean_roll_deg)
	var focusing := Input.is_action_pressed("mv_focus")
	camera.fov = damp(camera.fov, focus_fov if focusing else base_fov, 8.0, delta)

	var aware_col := Color(0.9, 0.2, 0.15) if awareness > 0.6 else U.INK
	hud.set_bar("noise", noise, true, U.DIM)
	hud.set_bar("seen", awareness, true, aware_col)
	hud.set_vignette(0.2 + awareness * 0.6, Color(0.25, 0, 0).lerp(Color.BLACK, 1.0 - awareness))
	hud.set_stats("lean %+.2f m · %s\n%s\nspeed %.1f m/s" % [lean_amount, "hold" if hold_to_lean else "toggle",
		"careful" if _careful() else "walking", hspeed()])

func _update_watcher(delta: float) -> void:
	if watcher == null:
		return
	var ex: Array[RID] = [get_rid()]
	var pts := player_points()
	var head_seen: bool = watcher.sees(pts[0], ex)
	var body_seen: bool = watcher.sees(pts[1], ex) or watcher.sees(pts[2], ex)
	var gain := 0.0
	if body_seen:
		gain = 1.4
	elif head_seen:
		gain = 0.3
	var dist := global_position.distance_to(watcher.global_position)
	if dist < 12.0:
		gain += noise * 0.5 * (1.0 - dist / 12.0)
	if spotted_t > 0.0:
		spotted_t -= delta
		if spotted_t <= 0.0:
			awareness = 0.0
	elif gain > 0.0:
		awareness = min(1.0, awareness + gain * delta)
		if awareness >= 1.0:
			spotted_t = 2.5
			hud.message("IT SAW YOU", 2.5)
	else:
		awareness = max(0.0, awareness - 0.2 * delta)
	watcher.alert = awareness
	watcher.focus = global_position
