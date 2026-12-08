## HEAD BOB / SWAY LEVELS
## Same body, five camera personalities. 1 Off (a rail camera), 2 Subtle, 3 Classic, 4 Heavy,
## 5 Dosed (the hallucinogen: drifting horizon, look lag, breathing FOV). V shows a held camera
## so you can see hand sway. Shift walks faster to stress the bob.
extends "res://toys/_archive/movement/_shared/mv_player_base.gd"

const LEVELS := [
	{"name": "1 Off", "y": 0.0, "x": 0.0, "roll": 0.0, "lag": 0.0, "strafe_tilt": 0.0, "drift": 0.0, "fov": 0.0, "idle": 0.0, "prop": 0.0},
	{"name": "2 Subtle", "y": 0.018, "x": 0.008, "roll": 0.0, "lag": 0.0, "strafe_tilt": 0.008, "drift": 0.0, "fov": 0.0, "idle": 0.003, "prop": 0.5},
	{"name": "3 Classic", "y": 0.045, "x": 0.03, "roll": 0.008, "lag": 0.0, "strafe_tilt": 0.02, "drift": 0.0, "fov": 0.0, "idle": 0.005, "prop": 1.0},
	{"name": "4 Heavy", "y": 0.075, "x": 0.05, "roll": 0.03, "lag": 14.0, "strafe_tilt": 0.04, "drift": 0.0, "fov": 0.0, "idle": 0.01, "prop": 1.6},
	{"name": "5 Dosed", "y": 0.055, "x": 0.06, "roll": 0.045, "lag": 4.5, "strafe_tilt": 0.05, "drift": 0.07, "fov": 7.0, "idle": 0.02, "prop": 2.2},
]

@export var level := 2
@export var walk_speed := 2.8
@export var fast_speed := 4.6

var shown_yaw := 0.0
var shown_pitch := 0.0
var bob := 0.0
var t := 0.0
var tilt := 0.0
var prop: Node3D
var prop_offset := Vector3.ZERO
var prop_rest := Vector3(0.24, -0.22, -0.5)

func _toy_ready() -> void:
	toy_title = "Head bob / sway levels"
	toy_help = "1 Off · 2 Subtle · 3 Classic · 4 Heavy · 5 Dosed\nV show/hide held camera · Shift walk faster"
	shown_yaw = yaw
	prop = Node3D.new()
	prop.position = prop_rest
	prop.scale = Vector3.ONE * 0.6
	prop_offset = prop_rest
	camera.add_child(prop)
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.16, 0.1, 0.07)
	body.mesh = bm
	body.material_override = C.flat(Color(0.12, 0.12, 0.13))
	prop.add_child(body)
	var lens := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.03
	cm.bottom_radius = 0.035
	cm.height = 0.06
	lens.mesh = cm
	lens.rotation_degrees.x = 90
	lens.position = Vector3(0.02, 0, -0.05)
	lens.material_override = C.flat(Color(0.05, 0.05, 0.05))
	prop.add_child(lens)

func _toy_input(event: InputEvent) -> void:
	for i in 5:
		if C.key_pressed(event, KEY_1 + i):
			level = i
			hud.message(LEVELS[i]["name"], 1.5)
	if C.key_pressed(event, KEY_V):
		prop.visible = not prop.visible

func _toy_reset() -> void:
	shown_yaw = yaw
	shown_pitch = 0.0

func _apply_look(delta: float) -> void:
	var lag: float = LEVELS[level]["lag"]
	if lag <= 0.0:
		shown_yaw = yaw
		shown_pitch = pitch
	else:
		shown_yaw = lerp_angle(shown_yaw, yaw, 1.0 - exp(-lag * delta))
		shown_pitch = damp(shown_pitch, pitch, lag, delta)
	rotation.y = shown_yaw
	head.rotation.x = shown_pitch

func _toy_physics(delta: float) -> void:
	var speed := fast_speed if Input.is_action_pressed("mv_sprint") else walk_speed
	drive(wish_dir() * speed, 11.0, delta)
	if track_steps(0.75, delta):
		steps.step(0.7, 1.0)

func _toy_process(delta: float) -> void:
	t += delta
	var L: Dictionary = LEVELS[level]
	var ratio: float = clamp(hspeed() / walk_speed, 0.0, 1.7)
	bob += delta * hspeed() * 4.2  # one full cycle = two steps of 0.75 m
	var y := sin(bob) * float(L["y"]) * ratio
	var x := cos(bob * 0.5) * float(L["x"]) * ratio
	var roll := sin(bob * 0.5) * float(L["roll"]) * ratio
	# idle breathing sway
	y += sin(t * 1.4) * float(L["idle"])
	x += sin(t * 0.7) * float(L["idle"]) * 0.5
	# strafe tilt: lean into sideways movement
	var local_v := global_transform.basis.inverse() * velocity
	tilt = damp(tilt, -local_v.x / walk_speed * float(L["strafe_tilt"]), 6.0, delta)
	# dosed drift: the horizon slowly wanders
	var drift: float = L["drift"]
	var drift_roll := (sin(t * 0.37) + sin(t * 0.61 + 2.0)) * 0.5 * drift
	var drift_pitch := sin(t * 0.29 + 1.0) * drift * 0.4
	camera.position = Vector3(x, y, 0)
	camera.rotation = Vector3(drift_pitch, sin(t * 0.23) * drift * 0.3, roll + tilt + drift_roll)
	camera.fov = base_fov + sin(t * 0.9) * float(L["fov"])

	# held camera lags behind the look and bobs a bit more than the head
	var k: float = L["prop"]
	var target := prop_rest + Vector3(-look_delta.x * 0.6, look_delta.y * 0.6, 0) * k
	target += Vector3(x * 0.6, y * 0.8, 0) * k
	prop_offset = damp_v(prop_offset, target, 10.0, delta)
	prop.position = prop_offset
	prop.rotation = Vector3(look_delta.y * 2.0 * k, look_delta.x * 2.0 * k, roll * k)

	hud.set_stats("%s\nspeed %.1f m/s" % [L["name"], hspeed()])
	hud.set_vignette(0.15 + drift * 4.0)
	hud.set_tint(Color(0.35, 0.1, 0.25, drift * 1.2 * (0.5 + 0.5 * sin(t * 0.8))))
