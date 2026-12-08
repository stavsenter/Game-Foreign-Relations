## Toy launcher: lists every toy scene under res://toys/<system>/<variant>/.
## Any thread's toys show up automatically. Optional about.txt in a variant folder is shown as its description.
extends Control

const U := preload("res://toys/_shared/toy_util.gd")

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	U.bg(self)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 40; scroll.offset_top = 30; scroll.offset_right = -40; scroll.offset_bottom = -30
	add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	list.add_child(U.label("FOREIGN RELATIONS · TOY BOX", 28))
	list.add_child(U.label("Every system, several ways. Play each, write the verdict in docs/gameplay/toys/<system>.md. Esc in any toy comes back here.", 16, U.DIM))
	for system in _dirs("res://toys"):
		if system.begins_with("_"):
			continue
		list.add_child(HSeparator.new())
		list.add_child(U.label(system.replace("_", " ").to_upper(), 22, U.RED))
		for variant in _dirs("res://toys/" + system):
			var path := "res://toys/%s/%s" % [system, variant]
			var scene := _first_scene(path)
			if scene == "":
				continue
			var row := HBoxContainer.new()
			var b := U.button("▸ " + variant.replace("_", " "), 20)
			b.custom_minimum_size.x = 260
			b.pressed.connect(func(): get_tree().change_scene_to_file(scene))
			row.add_child(b)
			var about := _about(path)
			var d := U.label(about, 15, U.DIM)
			d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(d)
			list.add_child(row)

func _dirs(path: String) -> PackedStringArray:
	var out := PackedStringArray()
	var d := DirAccess.open(path)
	if d == null:
		return out
	for n in d.get_directories():
		out.append(n)
	out.sort()
	return out

func _first_scene(path: String) -> String:
	var d := DirAccess.open(path)
	if d == null:
		return ""
	for f in d.get_files():
		if f.ends_with(".tscn") or f.ends_with(".tscn.remap"):
			return path + "/" + f.trim_suffix(".remap")
	return ""

func _about(path: String) -> String:
	var f := FileAccess.open(path + "/about.txt", FileAccess.READ)
	return f.get_as_text().strip_edges() if f else ""
