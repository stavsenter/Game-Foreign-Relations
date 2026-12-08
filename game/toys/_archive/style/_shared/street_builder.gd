extends RefCounted
## Builds the look-test street out of boxes and prisms: brutalist blocks, propaganda
## posters, a checkpoint with a guard, an overturned car, a Leader statue.
## Faces are subdivided (~2.5 m) so per-vertex lighting has something to work with.

const UVM := {
	"concrete": 2.5, "concrete_dark": 2.5, "asphalt": 4.0, "facade": 12.0,
	"metal": 1.0, "car": 1.5, "cloth": 0.6, "cloth_dark": 0.6, "skin": 0.4,
	"stripes": 1.0, "bronze": 1.0, "dark": 1.0, "glow": 1.0, "fire": 1.0,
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


func humanoid(xf: Transform3D, statue: bool) -> void:
	var body := "bronze" if statue else "cloth"
	var dark := "bronze" if statue else "dark"
	var skin := "bronze" if statue else "skin"
	var cap := "bronze" if statue else "cloth_dark"
	for sx in [-1.0, 1.0]:
		box(body, Vector3(0.11 * sx, 0.45, 0), Vector3(0.18, 0.8, 0.2), xf)
		box(dark, Vector3(0.11 * sx, 0.09, 0.04), Vector3(0.2, 0.18, 0.3), xf)
	box(body, Vector3(0, 1.17, 0), Vector3(0.52, 0.66, 0.3), xf)
	if statue:
		box(body, Vector3(0, 0.72, -0.02), Vector3(0.6, 0.56, 0.36), xf)
	else:
		box(dark, Vector3(0, 0.88, 0), Vector3(0.54, 0.07, 0.32), xf)
	box(skin, Vector3(0, 1.6, 0), Vector3(0.22, 0.26, 0.24), xf)
	box(cap, Vector3(0, 1.77, 0), Vector3(0.27, 0.08, 0.29), xf)
	box(dark, Vector3(0, 1.735, 0.16), Vector3(0.24, 0.02, 0.1), xf)
	box(body, Vector3(-0.34, 1.16, 0), Vector3(0.14, 0.62, 0.16), xf)
	if statue:
		var arm := xf * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-140)), Vector3(0.34, 1.45, 0))
		box(body, Vector3(0, -0.31, 0), Vector3(0.14, 0.62, 0.16), arm)
	else:
		box(body, Vector3(0.34, 1.16, 0), Vector3(0.14, 0.62, 0.16), xf)
		var rifle := xf * Transform3D(Basis(Vector3.BACK, deg_to_rad(25)), Vector3(0.0, 1.15, -0.2))
		box("dark", Vector3.ZERO, Vector3(0.06, 1.0, 0.07), rifle)


func car(xf: Transform3D) -> void:
	box("car", Vector3(0, 0.55, 0), Vector3(1.7, 0.6, 4.3), xf)
	box("car", Vector3(0, 1.15, -0.2), Vector3(1.45, 0.6, 2.2), xf)
	box("dark", Vector3(0, 1.15, -0.2), Vector3(1.47, 0.38, 2.24), xf)
	for wx in [-0.86, 0.86]:
		for wz in [-1.35, 1.35]:
			prism("dark", Vector3(wx - 0.1 * signf(wx), 0.32, wz), Vector3(0.2 * signf(wx), 0, 0), 0.32, 0.32, 8, xf)
	box("metal", Vector3(0, 0.4, 2.18), Vector3(1.75, 0.12, 0.1), xf)
	box("metal", Vector3(0, 0.4, -2.18), Vector3(1.75, 0.12, 0.1), xf)
	box("glow", Vector3(0.6, 0.62, 2.16), Vector3(0.25, 0.15, 0.04), xf)


func build(parent: Node3D, mats: Dictionary) -> Array:
	var L := []
	# Ground
	quad("asphalt", Vector3(-7, 0, 14), Vector3(14, 0, 0), Vector3(0, 0, -64), Vector3.UP, Transform3D.IDENTITY, 2.0)
	box("concrete", Vector3(-8.5, 0.075, -18), Vector3(3, 0.15, 64), Transform3D.IDENTITY, 2.0, true)
	box("concrete", Vector3(8.5, 0.075, -18), Vector3(3, 0.15, 64), Transform3D.IDENTITY, 2.0, true)
	quad("concrete", Vector3(-30, 0, -50), Vector3(60, 0, 0), Vector3(0, 0, -28), Vector3.UP, Transform3D.IDENTITY, 3.0)
	# Buildings
	box("facade", Vector3(-17, 10.5, -18), Vector3(14, 21, 64), Transform3D.IDENTITY, 3.0, true)
	box("concrete_dark", Vector3(10.4, 1.6, -1.5), Vector3(0.8, 3.2, 31), Transform3D.IDENTITY, 2.0, true)
	box("facade", Vector3(18, 4.5, -1.5), Vector3(12, 9, 31), Transform3D.IDENTITY, 3.0, true)
	box("facade", Vector3(17, 9, -34), Vector3(14, 18, 32), Transform3D.IDENTITY, 3.0, true)
	box("facade", Vector3(0, 15, -80), Vector3(64, 30, 10), Transform3D.IDENTITY, 3.0, true)
	box("facade", Vector3(-28, 12, -63), Vector3(12, 24, 26), Transform3D.IDENTITY, 3.0, true)
	box("facade", Vector3(28, 12, -63), Vector3(12, 24, 26), Transform3D.IDENTITY, 3.0, true)
	box("facade", Vector3(0, 10, 20), Vector3(64, 20, 10), Transform3D.IDENTITY, 3.0, true)
	box("facade", Vector3(-14, 22, -112), Vector3(14, 44, 14), Transform3D.IDENTITY, 4.0, true)
	box("facade", Vector3(22, 28, -122), Vector3(16, 56, 16), Transform3D.IDENTITY, 4.0, true)
	# Posters on the right wall (face -X) and one on the left block (face +X)
	for i in 3:
		var zc := -1.0 - i * 4.5
		quad("poster", Vector3(9.98, 0.7, zc - 0.7), Vector3(0, 0, 1.4), Vector3(0, 2.1, 0), Vector3.LEFT, Transform3D.IDENTITY, 10.0, true)
	quad("poster", Vector3(-9.98, 0.8, -19.3), Vector3(0, 0, -1.4), Vector3(0, 2.1, 0), Vector3.RIGHT, Transform3D.IDENTITY, 10.0, true)
	# Banners on the end facade (face +Z)
	for bx in [-12.0, 0.0, 12.0]:
		quad("banner", Vector3(bx - 1.75, 8, -74.98), Vector3(3.5, 0, 0), Vector3(0, 14, 0), Vector3.BACK, Transform3D.IDENTITY, 4.0, true)
	# Leader statue
	box("concrete", Vector3(0, 0.25, -62), Vector3(9, 0.5, 9), Transform3D.IDENTITY, 2.5, true)
	box("concrete", Vector3(0, 1.75, -62), Vector3(5, 2.5, 5), Transform3D.IDENTITY, 2.5, true)
	humanoid(Transform3D(Basis.from_scale(Vector3.ONE * 3.2), Vector3(0, 3, -62)), true)
	L.append({"pos": Vector3(0, 0.6, -57.0), "range": 14.0, "color": Color(1.0, 0.82, 0.65), "energy": 4.0, "kind": "flood", "flicker": ""})
	L.append({"pos": Vector3(0, 3.0, -68.0), "range": 18.0, "color": Color(1.0, 0.75, 0.6), "energy": 2.2, "kind": "flood", "flicker": ""})
	# Street lamps
	for lp in [[Vector3(-8.2, 0, -6), ""], [Vector3(8.2, 0, -18), "bad"], [Vector3(-8.2, 0, -32), ""], [Vector3(8.2, 0, -44), ""]]:
		var p: Vector3 = lp[0]
		var side := -signf(p.x)
		prism("metal", p, Vector3(0, 6.2, 0), 0.09, 0.07, 6)
		box("metal", p + Vector3(side * 0.6, 6.15, 0), Vector3(1.3, 0.1, 0.12))
		box("glow", p + Vector3(side * 1.15, 6.0, 0), Vector3(0.45, 0.14, 0.25))
		L.append({"pos": p + Vector3(side * 1.15, 5.8, 0), "range": 14.0, "color": Color(1.0, 0.62, 0.28), "energy": 2.6, "kind": "lamp", "flicker": lp[1]})
	# Loudspeaker pole
	var sp := Vector3(8.4, 0, -3)
	prism("metal", sp, Vector3(0, 7.5, 0), 0.1, 0.08, 6)
	box("dark", sp + Vector3(0, 7.0, 0), Vector3(0.25, 0.4, 0.25))
	prism("metal", sp + Vector3(0, 7.0, 0), Vector3(-0.6, -0.15, 0.35), 0.08, 0.32, 8)
	prism("metal", sp + Vector3(0, 6.6, 0), Vector3(-0.5, -0.2, -0.45), 0.08, 0.32, 8)
	# Overturned car, burning
	car(Transform3D(Basis(Vector3.UP, deg_to_rad(28)) * Basis(Vector3.BACK, deg_to_rad(172)), Vector3(2.2, 1.42, -13)))
	prism("fire", Vector3(1.4, 0, -11.6), Vector3(0, 0.8, 0), 0.35, 0.02, 5)
	prism("fire", Vector3(2.9, 0, -12.2), Vector3(0.1, 0.5, 0), 0.25, 0.02, 5)
	L.append({"pos": Vector3(2.0, 0.6, -11.8), "range": 7.0, "color": Color(1.0, 0.45, 0.15), "energy": 2.2, "kind": "fire", "flicker": "fire"})
	# Debris
	box("concrete", Vector3(0, 0.2, 0), Vector3(0.6, 0.4, 0.5), Transform3D(Basis(Vector3.UP, 0.5), Vector3(-2.5, 0, -9)))
	box("concrete", Vector3(0, 0.15, 0), Vector3(0.4, 0.3, 0.7), Transform3D(Basis(Vector3.UP, 1.2), Vector3(4.6, 0, -16)))
	# Checkpoint
	box("concrete", Vector3(-6.2, 0.5, -24), Vector3(0.5, 1.0, 0.5), Transform3D.IDENTITY, 2.5, true)
	box("concrete", Vector3(0.2, 0.5, -24), Vector3(0.4, 1.0, 0.4), Transform3D.IDENTITY, 2.5, true)
	box("stripes", Vector3(-3.0, 1.0, -24), Vector3(6.4, 0.12, 0.12))
	box("concrete_dark", Vector3(-5.2, 1.3, -27.5), Vector3(2.2, 2.6, 2.2), Transform3D.IDENTITY, 2.5, true)
	box("metal", Vector3(-5.2, 2.7, -27.5), Vector3(2.6, 0.15, 2.6))
	quad("glow", Vector3(-5.9, 1.2, -26.38), Vector3(1.4, 0, 0), Vector3(0, 0.8, 0), Vector3.BACK)
	L.append({"pos": Vector3(-5.2, 1.9, -25.8), "range": 6.0, "color": Color(0.75, 0.95, 0.85), "energy": 1.6, "kind": "booth", "flicker": ""})
	humanoid(Transform3D(Basis(Vector3.UP, deg_to_rad(15)), Vector3(-3.2, 0, -22.6)), false)

	for key in sts:
		var mi := MeshInstance3D.new()
		mi.mesh = sts[key].commit()
		mi.material_override = mats[key]
		mi.extra_cull_margin = 2.0
		parent.add_child(mi)
	return L
