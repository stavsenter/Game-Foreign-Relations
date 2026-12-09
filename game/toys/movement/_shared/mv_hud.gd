## Minimal HUD for movement toys: help panel, live readout, crosshair dot, bars, vignette, messages.
extends CanvasLayer

const U := preload("res://toys/_shared/toy_util.gd")

var _help_panel: PanelContainer
var _help: Label
var _stats: Label
var _msg: Label
var _capture_hint: Label
var _vignette: TextureRect
var _tint: ColorRect
var _bars := {}
var _bar_box: VBoxContainer
var _msg_time := 0.0
var suppress_hint := false

func _ready() -> void:
	layer = 10
	_tint = ColorRect.new()
	_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tint.color = Color(0, 0, 0, 0)
	add_child(_tint)

	_vignette = TextureRect.new()
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vignette.stretch_mode = TextureRect.STRETCH_SCALE
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0, 0, 0, 1))
	g.add_point(0.55, Color(0, 0, 0, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 256
	gt.height = 256
	_vignette.texture = gt
	_vignette.modulate.a = 0.0
	add_child(_vignette)

	var dot := ColorRect.new()
	dot.color = Color(1, 1, 1, 0.5)
	dot.size = Vector2(3, 3)
	dot.set_anchors_preset(Control.PRESET_CENTER)
	dot.position = -Vector2(1.5, 1.5)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dot)

	_help_panel = PanelContainer.new()
	_help_panel.position = Vector2(16, 16)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.55)
	sb.set_content_margin_all(10)
	_help_panel.add_theme_stylebox_override("panel", sb)
	_help = U.label("", 15)
	_help.autowrap_mode = TextServer.AUTOWRAP_OFF
	_help_panel.add_child(_help)
	add_child(_help_panel)

	_stats = U.label("", 15, U.INK)
	_stats.autowrap_mode = TextServer.AUTOWRAP_OFF
	_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stats.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_stats.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_stats.position = Vector2(-16, 16)
	add_child(_stats)

	_bar_box = VBoxContainer.new()
	_bar_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_bar_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_bar_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bar_box.position = Vector2(-130, -30)
	_bar_box.custom_minimum_size = Vector2(260, 0)
	add_child(_bar_box)

	_msg = U.label("", 22, U.INK)
	_msg.set_anchors_preset(Control.PRESET_CENTER)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg.autowrap_mode = TextServer.AUTOWRAP_OFF
	_msg.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_msg.position = Vector2(0, 120)
	add_child(_msg)

	_capture_hint = U.label("Click to look around", 18, U.DIM)
	_capture_hint.set_anchors_preset(Control.PRESET_CENTER)
	_capture_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_capture_hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	_capture_hint.position = Vector2(0, 30)
	add_child(_capture_hint)

func _process(delta: float) -> void:
	_capture_hint.visible = Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not suppress_hint
	if _msg_time > 0.0:
		_msg_time -= delta
		_msg.modulate.a = clamp(_msg_time, 0.0, 1.0)

func set_help(title: String, body: String) -> void:
	_help.text = title.to_upper() + "\n" + body

func toggle_help() -> void:
	_help_panel.visible = not _help_panel.visible

func set_stats(text: String) -> void:
	_stats.text = text

func message(text: String, seconds := 2.0) -> void:
	_msg.text = text
	_msg_time = seconds
	_msg.modulate.a = 1.0

## 0 = none, 1 = heavy darkening at the edges.
func set_vignette(amount: float, color := Color.BLACK) -> void:
	_vignette.modulate = Color(color.r, color.g, color.b, clamp(amount, 0.0, 1.0))

func set_tint(c: Color) -> void:
	_tint.color = c

## A labelled bar at the bottom centre. Hide it by passing shown = false.
func set_bar(id: String, value: float, shown := true, color := U.INK) -> void:
	if not _bars.has(id):
		var row := HBoxContainer.new()
		var l := U.label(id, 13, U.DIM)
		l.custom_minimum_size.x = 70
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		row.add_child(l)
		var bg := ColorRect.new()
		bg.color = Color(0, 0, 0, 0.5)
		bg.custom_minimum_size = Vector2(180, 8)
		bg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var fill := ColorRect.new()
		fill.size = Vector2(180, 8)
		bg.add_child(fill)
		row.add_child(bg)
		_bar_box.add_child(row)
		_bars[id] = [row, fill]
	var row: Control = _bars[id][0]
	var fill: ColorRect = _bars[id][1]
	row.visible = shown
	fill.color = color
	fill.size.x = 180.0 * clamp(value, 0.0, 1.0)
