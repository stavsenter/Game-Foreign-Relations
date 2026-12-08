## Suspicion C: show being seen, hide suspicion. An eye + heartbeat; no number.
extends "res://toys/_archive/suspicion/plaza.gd"

var eye: Control
var openness := 0.0
var flash := 0.0
var beat := 0.0

class Eye extends Control:
	var openness := 0.0
	var flash := 0.0
	var ring := 0.0
	func _draw() -> void:
		var c := size / 2.0
		var w := 46.0
		var h := 2.0 + openness * 22.0
		var col := Color(0.86, 0.83, 0.74).lerp(Color(0.85, 0.2, 0.15), flash)
		var pts := PackedVector2Array()
		for i in 33:
			var t := float(i) / 32.0 * TAU
			pts.append(c + Vector2(cos(t) * w, sin(t) * h * (1.0 if sin(t) > 0 else 1.0)))
		draw_polyline(pts, col, 2.0, true)
		if openness > 0.15:
			draw_circle(c, 6.0 + openness * 8.0, col)
			draw_circle(c, 3.0 + openness * 3.0, Color(0.05, 0.05, 0.05))
		if ring > 0.0:
			draw_arc(c, 54.0 + ring * 10.0, 0, TAU, 48, Color(col, 0.5 * (1.0 - ring)), 2.0)

func _setup_variant() -> void:
	eye = Eye.new()
	eye.custom_minimum_size = Vector2(140, 80)
	eye.size = Vector2(140, 80)
	eye.position = Vector2(get_viewport().get_visible_rect().size.x / 2.0 - 70, 14)
	ui.add_child(eye)

func _feedback(delta: float) -> void:
	var target := 1.0 if seen_soldiers > 0 else (0.45 if seen_civs > 0 else 0.0)
	openness = lerp(openness, target, 8.0 * delta)
	flash = max(0.0, flash - delta * 1.2)
	# Heart: rate rises with (hidden) suspicion. The player feels it, never reads it.
	var bpm := 60.0 + suspicion * 1.1
	beat += delta * bpm / 60.0
	var e: Eye = eye
	e.openness = openness
	e.flash = flash
	e.ring = fmod(beat, 1.0) if suspicion > 20 else 0.0
	e.queue_redraw()

func _on_rule(_rule: String, _amount: float) -> void:
	flash = 1.0
