## Fake death: black screen, cause of death, the lesson writes itself, back to the crash.
## Measures how long the restart takes (GDD target: under 10 s from death to control).
extends ColorRect

signal finished(seconds: float)

const Style = preload("res://toys/_archive/journal/_shared/style.gd")

var cause_label: Label
var lesson_label: Label
var footer: Label
var _can_skip := false
var _started_ms := 0


func _ready() -> void:
	color = Color(0, 0, 0, 0.0)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 760
	v.add_theme_constant_override("separation", 28)
	c.add_child(v)
	cause_label = Style.label("", 24, Color("d8d2c4"))
	cause_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(cause_label)
	lesson_label = Style.label("", 20, Style.PAPER)
	lesson_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lesson_label.add_theme_font_override("font", Style.font(false, true))
	v.add_child(lesson_label)
	footer = Style.label("", 14, Style.DIM)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(footer)


## kind: "death" or "confiscate". lesson may be "".
func play(cause: String, lesson: String, next_run: int, kind := "death", cps := 45.0) -> void:
	_started_ms = Time.get_ticks_msec()
	visible = true
	_can_skip = false
	cause_label.text = cause
	lesson_label.text = lesson
	lesson_label.visible_ratio = 0.0
	footer.text = ""
	var t := create_tween()
	t.tween_property(self, "color:a", 0.96, 0.25)
	t.tween_callback(func(): Style.typewrite(cause_label, cps * 1.6))
	t.tween_interval(max(1.0, cause.length() / (cps * 1.6)) + 0.4)
	if lesson != "":
		t.tween_callback(func(): Style.typewrite(lesson_label, cps))
		t.tween_interval(lesson.length() / cps + 0.6)
	t.tween_callback(func():
		_can_skip = true
		if kind == "death":
			footer.text = "Run %d. The car is on its roof again.   [click or any key]" % next_run
		else:
			footer.text = "[click or any key]")


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	var pressed: bool = (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed)
	if not pressed:
		return
	if not _can_skip:
		# Impatient players can skip the typing, not the screen.
		cause_label.visible_ratio = 1.0
		return
	_close()


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.pressed:
		_gui_input(event)
		get_viewport().set_input_as_handled()


func _close() -> void:
	visible = false
	color.a = 0.0
	finished.emit((Time.get_ticks_msec() - _started_ms) / 1000.0)
