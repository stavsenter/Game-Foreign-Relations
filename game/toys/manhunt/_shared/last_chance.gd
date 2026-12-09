## "Caught by a chaser cuts to a text choice: a last chance" (Stav).
## The decision screen is a journal page with an authored photo attached (Stav). Everything written here is a PLACEHOLDER.
extends CanvasLayer

signal chosen(outcome: String)  # default: "escape", "labor", "killed"

## Optional: set before add_child() to reuse the page for other moments (all placeholder text).
var title := "CAUGHT · LAST CHANCE"
var text := "[Placeholder text. What happens here, and what the choices are, is Stav's to write.]"
var options: Array = [["[Placeholder choice that gets you away]", "escape"],
		["[Placeholder choice: arrested, sent to the labor camp]", "labor"],
		["[Placeholder choice: killed]", "killed"]]

const PAPER := Color(0.84, 0.81, 0.72)
const INK := Color(0.12, 0.11, 0.1)
const RED := Color(0.62, 0.16, 0.12)

var _page: PanelContainer

func _ready() -> void:
	layer = 10
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_page = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = PAPER
	sb.set_content_margin_all(34)
	_page.add_theme_stylebox_override("panel", sb)
	_page.set_anchors_preset(Control.PRESET_CENTER)
	_page.custom_minimum_size = Vector2(900, 560)
	_page.position = Vector2(-450, -280)
	add_child(_page)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 30)
	_page.add_child(h)
	# The attached photo: authored in the real game, a gray placeholder here.
	var photo := PanelContainer.new()
	var pb := StyleBoxFlat.new()
	pb.bg_color = Color(0.93, 0.92, 0.88)
	pb.set_content_margin_all(10)
	pb.content_margin_bottom = 34
	photo.add_theme_stylebox_override("panel", pb)
	photo.rotation_degrees = -3
	var img := ColorRect.new()
	img.color = Color(0.35, 0.35, 0.34)
	img.custom_minimum_size = Vector2(300, 220)
	photo.add_child(img)
	var cap := _l("PHOTO\n(authored image,\nplaceholder)", 15, Color(0.85, 0.85, 0.82))
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	img.add_child(cap)
	cap.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.add_child(photo)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 14)
	h.add_child(v)
	v.add_child(_l(title, 24, RED))
	v.add_child(_l(text, 17, INK))
	for i in options.size():
		var c: Array = options[i]
		var b := Button.new()
		b.text = "%d. %s" % [i + 1, c[0]]
		b.flat = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 18)
		b.add_theme_color_override("font_color", INK)
		b.add_theme_color_override("font_hover_color", RED)
		var o: String = c[1]
		b.pressed.connect(func(): chosen.emit(o))
		v.add_child(b)

func _l(t: String, s: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", s)
	l.add_theme_color_override("font_color", c)
	return l

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		var i: int = e.physical_keycode - KEY_1
		if i >= 0 and i < options.size():
			get_viewport().set_input_as_handled()
			chosen.emit(options[i][1])
