## Small UI helpers shared by the journal page toys. Colors are gray-box placeholders:
## the look of the notebook belongs to the style thread and Stav.
extends RefCounted

const PAPER := Color(0.84, 0.81, 0.72)
const PAPER_EDGE := Color(0.62, 0.58, 0.48)
const INK := Color(0.12, 0.11, 0.1)
const PENCIL := Color(0.38, 0.36, 0.33)
const NOTE := Color(0.1, 0.22, 0.5)        # the player's own handwriting
const LEAD := Color(0.62, 0.16, 0.12)      # open leads
const SAW := Color(0.2, 0.34, 0.5)
const PROOF := Color(0.15, 0.45, 0.2)


static func box(c: Color, border := Color(0, 0, 0, 0), bw := 0, pad := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_content_margin_all(pad)
	return s


static func label(text: String, size := 16, color := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## SAW / PROOF stamp. Returns null for unmarked entries.
static func mark(kind: String) -> Label:
	if kind == "":
		return null
	var c := SAW if kind == "saw" else PROOF
	var l := label("I SAW THIS" if kind == "saw" else "PROOF", 12, c)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.add_theme_stylebox_override("normal", box(Color(0, 0, 0, 0), c, 2, 3))
	l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return l


## A pinned placeholder photo.
static func photo(tex: Texture2D, w := 220) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Color(0.95, 0.94, 0.9), Color(0.7, 0.7, 0.68), 1, 6))
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.rotation_degrees = -2.0
	var v := VBoxContainer.new()
	p.add_child(v)
	var t := TextureRect.new()
	t.texture = tex
	t.custom_minimum_size = Vector2(w, w * 0.66)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	v.add_child(t)
	v.add_child(label("PLACEHOLDER PHOTO", 11, PENCIL))
	return p


## Reveal text letter by letter.
static func write_in(l: Label, cps: float) -> void:
	l.visible_ratio = 0.0
	l.create_tween().tween_property(l, "visible_ratio", 1.0, maxf(0.05, l.text.length() / maxf(cps, 1.0)))
