extends RefCounted
## Geometry helpers for the style toys plus the placeholder boulevard (Stav: concrete capital,
## hints of nature, faded art-deco and pastel, coastal: "North Korea meets Miami").
## Faces are subdivided (~2.5 m) so per-vertex lighting has something to work with.

const UVM := {
	"concrete": 2.5, "concrete_dark": 2.5, "asphalt": 4.0, "facade": 12.0,
	"metal": 1.0, "car": 1.5, "cloth": 0.6, "cloth_dark": 0.6, "skin": 0.4,
	"dark": 1.0, "deco_pink": 8.0, "deco_mint": 8.0, "deco_blue": 8.0, "deco_trim": 2.5,
	"palm_trunk": 1.2, "sea": 12.0, "red": 1.0, "figure": 1.0, "figure_guard": 1.0, "siren": 1.0,
}

var sts := {}


func _st(key: String) -> SurfaceTool:
	if not sts.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		sts[key] = st
	return sts[key]


func _v(st: SurfaceTool, p: Vector3, n: Vector3, uv: Vector2, xf: Transform3D) -> void:
	st.set_normal((xf.basis * n).normalized())
	st.set_uv(uv)
	st.add_vertex(xf * p)


func quad(key: String, o: Vector3, u: Vector3, v: Vector3, n: Vector3, xf := Transform3D.IDENTITY, seg := 2.5, fit := false) -> void:
	var st := _st(key)
	var uvm: float = UVM.get(key, 1.0)
	var nu := maxi(1, ceili(u.length() / seg))
	var nv := maxi(1, ceili(v.length() / seg))
	for i in nu:
		for j in nv:
			for c in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var s := float(c.x) / nu
				var t := float(c.y) / nv
				var uv: Vector2
				if fit:
					uv = Vector2(s, 1.0 - t)
				else:
					uv = Vector2(s * u.length() / uvm, -t * v.length() / uvm)
				_v(st, o + u * s + v * t, n, uv, xf)


func box(key: String, c: Vector3, size: Vector3, xf := Transform3D.IDENTITY, seg := 2.5, skip_bottom := false) -> void:
	var h := size * 0.5
	for n in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK, Vector3.UP, Vector3.DOWN]:
		if skip_bottom and n == Vector3.DOWN:
			continue
		var u: Vector3
		var v: Vector3
		if absf(n.y) > 0.5:
			u = Vector3(size.x, 0, 0)
			v = Vector3(0, 0, -size.z)
		else:
			var ud: Vector3 = (-n).cross(Vector3.UP)
			u = ud * absf(ud.dot(size))
			v = Vector3(0, size.y, 0)
		var o: Vector3 = c + n * absf(n.dot(h)) - u * 0.5 - v * 0.5
		quad(key, o, u, v, n, xf, seg)


func prism(key: String, base: Vector3, axis: Vector3, r0: float, r1: float, sides: int, xf := Transform3D.IDENTITY, caps := true) -> void:
	var st := _st(key)
	var uvm: float = UVM.get(key, 1.0)
	var a := axis.normalized()
	var t := a.cross(Vector3.UP)
	if t.length() < 0.01:
		t = a.cross(Vector3.RIGHT)
	t = t.normalized()
	var b := a.cross(t)
	var top := base + axis
	var circ := TAU * maxf(r0, r1)
	var vv := axis.length() / uvm
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var d0 := t * cos(a0) + b * sin(a0)
		var d1 := t * cos(a1) + b * sin(a1)
		var p00 := base + d0 * r0
		var p01 := top + d0 * r1
		var p10 := base + d1 * r0
		var p11 := top + d1 * r1
		var u0 := float(i) / sides * circ / uvm
		var u1 := float(i + 1) / sides * circ / uvm
		_v(st, p00, d0, Vector2(u0, 0), xf)
		_v(st, p10, d1, Vector2(u1, 0), xf)
		_v(st, p11, d1, Vector2(u1, -vv), xf)
		_v(st, p00, d0, Vector2(u0, 0), xf)
		_v(st, p11, d1, Vector2(u1, -vv), xf)
		_v(st, p01, d0, Vector2(u0, -vv), xf)
		if caps:
			var c0 := Vector2(0.5 + cos(a0) * 0.5, 0.5 + sin(a0) * 0.5)
			var c1 := Vector2(0.5 + cos(a1) * 0.5, 0.5 + sin(a1) * 0.5)
			_v(st, base, -a, Vector2(0.5, 0.5), xf)
			_v(st, p00, -a, c0, xf)
			_v(st, p10, -a, c1, xf)
			_v(st, top, a, Vector2(0.5, 0.5), xf)
			_v(st, p01, a, c0, xf)
			_v(st, p11, a, c1, xf)


## Placeholder person: grey blocks, 1.75 m, facing +Z. Looks are still open with Stav.
func figure(key: String, xf: Transform3D) -> void:
	for sx in [-1.0, 1.0]:
		box(key, Vector3(0.11 * sx, 0.45, 0), Vector3(0.17, 0.9, 0.2), xf)
		box(key, Vector3(0.33 * sx, 1.12, 0), Vector3(0.12, 0.6, 0.14), xf)
	box(key, Vector3(0, 1.15, 0), Vector3(0.48, 0.62, 0.26), xf)
	box(key, Vector3(0, 1.6, 0), Vector3(0.2, 0.24, 0.22), xf)


func palm(base: Vector3, lean: Vector3, h: float, seed_val: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var p := base
	var segs := 5
	for i in segs:
		var f := float(i + 1) / segs
		var step := Vector3(0, h / segs, 0) + lean * (f * f) * (h / segs) * 0.25
		prism("palm_trunk", p, step, lerpf(0.2, 0.12, float(i) / segs), lerpf(0.2, 0.12, f), 6, Transform3D.IDENTITY, false)
		p += step
	var n := 8
	for k in n:
		var ang := TAU * k / n + rng.randf_range(-0.2, 0.2)
		var out := Vector3(cos(ang), 0, sin(ang))
		var side := out.cross(Vector3.UP).normalized() * 0.32
		var mid := p + out * 1.3 + Vector3(0, 0.35, 0)
		var tip := p + out * 2.5 + Vector3(0, -0.9 - rng.randf() * 0.5, 0)
		# two quads per frond: rising half, then drooping half (frond texture fit over both)
		_frond(p, mid, side, 0.0, 0.5)
		_frond(mid, tip, side, 0.5, 1.0)


func _frond(a: Vector3, b: Vector3, side: Vector3, v0: float, v1: float) -> void:
	var st := _st("palm_leaf")
	var n := (b - a).cross(side).normalized()
	if n.y < 0:
		n = -n
	var p := [a - side, a + side, b + side, b - side]
	var uv := [Vector2(0, v0), Vector2(1, v0), Vector2(1, v1), Vector2(0, v1)]
	for i in [0, 1, 2, 0, 2, 3]:
		_v(st, p[i], n, uv[i], Transform3D.IDENTITY)


## Art-deco block: pastel stucco, white "eyebrow" ledges, a stepped parapet and a center fin.
func deco_block(key: String, c: Vector3, size: Vector3, facing: Vector3) -> void:
	box(key, c + Vector3(0, size.y / 2, 0), size, Transform3D.IDENTITY, 4.0, true)
	var front := c + facing * (absf(facing.dot(size)) / 2)
	var along := Vector3(absf(facing.z), 0, absf(facing.x))
	var width := absf(along.dot(size))
	var floors := int(size.y / 4.0)
	for f in range(1, floors + 1):
		var y := f * 4.0 - 0.1
		box("deco_trim", front + facing * 0.25 + Vector3(0, y, 0), along * width * 0.92 + facing.abs() * 0.5 + Vector3(0, 0.12, 0))
	box("deco_trim", front + facing * 0.3 + Vector3(0, size.y / 2 + 1.0, 0), along * 0.6 + facing.abs() * 0.6 + Vector3(0, size.y + 2.0, 0))
	box(key, c + Vector3(0, size.y + 0.6, 0), along * width * 0.6 + facing.abs() * absf(facing.dot(size)) * 0.6 + Vector3(0, 1.2, 0))
	box(key, c + Vector3(0, size.y + 1.6, 0), along * width * 0.3 + facing.abs() * absf(facing.dot(size)) * 0.3 + Vector3(0, 0.8, 0))


## The test boulevard. Everything here is a placeholder to judge the look, not level design.
## Returns the siren lights (only lit during a manhunt).
func build(parent: Node3D, mats: Dictionary) -> Array:
	var sirens := []
	# Ground: road, sidewalks, median with palms, seafront promenade
	quad("asphalt", Vector3(-8, 0, 14), Vector3(16, 0, 0), Vector3(0, 0, -72), Vector3.UP, Transform3D.IDENTITY, 2.0)
	box("concrete", Vector3(-10, 0.075, -22), Vector3(4, 0.15, 72), Transform3D.IDENTITY, 2.0, true)
	box("concrete", Vector3(10, 0.075, -22), Vector3(4, 0.15, 72), Transform3D.IDENTITY, 2.0, true)
	box("concrete", Vector3(0, 0.1, -22), Vector3(2.2, 0.2, 64), Transform3D.IDENTITY, 2.0, true)
	quad("concrete", Vector3(-40, 0, -58), Vector3(80, 0, 0), Vector3(0, 0, -12), Vector3.UP, Transform3D.IDENTITY, 3.0)
	box("concrete_dark", Vector3(0, 0.5, -70.3), Vector3(80, 1.0, 0.6), Transform3D.IDENTITY, 2.5, true)
	quad("sea", Vector3(-300, -0.6, -70.6), Vector3(600, 0, 0), Vector3(0, 0, -400), Vector3.UP, Transform3D.IDENTITY, 40.0)
	# Left: concrete housing blocks
	box("facade", Vector3(-20, 12, -8), Vector3(16, 24, 34), Transform3D.IDENTITY, 3.0, true)
	box("facade", Vector3(-20, 9, -42), Vector3(16, 18, 28), Transform3D.IDENTITY, 3.0, true)
	# Right: faded art-deco row
	deco_block("deco_pink", Vector3(20, 0, 2), Vector3(16, 12, 18), Vector3.LEFT)
	deco_block("deco_mint", Vector3(20, 0, -18), Vector3(16, 16, 18), Vector3.LEFT)
	deco_block("deco_blue", Vector3(20, 0, -40), Vector3(16, 12, 22), Vector3.LEFT)
	# Behind the player
	box("facade", Vector3(0, 10, 20), Vector3(70, 20, 10), Transform3D.IDENTITY, 3.0, true)
	# Seafront: a tall concrete tour landmark (placeholder) with red banners
	box("concrete", Vector3(-24, 0.5, -63), Vector3(8, 1, 8), Transform3D.IDENTITY, 2.5, true)
	box("concrete", Vector3(-24, 15.5, -63), Vector3(3.6, 29, 3.6), Transform3D.IDENTITY, 2.5, true)
	quad("red", Vector3(-25.5, 8, -61.18), Vector3(3.0, 0, 0), Vector3(0, 14, 0), Vector3.BACK, Transform3D.IDENTITY, 4.0)
	# Palms: sidewalks and median
	var i := 0
	for z in [-4.0, -16.0, -28.0, -40.0, -52.0]:
		palm(Vector3(0, 0.2, z), Vector3(0.4, 0, -0.2), 7.5, 100 + i)
		palm(Vector3(10.8, 0.15, z - 6.0), Vector3(-0.5, 0, 0.3), 8.5, 200 + i)
		i += 1
	palm(Vector3(-10, 0, -60), Vector3(0.3, 0, -0.3), 9.0, 300)
	palm(Vector3(12, 0, -62), Vector3(-0.4, 0, -0.2), 7.0, 301)
	# Red flags on poles (state red)
	for fz in [-10.0, -34.0]:
		for fx in [-8.6, 8.6]:
			prism("metal", Vector3(fx, 0, fz), Vector3(0, 6, 0), 0.06, 0.05, 6)
			quad("red", Vector3(fx, 4.4, fz), Vector3(0, 0, -1.6), Vector3(0, 1.4, 0), Vector3.RIGHT, Transform3D.IDENTITY, 4.0)
	# Loudspeaker poles with siren lamps (sirens only lit in a manhunt)
	for lp in [Vector3(8.4, 0, -2), Vector3(-8.4, 0, -22), Vector3(8.4, 0, -44), Vector3(-8.4, 0, -56)]:
		prism("metal", lp, Vector3(0, 7.0, 0), 0.1, 0.08, 6)
		var to_road := Vector3(-signf(lp.x), 0, 0)
		prism("metal", lp + Vector3(0, 6.6, 0), to_road * 0.6 + Vector3(0, -0.1, 0.3), 0.08, 0.3, 8)
		box("siren", lp + Vector3(0, 7.2, 0), Vector3(0.3, 0.3, 0.3))
		sirens.append({"pos": lp + Vector3(0, 7.2, 0) + to_road * 0.4, "range": 16.0, "color": Color(1.0, 0.12, 0.08), "energy": 3.0})
	# Placeholder people (looks are open with Stav): a few citizens, one guard
	figure("figure", Transform3D(Basis(Vector3.UP, 0.3), Vector3(-9.5, 0.15, -14)))
	figure("figure", Transform3D(Basis(Vector3.UP, -0.6), Vector3(-10.4, 0.15, -15.2)))
	figure("figure", Transform3D(Basis(Vector3.UP, 2.6), Vector3(9.3, 0.15, -30)))
	figure("figure_guard", Transform3D(Basis(Vector3.UP, 0.1), Vector3(2.5, 0, -24)))

	for key in sts:
		var mi := MeshInstance3D.new()
		mi.mesh = sts[key].commit()
		mi.material_override = mats[key]
		mi.extra_cull_margin = 2.0
		parent.add_child(mi)
	return sirens
