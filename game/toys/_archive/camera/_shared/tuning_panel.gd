extends PanelContainer
## Live sliders for a toy's feel numbers. Save writes tuned.cfg next to the toy,
## and the toy loads it next time, so a good setting survives between sessions.

var toy
var save_path := ""
var entries: Array = []
var debug_label: Label


func setup(t, list: Array, path: String) -> void:
	toy = t
	entries = list
	save_path = path
	custom_minimum_size = Vector2(430, 0)
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	position = Vector2(-450, 20)
	var v := VBoxContainer.new()
	add_child(v)
	var title := Label.new()
	title.text = "TUNING   (F2 closes)"
	v.add_child(title)
	for e in entries:
		var target = toy.tuning_target(e[0])
		if target == null:
			continue
		var prop: String = e[1]
		var h := HBoxContainer.new()
		var name_l := Label.new()
		name_l.text = prop
		name_l.custom_minimum_size.x = 170
		name_l.add_theme_font_size_override("font_size", 13)
		var s := HSlider.new()
		s.min_value = e[2]
		s.max_value = e[3]
		s.step = e[4]
		s.value = float(target.get(prop))
		s.custom_minimum_size.x = 160
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.focus_mode = Control.FOCUS_NONE
		var val_l := Label.new()
		val_l.custom_minimum_size.x = 64
		val_l.add_theme_font_size_override("font_size", 13)
		val_l.text = _fmt(float(target.get(prop)))
		s.value_changed.connect(func(x: float) -> void:
			target.set(prop, x)
			val_l.text = _fmt(x))
		h.add_child(name_l)
		h.add_child(s)
		h.add_child(val_l)
		v.add_child(h)
	var buttons := HBoxContainer.new()
	for b in [["Save", _save], ["Copy", _copy], ["Defaults", _defaults]]:
		var btn := Button.new()
		btn.text = b[0]
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(b[1])
		buttons.add_child(btn)
	v.add_child(buttons)
	debug_label = Label.new()
	debug_label.add_theme_font_size_override("font_size", 13)
	debug_label.modulate = Color(0.7, 0.9, 1.0)
	v.add_child(debug_label)


func _process(_dt: float) -> void:
	if visible and toy:
		debug_label.text = toy.debug_text()


func _fmt(x: float) -> String:
	return str(snappedf(x, 0.001))


func _values() -> Dictionary:
	var d := {}
	for e in entries:
		var target = toy.tuning_target(e[0])
		if target != null:
			d["%s:%s" % [e[0], e[1]]] = float(target.get(e[1]))
	return d


func _save() -> void:
	var cfg := ConfigFile.new()
	var d := _values()
	for k in d:
		cfg.set_value("tuning", k, d[k])
	var err := cfg.save(save_path)
	toy.show_toast("Saved to %s" % save_path.get_file() if err == OK else "Could not save (%d)" % err)


func _copy() -> void:
	var lines: PackedStringArray = ["[%s]" % toy.toy_title]
	var d := _values()
	for k in d:
		lines.append("%s = %s" % [k, _fmt(d[k])])
	DisplayServer.clipboard_set("\n".join(lines))
	toy.show_toast("Values copied to clipboard")


func _defaults() -> void:
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	get_tree().reload_current_scene()


## Applies a saved tuned.cfg to a toy. Called once after the toy is built.
static func load_into(t, path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return false
	for k in cfg.get_section_keys("tuning"):
		var parts: PackedStringArray = k.split(":")
		if parts.size() != 2:
			continue
		var target = t.tuning_target(parts[0])
		if target != null:
			target.set(parts[1], float(cfg.get_value("tuning", k)))
	return true
