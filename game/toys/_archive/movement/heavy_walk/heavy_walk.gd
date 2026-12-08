## HEAVY / INJURED WALK
## The reporter climbed out of a rolled car. Momentum, a limp on one leg, a body that turns late,
## and the occasional stumble. Keys 1-3 swap how badly hurt you are, so you can feel the range.
extends "res://toys/_archive/movement/_shared/mv_player_base.gd"

const LEVELS := [
	{"name": "Unhurt", "speed": 3.0, "accel": 12.0, "decel": 14.0, "limp": 0.0, "look_lag": 0.0, "stumble": 0.0},
	{"name": "Hurt", "speed": 2.3, "accel": 4.0, "decel": 6.0, "limp": 0.55, "look_lag": 11.0, "stumble": 0.04},
	{"name": "Badly hurt", "speed": 1.6, "accel": 2.2, "decel": 4.5, "limp": 1.0, "look_lag": 6.0, "stumble": 0.12},
]

@export var level := 1
@export var injured_right_leg := true
@export var stride := 0.75  ## metres per step

var phase := 0.0           ## 0..2: 0..1 good leg, 1..2 injured leg
var stumble_t := 0.0
var shown_yaw := 0.0
var shown_pitch := 0.0
var cam_pos := Vector3.ZERO
var cam_roll := 0.0
var cam_dip := 0.0
var t := 0.0

func _toy_ready() -> void:
	toy_title = "Heavy / injured walk"
	toy_help = "1 Unhurt · 2 Hurt · 3 Badly hurt\n4 swap injured leg\nMomentum, a limp, slow turning, stumbles"
	shown_yaw = yaw

func _toy_input(event: InputEvent) -> void:
	for i in 3:
		if C.key_pressed(event, KEY_1 + i):
			level = i
			hud.message(LEVELS[i]["name"], 1.5)
	if C.key_pressed(event, KEY_4):
		injured_right_leg = not injured_right_leg
		hud.message("Injured leg: " + ("right" if injured_right_leg else "left"), 1.5)

func _toy_reset() -> void:
	shown_yaw = yaw
	shown_pitch = 0.0

func _apply_look(delta: float) -> void:
	var lag: float = LEVELS[level]["look_lag"]
	if lag <= 0.0:
		shown_yaw = yaw
		shown_pitch = pitch
	else:
		shown_yaw = lerp_angle(shown_yaw, yaw, 1.0 - exp(-lag * delta))
		shown_pitch = damp(shown_pitch, pitch, lag * 1.3, delta)
	rotation.y = shown_yaw
	head.rotation.x = shown_pitch

func _toy_physics(delta: float) -> void:
	var L: Dictionary = LEVELS[level]
	var max_speed: float = L["speed"]
	var limp: float = L["limp"]
	var on_bad := phase >= 1.0
	var frac := fmod(phase, 1.0)
	var mul := 1.0
	if on_bad:
		mul = 1.0 - limp * 0.6 * sin(PI * frac)  # the bad leg can't push
	if stumble_t > 0.0:
		stumble_t -= delta
		mul *= 0.2
	var wish := wish_dir()
	var rate: float = L["accel"] if wish.length() > 0.1 else L["decel"]
	drive(wish * max_speed * mul, rate, delta)

	var hs := hspeed()
	if hs > 0.08 and is_on_floor():
		var adv := hs * delta / stride
		if on_bad:
			adv *= 1.0 - 0.45 * limp  # the injured step lasts longer
		var before := phase
		phase = fmod(phase + adv, 2.0)
		if before < 1.0 and phase >= 1.0:
			_land(true, hs / max_speed)
		elif phase < before:
			_land(false, hs / max_speed)
	else:
		# settle onto both feet
		var target := 0.0 if phase < 0.5 else (1.0 if phase < 1.5 else 2.0)
		phase = move_toward(phase, target, delta * 1.5)
		phase = fmod(phase, 2.0)

## bad_leg_landed=true when the injured leg takes the weight.
func _land(bad_leg_landed: bool, speed_ratio: float) -> void:
	var limp: float = LEVELS[level]["limp"]
	if bad_leg_landed:
		steps.step(0.6, 0.85, limp * 0.8)
		cam_dip = 0.03 + 0.06 * limp
		if randf() < float(LEVELS[level]["stumble"]) * speed_ratio:
			stumble_t = 0.5
			cam_dip = 0.18
			steps.step(1.2, 0.7, 1.0)
	else:
		steps.step(0.9, 1.0)
		cam_dip = 0.02

func _toy_process(delta: float) -> void:
	t += delta
	var L: Dictionary = LEVELS[level]
	var limp: float = L["limp"]
	var ratio: float = clamp(hspeed() / float(L["speed"]), 0.0, 1.0)
	var on_bad := phase >= 1.0
	var frac := fmod(phase, 1.0)
	var side := -1.0 if injured_right_leg else 1.0

	var amp := 0.035 + (0.05 * limp if on_bad else 0.0)
	var y := (sin(PI * frac) - 1.0) * amp * ratio
	var x := sin(PI * phase) * (0.025 + 0.03 * limp) * ratio
	y += sin(t * 1.7) * 0.006 * (1.0 + 2.0 * limp)  # breathing
	cam_dip = damp(cam_dip, 0.0, 6.0, delta)
	y -= cam_dip
	cam_pos = damp_v(cam_pos, Vector3(x, y, 0), 16.0, delta)
	camera.position = cam_pos

	var roll_t := 0.0
	if on_bad:
		roll_t = side * limp * 0.06 * sin(PI * frac) * ratio
	roll_t += side * limp * 0.012  # always favouring one side a bit
	cam_roll = damp(cam_roll, roll_t, 8.0, delta)
	camera.rotation = Vector3(-cam_dip * 0.8, 0, cam_roll)

	hud.set_stats("%s\nspeed %.1f m/s\nleg %s" % [L["name"], hspeed(), "R" if injured_right_leg else "L"])
	hud.set_vignette(0.15 + 0.35 * limp)
