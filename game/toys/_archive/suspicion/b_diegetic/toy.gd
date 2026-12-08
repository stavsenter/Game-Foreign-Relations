## Suspicion B: fully diegetic. No number, no meter. The world shows the tier.
extends "res://toys/_archive/suspicion/plaza.gd"

const SPEAKER := [
	"LOUDSPEAKER: ♪ ⍀⟒⟟⎍ ⏃⌇ ⟟⌇⏃ … (a cheerful march)",
	"LOUDSPEAKER: (the march cuts out. An announcement. One word you don't know, twice.)",
	"LOUDSPEAKER: (a man's voice now. Slow. Very calm. Every few seconds, a pause, as if listening.)",
	"LOUDSPEAKER: (nothing. Then whistles, from three directions.)",
]
const FLINCH := {
	"run": ["A woman pulls her child out of your way.", "Somebody says a word, sharply.", "Footsteps stop behind you."],
	"lawn": ["An old man stares at your shoes.", "Someone makes a small sound, like a hiss."],
	"photo": ["The soldier's hand moves to his belt.", "The soldier says something into his collar."],
	"no_bow": ["A woman bows twice, as if for you.", "Behind you, a murmur."],
}

var overlay: ColorRect
var omat: ShaderMaterial
var speaker: Label
var sub: Label
var grey: Node3D
var shown := 0.0
var pulse := 0.0
var last_tier := -1
var sub_cd := 0.0

func _setup_variant() -> void:
	overlay = ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	omat = ShaderMaterial.new()
	omat.shader = preload("res://toys/_archive/suspicion/b_diegetic/drain.gdshader")
	overlay.material = omat
	ui.add_child(overlay)
	ui.move_child(overlay, 0)
	speaker = U.label("", 16, Color(0.9, 0.85, 0.7))
	speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	speaker.set_anchors_preset(Control.PRESET_TOP_WIDE)
	speaker.offset_top = 16
	ui.add_child(speaker)
	sub = U.label("", 18)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	sub.offset_top = -90; sub.offset_bottom = -50
	ui.add_child(sub)

func _feedback(delta: float) -> void:
	shown = lerp(shown, suspicion / 100.0, 1.5 * delta)
	pulse = max(0.0, pulse - delta * 1.5)
	omat.set_shader_parameter("amount", shown)
	omat.set_shader_parameter("pulse", pulse)
	sub_cd -= delta
	var t := tier()
	if t != last_tier:
		speaker.text = SPEAKER[t]
		last_tier = t
	# People: step away when Noticed, stop and stare when Watched.
	for c in civs:
		var d: float = c.node.position.distance_to(Vector3(cam.position.x, 0.85, cam.position.z))
		if t >= 2 and d < 12:
			c.mode = "stare"
		elif t >= 1 and d < 5:
			c.mode = "flee"
		else:
			c.mode = "walk"
	# The man in the grey coat.
	if t >= 2 and grey == null:
		grey = box(Vector3(cam.position.x + 12, 0.9, cam.position.z + 8), Vector3(0.6, 1.8, 0.4), Color(0.18, 0.18, 0.19))
	if grey != null:
		var to := cam.position - grey.position
		to.y = 0
		grey.rotation.y = atan2(-to.x, -to.z)
		if to.length() > 7.0:
			grey.position += to.normalized() * 2.6 * delta
	# Wanted: soldiers turn and come.
	if t >= 3:
		for s in soldiers:
			var n: Node3D = s.node
			var to2 := cam.position - n.position
			to2.y = 0
			n.rotation.y = atan2(-to2.x, -to2.z)
			s.base = n.rotation.y
			s.phase = 0.0
			n.position += to2.normalized() * 2.2 * delta
			if to2.length() < 1.6:
				suspicion = 100.0

func _on_rule(rule: String, _amount: float) -> void:
	pulse = 1.0
	if sub_cd <= 0.0:
		var lines: Array = FLINCH[rule]
		sub.text = lines[randi() % lines.size()]
		sub_cd = 2.5
		var tw := sub.create_tween()
		sub.modulate.a = 1.0
		tw.tween_interval(2.0)
		tw.tween_property(sub, "modulate:a", 0.0, 0.8)
