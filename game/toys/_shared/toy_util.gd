## Shared helpers for gameplay toys. Toys are disposable; keep this tiny.
extends RefCounted

const MENU := "res://toys/toy_menu.tscn"
const INK := Color(0.86, 0.83, 0.74)
const DIM := Color(0.5, 0.48, 0.43)
const RED := Color(0.72, 0.22, 0.18)
const BG := Color(0.06, 0.055, 0.05)

static func back_to_menu(tree: SceneTree) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	tree.change_scene_to_file(MENU)

static func label(text: String, size: int = 18, color: Color = INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

static func rich(size: int = 20) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("bold_font_size", size)
	r.add_theme_font_size_override("italics_font_size", size)
	r.add_theme_color_override("default_color", INK)
	return r

static func button(text: String, size: int = 18) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", size)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.flat = true
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", Color(1, 0.95, 0.8))
	b.add_theme_color_override("font_disabled_color", DIM)
	return b

static func bg(parent: Node, color: Color = BG) -> ColorRect:
	var c := ColorRect.new()
	c.color = color
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c

## A noisy, dithered placeholder "still" (stands in for decision-screen art).
static func noise_still(w: int, h: int, seed_val: int, tint: Color) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for y in h:
		for x in w:
			var v := 0.15 + 0.25 * (1.0 - float(y) / h) + rng.randf() * 0.12
			if x > w * 0.45 and x < w * 0.55 and y > h * 0.3:
				v *= 0.35  # a figure
			if y > h * 0.7 and (x + y) % 2 == 0:
				v *= 0.7
			img.set_pixel(x, y, Color(v * tint.r, v * tint.g, v * tint.b))
	return ImageTexture.create_from_image(img)

static func clock_text(minutes_since_16: int) -> String:
	var t := 16 * 60 + minutes_since_16
	return "%02d:%02d" % [(t / 60) % 24, t % 60]
