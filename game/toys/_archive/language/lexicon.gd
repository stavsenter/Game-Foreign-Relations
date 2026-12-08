## Shared test lexicon + glyph renderer for the language toys.
## Glyphs are drawn procedurally (strokes on a 3x3 grid) so no font is needed. Placeholder language, not final.
extends RefCounted

const U := preload("res://toys/_shared/toy_util.gd")

const WORDS := {
	"papers": [3, 17], "give": [8], "forbidden": [21, 4, 9], "foreigner": [12, 30],
	"leader": [1, 5, 1], "water": [14, 2], "bow": [26], "night": [19, 7],
	"not": [11], "go": [23], "bread": [15, 24],
}
const DECOYS := ["soldier", "money", "milk", "child", "home", "fire", "death"]

const CONTEXTS := [
	{"id": "door", "seed": 31, "desc": "A sign on a barracks door. A soldier spits when he sees you reading it.",
		"words": ["forbidden", "foreigner"],
		"act": "Try the door.", "good": "You leave the door alone. The soldier loses interest.",
		"bad": "You open the door. Inside, twelve men stop eating at once."},
	{"id": "poster", "seed": 32, "desc": "A poster: a smiling giant pours water for tiny, grateful children.",
		"words": ["leader", "give", "water"],
		"act": "Drink from the tap under the poster.", "good": "The Leader gives water. You drink it. It tastes faintly sweet. (Dose +1)",
		"bad": "You drink. It tastes faintly sweet. You do not remember the next hour."},
	{"id": "checkpoint", "seed": 33, "desc": "The soldier holds out his hand and says it twice.",
		"words": ["papers", "give"],
		"act": "Do what he says.", "good": "You hand over your papers. He waves you through.",
		"bad": "You hand him your camera. He keeps it, and then he keeps you."},
	{"id": "curfew", "seed": 34, "desc": "Painted on every corner, under a crescent moon.",
		"words": ["night", "not", "go"],
		"act": "Wait until dark to cross town.", "good": "You don't. You're indoors by ten, like everyone else alive.",
		"bad": "The streets are empty at night. You are very easy to see."},
	{"id": "shrine", "seed": 35, "desc": "Carved over the shrine's door. Everyone who passes dips their head.",
		"words": ["bow", "leader"],
		"act": "Walk past the shrine.", "good": "You bow to the Leader. An old woman nods at you, almost kindly.",
		"bad": "You walk past upright. Somebody writes something down."},
	{"id": "queue", "seed": 36, "desc": "Chalked on a shop shutter. The women in the queue stare at you.",
		"words": ["bread", "not", "foreigner"],
		"act": "Join the queue.", "good": "You don't join. One woman looks almost grateful.",
		"bad": "You join. The queue becomes a crowd, and the crowd becomes a report."},
]

## One word in the invented script, with an optional reading underneath.
class GlyphWord extends Control:
	signal clicked(word: String)
	var word := ""
	var ids: Array = []
	var glyph_h := 34.0
	var reading := ""          # text shown under the glyphs
	var reading_state := ""    # "", "pencil", "ink", "wrong"
	var selected := false
	var ink := Color(0.86, 0.83, 0.74)

	func setup(w: String, ids_: Array, h: float = 34.0) -> GlyphWord:
		word = w; ids = ids_; glyph_h = h
		custom_minimum_size = Vector2(ids.size() * h * 0.78 + 10, h + 30)
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		return self

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			clicked.emit(word)

	func _draw() -> void:
		var cell := glyph_h * 0.78
		if selected:
			draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, glyph_h + 6)), Color(0.72, 0.22, 0.18, 0.25))
		for gi in ids.size():
			var o := Vector2(5 + gi * cell, 4)
			var s := glyph_h * 0.42
			for st in strokes(ids[gi]):
				var a: Vector2i = st[0]
				var b: Vector2i = st[1]
				var pa := o + Vector2(a.x * s * 0.8, a.y * s * 0.8 + 6)
				var pb := o + Vector2(b.x * s * 0.8, b.y * s * 0.8 + 6)
				if a == b:
					draw_circle(pa, 2.2, ink)
				else:
					draw_line(pa, pb, ink, 2.4, true)
		if reading != "":
			var f := get_theme_default_font()
			var col := Color(0.55, 0.55, 0.6)
			match reading_state:
				"ink": col = Color(0.92, 0.86, 0.62)
				"wrong": col = Color(0.72, 0.22, 0.18)
			draw_string(f, Vector2(4, glyph_h + 24), reading, HORIZONTAL_ALIGNMENT_LEFT, size.x + 60, 15, col)

	static func strokes(id: int) -> Array:
		var rng := RandomNumberGenerator.new()
		rng.seed = id * 7919 + 13
		var out := []
		var n := 2 + rng.randi() % 3
		var last := Vector2i(rng.randi() % 3, rng.randi() % 3)
		for i in n:
			var nxt := Vector2i(rng.randi() % 3, rng.randi() % 3)
			if nxt == last:
				nxt = Vector2i((last.x + 1) % 3, (last.y + 2) % 3)
			out.append([last, nxt])
			last = nxt if rng.randf() < 0.7 else Vector2i(rng.randi() % 3, rng.randi() % 3)
		if rng.randf() < 0.4:
			out.append([Vector2i(1, -1), Vector2i(1, -1)])
		return out

## A situation card: picture, description, the glyph words in it. Returns {card, words:[GlyphWord]}.
static func card(ctx: Dictionary, width: float = 360.0) -> Dictionary:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.09, 0.08)
	sb.border_color = Color(0.22, 0.2, 0.18)
	sb.set_border_width_all(1)
	sb.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size.x = width
	var v := VBoxContainer.new()
	panel.add_child(v)
	var pic := TextureRect.new()
	pic.texture = U.noise_still(96, 40, ctx.seed, Color(0.8, 0.75, 0.6))
	pic.custom_minimum_size = Vector2(width - 24, 70)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	v.add_child(pic)
	var d := U.label(ctx.desc, 14, Color(0.7, 0.67, 0.6))
	d.custom_minimum_size.x = width - 24
	v.add_child(d)
	var row := HFlowContainer.new()
	v.add_child(row)
	var gws := []
	for w in ctx.words:
		var g := GlyphWord.new().setup(w, WORDS[w])
		row.add_child(g)
		gws.append(g)
	return {"card": panel, "words": gws, "box": v}
