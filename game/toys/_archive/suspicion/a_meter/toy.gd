## Suspicion A: the number on screen. Everything explicit.
extends "res://toys/_archive/suspicion/plaza.gd"

var bar: ProgressBar
var tier_l: Label
var seen_l: Label
var log_box: VBoxContainer

func _setup_variant() -> void:
	var box := VBoxContainer.new()
	box.position = Vector2(get_viewport().get_visible_rect().size.x - 340, 16)
	box.custom_minimum_size.x = 320
	ui.add_child(box)
	tier_l = U.label("", 20)
	box.add_child(tier_l)
	bar = ProgressBar.new()
	bar.max_value = 100
	bar.custom_minimum_size = Vector2(320, 22)
	var fill := StyleBoxFlat.new(); fill.bg_color = U.RED
	bar.add_theme_stylebox_override("fill", fill)
	box.add_child(bar)
	seen_l = U.label("", 15, U.DIM)
	box.add_child(seen_l)
	log_box = VBoxContainer.new()
	box.add_child(log_box)

func _feedback(_delta: float) -> void:
	bar.value = suspicion
	tier_l.text = "SUSPICION %d · %s" % [int(suspicion), TIER_NAMES[tier()]]
	seen_l.text = "Seen by: %d soldier(s), %d person(s)" % [seen_soldiers, seen_civs]

var _last_rule := ""
var _last_line: Label
var _acc := 0.0

func _on_rule(rule: String, amount: float) -> void:
	if rule == _last_rule and is_instance_valid(_last_line):
		_acc += amount
	else:
		_acc = amount
		_last_rule = rule
		_last_line = U.label("", 15)
		log_box.add_child(_last_line)
		if log_box.get_child_count() > 6:
			log_box.get_child(0).queue_free()
	_last_line.text = "+%d  %s" % [ceil(_acc), RULES[rule].name]
	_last_line.modulate.a = 1.0
	var tw := _last_line.create_tween()
	tw.tween_interval(2.5)
	tw.tween_property(_last_line, "modulate:a", 0.35, 1.0)
