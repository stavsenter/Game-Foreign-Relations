## RUN SKELETON main menu. Gray-box placeholder, not a designed title screen.
extends Control

const U := preload("res://toys/_shared/toy_util.gd")


func _ready() -> void:
	RunState.ensure_loaded()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	U.bg(self)
	var v := VBoxContainer.new()
	v.position = Vector2(80, 80)
	v.size = Vector2(1100, 800)
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	v.add_child(U.label("FOREIGN RELATIONS · RUN SKELETON", 32))
	v.add_child(U.label("Rough end-to-end gray box of one run. All text is placeholder until Stav writes it.", 16, U.DIM))
	v.add_child(U.label("Journal: %d things known · run %d" % [RunState.knowledge.size(), RunState.run], 16, U.DIM))
	v.add_child(HSeparator.new())
	if RunState.minutes > 0:
		v.add_child(_btn("Continue this run", func(): _go()))
	v.add_child(_btn("Start a new run", func():
		RunState.new_run(RunState.minutes > 0)
		_go()))
	v.add_child(_btn("Wipe the journal (forget everything, back to run 1)", func():
		RunState.wipe_journal()
		get_tree().reload_current_scene()))
	v.add_child(_btn("Toy box", func(): get_tree().change_scene_to_file("res://toys/toy_menu.tscn")))
	v.add_child(_btn("Quit", func(): get_tree().quit()))


func _btn(t: String, cb: Callable) -> Button:
	var b := U.button("▸ " + t, 22)
	b.pressed.connect(cb)
	return b


func _go() -> void:
	get_tree().change_scene_to_file("res://scenes/decisions/decision_screen.tscn")
