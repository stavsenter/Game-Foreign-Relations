## Movement toy switcher: press 1-5 (or click) to jump into a variant. In any variant Tab goes to
## the next one and M comes back here. Esc returns to the main toy box.
extends Control

const C := preload("res://toys/_archive/movement/_shared/mv_common.gd")
const U := preload("res://toys/_shared/toy_util.gd")

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	U.bg(self)
	var list := VBoxContainer.new()
	list.set_anchors_preset(Control.PRESET_FULL_RECT)
	list.offset_left = 60; list.offset_top = 50; list.offset_right = -60; list.offset_bottom = -40
	list.add_theme_constant_override("separation", 10)
	add_child(list)
	list.add_child(U.label("MOVEMENT TOYS", 30))
	list.add_child(U.label("Same gray room, five ways to move. Play each for a minute: what feels like a stranded, frightened reporter?", 16, U.DIM))
	list.add_child(HSeparator.new())
	for i in C.VARIANTS.size():
		var id: String = C.VARIANTS[i][0]
		var path: String = C.VARIANTS[i][1]
		var row := HBoxContainer.new()
		var b := U.button("%d  %s" % [i + 1, id.replace("_", " ")], 22)
		b.custom_minimum_size.x = 280
		b.pressed.connect(func(): get_tree().change_scene_to_file(path))
		row.add_child(b)
		var d := U.label(_about(path.get_base_dir()), 15, U.DIM)
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(d)
		list.add_child(row)
	list.add_child(HSeparator.new())
	list.add_child(U.label("In a toy: Tab next toy · M back here · R reset · F1 hide help · Esc toy box", 15, U.DIM))

func _unhandled_input(event: InputEvent) -> void:
	for i in C.VARIANTS.size():
		if C.key_pressed(event, KEY_1 + i):
			get_tree().change_scene_to_file(C.VARIANTS[i][1])
	if C.key_pressed(event, KEY_ESCAPE):
		U.back_to_menu(get_tree())

func _about(dir: String) -> String:
	var f := FileAccess.open(dir + "/about.txt", FileAccess.READ)
	return f.get_as_text().strip_edges() if f else ""
