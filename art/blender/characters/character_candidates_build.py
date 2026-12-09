# Character CANDIDATES (not canon). Stav asked (2026-12-08) for a couple of models each of
# standard NPCs, soldiers, cultists and the slasher type, to pick from.
# Run headless:  blender -b --factory-startup -P character_candidates_build.py -- <out_dir>
# Builds 8 low-poly PS1-style figures in one .blend and renders two lineups.
import bpy, bmesh, math, sys, os
import numpy as np
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = argv[0] if argv else os.path.dirname(bpy.data.filepath)
os.makedirs(OUT, exist_ok=True)

for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)
scene = bpy.context.scene

# ------------------------------------------------------------ textures
TS = 32


def _noise(size, cell, seed):
    rng = np.random.default_rng(seed)
    n = int(size / cell) + 1
    g = rng.random((n, n))
    xs = np.linspace(0, n - 1, size, endpoint=False)
    i = xs.astype(int)
    t = xs - i
    t = t * t * (3 - 2 * t)
    a = g[i][:, i]; b = g[i][:, (i + 1) % n]; c = g[(i + 1) % n][:, i]; d = g[(i + 1) % n][:, (i + 1) % n]
    tx = t[None, :]; ty = t[:, None]
    return (a * (1 - tx) + b * tx) * (1 - ty) + (c * (1 - tx) + d * tx) * ty


def fbm(size, seed, cells=(8, 4, 2)):
    v = np.zeros((size, size)); amp = 1.0; tot = 0.0
    for k, c in enumerate(cells):
        v += _noise(size, c, seed + k * 31) * amp; tot += amp; amp *= 0.5
    return v / tot


def make_image(name, rgb):
    h, w, _ = rgb.shape
    img = bpy.data.images.new(name, w, h, alpha=True)
    px = np.ones((h, w, 4), dtype=np.float32)
    px[:, :, :3] = np.clip(rgb, 0, 1)
    img.pixels.foreach_set(px.ravel())
    img.pack()
    return img


def C(c):
    return np.array(c, dtype=float)[None, None, :]


def tex_cloth(seed, base, stains=0.4, fade=0.3):
    n = fbm(TS, seed)
    rgb = C(base) * (0.8 + 0.35 * n[..., None])
    f = fbm(TS, seed + 3, (16, 8))
    rgb = rgb * (1 - fade) + (rgb * 0.5 + 0.5 * C((0.75, 0.72, 0.66))) * fade * f[..., None]  # sun fade
    s = fbm(TS, seed + 7, (8, 4))
    m = np.clip((s - (1 - stains * 0.5)) * 6, 0, 1)[..., None]
    rgb = rgb * (1 - 0.45 * m)
    # rough weave rows
    rgb[::2] *= 0.94
    return rgb


def tex_skin(seed, base=(0.62, 0.48, 0.38), dirt=0.3):
    n = fbm(TS, seed)
    rgb = C(base) * (0.85 + 0.25 * n[..., None])
    d = fbm(TS, seed + 2, (8, 4))
    return rgb * (1 - dirt * np.clip(d - 0.4, 0, 1)[..., None])


def tex_metal(seed, base=(0.25, 0.25, 0.24)):
    n = fbm(TS, seed)
    rgb = C(base) * (0.7 + 0.5 * n[..., None])
    r = fbm(TS, seed + 4, (8, 4))
    rust = (r > 0.6)[..., None]
    return np.where(rust, C((0.38, 0.18, 0.08)) * (0.8 + 0.4 * n[..., None]), rgb)


def px(img, x, y, c):
    """paint pixel; (0,0) = top-left of a 16x16 face, image row 0 = bottom."""
    img[15 - y, x] = c


def face_tex(kind, skin=(0.62, 0.48, 0.38), seed=0):
    rng = np.random.default_rng(seed)
    base = C(skin) * (0.9 + 0.15 * fbm(16, seed + 1, (4, 2))[..., None])
    f = np.repeat(np.repeat(np.zeros((1, 1, 3)), 16, 0), 16, 1) + base
    dark = np.array((0.08, 0.06, 0.05)); white = np.array((0.85, 0.82, 0.75))
    if kind in ("tired", "stern", "smile", "host"):
        # hair band on top rows
        hair = np.array((0.08, 0.07, 0.06))
        for y in range(0, 3):
            for x in range(16):
                px(f, x, y, hair)
        # brows
        by = 6 if kind != "stern" else 6
        for x in (3, 4, 5, 10, 11, 12):
            px(f, x, by, dark * 1.5)
        if kind == "stern":
            px(f, 5, 7, dark); px(f, 10, 7, dark)
        # eyes
        for x in (4, 11):
            px(f, x, 8, dark)
            if kind == "smile":
                px(f, x - 1, 8, white); px(f, x + 1, 8, white)  # too-wide eyes
                px(f, x, 7, white); px(f, x, 9, white)
        if kind == "tired":
            for x in (3, 4, 5, 10, 11, 12):
                px(f, x, 9, np.array(skin) * 0.6)  # eye bags
        # nose
        px(f, 7, 10, np.array(skin) * 0.7); px(f, 8, 10, np.array(skin) * 0.7)
        # mouth
        if kind == "smile":
            red = np.array((0.7, 0.08, 0.08))
            for x in range(2, 14):
                px(f, x, 12, red)
            px(f, 1, 11, red); px(f, 14, 11, red); px(f, 0, 10, red); px(f, 15, 10, red)
            for x in range(4, 12, 2):
                px(f, x, 12, white)  # teeth
        elif kind == "host":
            for x in range(5, 11):
                px(f, x, 12, dark)
            px(f, 4, 11, dark); px(f, 11, 11, dark)  # gentle smile
            for x in range(4, 12):
                px(f, x, 14, np.array((0.15, 0.12, 0.1)))  # stubble
        else:
            for x in range(5, 11):
                px(f, x, 13 if kind == "tired" else 12, dark)
    elif kind == "sack":
        burlap = C((0.5, 0.42, 0.28)) * (0.8 + 0.4 * fbm(16, seed + 9, (4, 2))[..., None])
        f = burlap.copy()
        f[::2] *= 0.88
        f[:, ::3] *= 0.9
        thread = np.array((0.12, 0.05, 0.03))
        for x, y in ((3, 7), (4, 8), (5, 7), (4, 6), (10, 7), (11, 8), (12, 7), (11, 6)):
            px(f, x, y, thread)  # stitched X eyes
        for x in range(4, 12):
            px(f, x, 12, thread)
            if x % 2 == 0:
                px(f, x, 11, thread); px(f, x, 13, thread)  # stitched mouth
        for x, y in ((9, 13), (10, 14), (9, 15), (6, 14)):
            px(f, x, y, np.array((0.35, 0.05, 0.04)))  # old blood
    elif kind == "poster":
        # flat printed propaganda face: pale paper, crude ink features, red background ring
        paper = C((0.88, 0.8, 0.62)) * (0.92 + 0.1 * fbm(16, seed + 5, (4, 2))[..., None])
        f = paper.copy()
        ink = np.array((0.1, 0.08, 0.1)); red = np.array((0.7, 0.1, 0.08))
        for x in range(16):
            px(f, x, 0, red); px(f, x, 15, red)
        for y in range(16):
            px(f, 0, y, red); px(f, 15, y, red)
        for x in range(2, 14):
            px(f, x, 2, ink)  # hairline
        for x in (4, 5, 10, 11):
            px(f, x, 7, ink)
        px(f, 4, 8, ink); px(f, 11, 8, ink)
        for x in range(5, 11):
            px(f, x, 12, ink)
        px(f, 4, 11, ink); px(f, 11, 11, ink)
        for x, y in ((7, 5), (8, 9)):
            px(f, x, y, paper[0, 0] * 0.7)  # a fold crease
    return f


MATS = {}


def mat(name, rgb, emit=False):
    if name in MATS:
        return MATS[name]
    img = make_image("tx_" + name, rgb)
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = img
    t.interpolation = "Closest"
    nt.links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 1.0
    if emit:
        nt.links.new(t.outputs["Color"], bsdf.inputs["Emission Color"])
        bsdf.inputs["Emission Strength"].default_value = 2.0
    MATS[name] = m
    return m


# ------------------------------------------------------------ mesh builder
class Fig:
    def __init__(self, name, seed):
        self.name = name
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.verify()
        self.slots = []
        self.rng = np.random.default_rng(seed)

    def slot(self, m):
        if m not in self.slots:
            self.slots.append(m)
        return self.slots.index(m)

    def _finish(self, verts, faces, m, front_mat=None, jitter=0.008, rot=None, pivot=(0, 0, 0)):
        if rot is not None:
            bmesh.ops.rotate(self.bm, verts=verts, cent=Vector(pivot), matrix=rot)
        for v in verts:
            v.co += Vector(self.rng.uniform(-1, 1, 3)) * jitter
        idx = self.slot(m)
        for f in faces:
            f.material_index = idx
            n = f.normal
            for l, uv in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))):
                l[self.uv].uv = uv
        if front_mat is not None:
            self.bm.normal_update()
            fr = min(faces, key=lambda f: f.calc_center_median().y if abs(f.normal.y) > 0.5 else 9)
            fr.material_index = self.slot(front_mat)
            # orient UV so the image is upright: sort loops by position
            for l in fr.loops:
                co = l.vert.co
                cx = fr.calc_center_median()
                l[self.uv].uv = (0.0 if co.x < cx.x else 1.0, 1.0 if co.z > cx.z else 0.0)

    def box(self, c, s, m, taper=(1.0, 1.0), front_mat=None, rot=None, pivot=None, jitter=0.008):
        r = bmesh.ops.create_cube(self.bm, size=1.0)
        vs = r["verts"]
        for v in vs:
            if v.co.z > 0:
                v.co.x *= taper[0]; v.co.y *= taper[1]
        bmesh.ops.scale(self.bm, vec=Vector(s), verts=vs)
        bmesh.ops.translate(self.bm, vec=Vector(c), verts=vs)
        faces = list({f for v in vs for f in v.link_faces})
        self.bm.normal_update()
        self._finish(vs, faces, m, front_mat, jitter, rot, pivot if pivot else c)
        return vs

    def cyl(self, base, r, h, m, sides=6, r_top=None, rot=None, pivot=None, jitter=0.005):
        res = bmesh.ops.create_cone(self.bm, cap_ends=True, segments=sides,
                                    radius1=r, radius2=r if r_top is None else r_top, depth=h)
        vs = res["verts"]
        bmesh.ops.translate(self.bm, vec=Vector((base[0], base[1], base[2] + h / 2)), verts=vs)
        faces = list({f for v in vs for f in v.link_faces})
        self.bm.normal_update()
        self._finish(vs, faces, m, None, jitter, rot, pivot if pivot else base)
        return vs

    def loft(self, rings, mats, sides=8, rot=None, pivot=(0, 0, 0), jitter=0.004, caps=True):
        """rings: [(center, rx, ry)], mats: one material per segment (or one for all)."""
        if not isinstance(mats, (list, tuple)):
            mats = [mats] * (len(rings) - 1)
        cs = [Vector(c) for c, _, _ in rings]
        loops = []
        for i, (_c, rx, ry) in enumerate(rings):
            c = cs[i]
            a = cs[max(i - 1, 0)]; b = cs[min(i + 1, len(cs) - 1)]
            t = (b - a).normalized()
            xa = Vector((1, 0, 0))
            xa = (xa - t * xa.dot(t))
            if xa.length < 1e-4:
                xa = Vector((0, 1, 0)) - t * t.y
            xa.normalize()
            ya = t.cross(xa).normalized()
            ring = []
            for k in range(sides):
                ang = 2 * math.pi * k / sides + math.pi / sides
                ring.append(self.bm.verts.new(c + xa * (math.cos(ang) * rx) + ya * (math.sin(ang) * ry)))
            loops.append(ring)
        faces = []
        for i in range(len(loops) - 1):
            idx = self.slot(mats[i])
            for k in range(sides):
                q = (loops[i][k], loops[i][(k + 1) % sides], loops[i + 1][(k + 1) % sides], loops[i + 1][k])
                fc = self.bm.faces.new(q)
                fc.material_index = idx
                for l, uv in zip(fc.loops, ((k / sides, i / (len(loops) - 1)), ((k + 1) / sides, i / (len(loops) - 1)),
                                            ((k + 1) / sides, (i + 1) / (len(loops) - 1)), (k / sides, (i + 1) / (len(loops) - 1)))):
                    l[self.uv].uv = uv
                faces.append(fc)
        if caps:
            for ring, m in ((loops[0], mats[0]), (loops[-1], mats[-1])):
                if max(rings[0][1], rings[-1][1]) <= 0:
                    continue
                fc = self.bm.faces.new(ring)
                fc.material_index = self.slot(m)
        vs = [v for r in loops for v in r]
        if rot is not None:
            bmesh.ops.rotate(self.bm, verts=vs, cent=Vector(pivot), matrix=rot)
        for v in vs:
            v.co += Vector(self.rng.uniform(-1, 1, 3)) * jitter
        return vs

    def head(self, c, r, skin, face, hair=None, hair_line=0.35, rot=None, pivot=(0, 0, 0)):
        res = bmesh.ops.create_uvsphere(self.bm, u_segments=8, v_segments=6, radius=1.0)
        vs = res["verts"]
        for v in vs:
            v.co.x *= r[0]; v.co.y *= r[1]; v.co.z *= r[2]
            if v.co.z < -0.3 * r[2]:  # narrower jaw
                v.co.x *= 0.82
            if v.co.y < 0 and abs(v.co.z) < 0.2 * r[2] and abs(v.co.x) < 0.01:
                v.co.y -= 0.012  # nose ridge
            v.co += Vector(c)
        faces = list({fc for v in vs for fc in v.link_faces})
        self.bm.normal_update()
        for fc in faces:
            cen = fc.calc_center_median() - Vector(c)
            n = fc.normal
            if n.y < -0.3 and cen.z < hair_line * r[2] + 0.5 * r[2]:
                fc.material_index = self.slot(face)
            elif hair is not None and (cen.z > hair_line * r[2] or (n.y > 0.2 and cen.z > -0.45 * r[2]) or hair_line < 0):
                fc.material_index = self.slot(hair)
            else:
                fc.material_index = self.slot(skin)
            for l in fc.loops:
                p = l.vert.co - Vector(c)
                l[self.uv].uv = (0.5 + p.x / (2.1 * r[0]), 0.5 + p.z / (2.1 * r[2]))
        if rot is not None:
            bmesh.ops.rotate(self.bm, verts=vs, cent=Vector(pivot), matrix=rot)
        return vs

    def build(self, loc, rot_z=0.0):
        me = bpy.data.meshes.new(self.name)
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        self.bm.to_mesh(me)
        self.bm.free()
        for m in self.slots:
            me.materials.append(m)
        for p in me.polygons:
            p.use_smooth = False
        o = bpy.data.objects.new(self.name, me)
        scene.collection.objects.link(o)
        o.location = loc
        o.rotation_euler.z = rot_z
        o["candidate"] = 1
        return o


# ------------------------------------------------------------ body template
def body(f, coat, pants, shoes, skin, face, h=1.0, wide=1.0, hunch=0.0, arm_out=0.06,
         sleeves=None, long_coat=False, hair=None, hair_line=0.35):
    """Standard low-poly human, ~1.7 m at h=1. Faces -Y."""
    sleeves = sleeves or coat
    z = lambda v: v * h
    W = wide
    D = 1 + 0.35 * (W - 1)  # depth grows slower than width
    # legs: hip, thigh, knee, calf, ankle
    for sx in (-1, 1):
        x = sx * 0.095 * W
        f.loft([((x, 0, z(0.93)), 0.085 * W, 0.09 * D),
                ((x, 0, z(0.72)), 0.075 * W, 0.08 * D),
                ((x * 0.95, -0.01, z(0.5)), 0.055, 0.058),
                ((x * 0.93, 0.005, z(0.36)), 0.058, 0.062),
                ((x * 0.92, 0.01, z(0.1)), 0.04, 0.042)], pants)
        # foot: heel to toe
        f.loft([((x * 0.92, 0.04, z(0.06)), 0.045, 0.05),
                ((x * 0.92, -0.04, 0.05), 0.05, 0.045),
                ((x * 0.92, -0.15, 0.03), 0.045, 0.025)], shoes, sides=6)
    lean = Matrix.Rotation(hunch, 3, "X")
    hip = (0, 0, z(0.95))
    # pelvis + torso + neck (rings: crotch, hips, waist, chest, shoulders, collar, neck)
    f.loft([((0, 0, z(0.86)), 0.09 * W, 0.08 * D),
            ((0, 0, z(0.95)), 0.175 * W, 0.105 * D)], pants, caps=True)
    f.loft([((0, 0, z(0.95)), 0.175 * W, 0.105 * D),
            ((0, 0, z(1.08)), 0.155 * W, 0.1 * D),
            ((0, 0.0, z(1.25)), 0.18 * W, 0.115 * D),
            ((0, 0.01, z(1.39)), 0.2 * W, 0.1 * D),
            ((0, 0.01, z(1.45)), 0.085, 0.075),
            ((0, 0.01, z(1.47)), 0.055, 0.055),
            ((0, 0.0, z(1.55)), 0.05, 0.052)], [coat, coat, coat, coat, skin, skin], rot=lean, pivot=hip)
    if long_coat:
        f.loft([((0, 0, z(1.0)), 0.18 * W, 0.115 * D),
                ((0, 0, z(0.75)), 0.2 * W, 0.13 * D),
                ((0, 0.01, z(0.42)), 0.23 * W, 0.15 * D)], coat, caps=False)
    # head
    hc = Vector((0, -0.01, z(1.64)))
    hc = lean @ (hc - Vector(hip)) + Vector(hip)
    hs = 1 + 0.25 * (W - 1)
    f.head(tuple(hc), (0.092 * hs, 0.105 * hs, 0.118 * h * hs), skin, face, hair, hair_line)
    hy = (hc.y, hc.z)
    # arms: shoulder, upper arm, elbow, forearm, wrist, hand, fingertips
    for sx in (-1, 1):
        sh = Vector((sx * 0.19 * W, 0.01, z(1.385)))
        ar = lean
        rot_out = Matrix.Rotation(-sx * arm_out, 3, "Y")
        pts = [sh, sh + Vector((sx * 0.012, 0, -z(0.14))), sh + Vector((sx * 0.02, 0.0, -z(0.28))),
               sh + Vector((sx * 0.024, -0.03, -z(0.42))), sh + Vector((sx * 0.028, -0.04, -z(0.54)))]
        pts = [sh + rot_out @ (p - sh) for p in pts]
        rr = [(0.058 * W ** 0.5, 0.06), (0.05 * W ** 0.5, 0.052), (0.04, 0.042), (0.038, 0.036), (0.03, 0.026)]
        f.loft([(p, a, b) for p, (a, b) in zip(pts, rr)], sleeves, rot=ar, pivot=hip)
        hand = [pts[-1], pts[-1] + Vector((sx * 0.005, -0.005, -z(0.07))), pts[-1] + Vector((sx * 0.008, -0.01, -z(0.15)))]
        f.loft([(hand[0], 0.026, 0.02), (hand[1], 0.022, 0.042), (hand[2], 0.012, 0.03)], skin, sides=6, rot=ar, pivot=hip)
    return hy


# ------------------------------------------------------------ materials
SKIN = (0.62, 0.48, 0.38); SKIN2 = (0.55, 0.42, 0.33); SKIN_PALE = (0.66, 0.58, 0.5)
m_skin = mat("skin", tex_skin(1, SKIN)); m_skin2 = mat("skin_b", tex_skin(2, SKIN2)); m_skinp = mat("skin_pale", tex_skin(3, SKIN_PALE, 0.5))
m_worker = mat("cloth_worker_blue", tex_cloth(10, (0.27, 0.36, 0.48), 0.5, 0.5))
m_gray = mat("cloth_gray", tex_cloth(11, (0.42, 0.42, 0.4), 0.4, 0.2))
m_gray_dk = mat("cloth_gray_dark", tex_cloth(12, (0.25, 0.25, 0.25), 0.3, 0.1))
m_olive = mat("cloth_olive", tex_cloth(13, (0.3, 0.33, 0.2), 0.3, 0.25))
m_olive_dk = mat("cloth_olive_dark", tex_cloth(14, (0.2, 0.22, 0.14), 0.3, 0.1))
m_khaki = mat("cloth_khaki", tex_cloth(15, (0.5, 0.45, 0.32), 0.4, 0.3))
m_white = mat("cloth_undershirt", tex_cloth(16, (0.75, 0.72, 0.62), 0.9, 0.0))
m_apron = mat("cloth_apron", tex_cloth(17, (0.62, 0.58, 0.5), 1.0, 0.0))
m_robe = mat("cloth_robe_cream", tex_cloth(18, (0.7, 0.66, 0.55), 0.5, 0.2))
m_shoe = mat("leather_black", tex_cloth(19, (0.08, 0.07, 0.06), 0.2, 0.0))
m_boot = mat("leather_boot", tex_cloth(20, (0.12, 0.09, 0.06), 0.3, 0.0))
m_red = mat("cloth_red", tex_cloth(21, (0.6, 0.08, 0.07), 0.3, 0.1))
m_gold = mat("badge_gold", tex_cloth(22, (0.75, 0.6, 0.2), 0.0, 0.0))
m_metal = mat("metal_rust", tex_metal(23))
m_wood = mat("wood_stock", tex_cloth(24, (0.3, 0.18, 0.1), 0.2, 0.0))
m_flower = mat("flower_pink", tex_cloth(25, (0.9, 0.45, 0.55), 0.0, 0.0))
m_flower2 = mat("flower_yellow", tex_cloth(26, (0.9, 0.78, 0.3), 0.0, 0.0))
m_leaf = mat("leaf", tex_cloth(27, (0.25, 0.42, 0.2), 0.0, 0.0))
m_bag = mat("bag_canvas", tex_cloth(28, (0.45, 0.38, 0.26), 0.6, 0.2))
m_hair = mat("hair", tex_cloth(29, (0.07, 0.06, 0.05), 0.0, 0.0))

F_tired = mat("face_tired", face_tex("tired", SKIN, 40))
F_tired2 = mat("face_tired_b", face_tex("tired", SKIN2, 41))
F_stern = mat("face_stern", face_tex("stern", SKIN, 42))
F_stern2 = mat("face_stern_b", face_tex("stern", SKIN2, 43))
F_smile = mat("face_smile", face_tex("smile", SKIN, 44))
F_poster = mat("face_poster_mask", face_tex("poster", SKIN, 45))
F_host = mat("face_host", face_tex("host", SKIN_PALE, 46))
F_sack = mat("face_sack", face_tex("sack", SKIN, 47))

# ------------------------------------------------------------ the 8 candidates
X = [-5.25, -3.75, -2.25, -0.75, 0.75, 2.25, 3.75, 5.25]
LABELS = []

# hy = (head centre y, head centre z); head radius ~0.09 x 0.105 x 0.118*h
def cap_flat(f, hy, m, r=0.1):
    y, z = hy
    f.cyl((0, y, z + 0.04), r, 0.07, m, sides=8, r_top=r * 1.05)
    f.box((0, y - 0.13, z + 0.05), (0.17, 0.08, 0.015), m)


# 1. Worker: faded blue work uniform, flat cap, canvas bag, Leader pin
f = Fig("npc_1_worker", 1)
hy = body(f, m_worker, m_worker, m_shoe, m_skin, F_tired, hunch=0.08, hair=m_hair)
cap_flat(f, hy, m_worker)
f.box((0.08, -0.12, 1.28), (0.03, 0.015, 0.03), m_red)  # Leader pin
f.box((-0.3, -0.01, 0.78), (0.07, 0.2, 0.24), m_bag, taper=(0.9, 0.9))
f.box((-0.08, -0.005, 1.12), (0.02, 0.235, 0.6), m_bag, rot=Matrix.Rotation(0.42, 3, "Y"), pivot=(-0.08, 0, 1.12))
f.build((X[0], 0, 0)); LABELS.append("1 Worker")

# 2. Gray citizen: permitted gray clothes, short hair, ration tin
f = Fig("npc_2_gray_citizen", 2)
hy = body(f, m_gray, m_gray_dk, m_shoe, m_skin2, F_tired2, h=0.94, wide=0.9, hair=m_hair, hair_line=0.15)
f.box((0.07, -0.11, 1.18), (0.03, 0.015, 0.03), m_red)
f.cyl((0.24, -0.06, 0.62), 0.055, 0.1, m_metal, sides=6)  # ration tin
f.build((X[1], 0, 0)); LABELS.append("2 Gray citizen")

# 3. Soldier: olive uniform, oversized peaked cap, rifle on shoulder, boots
f = Fig("soldier_1_rifle", 3)
hy = body(f, m_olive, m_olive, m_boot, m_skin, F_stern, h=1.03, arm_out=0.04, hair=m_hair)
y, z = hy
f.cyl((0, y, z + 0.05), 0.098, 0.05, m_olive_dk, sides=8)
f.cyl((0, y + 0.01, z + 0.1), 0.115, 0.07, m_olive, sides=8, r_top=0.15)  # big peaked top
f.box((0, y - 0.12, z + 0.06), (0.16, 0.09, 0.015), m_shoe, rot=Matrix.Rotation(0.2, 3, "X"))  # visor
f.box((0, y - 0.13, z + 0.13), (0.03, 0.015, 0.03), m_red)  # cap star
for sx in (-1, 1):
    f.box((sx * 0.17, 0.01, 1.44), (0.09, 0.14, 0.02), m_red)  # shoulder boards
    f.loft([((sx * 0.095, 0, 0.42), 0.068, 0.072), ((sx * 0.09, 0.01, 0.06), 0.055, 0.06)], m_boot)  # tall boots
f.loft([((0, 0, 1.02), 0.165, 0.105), ((0, 0, 1.07), 0.16, 0.103)], m_shoe, sides=8)  # belt
rr = Matrix.Rotation(-0.35, 3, "Y")
f.box((0.12, 0.13, 1.2), (0.045, 0.05, 0.75), m_wood, rot=rr, pivot=(0.12, 0.13, 1.2))  # rifle across the back
f.box((0.2, 0.13, 1.55), (0.022, 0.022, 0.4), m_metal, rot=rr, pivot=(0.12, 0.13, 1.2))
f.build((X[2], 0, 0)); LABELS.append("3 Soldier")

# 4. Guard / street patrol: khaki, helmet, armband, baton
f = Fig("soldier_2_guard", 4)
hy = body(f, m_khaki, m_olive_dk, m_boot, m_skin2, F_stern2, h=1.0, wide=1.1, hair=m_hair)
y, z = hy
f.loft([((0, y, z - 0.005), 0.125, 0.135), ((0, y, z + 0.06), 0.11, 0.12), ((0, y, z + 0.12), 0.06, 0.065)], m_olive_dk, sides=8)  # helmet
f.loft([((-0.24, 0.01, 1.3), 0.06, 0.063), ((-0.243, 0.01, 1.22), 0.056, 0.058)], m_red, sides=8, rot=Matrix.Rotation(-0.06, 3, "Y"), pivot=(0, 0, 0.95))  # armband
f.loft([((0, 0, 1.0), 0.18, 0.11), ((0, 0, 1.05), 0.175, 0.108)], m_shoe, sides=8)
f.box((0.29, -0.04, 0.55), (0.035, 0.035, 0.42), m_wood, rot=Matrix.Rotation(-0.12, 3, "X"), pivot=(0.29, -0.04, 0.75))  # baton
f.box((-0.1, -0.11, 1.32), (0.05, 0.015, 0.06), m_gold)  # badge
f.build((X[3], 0, 0)); LABELS.append("4 Guard")

# 5. Cultist, "smiling one": gray clothes, pinned flowers, painted wide smile, bouquet
f = Fig("cultist_1_smiling", 5)
hy = body(f, m_gray, m_gray, m_shoe, m_skin, F_smile, arm_out=0.03, hair=m_hair)
y, z = hy
rng = np.random.default_rng(5)
for i in range(9):
    x = rng.uniform(-0.14, 0.14); zz = rng.uniform(1.05, 1.36)
    f.box((x, -0.115, zz), (0.04, 0.025, 0.04), m_flower if i % 2 else m_flower2, rot=Matrix.Rotation(rng.uniform(0, 1), 3, "Y"), pivot=(x, -0.115, zz))
for i in range(8):  # flower crown
    a = 2 * math.pi * i / 8
    f.box((math.cos(a) * 0.09, y + math.sin(a) * 0.1, z + 0.07), (0.04, 0.04, 0.035), m_flower2 if i % 2 else m_flower)
f.box((0, -0.17, 0.86), (0.035, 0.035, 0.25), m_leaf)  # bouquet stems
for i, (dx, dz) in enumerate(((-0.05, 1.0), (0.04, 1.02), (0, 1.06), (0.06, 0.97))):
    f.box((dx, -0.18, dz), (0.06, 0.05, 0.05), m_flower if i % 2 else m_red)
f.build((X[4], 0, 0)); LABELS.append("5 Smiling cultist")

# 6. Cultist, devout: long cream robe, hood, flat printed poster-face mask
f = Fig("cultist_2_poster_mask", 6)
hy = body(f, m_robe, m_robe, m_shoe, m_skin, F_poster, h=1.04, long_coat=True, arm_out=0.0, hair=m_robe, hair_line=-1)
y, z = hy
f.loft([((0, y + 0.02, 1.47), 0.17, 0.13), ((0, y + 0.03, z - 0.02), 0.125, 0.13), ((0, y + 0.04, z + 0.09), 0.1, 0.11),
        ((0, y + 0.06, z + 0.15), 0.03, 0.04)], m_robe, sides=8, caps=True)  # hood
f.box((0, y - 0.115, z + 0.005), (0.17, 0.015, 0.21), m_robe, front_mat=F_poster)  # mask plate
f.loft([((0, 0, 1.06), 0.165, 0.107), ((0, 0, 1.11), 0.163, 0.106)], m_red, sides=8)  # sash
f.box((0, -0.115, 1.27), (0.04, 0.015, 0.32), m_red)
f.build((X[5], 0, 0)); LABELS.append("6 Masked cultist")

# 7. Slasher, the host: big, stained undershirt and apron, kind face, meat hook
f = Fig("slasher_1_host", 7)
hy = body(f, m_white, m_gray_dk, m_shoe, m_skinp, F_host, h=1.1, wide=1.35, hunch=0.12, sleeves=m_skinp, hair=m_hair, hair_line=0.45)
f.box((0, -0.15, 0.98), (0.4, 0.025, 0.7), m_apron, taper=(0.8, 1), rot=Matrix.Rotation(0.06, 3, "X"), pivot=(0, -0.15, 0.98))
hx, hzz = 0.34, 0.76  # right hand
f.box((hx, -0.07, hzz), (0.035, 0.035, 0.14), m_wood)  # hook handle
f.box((hx, -0.07, hzz - 0.13), (0.015, 0.015, 0.14), m_metal)
f.box((hx, -0.12, hzz - 0.2), (0.015, 0.1, 0.015), m_metal)
f.box((hx, -0.17, hzz - 0.16), (0.015, 0.015, 0.08), m_metal)
f.build((X[6], 0, 0)); LABELS.append("7 The host")

# 8. Slasher, the sack: thin, too tall, burlap hood with stitched face, long coat, cleaver
f = Fig("slasher_2_sack", 8)
hy = body(f, m_gray_dk, m_gray_dk, m_boot, m_skinp, F_sack, h=1.18, wide=0.82, hunch=0.18, long_coat=True, arm_out=0.02, hair=m_bag, hair_line=-1)
y, z = hy
f.loft([((0, y + 0.01, z + 0.11), 0.045, 0.045), ((0, y + 0.015, z + 0.15), 0.022, 0.022), ((0, y + 0.03, z + 0.18), 0.035, 0.02)], m_bag, sides=6)  # sack knot
f.loft([((0, y + 0.01, z - 0.13), 0.08, 0.085), ((0, y + 0.01, z - 0.18), 0.1, 0.1)], m_bag, sides=8)  # sack hem on the neck
f.box((0.24, -0.08, 0.77), (0.03, 0.035, 0.12), m_wood)  # cleaver
f.box((0.24, -0.1, 0.6), (0.012, 0.13, 0.2), m_metal)
f.build((X[7], 0, 0)); LABELS.append("8 The sack")

# ------------------------------------------------------------ labels + floor
fl = bpy.data.meshes.new("floor")
bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=8); bm.to_mesh(fl); bm.free()
fo = bpy.data.objects.new("floor", fl); scene.collection.objects.link(fo)
fl.materials.append(mat("floor_concrete", tex_cloth(90, (0.2, 0.2, 0.19), 0.6, 0.0)))
m_lab = mat("label", np.ones((4, 4, 3)) * 0.85, emit=True)
for i, t in enumerate(LABELS):
    cu = bpy.data.curves.new("label_%d" % i, "FONT"); cu.body = t; cu.size = 0.16; cu.align_x = "CENTER"
    o = bpy.data.objects.new("label_%d" % i, cu); scene.collection.objects.link(o)
    o.location = (X[i], -0.5, 0.03); o.rotation_euler.x = math.radians(90); o.data.materials.append(m_lab)

# ------------------------------------------------------------ light + cameras
w = bpy.data.worlds.get("World") or bpy.data.worlds.new("World")
scene.world = w; w.use_nodes = True
bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs["Color"].default_value = (0.03, 0.03, 0.035, 1); bg.inputs["Strength"].default_value = 1.0


def add_light(name, typ, loc, rot, energy, color):
    d = bpy.data.lights.new(name, typ); d.energy = energy; d.color = color
    o = bpy.data.objects.new(name, d); scene.collection.objects.link(o)
    o.location = loc; o.rotation_euler = rot
    return o


add_light("key", "SUN", (0, 0, 5), (math.radians(55), 0, math.radians(-25)), 2.6, (1.0, 0.88, 0.7))
add_light("fill", "SUN", (0, 0, 5), (math.radians(70), 0, math.radians(150)), 0.6, (0.6, 0.7, 1.0))

cam_d = bpy.data.cameras.new("cam"); cam_d.lens = 35
cam = bpy.data.objects.new("cam", cam_d); scene.collection.objects.link(cam); scene.camera = cam

for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT", "BLENDER_WORKBENCH"):
    try:
        scene.render.engine = eng
        break
    except TypeError:
        pass
print("engine", scene.render.engine)
scene.render.film_transparent = False
scene.render.filter_size = 0.0
scene.view_settings.view_transform = "Standard"
scene.render.image_settings.file_format = "PNG"
UP = 3


def shoot(name, loc, target, res=(640, 240)):
    cam.location = loc
    d = Vector(target) - Vector(loc)
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.resolution_percentage = 100
    path = os.path.join(OUT, name + "_lowres.png")
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    img = bpy.data.images.load(path)
    w_, h_ = img.size
    a = np.array(img.pixels[:], dtype=np.float32).reshape(h_, w_, 4)
    big = np.repeat(np.repeat(a, UP, 0), UP, 1)
    out = bpy.data.images.new(name, w_ * UP, h_ * UP, alpha=True)
    out.pixels.foreach_set(big.ravel())
    out.filepath_raw = os.path.join(OUT, name + ".png"); out.file_format = "PNG"; out.save()
    os.remove(path)
    print("saved", out.filepath_raw)


shoot("candidates_front", (0, -12.5, 1.3), (0, 0, 0.9))
shoot("candidates_three_quarter", (8.5, -10.5, 2.4), (0.3, 0, 0.85))
# close-ups of each pair
for i, n in enumerate(("npcs", "soldiers", "cultists", "slashers")):
    cx = (X[2 * i] + X[2 * i + 1]) / 2
    shoot("closeup_" + n, (cx + 0.6, -3.2, 1.55), (cx, 0, 1.15), res=(320, 240))

for im in bpy.data.images:
    if im.name in ("candidates_front", "candidates_three_quarter") or im.name.startswith("closeup_") or im.name.endswith("_lowres.png"):
        bpy.data.images.remove(im)
BLEND_DIR = os.path.dirname(os.path.abspath(__file__)) if "__file__" in globals() else OUT
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLEND_DIR, "character_candidates.blend"))
print("blend saved")
