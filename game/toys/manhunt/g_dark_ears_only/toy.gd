## Manhunt G: by ear, tuned so you can barely see anything: no torches, thick fog.
extends "res://toys/manhunt/_shared/by_ear.gd"

func _setup_variant() -> void:
	use_hide_spots = true
	dog_count = 1
	torches = false
	fog_scale = 1.8
	night = true
