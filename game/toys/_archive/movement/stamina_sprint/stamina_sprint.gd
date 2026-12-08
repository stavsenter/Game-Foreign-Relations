## STAMINA-LIMITED SPRINT
## Shift to run. A few seconds of sprint, then you're winded: slow, heaving, tunnel vision, and you
## can't run again until you've recovered. The 20 m corridor on the east side is the sprint lane.
## H hides the bar so you can judge whether the body alone tells you enough.
extends "res://toys/_archive/movement/_shared/mv_player_base.gd"

const PRESETS := [
	{"name": "Short burst (5 s)", "drain": 0.20, "regen": 0.14, "delay": 1.0, "recover": 0.40, "sprint": 5.4},
	{"name": "Long run (10 s)", "drain": 0.10, "regen": 0.12, "delay": 0.8, "recover": 0.30, "sprint": 4.8},
	{"name": "Desperate (3 s, slow recovery)", "drain": 0.33, "regen": 0.07, "delay": 2.0, "recover": 0.60, "sprint": 6.2},
]

@export var preset := 0
@export var walk_speed := 2.6
@export var winded_speed := 1.4

var stamina := 1.0
var winded := false
var since_sprint := 10.0
var sprint_blend := 0.0
var winded_blend := 0.0
var exertion := 0.0
var show_bar := true
var bob := 0.0
var t := 0.0
var breath_timer := 0.0
var inhale := true
var lungs

func _toy_ready() -> void:
	toy_title = "Stamina sprint"
	toy_help = "Shift sprint · H show/hide stamina bar\n1 Short burst · 2 Long run · 3 Desperate\nTry the long east corridor."
	lungs = SynthScript.new()
	lungs.volume_db = -4.0
	add_child(lungs)

func _toy_input(event: InputEvent) -> void:
	for i in 3:
		if C.key_pressed(event, KEY_1 + i):
			preset = i
			hud.message(PRESETS[i]["name"], 1.5)
	if C.key_pressed(event, KEY_H):
		show_bar = not show_bar

func _toy_reset() -> void:
	stamina = 1.0
	winded = false

func _toy_physics(delta: float) -> void:
	var P: Dictionary = PRESETS[preset]
	var wish := wish_dir()
	var moving := wish.length() > 0.1
	var want_sprint := Input.is_action_pressed("mv_sprint") and moving and not winded
	var sprinting := want_sprint and stamina > 0.0
	var speed := walk_speed
	if winded:
		speed = winded_speed
	elif sprinting:
		speed = float(P["sprint"])
	drive(wish * speed, 9.0 if sprinting else 12.0, delta)

	if sprinting and hspeed() > walk_speed:
		stamina -= float(P["drain"]) * delta
		since_sprint = 0.0
		if stamina <= 0.0:
			stamina = 0.0
			winded = true
	else:
		since_sprint += delta
		if since_sprint > float(P["delay"]):
			var r := float(P["regen"]) * (0.6 if moving else 1.0)
			stamina = min(1.0, stamina + r * delta)
	if winded and stamina >= float(P["recover"]):
		winded = false

	var target_ex := 1.0 - stamina
	if winded:
		target_ex = 1.0
	exertion = damp(exertion, target_ex, 0.8 if target_ex < exertion else 2.0, delta)
	sprint_blend = damp(sprint_blend, 1.0 if sprinting else 0.0, 4.0, delta)
	winded_blend = damp(winded_blend, 1.0 if winded else 0.0, 2.0, delta)

	if track_steps(0.95 if sprinting else 0.75, delta):
		steps.step(1.2 if sprinting else 0.8, 1.0 + 0.1 * sprint_blend)

func _toy_process(delta: float) -> void:
	t += delta
	var ratio: float = clamp(hspeed() / walk_speed, 0.0, 2.2)
	bob += delta * hspeed() * 4.2
	var amp := 0.03 + 0.035 * sprint_blend
	var y := sin(bob) * amp * minf(ratio, 1.0)
	var x := cos(bob * 0.5) * (0.02 + 0.03 * sprint_blend) * minf(ratio, 1.0)
	# breathing: slow and shallow at rest, deep heaves when winded
	var breath_rate := lerpf(1.6, 5.5, exertion)
	var breath := sin(t * breath_rate)
	y += breath * (0.004 + 0.03 * exertion)
	camera.position = Vector3(x, y, 0)
	camera.rotation.x = breath * 0.01 * exertion - 0.05 * winded_blend
	camera.rotation.z = sin(bob * 0.5) * 0.01 * sprint_blend
	camera.fov = base_fov + 9.0 * sprint_blend - 8.0 * winded_blend

	# audible breathing once you're working
	breath_timer -= delta
	if exertion > 0.25 and breath_timer <= 0.0:
		var period := lerpf(1.6, 0.55, exertion)
		lungs.breath(0.25 + 0.75 * exertion, period * 0.85, inhale)
		inhale = not inhale
		breath_timer = period

	hud.set_vignette(0.15 + 0.55 * winded_blend + 0.2 * exertion)
	var col := Color(0.8, 0.3, 0.2) if winded else U.INK
	hud.set_bar("stamina", stamina, show_bar, col)
	hud.set_stats("%s\nspeed %.1f m/s\n%s" % [PRESETS[preset]["name"], hspeed(), "WINDED" if winded else ""])
