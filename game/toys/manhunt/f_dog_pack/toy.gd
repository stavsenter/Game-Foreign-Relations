## Manhunt F: by ear, tuned with more dogs and fewer soldiers.
extends "res://toys/manhunt/_shared/by_ear.gd"

func _setup_variant() -> void:
	use_hide_spots = true
	dog_count = 3
	dog_release = [8.0, 20.0, 32.0]
	torches = true


func _spawn() -> void:
	super._spawn()
	var h = hunters.pop_back()
	h.body.queue_free()
