## Left-hand "fake world": buttons that stand in for things happening during a run.
extends PanelContainer

signal discovery_chosen(d: Dictionary)
signal burn_requested

const Style = preload("res://toys/_archive/journal/_shared/style.gd")

var store
var run_label: Label
var buttons := {}
var used := {}
var _burn_armed := false
var _burn_button: Button


## skip: discovery flags this toy ignores, e.g. ["confiscate"].
func setup(p_store, blurb: String, skip: Array = []) -> void:
	store = p_store
	custom_minimum_size.x = 340
	add_theme_stylebox_override("panel", Style.box(Style.PANEL, Color(0, 0, 0, 0), 0, 0, 14))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	v.add_child(Style.label("THE WORLD (stand-in)", 18, Style.TEXT, true))
	v.add_child(Style.label(blurb, 13, Style.DIM))
	run_label = Style.label("", 14, Style.PAPER_DARK, true)
	v.add_child(run_label)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	for d in store.world.discoveries:
		var skipped := false
		for flag in skip:
			if d.get(flag, false):
				skipped = true
		if skipped:
			continue
		var b := Button.new()
		b.text = ("[DIE]  " if d.get("death", false) else "") + d.label
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 14)
		if d.get("death", false):
			b.add_theme_color_override("font_color", Style.RED)
			b.add_theme_color_override("font_hover_color", Color("ff7a6a"))
		elif d.get("confiscate", false):
			b.add_theme_color_override("font_color", Color("d6a24a"))
		b.pressed.connect(_on_pressed.bind(d))
		list.add_child(b)
		buttons[d.id] = b

	_burn_button = Button.new()
	_burn_button.text = "Burn the journal (wipe all runs)"
	_burn_button.add_theme_font_size_override("font_size", 13)
	_burn_button.pressed.connect(_on_burn)
	v.add_child(_burn_button)
	refresh()


func _on_pressed(d: Dictionary) -> void:
	used[d.id] = true
	refresh()
	discovery_chosen.emit(d)


func _on_burn() -> void:
	if not _burn_armed:
		_burn_armed = true
		_burn_button.text = "Really? Press again to burn it."
		get_tree().create_timer(3.0).timeout.connect(func():
			_burn_armed = false
			_burn_button.text = "Burn the journal (wipe all runs)")
		return
	_burn_armed = false
	_burn_button.text = "Burn the journal (wipe all runs)"
	used.clear()
	burn_requested.emit()
	refresh()


func set_all_disabled(disabled: bool) -> void:
	for id in buttons:
		buttons[id].disabled = disabled or used.has(id)


func new_run() -> void:
	used.clear()
	refresh()


func refresh() -> void:
	run_label.text = "RUN %d   ·   deaths: %d" % [store.run, store.deaths]
	for id in buttons:
		buttons[id].disabled = used.has(id)
