## Shared look for the journal toys. Toy code only: not for the real game.
extends RefCounted

const BG := Color("0d0d0c")
const PANEL := Color("1a1917")
const TEXT := Color("c9c3b4")
const DIM := Color("7d786c")
const PAPER := Color("d9cfb2")
const PAPER_DARK := Color("bfb28c")
const INK := Color("1d1a16")
const PENCIL := Color("5a5650")
const RED := Color("c0473a")
const STATUS_COLORS := {
	"heard": Color("8a6d1c"),
	"observed": Color("2f4f6a"),
	"confirmed": Color("1f5a2a"),
	"photographed": Color("6a2a5a"),
}


static func font(bold := false, italic := false) -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Courier New", "Courier", "Liberation Mono", "monospace"])
	f.font_weight = 700 if bold else 400
	f.font_italic = italic
	return f


static func box(color: Color, border := Color(0, 0, 0, 0), border_w := 0, radius := 0, pad := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	return s


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 16
	t.set_color("font_color", "Label", TEXT)
	t.set_stylebox("normal", "Button", box(Color("2a2825"), Color("3d3a35"), 1, 2, 6))
	t.set_stylebox("hover", "Button", box(Color("3a3631"), Color("6b6458"), 1, 2, 6))
	t.set_stylebox("pressed", "Button", box(Color("4a443b"), Color("8a8170"), 1, 2, 6))
	t.set_stylebox("disabled", "Button", box(Color("161514"), Color("262422"), 1, 2, 6))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_disabled_color", "Button", Color("4d4943"))
	t.set_color("default_color", "RichTextLabel", TEXT)
	return t


## Plain label helper.
static func label(text: String, size := 16, color := TEXT, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_font_override("font", font(true))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## Reveal a Label or RichTextLabel letter by letter. cps = characters per second.
static func typewrite(node: Control, cps: float) -> Tween:
	var chars: int = node.get_total_character_count() if node is RichTextLabel else node.text.length()
	node.visible_ratio = 0.0
	var t := node.create_tween()
	t.tween_property(node, "visible_ratio", 1.0, max(0.05, chars / max(cps, 1.0)))
	return t


## A rubber-stamp style status tag.
static func stamp(text: String, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(true))
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", color)
	var s := box(Color(0, 0, 0, 0), color, 2, 1, 3)
	l.add_theme_stylebox_override("normal", s)
	l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return l
