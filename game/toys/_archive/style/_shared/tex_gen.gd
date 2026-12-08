extends RefCounted
## Procedural low-res textures for the style toys (64-128 px, tileable).
## Alpha < 1 marks self-lit texels (see ps1_world.gdshader).

const ALPHABET_SIZE := 24


static func _h(x: int, y: int, s: int) -> float:
	var n: int = (x * 73856093) ^ (y * 19349663) ^ (s * 83492791)
	n = (n << 13) ^ n
	n = n * (n * n * 15731 + 789221) + 1376312589
	return float(n & 0x7fffffff) / 2147483647.0


static func vnoise(x: float, y: float, cell: float, period: int, s: int) -> float:
	var fx := x / cell
	var fy := y / cell
	var ix := int(floor(fx))
	var iy := int(floor(fy))
	var tx := fx - ix
	var ty := fy - iy
	tx = tx * tx * (3.0 - 2.0 * tx)
	ty = ty * ty * (3.0 - 2.0 * ty)
	var p := maxi(period, 1)
	var a := _h(posmod(ix, p), posmod(iy, p), s)
	var b := _h(posmod(ix + 1, p), posmod(iy, p), s)
	var c := _h(posmod(ix, p), posmod(iy + 1, p), s)
	var d := _h(posmod(ix + 1, p), posmod(iy + 1, p), s)
	return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), ty)


static func fbm(x: float, y: float, size: int, cell: float, octaves: int, s: int) -> float:
	var v := 0.0
	var amp := 0.5
	var tot := 0.0
	var cl := cell
	for o in octaves:
		var period := maxi(1, int(round(size / cl)))
		v += vnoise(x, y, cl, period, s + o * 17) * amp
		tot += amp
		amp *= 0.5
		cl *= 0.5
	return v / tot


static func _img(w: int, h: int) -> Image:
	return Image.create(w, h, false, Image.FORMAT_RGBA8)


static func _put(img: Image, x: int, y: int, c: Color) -> void:
	img.set_pixel(posmod(x, img.get_width()), posmod(y, img.get_height()), c)


static func concrete(size: int, s: int, base: Color, stain: float) -> Image:
	var img := _img(size, size)
	for y in size:
		for x in size:
			var n := fbm(x, y, size, 16.0, 3, s)
			var v := 0.72 + 0.5 * n
			var col := vnoise(x, 0, 4.0, size / 4, s + 7)
			var drip := clampf((col - 0.55) * 2.5, 0.0, 1.0) * (0.6 + 0.4 * fbm(x, y, size, 8.0, 2, s + 3))
			v -= drip * 0.22
			if y % 16 == 0:
				v -= 0.1
			if _h(x, y, s + 11) > 0.93:
				v -= 0.12
			var c := Color(base.r * v, base.g * v, base.b * v)
			var st := fbm(x, y, size, 32.0, 2, s + 21)
			if st > 0.6:
				c = c.lerp(Color(0.22, 0.18, 0.12), clampf((st - 0.6) * stain * 2.5, 0.0, 0.8))
			img.set_pixel(x, y, c)
	return img


static func asphalt(size: int, s: int) -> Image:
	var img := _img(size, size)
	for y in size:
		for x in size:
			var v := 0.17 + 0.09 * fbm(x, y, size, 16.0, 3, s)
			var sp := _h(x, y, s + 3)
			if sp > 0.9:
				v += 0.06
			elif sp < 0.05:
				v -= 0.05
			img.set_pixel(x, y, Color(v, v, v * 1.03))
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	for k in 5:
		var px := rng.randi_range(0, size - 1)
		var py := rng.randi_range(0, size - 1)
		var ang := rng.randf() * TAU
		for i in 40:
			ang += rng.randf_range(-0.6, 0.6)
			px += int(round(cos(ang)))
			py += int(round(sin(ang)))
			_put(img, px, py, Color(0.07, 0.07, 0.07))
	return img


static func glyph(img: Image, x0: int, y0: int, id: int, col: Color, sc: int = 1) -> void:
	var m := int(_h(id, 3, 77) * 255.0)
	var bits := 0
	for b in 8:
		if m & (1 << b):
			bits += 1
	if bits < 2:
		m |= 0b00001001
	if bits > 5:
		m &= 0b11011101
	var cells: Array = []
	if m & 1:
		for y in 5: cells.append(Vector2i(0, y))
	if m & 2:
		for y in 5: cells.append(Vector2i(3, y))
	if m & 4:
		for x in 4: cells.append(Vector2i(x, 0))
	if m & 8:
		for x in 4: cells.append(Vector2i(x, 2))
	if m & 16:
		for x in 4: cells.append(Vector2i(x, 4))
	if m & 32:
		for y in 3: cells.append(Vector2i(2, y))
	if m & 64:
		for i in 4: cells.append(Vector2i(i, i + 1))
	if m & 128:
		cells.append(Vector2i(1, 3))
	for c in cells:
		for yy in sc:
			for xx in sc:
				_put(img, x0 + c.x * sc + xx, y0 + c.y * sc + yy, col)


static func facade(size: int, s: int) -> Image:
	var img := concrete(size, s, Color(0.55, 0.54, 0.52), 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var cell := size / 4
	for wy in 4:
		for wx in 4:
			var x0 := wx * cell + 7
			var y0 := wy * cell + 6
			var w := 18
			var h := 18
			var r := rng.randf()
			var kind := "dark"
			if r < 0.16:
				kind = "lit"
			elif r < 0.24:
				kind = "board"
			for y in range(y0 - 1, y0 + h + 1):
				for x in range(x0 - 1, x0 + w + 1):
					var edge := y == y0 - 1 or y == y0 + h or x == x0 - 1 or x == x0 + w
					var c: Color
					if edge:
						c = Color(0.2, 0.2, 0.2)
					elif kind == "lit":
						c = Color(1.0, 0.8, 0.45, 0.0)
						if x - x0 < 4 or x - x0 > w - 5:
							c = Color(0.8, 0.42, 0.22, 0.0)
						if x == x0 + w / 2 or y == y0 + 6:
							c = Color(0.14, 0.11, 0.09)
					elif kind == "board":
						var plank := (y - y0) / 4
						c = Color(0.32, 0.22, 0.13) * (0.8 + 0.25 * _h(plank, wx, s))
						c.a = 1.0
						if (y - y0) % 4 == 0:
							c = Color(0.15, 0.1, 0.06)
					else:
						var g := 0.1 + 0.05 * _h(x, y, s + 9)
						c = Color(g, g * 1.15, g * 1.4)
						if x == x0 + w / 2 or y == y0 + 6:
							c = Color(0.18, 0.18, 0.18)
					img.set_pixel(x, y, c)
			for x in range(x0 - 2, x0 + w + 2):
				var c2 := img.get_pixel(x, y0 + h + 1)
				img.set_pixel(x, y0 + h + 1, c2.darkened(0.35))
				for d in 4:
					if _h(x, d, s + 40) > 0.75:
						_put(img, x, y0 + h + 2 + d, img.get_pixel(x, y0 + h + 2 + d).darkened(0.18))
	return img


static func poster(s: int) -> Image:
	var w := 64
	var h := 96
	var img := _img(w, h)
	var cx := 32.0
	var cy := 30.0
	var red := Color(0.62, 0.08, 0.06)
	var cream := Color(0.88, 0.82, 0.66)
	var sil := Color(0.24, 0.03, 0.03)
	for y in h:
		for x in w:
			var n := fbm(x, y, 64, 16.0, 2, s)
			var c := red * (0.85 + 0.3 * n)
			if y < 62:
				var ang := atan2(y - cy, x - cx)
				if int(floor((ang + PI) / (TAU / 20.0))) % 2 == 0:
					c = Color(0.85, 0.36, 0.12) * (0.9 + 0.2 * n)
			var hx := (x - cx) / 8.0
			var hy := (y - cy) / 9.5
			if hx * hx + hy * hy < 1.0:
				c = sil
			if y >= 38 and y < 62:
				var hw := 7.0 + (y - 38) * 0.9
				if absf(x - cx) < hw:
					c = sil
			if y >= 62 and y < 92 and x >= 4 and x < 60:
				c = cream * (0.9 + 0.15 * n)
			if x < 2 or x >= w - 2 or y < 2 or y >= h - 2:
				c = cream
			c.a = 1.0
			img.set_pixel(x, y, c)
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	for row in 3:
		for k in 8:
			if row == 2 and k > 5:
				continue
			glyph(img, 7 + k * 6, 66 + row * 8, rng.randi_range(0, ALPHABET_SIZE - 1), Color(0.45, 0.05, 0.04))
	for y in h:
		for x in w:
			var wear := fbm(x, y, 64, 16.0, 3, s + 50)
			if wear > 0.66:
				var c := img.get_pixel(x, y).lerp(Color(0.7, 0.66, 0.55), 0.7)
				img.set_pixel(x, y, c)
			elif wear > 0.62:
				img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.3))
	return img


static func banner(s: int) -> Image:
	var w := 32
	var h := 128
	var img := _img(w, h)
	var gold := Color(0.85, 0.66, 0.25)
	for y in h:
		for x in w:
			var n := fbm(x, y, 32, 8.0, 2, s)
			var c := Color(0.6, 0.07, 0.05) * (0.8 + 0.35 * n)
			if y > 100:
				c = c.darkened((y - 100) / 60.0)
			if x == 2 or x == w - 3:
				c = gold
			var dx := x - 16.0
			var dy := y - 16.0
			var r := sqrt(dx * dx + dy * dy)
			if r < 9.0 and r > 7.0:
				c = gold
			if r < 3.0:
				c = gold
			c.a = 1.0
			img.set_pixel(x, y, c)
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	for k in 5:
		glyph(img, 10, 34 + k * 18, rng.randi_range(0, ALPHABET_SIZE - 1), Color(0.92, 0.86, 0.7), 3)
	return img


static func noisy(size: int, s: int, base: Color, amount: float, weave: bool = false) -> Image:
	var img := _img(size, size)
	for y in size:
		for x in size:
			var v := 1.0 - amount * 0.5 + amount * fbm(x, y, size, 8.0, 3, s)
			if weave:
				v *= 0.9 + 0.12 * float((x + y) % 2)
			img.set_pixel(x, y, Color(base.r * v, base.g * v, base.b * v))
	return img


static func rusty(size: int, s: int, base: Color, rust: Color, amount: float) -> Image:
	var img := noisy(size, s, base, 0.35)
	for y in size:
		for x in size:
			var r := fbm(x, y, size, 8.0, 3, s + 31)
			if r > 1.0 - amount:
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(rust, clampf((r - (1.0 - amount)) * 5.0, 0.0, 0.9)))
	return img


static func stripes(s: int) -> Image:
	var img := _img(32, 16)
	for y in 16:
		for x in 32:
			var red := ((x + y) / 8) % 2 == 0
			var c := Color(0.7, 0.1, 0.08) if red else Color(0.85, 0.84, 0.8)
			c = c.darkened(0.35 * fbm(x, y, 16, 8.0, 2, s))
			img.set_pixel(x, y, c)
	return img


static func glow(c: Color) -> Image:
	var img := _img(8, 8)
	img.fill(Color(c.r, c.g, c.b, 0.0))
	return img


static func make_all() -> Dictionary:
	var imgs := {
		"concrete": concrete(64, 1, Color(0.5, 0.49, 0.47), 1.0),
		"concrete_dark": concrete(64, 2, Color(0.38, 0.37, 0.36), 1.6),
		"asphalt": asphalt(64, 3),
		"facade": facade(128, 4),
		"poster": poster(5),
		"banner": banner(6),
		"metal": rusty(32, 7, Color(0.36, 0.34, 0.32), Color(0.45, 0.22, 0.1), 0.45),
		"car": rusty(32, 8, Color(0.55, 0.6, 0.5), Color(0.4, 0.2, 0.1), 0.35),
		"cloth": noisy(32, 9, Color(0.33, 0.35, 0.24), 0.4, true),
		"cloth_dark": noisy(32, 10, Color(0.2, 0.22, 0.15), 0.4, true),
		"skin": noisy(16, 11, Color(0.76, 0.6, 0.48), 0.2),
		"stripes": stripes(12),
		"bronze": rusty(32, 13, Color(0.24, 0.2, 0.13), Color(0.3, 0.42, 0.34), 0.5),
		"dark": noisy(16, 14, Color(0.08, 0.08, 0.09), 0.3),
		"glow": glow(Color(1.0, 0.9, 0.7)),
		"fire": glow(Color(1.0, 0.5, 0.15)),
	}
	var out := {}
	for k in imgs:
		out[k] = ImageTexture.create_from_image(imgs[k])
	return out
