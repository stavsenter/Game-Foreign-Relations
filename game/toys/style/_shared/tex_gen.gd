extends RefCounted
## Procedural low-res textures for the style toys (64-128 px, tileable).
## Alpha: 1 normal, 0.5 self-lit, 0 cut out.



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
						c = Color(1.0, 0.8, 0.45, 0.5)
						if x - x0 < 4 or x - x0 > w - 5:
							c = Color(0.8, 0.42, 0.22, 0.5)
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


static func glow(c: Color) -> Image:
	var img := _img(8, 8)
	img.fill(Color(c.r, c.g, c.b, 0.5))
	return img




## Faded stucco with horizontal "speed line" grooves and a ribbon window band.
## Greyish-white so the material tint gives it its pastel.
static func deco(size: int, s: int) -> Image:
	var img := _img(size, size)
	for y in size:
		for x in size:
			var n := fbm(x, y, size, 16.0, 3, s)
			var v := 0.82 + 0.2 * n
			var c := Color(v, v, v * 0.97)
			var st := fbm(x, y, size, 32.0, 2, s + 5)
			if st > 0.6:
				c = c.lerp(Color(0.45, 0.4, 0.33), clampf((st - 0.6) * 2.2, 0.0, 0.7))
			var col := vnoise(x, 0, 4.0, size / 4, s + 7)
			c = c.darkened(clampf((col - 0.6) * 1.5, 0.0, 0.3) * (y / float(size)))
			if y % 32 in [3, 6]:
				c = c.darkened(0.25)
			if y % 32 >= 12 and y % 32 < 24:
				var g := 0.12 + 0.06 * _h(x, y, s)
				c = Color(g, g * 1.1, g * 1.25)
				if x % 16 == 0 or y % 32 == 12:
					c = Color(0.75, 0.74, 0.7)
			img.set_pixel(x, y, c)
	return img


static func palm_trunk(s: int) -> Image:
	var img := _img(16, 32)
	for y in 32:
		for x in 16:
			var v := 0.75 + 0.3 * fbm(x, y, 16, 8.0, 2, s)
			if y % 4 == 0:
				v *= 0.6
			img.set_pixel(x, y, Color(0.42 * v, 0.36 * v, 0.28 * v))
	return img


## Frond: a stem down the middle, leaflets out to the sides, gaps cut out (alpha 0).
static func palm_leaf(s: int) -> Image:
	var w := 16
	var h := 64
	var img := _img(w, h)
	img.fill(Color(0, 0, 0, 0))
	for y in h:
		var reach := int(round((w / 2.0 - 1.0) * sin(PI * float(y) / h)))
		for x in w:
			var d := absi(x - w / 2)
			var leaflet := (y + d) % 4 != 0
			if d <= reach and leaflet:
				var v := 0.7 + 0.35 * _h(x, y, s)
				var dry := clampf(float(d) / (w / 2.0) - 0.4, 0.0, 1.0) * 0.6
				var c := Color(0.22, 0.36, 0.14).lerp(Color(0.5, 0.45, 0.24), dry) * v
				c.a = 1.0
				img.set_pixel(x, y, c)
		img.set_pixel(w / 2, y, Color(0.35, 0.32, 0.18))
	return img


static func sea(s: int) -> Image:
	var img := _img(64, 64)
	for y in 64:
		for x in 64:
			var n := fbm(x, y * 4.0, 64, 16.0, 3, s)
			var v := 0.8 + 0.35 * n
			var c := Color(0.3 * v, 0.42 * v, 0.46 * v)
			if _h(x, y, s + 1) > 0.97:
				c = Color(0.8, 0.82, 0.8)
			img.set_pixel(x, y, c)
	return img


static func flat(c: Color, s: int, amount: float) -> Image:
	return noisy(16, s, c, amount)


static func make_all() -> Dictionary:
	var imgs := {
		"concrete": concrete(64, 1, Color(0.6, 0.59, 0.56), 1.0),
		"concrete_dark": concrete(64, 2, Color(0.45, 0.44, 0.42), 1.6),
		"asphalt": asphalt(64, 3),
		"facade": facade(128, 4),
		"deco_pink": deco(64, 5),
		"deco_mint": deco(64, 6),
		"deco_blue": deco(64, 7),
		"deco_trim": concrete(64, 8, Color(0.9, 0.88, 0.82), 0.6),
		"palm_trunk": palm_trunk(9),
		"palm_leaf": palm_leaf(10),
		"sea": sea(11),
		"metal": rusty(32, 12, Color(0.4, 0.38, 0.35), Color(0.45, 0.22, 0.1), 0.45),
		"red": flat(Color(0.62, 0.08, 0.06), 13, 0.3),
		"figure": flat(Color(0.5, 0.5, 0.5), 14, 0.2),
		"figure_guard": flat(Color(0.3, 0.32, 0.25), 15, 0.2),
		"dark": flat(Color(0.08, 0.08, 0.09), 16, 0.3),
		"siren": glow(Color(1.0, 0.15, 0.1)),
	}
	var out := {}
	for k in imgs:
		out[k] = ImageTexture.create_from_image(imgs[k])
	return out
