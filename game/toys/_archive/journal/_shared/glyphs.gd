## Rasterizes the placeholder invented script into textures (crunchy, pixel-ish, no font needed).
extends RefCounted

const LANG_PATH := "res://toys/_archive/journal/_shared/language.json"

var lang: Dictionary
var _cache := {}


func _init() -> void:
	var f := FileAccess.open(LANG_PATH, FileAccess.READ)
	lang = JSON.parse_string(f.get_as_text()) if f else {}


func word_ids() -> Array:
	return lang.words.keys()


func meaning(word_id: String) -> String:
	return lang.words[word_id].meaning


## Texture of a whole word. unit = pixels per grid step.
func word_texture(word_id: String, color := Color.BLACK, unit := 5) -> ImageTexture:
	var key := "%s|%s|%d" % [word_id, color.to_html(), unit]
	if _cache.has(key):
		return _cache[key]
	var w: Dictionary = lang.words[word_id]
	var u := int(round(unit * float(w.get("scale", 1.0))))
	var glyphs: Array = w.glyphs
	var cell := 4 * u
	var gap := u * 2
	var pad := u
	var thick := maxi(2, u / 2)
	var img := Image.create(pad * 2 + glyphs.size() * cell + (glyphs.size() - 1) * gap + thick, pad * 2 + cell + thick, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for gi in glyphs.size():
		var ox := pad + gi * (cell + gap)
		for s in lang.glyphs[int(glyphs[gi])]:
			_line(img, Vector2(ox + s[0] * u, pad + s[1] * u), Vector2(ox + s[2] * u, pad + s[3] * u), thick, color)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


func _line(img: Image, a: Vector2, b: Vector2, thick: int, color: Color) -> void:
	var steps := int(a.distance_to(b)) + 1
	for i in steps + 1:
		var p := a.lerp(b, float(i) / steps)
		for dx in thick:
			for dy in thick:
				var x := int(p.x) + dx
				var y := int(p.y) + dy
				if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
					img.set_pixel(x, y, color)
