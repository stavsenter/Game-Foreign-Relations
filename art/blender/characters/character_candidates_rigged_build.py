# Character CANDIDATES (not canon), rigged. Stav (2026-12-09): give them all a more "wrong"
# version (hunched over, twisted faces) and animations (walking, running, grabbing the player).
# Run headless:  blender -b --factory-startup -P character_candidates_rigged_build.py -- <render_dir>
# Builds 8 candidates x (normal, wrong), each with a simple armature, 6 actions
# (walk, run, grab, wrong_walk, wrong_run, wrong_grab), stills and preview videos.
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


# ------------------------------------------------------------ "wrong" faces, one style per character
VOID = np.array((0.02, 0.015, 0.015)); PIN = np.array((0.9, 0.85, 0.7)); RED = np.array((0.45, 0.04, 0.04))
TOOTH = np.array((0.8, 0.76, 0.6))


def _skin_of(src):
    return src[8, 1].copy()


def _clear(f, src, xs, ys):
    s = _skin_of(src)
    for x in xs:
        for y in ys:
            px(f, x, y, s)


def wrong_face(src, style):
    """src: 16x16x3 (row 0 = bottom, px() uses top-left origin)."""
    f = src.copy()
    if style == "droop":  # worker: one side sags, one big hollow eye, crooked torn mouth
        for x in range(9, 16):
            f[:, x] = np.roll(src[:, x], -2, axis=0)
        for x, y in ((3, 8), (4, 8), (5, 8), (4, 7), (4, 9), (3, 9), (5, 9)):
            px(f, x, y, VOID)
        px(f, 4, 8, PIN)
        for x, y in ((11, 10), (12, 10), (11, 11)):
            px(f, x, y, VOID)
        for y in range(11, 16):
            for x in range(4 + (y - 11) // 2, min(9 + (y - 11), 15)):
                px(f, x, y, VOID if y > 11 else RED)
    elif style == "hollow":  # starved citizen: two huge empty sockets, sunken cheeks, tiny round mouth
        _clear(f, src, range(2, 14), range(5, 15))
        for cx in (4, 11):
            for x in range(cx - 2, cx + 2):
                for y in range(6, 10):
                    px(f, x, y, VOID)
        for x in (2, 3, 12, 13):
            for y in (10, 11, 12):
                px(f, x, y, _skin_of(src) * 0.55)
        for x, y in ((7, 12), (8, 12), (7, 13), (8, 13)):
            px(f, x, y, VOID)
    elif style == "stare":  # soldier: lidless white eyes, pin pupils, blood tears, clenched teeth
        _clear(f, src, range(2, 14), range(5, 15))
        for cx in (4, 11):
            for x in range(cx - 1, cx + 2):
                for y in range(7, 10):
                    px(f, x, y, PIN)
            px(f, cx, 8, VOID)
            for y in range(10, 15):
                px(f, cx + (1 if cx > 8 else -1), y, RED)
        for x in range(4, 12):
            px(f, x, 12, TOOTH); px(f, x, 13, VOID if x % 2 else TOOTH)
    elif style == "grin":  # guard: pin-prick eyes, a grin of teeth from ear to ear
        _clear(f, src, range(1, 15), range(5, 15))
        px(f, 5, 7, VOID); px(f, 10, 7, VOID)
        for x in range(1, 15):
            curve = 1 if x in (1, 2, 13, 14) else 0
            px(f, x, 11 - curve, RED)
            px(f, x, 12 - curve, TOOTH if x % 2 else VOID)
            px(f, x, 13 - curve, TOOTH if x % 2 == 0 else VOID)
            px(f, x, 14 - curve, RED)
    elif style == "stretch":  # smiling cultist: the smile climbs past the eyes, eyes squeezed to slits
        _clear(f, src, range(0, 16), range(5, 15))
        for x in (3, 4, 5, 10, 11, 12):
            px(f, x, 8, VOID)
        for x in range(2, 14):
            px(f, x, 13, RED)
            if 4 <= x <= 11:
                px(f, x, 12, TOOTH if x % 2 else RED)
        for i, y in enumerate(range(12, 4, -1)):
            px(f, max(0, 2 - i // 3), y, RED); px(f, min(15, 13 + i // 3), y, RED)
    elif style == "void":  # masked cultist: half the printed face is torn away to black
        for x in range(8, 15):
            for y in range(3, 15):
                if (x - 8) + (y % 3) > 1:
                    px(f, x, y, VOID)
        px(f, 10, 8, PIN); px(f, 12, 9, PIN)
        for x in (4, 5):
            for y in range(8, 15):
                px(f, x, y, np.array((0.12, 0.08, 0.1)))
    elif style == "melt":  # host: the whole face has slid down, eyes stretched long
        for x in range(1, 15):
            f[:, x] = np.roll(src[:, x], -3, axis=0)
        for cx in (4, 11):
            for y in range(9, 13):
                px(f, cx, y, VOID)
        for x in range(5, 11):
            px(f, x, 15, VOID); px(f, x, 14, RED)
    elif style == "sack":  # sack: stitches ripped open, black holes, mouth torn wide
        for cx in (4, 11):
            for x in range(cx - 1, cx + 2):
                for y in range(6, 9):
                    px(f, x, y, VOID)
            px(f, cx, 7, PIN)
        for x in range(3, 13):
            for y in (11, 12, 13):
                px(f, x, y, VOID if y != 11 else RED)
        for x, y in ((2, 10), (13, 10), (3, 14), (12, 14)):
            px(f, x, y, np.array((0.12, 0.05, 0.03)))
    return f


FACE_SRC = {
    "tired": face_tex("tired", SKIN, 40), "tired_b": face_tex("tired", SKIN2, 41),
    "stern": face_tex("stern", SKIN, 42), "stern_b": face_tex("stern", SKIN2, 43),
    "smile": face_tex("smile", SKIN, 44), "poster": face_tex("poster", SKIN, 45),
    "host": face_tex("host", SKIN_PALE, 46), "sack": face_tex("sack", SKIN, 47),
}
FACE = {k: mat("face_" + k, v) for k, v in FACE_SRC.items()}
WRONG_FACE_STYLE = {"tired": "droop", "tired_b": "hollow", "stern": "stare", "stern_b": "grin",
                    "smile": "stretch", "poster": "void", "host": "melt", "sack": "sack"}
FACE_W = {k: mat("face_" + k + "_wrong", wrong_face(v, WRONG_FACE_STYLE[k])) for k, v in FACE_SRC.items()}

# ------------------------------------------------------------ wrong body profiles, one per character (see body())
WRONG = {
    1: dict(hunch=0.3, side=0.3, twist=0.12, tilt=0.75, neck=0.02, arm=(1.5, 1.02), hand=1.5, knee=0.04, sh_up=-0.08,
            swell=0.18, jaw=0.03, lumpy=0.01),                                 # worker: broken sideways, one dislocated arm to the knee
    2: dict(hunch=0.08, pitch=0.5, neck=0.16, head=1.3, thin=0.5, arm=(1.18, 1.18), hand=2.0, splay=0.0,
            skull=0.03, flat=0.8),                                               # citizen: starved stick body, huge head on a long neck staring up
    3: dict(back=0.08, yaw=1.7, leg=1.14, thin=0.85, arm=(1.08, 1.08), jaw=0.0, lumpy=0.004),  # soldier: too tall, ramrod, head turned round
    4: dict(hunch=0.6, wide=1.55, head=0.68, sink=0.07, arm=(1.65, 1.65), hand=1.3, leg=0.8, knee=0.09, splay=0.06,
            jaw_w=1.4, flat=0.85),                                               # guard: hulking ape, tiny sunk head, knuckles drag
    5: dict(tilt=1.35, neck=0.17, thin=0.85, arm=(1.12, 1.12), hand=1.6, jaw=0.04, jaw_w=1.3),  # smiling cultist: neck bent, head on its side
    6: dict(back=0.55, pitch=-0.4, neck=0.06, arm=(1.25, 1.25), hand=1.8, knee=0.08, skull=0.05),  # masked cultist: arched backwards
    7: dict(hunch=0.38, belly=0.14, head=0.72, sink=0.03, arm=(1.0, 1.35), knee=0.05, swell=0.25, jaw=0.04),  # host: swollen belly, tiny head, hook arm longer
    8: dict(hunch=0.95, leg=1.3, thin=0.7, arm=(1.6, 1.6), hand=2.2, neck=0.2, pitch=0.9, knee=0.06, skull=0.06),  # sack: mantis, head hangs low
}
# ------------------------------------------------------------ mesh builder with bone tags
GROUPS = {
    "torso": ["spine", "chest", "head"],
    "arm.L": ["upper_arm.L", "forearm.L"], "arm.R": ["upper_arm.R", "forearm.R"],
    "leg.L": ["thigh.L", "shin.L"], "leg.R": ["thigh.R", "shin.R"],
    "coat": ["pelvis", "thigh.L", "thigh.R"],
}


class Fig:
    def __init__(self, name, seed):
        self.name = name
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.verify()
        self.slots = []
        self.rng = np.random.default_rng(seed)
        self.tag = "pelvis"
        self.tagged = []
        self.j = {}
        self.lean = Matrix.Identity(3); self.hip = Vector((0, 0, 0.95))
        self.head_rot = Matrix.Identity(3); self.neck = Vector((0, 0, 1.5))
        self.dz = 0.0; self.hscale = 1.0; self.hc = Vector((0, 0, 1.64))

    def slot(self, m):
        if m not in self.slots:
            self.slots.append(m)
        return self.slots.index(m)

    def _rec(self, vs):
        self.tagged.append((list(vs), self.tag))
        return vs

    def D(self, vs):  # follow the hip height (longer / shorter legs)
        bmesh.ops.translate(self.bm, vec=Vector((0, 0, self.dz)), verts=vs)
        return vs

    def T(self, vs):  # follow the hip height and the torso lean
        self.D(vs)
        bmesh.ops.rotate(self.bm, verts=vs, cent=self.hip, matrix=self.lean)
        return vs

    def H(self, vs, scale=True):  # follow head size and tilt (accessory built around the leaned head centre)
        if scale:  # accessories are built at x=0; move them over to the (side-leaned) head centre
            bmesh.ops.translate(self.bm, vec=Vector((self.hc.x, 0, 0)), verts=vs)
        if scale and abs(self.hscale - 1) > 1e-3:
            bmesh.ops.scale(self.bm, vec=Vector((self.hscale,) * 3), verts=vs, space=Matrix.Translation(-self.hc))
        bmesh.ops.rotate(self.bm, verts=vs, cent=self.neck, matrix=self.head_rot)
        return vs

    def box(self, c, s, m, taper=(1.0, 1.0), front_mat=None, rot=None, pivot=None, jitter=0.006):
        r = bmesh.ops.create_cube(self.bm, size=1.0)
        vs = r["verts"]
        for v in vs:
            if v.co.z > 0:
                v.co.x *= taper[0]; v.co.y *= taper[1]
        bmesh.ops.scale(self.bm, vec=Vector(s), verts=vs)
        bmesh.ops.translate(self.bm, vec=Vector(c), verts=vs)
        faces = list({f for v in vs for f in v.link_faces})
        self.bm.normal_update()
        idx = self.slot(m)
        for fc in faces:
            fc.material_index = idx
            for l, uv in zip(fc.loops, ((0, 0), (1, 0), (1, 1), (0, 1))):
                l[self.uv].uv = uv
        if front_mat is not None:
            fr = min(faces, key=lambda f: f.calc_center_median().y if abs(f.normal.y) > 0.5 else 9)
            fr.material_index = self.slot(front_mat)
            cx = fr.calc_center_median()
            for l in fr.loops:
                co = l.vert.co
                l[self.uv].uv = (0.0 if co.x < cx.x else 1.0, 1.0 if co.z > cx.z else 0.0)
        if rot is not None:
            bmesh.ops.rotate(self.bm, verts=vs, cent=Vector(pivot if pivot else c), matrix=rot)
        for v in vs:
            v.co += Vector(self.rng.uniform(-1, 1, 3)) * jitter
        return self._rec(vs)

    def cyl(self, base, r, h, m, sides=6, r_top=None):
        res = bmesh.ops.create_cone(self.bm, cap_ends=True, segments=sides,
                                    radius1=r, radius2=r if r_top is None else r_top, depth=h)
        vs = res["verts"]
        bmesh.ops.translate(self.bm, vec=Vector((base[0], base[1], base[2] + h / 2)), verts=vs)
        idx = self.slot(m)
        for fc in {f for v in vs for f in v.link_faces}:
            fc.material_index = idx
        return self._rec(vs)

    def loft(self, rings, mats, sides=8, rot=None, pivot=(0, 0, 0), jitter=0.004, caps=True):
        if not isinstance(mats, (list, tuple)):
            mats = [mats] * (len(rings) - 1)
        cs = [Vector(c) for c, _, _ in rings]
        loops = []
        for i, (_c, rx, ry) in enumerate(rings):
            c = cs[i]
            a = cs[max(i - 1, 0)]; b = cs[min(i + 1, len(cs) - 1)]
            t = (b - a).normalized()
            xa = Vector((1, 0, 0)) - t * t.x
            if xa.length < 1e-4:
                xa = Vector((0, 1, 0)) - t * t.y
            xa.normalize()
            ya = t.cross(xa).normalized()
            ring = []
            for k in range(sides):
                ang = 2 * math.pi * k / sides + math.pi / sides
                ring.append(self.bm.verts.new(c + xa * (math.cos(ang) * rx) + ya * (math.sin(ang) * ry)))
            loops.append(ring)
        n = len(loops) - 1
        for i in range(n):
            idx = self.slot(mats[i])
            for k in range(sides):
                q = (loops[i][k], loops[i][(k + 1) % sides], loops[i + 1][(k + 1) % sides], loops[i + 1][k])
                fc = self.bm.faces.new(q)
                fc.material_index = idx
                for l, uv in zip(fc.loops, ((k / sides, i / n), ((k + 1) / sides, i / n), ((k + 1) / sides, (i + 1) / n), (k / sides, (i + 1) / n))):
                    l[self.uv].uv = uv
        if caps:
            for ring, m in ((loops[0], mats[0]), (loops[-1], mats[-1])):
                fc = self.bm.faces.new(ring)
                fc.material_index = self.slot(m)
        vs = [v for r in loops for v in r]
        if rot is not None:
            bmesh.ops.rotate(self.bm, verts=vs, cent=Vector(pivot), matrix=rot)
        for v in vs:
            v.co += Vector(self.rng.uniform(-1, 1, 3)) * jitter
        return self._rec(vs)

    def head(self, c, r, skin, face, hair=None, hair_line=0.35, wrong=False):
        res = bmesh.ops.create_uvsphere(self.bm, u_segments=8, v_segments=6, radius=1.0)
        vs = res["verts"]
        for v in vs:
            v.co.x *= r[0]; v.co.y *= r[1]; v.co.z *= r[2]
            if v.co.z < -0.3 * r[2]:
                v.co.x *= 0.82
            if v.co.y < 0 and abs(v.co.z) < 0.2 * r[2] and abs(v.co.x) < 0.01:
                v.co.y -= 0.012
            if wrong:
                P = wrong if isinstance(wrong, dict) else {}
                sw = P.get("swell", 0.0)
                if v.co.x > 0.02 and sw:  # one side swollen and sagging
                    v.co.x *= 1 + sw; v.co.z -= sw * 0.12
                if v.co.z < -0.3 * r[2]:  # jaw hangs open / stretches
                    v.co.z -= P.get("jaw", 0.0); v.co.y -= P.get("jaw", 0.0) * 0.4
                    v.co.x *= P.get("jaw_w", 1.0)
                if v.co.z > 0.5 * r[2]:  # skull pushed back and up / elongated
                    v.co.y += P.get("skull", 0.0); v.co.z += P.get("skull", 0.0) * 0.8
                v.co.y *= P.get("flat", 1.0)  # flattened face
                v.co += Vector(self.rng.uniform(-1, 1, 3)) * P.get("lumpy", 0.006)
            v.co += Vector(c)
        faces = list({fc for v in vs for fc in v.link_faces})
        self.bm.normal_update()
        for fc in faces:
            cen = fc.calc_center_median() - Vector(c)
            nrm = fc.normal
            if nrm.y < -0.3 and cen.z < hair_line * r[2] + 0.5 * r[2]:
                fc.material_index = self.slot(face)
            elif hair is not None and (cen.z > hair_line * r[2] or (nrm.y > 0.2 and cen.z > -0.45 * r[2]) or hair_line < 0):
                fc.material_index = self.slot(hair)
            else:
                fc.material_index = self.slot(skin)
            for l in fc.loops:
                p = l.vert.co - Vector(c)
                l[self.uv].uv = (0.5 + p.x / (2.1 * r[0]), 0.5 + p.z / (2.1 * r[2]))
        return self._rec(vs)

    def build(self, loc):
        me = bpy.data.meshes.new(self.name)
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        self.bm.verts.index_update()
        tags = [(sorted({v.index for v in vs if v.is_valid}), t) for vs, t in self.tagged]
        self.bm.to_mesh(me)
        self.bm.free()
        for m in self.slots:
            me.materials.append(m)
        o = bpy.data.objects.new(self.name, me)
        scene.collection.objects.link(o)
        o["candidate"] = 1
        arm = make_armature(self.name + "_rig", self.j)
        arm.location = loc
        o.parent = arm
        skin_mesh(o, arm, tags)
        return arm, o


# ------------------------------------------------------------ rig
BONES = [  # name, head joint, tail joint, parent
    ("pelvis", "pelvis_lo", "hip", None),
    ("spine", "hip", "chest", "pelvis"),
    ("chest", "chest", "neck", "spine"),
    ("head", "neck", "head_top", "chest"),
]
for s in "LR":
    BONES += [("upper_arm." + s, "shoulder." + s, "elbow." + s, "chest"),
              ("forearm." + s, "elbow." + s, "wrist." + s, "upper_arm." + s),
              ("hand." + s, "wrist." + s, "tip." + s, "forearm." + s),
              ("thigh." + s, "hipj." + s, "knee." + s, "pelvis"),
              ("shin." + s, "knee." + s, "ankle." + s, "thigh." + s),
              ("foot." + s, "ankle." + s, "toe." + s, "shin." + s)]


def make_armature(name, j):
    ad = bpy.data.armatures.new(name)
    ao = bpy.data.objects.new(name, ad)
    scene.collection.objects.link(ao)
    bpy.context.view_layer.objects.active = ao
    bpy.ops.object.mode_set(mode="EDIT")
    for bn, h, t, p in BONES:
        eb = ad.edit_bones.new(bn)
        eb.head = j[h]; eb.tail = j[t]
        eb.align_roll(Vector((0, 0, 1)) if bn.startswith("foot") else Vector((0, -1, 0)))
        if p:
            eb.parent = ad.edit_bones[p]
            eb.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    for pb in ao.pose.bones:
        pb.rotation_mode = "XYZ"
    ao["candidate"] = 1
    return ao


def seg_dist(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-9)))
    return (p - (a + ab * t)).length


def skin_mesh(o, arm, tags):
    bones = {b.name: (b.head_local.copy(), b.tail_local.copy()) for b in arm.data.bones}
    vg = {n: o.vertex_groups.new(name=n) for n in bones}
    co = [v.co.copy() for v in o.data.vertices]
    for idxs, tag in tags:
        cands = GROUPS.get(tag, [tag])
        for i in idxs:
            if len(cands) == 1:
                vg[cands[0]].add([i], 1.0, "REPLACE")
                continue
            w = [1.0 / (seg_dist(co[i], *bones[b]) ** 4 + 1e-6) for b in cands]
            s = sum(w)
            for b, wi in zip(cands, w):
                if wi / s > 0.04:
                    vg[b].add([i], wi / s, "REPLACE")
    md = o.modifiers.new("rig", "ARMATURE")
    md.object = arm


# ------------------------------------------------------------ body template
# Each wrong twin gets its own profile (WRONG[n]): keys below; missing keys = no change.
#   hunch, side (lean sideways), twist, back (arch backwards), tilt/yaw/pitch (head), neck (longer neck),
#   sink (head sunk into shoulders), head (scale), arm (L, R length), hand (finger length), thin (limb
#   thickness), wide (shoulder mult), leg (leg length), knee (knee bend), belly, sh_up (left shoulder up),
#   splay (feet), jaw (jaw drop)
def body(f, coat, pants, shoes, skin, face, h=1.0, wide=1.0, hunch=0.0, arm_out=0.06,
         sleeves=None, long_coat=False, hair=None, hair_line=0.35, wrong=None):
    """Low-poly human, ~1.7 m at h=1, facing -Y. wrong: a profile dict for the wrong twin."""
    sleeves = sleeves or coat
    P = wrong or {}
    g = lambda k, d=0.0: P.get(k, d)
    leg = g("leg", 1.0); thin = g("thin", 1.0)
    zl = lambda v: v * h * leg                     # legs
    dz = 0.95 * h * (leg - 1)
    z = lambda v: v * h + dz                       # everything above the hips
    W = wide * g("wide", 1.0) * (thin ** 0.5)
    D = (1 + 0.35 * (W - 1)) * (thin ** 0.3)
    WL = wide * (thin ** 0.5); DL = (1 + 0.35 * (WL - 1)) * (thin ** 0.3)
    hunch = hunch + g("hunch") - g("back")
    f.lean = Matrix.Rotation(g("twist"), 3, "Z") @ Matrix.Rotation(g("side"), 3, "Y") @ Matrix.Rotation(hunch, 3, "X")
    f.dz = dz
    f.hip = hip = Vector((0, 0, z(0.95)))
    lean, j = f.lean, f.j
    L = lambda p: lean @ (Vector(p) - hip) + hip
    # legs
    for sx, side in ((-1, "L"), (1, "R")):
        x = sx * 0.095 * WL
        kb = -0.01 - g("knee")
        pts = [(x, 0, zl(0.93)), (x, 0, zl(0.72)), (x * 0.95, kb, zl(0.5)), (x * 0.93, 0.005, zl(0.36)), (x * 0.92, 0.01, zl(0.1))]
        f.tag = "leg." + side
        f.loft([(pts[0], 0.085 * WL, 0.09 * DL), (pts[1], 0.075 * WL * thin, 0.08 * DL * thin), (pts[2], 0.055 * thin, 0.058 * thin),
                (pts[3], 0.058 * thin, 0.062 * thin), (pts[4], 0.04 * thin, 0.042 * thin)], pants)
        toe_x = x * 0.92 + sx * g("splay")
        f.tag = "foot." + side
        f.loft([((x * 0.92, 0.04, zl(0.06)), 0.045, 0.05), ((x * 0.92 + (toe_x - x * 0.92) * 0.4, -0.04, 0.05), 0.05, 0.045),
                ((toe_x, -0.15, 0.03), 0.045, 0.025)], shoes, sides=6)
        j["hipj." + side] = Vector(pts[0]); j["knee." + side] = Vector(pts[2]); j["ankle." + side] = Vector(pts[4])
        j["toe." + side] = Vector((toe_x, -0.15, 0.03))
    j["pelvis_lo"] = Vector((0, 0, z(0.84))); j["hip"] = hip.copy()
    f.tag = "pelvis"
    f.loft([((0, 0, z(0.86)), 0.09 * WL, 0.08 * DL), ((0, 0, z(0.95)), 0.175 * WL, 0.105 * DL)], pants)
    f.tag = "torso"
    nk = g("neck"); sink = g("sink"); bel = g("belly")
    neck_top = z(1.55) + nk - sink
    f.loft([((0, 0, z(0.95)), 0.175 * WL, 0.105 * DL),
            ((0, -bel * 0.8, z(1.08)), 0.155 * W + bel * 0.7, 0.1 * D + bel),
            ((0, -bel * 0.3, z(1.25)), 0.18 * W + bel * 0.3, 0.115 * D + bel * 0.4),
            ((0, 0.01, z(1.39)), 0.2 * W, 0.1 * D),
            ((0, 0.01, z(1.45) - sink * 0.6), 0.085 * (1 + sink * 4), 0.075),
            ((0, 0.01, z(1.47) - sink), 0.055, 0.055),
            ((0, -nk * 0.6, neck_top), 0.05 * thin ** 0.5, 0.052 * thin ** 0.5)], [coat, coat, coat, coat, skin, skin], rot=lean, pivot=hip)
    j["chest"] = L((0, 0, z(1.22))); j["neck"] = L((0, 0.01, z(1.47) - sink))
    if long_coat:
        f.tag = "coat"
        f.loft([((0, 0, z(1.0)), 0.18 * W, 0.115 * D), ((0, 0, z(0.75)), 0.2 * W, 0.13 * D),
                ((0, 0.01, z(0.42)), 0.23 * W, 0.15 * D)], coat, caps=False)
    # head
    hs = (1 + 0.25 * (wide - 1)) * g("head", 1.0)
    f.hscale = g("head", 1.0)
    hc = L((0, -0.01 - nk * 0.6, z(1.64) + nk - sink))
    f.hc = hc
    f.neck = L((0, -nk * 0.6, neck_top - 0.02))
    f.head_rot = Matrix.Rotation(g("yaw"), 3, "Z") @ Matrix.Rotation(g("tilt"), 3, "Y") @ Matrix.Rotation(-g("pitch"), 3, "X")
    f.tag = "head"
    vs = f.head(tuple(hc), (0.092 * hs, 0.105 * hs, 0.118 * h * hs), skin, face, hair, hair_line, P)
    f.H(vs, scale=False)
    j["head_top"] = f.neck + f.head_rot @ (hc + Vector((0, 0, 0.12 * h * hs)) - f.neck)
    # arms
    arm_l = g("arm", (1.0, 1.0)); hl = g("hand", 1.0)
    for sx, side, a in ((-1, "L", arm_l[0]), (1, "R", arm_l[1])):
        up = g("sh_up") if sx < 0 else 0
        sh = Vector((sx * 0.19 * W * (1 + bel), 0.01, z(1.385) + up - sink * 0.3))
        rot_out = Matrix.Rotation(-sx * (arm_out + bel * 1.2), 3, "Y")
        pts = [sh, sh + Vector((sx * 0.012, 0, -0.14 * h * a)), sh + Vector((sx * 0.02, 0.0, -0.28 * h * a)),
               sh + Vector((sx * 0.024, -0.03, -0.42 * h * a)), sh + Vector((sx * 0.028, -0.04, -0.54 * h * a))]
        pts = [sh + rot_out @ (p - sh) for p in pts]
        t_ = thin * (0.88 if P else 1.0)
        rr = [(0.058 * W ** 0.5, 0.06), (0.05 * W ** 0.5 * t_, 0.052 * t_), (0.04 * t_, 0.042 * t_), (0.038 * t_, 0.036 * t_), (0.03 * t_, 0.026 * t_)]
        f.tag = "arm." + side
        f.loft([(p, a_, b_) for p, (a_, b_) in zip(pts, rr)], sleeves, rot=lean, pivot=hip)
        hand = [pts[-1], pts[-1] + Vector((sx * 0.005, -0.005, -0.07 * h * hl)), pts[-1] + Vector((sx * 0.008, -0.01, -0.15 * h * hl))]
        f.tag = "hand." + side
        f.loft([(hand[0], 0.026, 0.02), (hand[1], 0.022, 0.042), (hand[2], 0.012 if hl < 1.3 else 0.006, 0.03)], skin, sides=6, rot=lean, pivot=hip)
        j["shoulder." + side] = L(pts[0]); j["elbow." + side] = L(pts[2]); j["wrist." + side] = L(pts[4]); j["tip." + side] = L(hand[2])
        j["palm." + side] = L(hand[1])
    return (hc.y, hc.z)


# ------------------------------------------------------------ the 8 candidates, each built normal or wrong
def near_hand(f, side, off=(0, 0, 0)):
    return f.j["palm." + side] + Vector(off)


def make_1(f, w):  # worker
    hy = body(f, m_worker, m_worker, m_shoe, m_skin, FACE_W["tired"] if w else FACE["tired"], hunch=0.08, hair=m_hair, wrong=WRONG[1] if w else None)
    y, z = hy
    f.tag = "head"
    f.H(f.cyl((0, y, z + 0.04), 0.1, 0.07, m_worker, sides=8, r_top=0.105))
    f.H(f.box((0, y - 0.13, z + 0.05), (0.17, 0.08, 0.015), m_worker))
    f.tag = "chest"
    f.T(f.box((0.08, -0.12, 1.28), (0.03, 0.015, 0.03), m_red))
    f.T(f.box((-0.08, -0.005, 1.12), (0.02, 0.235, 0.6), m_bag, rot=Matrix.Rotation(0.42, 3, "Y"), pivot=(-0.08, 0, 1.12)))
    f.tag = "pelvis"
    f.D(f.box((-0.25, -0.01, 0.8), (0.07, 0.2, 0.24), m_bag, taper=(0.9, 0.9)))


def make_2(f, w):  # gray citizen
    body(f, m_gray, m_gray_dk, m_shoe, m_skin2, FACE_W["tired_b"] if w else FACE["tired_b"], h=0.94, wide=0.9, hair=m_hair, hair_line=0.15, wrong=WRONG[2] if w else None)
    f.tag = "chest"
    f.T(f.box((0.07, -0.11, 1.18), (0.03, 0.015, 0.03), m_red))
    f.tag = "hand.R"
    p = near_hand(f, "R")
    f.cyl((p.x, p.y - 0.03, p.z - 0.05), 0.055, 0.1, m_metal, sides=6)


def make_3(f, w):  # soldier
    hy = body(f, m_olive, m_olive, m_boot, m_skin, FACE_W["stern"] if w else FACE["stern"], h=1.03, arm_out=0.04, hair=m_hair, wrong=WRONG[3] if w else None)
    y, z = hy
    f.tag = "head"
    f.H(f.cyl((0, y, z + 0.05), 0.098, 0.05, m_olive_dk, sides=8))
    f.H(f.cyl((0, y + 0.01, z + 0.1), 0.115, 0.07, m_olive, sides=8, r_top=0.15))
    f.H(f.box((0, y - 0.12, z + 0.06), (0.16, 0.09, 0.015), m_shoe, rot=Matrix.Rotation(0.2, 3, "X")))
    f.H(f.box((0, y - 0.13, z + 0.13), (0.03, 0.015, 0.03), m_red))
    f.tag = "chest"
    for sx in (-1, 1):
        f.T(f.box((sx * 0.17, 0.01, 1.44), (0.09, 0.14, 0.02), m_red))
    rr = Matrix.Rotation(-0.35, 3, "Y")
    f.T(f.box((0.12, 0.13, 1.2), (0.045, 0.05, 0.75), m_wood, rot=rr, pivot=(0.12, 0.13, 1.2)))
    f.T(f.box((0.2, 0.13, 1.55), (0.022, 0.022, 0.4), m_metal, rot=rr, pivot=(0.12, 0.13, 1.2)))
    f.tag = "spine"
    f.T(f.loft([((0, 0, 1.02), 0.165, 0.105), ((0, 0, 1.07), 0.16, 0.103)], m_shoe))
    for sx, s in ((-1, "L"), (1, "R")):
        f.tag = "leg." + s
        k = f.j["knee." + s]; a = f.j["ankle." + s]
        f.loft([(k + (a - k) * 0.15, 0.068, 0.072), (a + Vector((0, 0, -0.04)), 0.055, 0.06)], m_boot)


def make_4(f, w):  # guard
    hy = body(f, m_khaki, m_olive_dk, m_boot, m_skin2, FACE_W["stern_b"] if w else FACE["stern_b"], h=1.0, wide=1.1, hair=m_hair, wrong=WRONG[4] if w else None)
    y, z = hy
    f.tag = "head"
    f.H(f.loft([((0, y, z - 0.005), 0.125, 0.135), ((0, y, z + 0.06), 0.11, 0.12), ((0, y, z + 0.12), 0.06, 0.065)], m_olive_dk))
    f.tag = "arm.L"
    s_, e_ = f.j["shoulder.L"], f.j["elbow.L"]
    f.loft([(s_ + (e_ - s_) * 0.35, 0.062, 0.064), (s_ + (e_ - s_) * 0.6, 0.058, 0.06)], m_red)
    f.tag = "spine"
    f.T(f.loft([((0, 0, 1.0), 0.18, 0.11), ((0, 0, 1.05), 0.175, 0.108)], m_shoe))
    f.tag = "chest"
    f.T(f.box((-0.1, -0.11, 1.32), (0.05, 0.015, 0.06), m_gold))
    f.tag = "hand.R"
    p = near_hand(f, "R")
    f.box((p.x, p.y - 0.02, p.z - 0.12), (0.035, 0.035, 0.42), m_wood)


def make_5(f, w):  # smiling cultist
    hy = body(f, m_gray, m_gray, m_shoe, m_skin, FACE_W["smile"] if w else FACE["smile"], arm_out=0.03, hair=m_hair, wrong=WRONG[5] if w else None)
    y, z = hy
    rng = np.random.default_rng(5)
    f.tag = "chest"
    for i in range(9):
        x = rng.uniform(-0.14, 0.14); zz = rng.uniform(1.05, 1.36)
        f.T(f.box((x, -0.115, zz), (0.04, 0.025, 0.04), m_flower if i % 2 else m_flower2, rot=Matrix.Rotation(rng.uniform(0, 1), 3, "Y"), pivot=(x, -0.115, zz)))
    f.tag = "head"
    for i in range(8):
        a = 2 * math.pi * i / 8
        f.H(f.box((math.cos(a) * 0.09, y + math.sin(a) * 0.1, z + 0.07), (0.04, 0.04, 0.035), m_flower2 if i % 2 else m_flower))
    f.tag = "hand.R"
    p = near_hand(f, "R")
    f.box((p.x, p.y - 0.02, p.z), (0.03, 0.03, 0.25), m_leaf)
    for i, (dx, dz) in enumerate(((-0.03, -0.12), (0.03, -0.1), (0, -0.16), (0.04, -0.14))):
        f.box((p.x + dx, p.y - 0.02, p.z + dz), (0.06, 0.05, 0.05), m_flower if i % 2 else m_red)


def make_6(f, w):  # masked cultist
    hy = body(f, m_robe, m_robe, m_shoe, m_skin, FACE_W["poster"] if w else FACE["poster"], h=1.04, long_coat=True, arm_out=0.0, hair=m_robe, hair_line=-1, wrong=WRONG[6] if w else None)
    y, z = hy
    f.tag = "head"
    f.H(f.loft([((0, y + 0.06, z - 0.17), 0.15, 0.12), ((0, y + 0.03, z - 0.02), 0.125, 0.13), ((0, y + 0.04, z + 0.09), 0.1, 0.11),
                ((0, y + 0.06, z + 0.15), 0.03, 0.04)], m_robe))
    f.H(f.box((0, y - 0.115, z + 0.005), (0.17, 0.015, 0.21), m_robe, front_mat=FACE_W["poster"] if w else FACE["poster"]))
    f.tag = "spine"
    f.T(f.loft([((0, 0, 1.06), 0.165, 0.107), ((0, 0, 1.11), 0.163, 0.106)], m_red))
    f.tag = "chest"
    f.T(f.box((0, -0.115, 1.27), (0.04, 0.015, 0.32), m_red))


def make_7(f, w):  # the host
    body(f, m_white, m_gray_dk, m_shoe, m_skinp, FACE_W["host"] if w else FACE["host"], h=1.1, wide=1.35, hunch=0.12, sleeves=m_skinp, hair=m_hair, hair_line=0.45, wrong=WRONG[7] if w else None)
    f.tag = "spine"
    f.T(f.box((0, -0.15, 0.98), (0.4, 0.025, 0.7), m_apron, taper=(0.8, 1), rot=Matrix.Rotation(0.06, 3, "X"), pivot=(0, -0.15, 0.98)))
    f.tag = "hand.R"
    p = near_hand(f, "R")
    f.box((p.x, p.y, p.z), (0.035, 0.035, 0.14), m_wood)
    f.box((p.x, p.y, p.z - 0.13), (0.015, 0.015, 0.14), m_metal)
    f.box((p.x, p.y - 0.05, p.z - 0.2), (0.015, 0.1, 0.015), m_metal)
    f.box((p.x, p.y - 0.1, p.z - 0.16), (0.015, 0.015, 0.08), m_metal)


def make_8(f, w):  # the sack
    hy = body(f, m_gray_dk, m_gray_dk, m_boot, m_skinp, FACE_W["sack"] if w else FACE["sack"], h=1.18, wide=0.82, hunch=0.18, long_coat=True, arm_out=0.02, hair=m_bag, hair_line=-1, wrong=WRONG[8] if w else None)
    y, z = hy
    f.tag = "head"
    f.H(f.loft([((0, y + 0.01, z + 0.11), 0.045, 0.045), ((0, y + 0.015, z + 0.15), 0.022, 0.022), ((0, y + 0.03, z + 0.18), 0.035, 0.02)], m_bag, sides=6))
    f.H(f.loft([((0, y + 0.01, z - 0.13), 0.08, 0.085), ((0, y + 0.01, z - 0.18), 0.1, 0.1)], m_bag))
    f.tag = "hand.R"
    p = near_hand(f, "R")
    f.box((p.x, p.y, p.z + 0.02), (0.03, 0.035, 0.12), m_wood)
    f.box((p.x, p.y - 0.02, p.z - 0.15), (0.012, 0.13, 0.2), m_metal)


MAKERS = [("npc_1_worker", "1 Worker", make_1), ("npc_2_gray_citizen", "2 Gray citizen", make_2),
          ("soldier_1_rifle", "3 Soldier", make_3), ("soldier_2_guard", "4 Guard", make_4),
          ("cultist_1_smiling", "5 Smiling cultist", make_5), ("cultist_2_poster_mask", "6 Masked cultist", make_6),
          ("slasher_1_host", "7 The host", make_7), ("slasher_2_sack", "8 The sack", make_8)]

X = [(i - 3.5) * 1.75 for i in range(8)]
TWIN = {False: -0.42, True: 0.42}  # normal on the left, wrong on the right
RIGS = {False: [], True: []}
for i, (name, label, fn) in enumerate(MAKERS):
    for w in (False, True):
        f = Fig(name + ("_wrong" if w else ""), 100 + i * 2 + w)
        fn(f, w)
        arm, mesh = f.build((X[i] + TWIN[w], 0, 0))
        RIGS[w].append(arm)

# ------------------------------------------------------------ animations: every character moves its own way
# Bone axes: +X swings a bone's tip forward (legs, arms, spine forward); Z on forearms bends them inward.
def lerp_pose(keys, t):
    """keys: [(t, {bone: (x,y,z)})] sorted; smooth blend."""
    for (t0, p0), (t1, p1) in zip(keys, keys[1:]):
        if t0 <= t <= t1:
            u = (t - t0) / max(t1 - t0, 1e-6)
            u = u * u * (3 - 2 * u)
            out = {}
            for b in set(p0) | set(p1):
                a = p0.get(b, (0, 0, 0)); c = p1.get(b, (0, 0, 0))
                out[b] = tuple(a[k] + (c[k] - a[k]) * u for k in range(3))
            return out
    return dict(keys[-1][1])


def add(d, b, v):
    a = d.get(b, (0, 0, 0))
    d[b] = (a[0] + v[0], a[1] + v[1], a[2] + v[2])


# normal versions: same base gait, own character
NS = {
    1: dict(leg=22, arm=12, knee=34, spine=9, head=10, bob=0.02, sway=0, arm_z=0, walk=36),      # worker: tired slouch
    2: dict(leg=15, arm=7, knee=28, spine=5, head=16, bob=0.015, sway=0, arm_z=0, walk=26),      # citizen: small quick steps, eyes down
    3: dict(leg=30, arm=34, knee=16, spine=-2, head=0, bob=0.01, sway=0, arm_z=0, walk=28, stiff_arms=True),  # soldier: march
    4: dict(leg=26, arm=22, knee=34, spine=3, head=-4, bob=0.02, sway=6, arm_z=10, walk=34),     # guard: swagger
    5: dict(leg=24, arm=26, knee=40, spine=0, head=-6, bob=0.05, sway=0, arm_z=0, walk=26, wobble=8),  # smiling cultist: bouncy
    6: dict(leg=17, arm=0, knee=22, spine=2, head=4, bob=0.005, sway=0, arm_z=0, walk=40, clasp=True),  # masked cultist: glides, hands together
    7: dict(leg=17, arm=14, knee=26, spine=6, head=0, bob=0.03, sway=9, arm_z=8, walk=44),       # host: heavy rolling gait
    8: dict(leg=34, arm=10, knee=55, spine=8, head=12, bob=0.02, sway=0, arm_z=0, walk=48),      # sack: long slow stride
}


def normal_walk(n, t, run=False):
    P = NS[n]; p = 2 * math.pi * t; s = math.sin(p); c = math.cos(p)
    k = 1.8 if run else 1.0
    d, loc = {}, {}
    lg = P["leg"] * k; kn = P["knee"] * (2.0 if run else 1.0)
    d["thigh.L"] = (lg * s, 0, 0); d["thigh.R"] = (-lg * s, 0, 0)
    d["shin.L"] = (-(6 + kn * max(0, c)), 0, 0); d["shin.R"] = (-(6 + kn * max(0, -c)), 0, 0)
    d["foot.L"] = (8 * s, 0, 0); d["foot.R"] = (-8 * s, 0, 0)
    if P.get("clasp"):
        for sd, sg in (("L", 1), ("R", -1)):
            d["upper_arm." + sd] = (22 + (20 if run else 0), 0, 0); d["forearm." + sd] = (25, 0, sg * 40)
    else:
        am = P["arm"] * (1.9 if run else 1.0)
        fa = 0 if P.get("stiff_arms") else (75 if run else 12)
        d["upper_arm.L"] = (-am * s, 0, P["arm_z"]); d["upper_arm.R"] = (am * s, 0, -P["arm_z"])
        d["forearm.L"] = (fa - (0 if P.get("stiff_arms") else 8 * s), 0, 0); d["forearm.R"] = (fa + (0 if P.get("stiff_arms") else 8 * s), 0, 0)
    d["pelvis"] = (0, 0, P["sway"] * s)
    d["spine"] = (P["spine"] + (12 if run else 0), 5 * s, -P["sway"] * 0.6 * s)
    d["head"] = (P["head"] - (8 if run else 0), -4 * s, P.get("wobble", 0) * math.sin(2 * p))
    b = P["bob"] * (2.5 if run else 1)
    loc["pelvis"] = (0, b * (1 - abs(s)) - b / 2, 0)
    return d, loc


def normal_grab(n):
    reach = {1: 80, 2: 62, 3: 88, 4: 100, 5: 80, 6: 85, 7: 75, 8: 92}[n]
    lunge = {1: 18, 2: 8, 3: 12, 4: 28, 5: 15, 6: 22, 7: 20, 8: 30}[n]
    one_arm = n == 3  # soldier grabs with one hand
    k1 = {"upper_arm.R": (reach, 0, 6), "forearm.R": (8, 0, 0),
          "spine": (lunge, 0, 0), "thigh.L": (32, 0, 0), "shin.L": (-25, 0, 0), "thigh.R": (-14, 0, 0), "head": (-8, 0, 0)}
    k2 = dict(k1); k2.update({"upper_arm.R": (reach + 5, 0, 6), "forearm.R": (8, 0, -22), "hand.R": (20, 0, 0), "spine": (lunge * 0.6, 0, 0)})
    k3 = dict(k2); k3.update({"upper_arm.R": (reach - 22, 0, 4), "forearm.R": (15, 0, -38), "hand.R": (25, 0, 0), "spine": (2, 0, 0),
                              "thigh.L": (12, 0, 0), "shin.L": (-10, 0, 0), "thigh.R": (-6, 0, 0), "head": (-12, 0, 0)})
    if not one_arm:
        for kk, (ua, fa) in ((k1, ((reach, 0, -6), (8, 0, 0))), (k2, ((reach + 5, 0, -6), (8, 0, 22))), (k3, ((reach - 22, 0, -4), (15, 0, 38)))):
            kk["upper_arm.L"] = ua; kk["forearm.L"] = fa; kk["hand.L"] = kk.get("hand.R", (0, 0, 0))
    else:
        for kk in (k1, k2, k3):
            kk["upper_arm.L"] = (0, 0, 4)
    return [(0.0, {}), (0.25, k1), (0.5, k2), (1.0, k3)]


# wrong versions: each its own movement
def wrong_walk(n, t, run=False):
    p = 2 * math.pi * t; s = math.sin(p); c = math.cos(p); d, loc = {}, {}
    if n == 1:  # limp: drags the left leg, dislocated left arm swings like a rope, head lolls
        d["thigh.L"] = (8 * s, 0, 0); d["shin.L"] = (-4, 0, 0); d["foot.L"] = (-15, 0, 0)
        d["thigh.R"] = (-(45 if run else 32) * s, 0, 0); d["shin.R"] = (-(12 + (80 if run else 50) * max(0, -c)), 0, 0)
        d["pelvis"] = (0, 0, 10 * s); d["spine"] = (8 + (15 if run else 0), 0, -7 * s)
        d["upper_arm.L"] = (25 * math.sin(p - 1.3), 0, 0); d["forearm.L"] = (6 * math.sin(p - 2), 0, 0)
        d["upper_arm.R"] = (-14 * s, 0, -6); d["forearm.R"] = (30, 0, 0)
        d["head"] = (0, 0, 12 * math.sin(p - 0.8))
        loc["pelvis"] = (0, -(0.08 if run else 0.05) * max(0, -s), 0)
    elif n == 2:  # marionette: stiff straight legs lifted as if by strings, arms jerked up, head bobbing
        d["thigh.L"] = ((45 if run else 30) * max(0, s), 0, 0); d["thigh.R"] = ((45 if run else 30) * max(0, -s), 0, 0)
        d["upper_arm.L"] = (35 * max(0, -s) + 10, 0, -10); d["upper_arm.R"] = (35 * max(0, s) + 10, 0, 10)
        d["forearm.L"] = (-10, 0, 0); d["forearm.R"] = (-10, 0, 0); d["hand.L"] = (-40, 0, 0); d["hand.R"] = (-40, 0, 0)
        d["head"] = (18 * abs(math.sin(2 * p)) - 8, 0, 0); d["spine"] = (0, 0, 5 * s)
        loc["pelvis"] = (0, 0.05 * abs(math.sin(2 * p)), 0)
    elif n == 3:  # march: goose-step, straight legs kicked high, arms like pistons, head never moves
        a = 80 if run else 65
        d["thigh.L"] = (a * max(0, s) - 10 * max(0, -s), 0, 0); d["thigh.R"] = (a * max(0, -s) - 10 * max(0, s), 0, 0)
        d["foot.L"] = (-20 * max(0, s), 0, 0); d["foot.R"] = (-20 * max(0, -s), 0, 0)
        d["upper_arm.L"] = (-45 * s, 0, 0); d["upper_arm.R"] = (45 * s, 0, 0)
        d["spine"] = (-4, 0, 0)
        loc["pelvis"] = (0, 0.03 * abs(s), 0)
    elif n == 4:  # knuckle walk; runs as a bounding animal
        if not run:
            d["upper_arm.L"] = (25 * s + 15, 0, 6); d["upper_arm.R"] = (-25 * s + 15, 0, -6)
            d["thigh.L"] = (-18 * s, 0, 0); d["thigh.R"] = (18 * s, 0, 0)
            d["shin.L"] = (-(10 + 30 * max(0, -c)), 0, 0); d["shin.R"] = (-(10 + 30 * max(0, c)), 0, 0)
            d["spine"] = (0, 0, 8 * s); d["pelvis"] = (0, 0, -6 * s)
            loc["pelvis"] = (0, 0.02 * abs(c), 0)
        else:
            d["upper_arm.L"] = (35 + 45 * s, 0, 6); d["upper_arm.R"] = (35 + 45 * s, 0, -6)
            d["thigh.L"] = (-30 * s, 0, 0); d["thigh.R"] = (-30 * math.sin(p - 0.4), 0, 0)
            d["shin.L"] = (-(20 + 50 * max(0, c)), 0, 0); d["shin.R"] = (-(20 + 50 * max(0, c)), 0, 0)
            d["spine"] = (15 * s, 0, 0); d["head"] = (-20 * s, 0, 0)
            loc["pelvis"] = (0, 0.08 * max(0, s), 0)
    elif n == 5:  # skip: a happy child's skip, arms flung high, head wobbling on its side
        q = 2 * p
        d["thigh.L"] = (40 * s, 0, 0); d["thigh.R"] = (-40 * s, 0, 0)
        d["shin.L"] = (-(10 + 60 * max(0, c)), 0, 0); d["shin.R"] = (-(10 + 60 * max(0, -c)), 0, 0)
        d["upper_arm.L"] = (-60 * s + 20, 0, -15); d["upper_arm.R"] = (60 * s + 20, 0, 15)
        d["forearm.L"] = (20, 0, 0); d["forearm.R"] = (20, 0, 0)
        d["head"] = (0, 0, 22 * math.sin(q)); d["spine"] = (-5, 0, 0)
        loc["pelvis"] = (0, (0.16 if run else 0.1) * abs(math.sin(q)), 0)
    elif n == 6:  # backbend: scuttles with bent knees, arms trailing behind, head rolling
        d["thigh.L"] = (25 * s + 20, 0, 0); d["thigh.R"] = (-25 * s + 20, 0, 0)
        d["shin.L"] = (-(40 + 30 * max(0, c)), 0, 0); d["shin.R"] = (-(40 + 30 * max(0, -c)), 0, 0)
        d["upper_arm.L"] = (-35 + 10 * s, 0, 10); d["upper_arm.R"] = (-35 - 10 * s, 0, -10)
        d["hand.L"] = (-50, 0, 0); d["hand.R"] = (-50, 0, 0)
        d["head"] = (10 * math.sin(p), 0, 30 * math.sin(p + 1)); d["spine"] = (0, 0, 10 * s)
        loc["pelvis"] = (0, -0.07 + (0.04 if run else 0.015) * abs(c), 0)
    elif n == 7:  # shuffle: short heavy steps, belly rolling, hook arm swinging slowly
        d["thigh.L"] = (12 * s, 0, 0); d["thigh.R"] = (-12 * s, 0, 0)
        d["shin.L"] = (-(8 + 18 * max(0, c)), 0, 0); d["shin.R"] = (-(8 + 18 * max(0, -c)), 0, 0)
        d["pelvis"] = (0, 0, 13 * s); d["spine"] = ((15 if run else 0) + 4, 0, -10 * s)
        d["upper_arm.R"] = (25 * math.sin(p - 1), 0, -5); d["upper_arm.L"] = (5 * s, 0, 8)
        d["head"] = (0, 8 * s, 6 * s)
        if run:
            d["thigh.L"] = (28 * s, 0, 0); d["thigh.R"] = (-28 * s, 0, 0)
        loc["pelvis"] = (0, 0.03 * abs(s), 0)
    elif n == 8:  # mantis: slow high-stepping stalk, arms folded up in front, head swaying
        a = 50 if run else 42
        d["thigh.L"] = (a * s, 0, 0); d["thigh.R"] = (-a * s, 0, 0)
        d["shin.L"] = (-(10 + 80 * max(0, c)), 0, 0); d["shin.R"] = (-(10 + 80 * max(0, -c)), 0, 0)
        d["upper_arm.L"] = (75, 0, -10); d["upper_arm.R"] = (75, 0, 10)
        d["forearm.L"] = (115, 0, 0); d["forearm.R"] = (115, 0, 0); d["hand.L"] = (60, 0, 0); d["hand.R"] = (60, 0, 0)
        d["head"] = (0, 0, 18 * math.sin(p * 0.5 if not run else p)); d["spine"] = (0, 0, 5 * s)
        loc["pelvis"] = (0, 0.03 * (1 - abs(s)), 0)
    return d, loc


def wrong_grab(n):
    if n == 1:  # one good arm grabs, the dead arm flops after it
        return [(0.0, {}), (0.12, {"upper_arm.R": (95, 0, 0), "forearm.R": (-5, 0, 0), "spine": (30, 0, 0), "thigh.L": (35, 0, 0), "shin.L": (-30, 0, 0), "head": (0, 0, 25)}),
                (0.45, {"upper_arm.R": (85, 0, 5), "forearm.R": (10, 0, -55), "hand.R": (40, 0, 0), "upper_arm.L": (70, 0, 0), "spine": (28, 0, 0), "thigh.L": (35, 0, 0), "shin.L": (-30, 0, 0), "head": (0, 0, -20)}),
                (1.0, {"upper_arm.R": (78, 0, 5), "forearm.R": (12, 0, -65), "hand.R": (40, 0, 0), "upper_arm.L": (55, 0, 0), "forearm.L": (10, 0, 0), "spine": (32, 0, 0), "thigh.L": (35, 0, 0), "shin.L": (-30, 0, 0), "head": (-20, 0, 30)})]
    if n == 2:  # arms yanked straight up, then dropped onto you
        return [(0.0, {}), (0.2, {"upper_arm.L": (165, 0, 0), "upper_arm.R": (165, 0, 0), "head": (-35, 0, 0), "spine": (-8, 0, 0)}),
                (0.35, {"upper_arm.L": (90, 0, -5), "upper_arm.R": (90, 0, 5), "forearm.L": (0, 0, 20), "forearm.R": (0, 0, -20), "head": (25, 0, 0), "spine": (20, 0, 0)}),
                (1.0, {"upper_arm.L": (85, 0, -5), "upper_arm.R": (85, 0, 5), "forearm.L": (5, 0, 50), "forearm.R": (5, 0, -50), "hand.L": (40, 0, 0), "hand.R": (40, 0, 0), "head": (30, 0, 0), "spine": (25, 0, 0)})]
    if n == 3:  # a straight-armed salute that becomes a grip on your throat
        return [(0.0, {}), (0.15, {"upper_arm.R": (95, 0, 0), "spine": (-3, 0, 0)}),
                (0.3, {"upper_arm.R": (92, 0, 0), "spine": (-3, 0, 0)}),
                (0.5, {"upper_arm.R": (85, 0, 0), "forearm.R": (5, 0, -30), "hand.R": (45, 0, 0), "thigh.L": (25, 0, 0), "spine": (6, 0, 0)}),
                (1.0, {"upper_arm.R": (100, 0, 0), "forearm.R": (5, 0, -40), "hand.R": (50, 0, 0), "thigh.L": (25, 0, 0), "spine": (-6, 0, 0)})]
    if n == 4:  # low lunge, arms sweep in from wide
        return [(0.0, {}), (0.2, {"upper_arm.L": (70, 0, -60), "upper_arm.R": (70, 0, 60), "spine": (30, 0, 0), "thigh.L": (40, 0, 0), "shin.L": (-40, 0, 0), "head": (-30, 0, 0)}),
                (0.45, {"upper_arm.L": (80, 0, 15), "upper_arm.R": (80, 0, -15), "forearm.L": (5, 0, 40), "forearm.R": (5, 0, -40), "spine": (25, 0, 0), "thigh.L": (40, 0, 0), "shin.L": (-40, 0, 0), "head": (-30, 0, 0)}),
                (1.0, {"upper_arm.L": (60, 0, 20), "upper_arm.R": (60, 0, -20), "forearm.L": (10, 0, 60), "forearm.R": (10, 0, -60), "spine": (10, 0, 0), "thigh.L": (25, 0, 0), "shin.L": (-25, 0, 0), "head": (-40, 0, 0)})]
    if n == 5:  # arms thrown wide for a hug that does not let go, head tipping further
        return [(0.0, {}), (0.25, {"upper_arm.L": (80, 0, -70), "upper_arm.R": (80, 0, 70), "head": (0, 0, 15), "spine": (-8, 0, 0)}),
                (0.55, {"upper_arm.L": (85, 0, 10), "upper_arm.R": (85, 0, -10), "forearm.L": (5, 0, 60), "forearm.R": (5, 0, -60), "head": (0, 0, 30), "spine": (15, 0, 0), "thigh.L": (25, 0, 0)}),
                (1.0, {"upper_arm.L": (75, 0, 15), "upper_arm.R": (75, 0, -15), "forearm.L": (10, 0, 75), "forearm.R": (10, 0, -75), "head": (0, 0, 40), "spine": (8, 0, 0), "thigh.L": (25, 0, 0)})]
    if n == 6:  # whips up out of the backbend in one snap
        return [(0.0, {}), (0.3, {"spine": (-15, 0, 0), "upper_arm.L": (-50, 0, 0), "upper_arm.R": (-50, 0, 0), "head": (-25, 0, 0)}),
                (0.42, {"spine": (60, 0, 0), "upper_arm.L": (90, 0, -5), "upper_arm.R": (90, 0, 5), "head": (20, 0, 0), "thigh.L": (35, 0, 0), "shin.L": (-40, 0, 0)}),
                (1.0, {"spine": (50, 0, 0), "upper_arm.L": (80, 0, 5), "upper_arm.R": (80, 0, -5), "forearm.L": (10, 0, 55), "forearm.R": (10, 0, -55), "head": (30, 0, 20), "thigh.L": (35, 0, 0), "shin.L": (-40, 0, 0)})]
    if n == 7:  # hook arm raised high and brought down, the other hand grabs
        return [(0.0, {}), (0.3, {"upper_arm.R": (160, 0, -10), "forearm.R": (20, 0, 0), "upper_arm.L": (70, 0, 0), "spine": (-5, 0, 0), "head": (-15, 0, 0)}),
                (0.45, {"upper_arm.R": (55, 0, -10), "forearm.R": (10, 0, 0), "upper_arm.L": (85, 0, 0), "forearm.L": (5, 0, 40), "spine": (25, 0, 0), "thigh.L": (25, 0, 0), "shin.L": (-25, 0, 0)}),
                (1.0, {"upper_arm.R": (40, 0, -10), "forearm.R": (15, 0, 0), "upper_arm.L": (75, 0, 0), "forearm.L": (10, 0, 55), "spine": (22, 0, 0), "thigh.L": (25, 0, 0), "shin.L": (-25, 0, 0), "head": (0, 15, 10)})]
    if n == 8:  # folded arms flick open like a mantis strike, then fold back with you in them
        fold = {"upper_arm.L": (75, 0, -10), "upper_arm.R": (75, 0, 10), "forearm.L": (115, 0, 0), "forearm.R": (115, 0, 0), "hand.L": (60, 0, 0), "hand.R": (60, 0, 0)}
        strike = {"upper_arm.L": (95, 0, -5), "upper_arm.R": (95, 0, 5), "forearm.L": (0, 0, 10), "forearm.R": (0, 0, -10), "spine": (30, 0, 0), "thigh.L": (40, 0, 0), "shin.L": (-40, 0, 0)}
        hold = {"upper_arm.L": (80, 0, 0), "upper_arm.R": (80, 0, 0), "forearm.L": (60, 0, 35), "forearm.R": (60, 0, -35), "hand.L": (40, 0, 0), "hand.R": (40, 0, 0), "spine": (25, 0, 0), "thigh.L": (40, 0, 0), "shin.L": (-40, 0, 0), "head": (20, 0, 0)}
        return [(0.0, fold), (0.25, fold), (0.33, strike), (1.0, hold)]


WRONG_STEP = {1: 2, 2: 3, 3: 1, 4: 2, 5: 2, 6: 2, 7: 2, 8: 2}  # frames between keys (1 = smooth, 3 = 8 fps)
WRONG_FRAMES = {1: 36, 2: 30, 3: 28, 4: 34, 5: 28, 6: 30, 7: 44, 8: 52}


def action_specs(n):
    """name -> (frames, sampler, cyclic, wrong)"""
    nw = NS[n]["walk"]
    ww = WRONG_FRAMES[n]
    g1 = normal_grab(n); g2 = wrong_grab(n)
    return {
        "walk": (nw, lambda t: normal_walk(n, t), True, False),
        "run": (max(14, int(nw * 0.55)), lambda t: normal_walk(n, t, True), True, False),
        "grab": (30, lambda t: (lerp_pose(g1, t), {}), False, False),
        "wrong_walk": (ww, lambda t: wrong_walk(n, t), True, True),
        "wrong_run": (max(14, int(ww * 0.55)), lambda t: wrong_walk(n, t, True), True, True),
        "wrong_grab": (30, lambda t: (lerp_pose(g2, t), {}), False, True),
    }


def fcurves_of(act):
    try:
        return list(act.fcurves)
    except Exception:
        pass
    out = []
    for lay in act.layers:
        for st in lay.strips:
            for cb in st.channelbags:
                out += list(cb.fcurves)
    return out


def assign(o, act):
    ad = o.animation_data or o.animation_data_create()
    ad.action = act
    if hasattr(ad, "action_slot") and ad.action_slot is None and len(act.slots):
        ad.action_slot = act.slots[0]


def bake_action(act_name, spec, rig, step):
    n, fn, cyclic, wrong = spec
    act = bpy.data.actions.new(act_name)
    act.use_fake_user = True
    assign(rig, act)
    names = [b.name for b in rig.pose.bones]
    frames = list(range(0, n + 1, step))
    if frames[-1] != n:
        frames.append(n)
    for fr in frames:
        t = fr / n
        if cyclic and fr == n:
            t = 0.0
        rot, loc = fn(t)
        for bn in names:
            pb = rig.pose.bones[bn]
            pb.rotation_euler = tuple(math.radians(v) for v in rot.get(bn, (0, 0, 0)))
            pb.keyframe_insert("rotation_euler", frame=fr + 1)
            if bn == "pelvis":
                pb.location = loc.get("pelvis", (0, 0, 0))
                pb.keyframe_insert("location", frame=fr + 1)
    for fc in fcurves_of(act):
        for kp in fc.keyframe_points:
            kp.interpolation = "CONSTANT" if (wrong and step > 1) else "LINEAR"
        if cyclic:
            fc.modifiers.new("CYCLES")
    try:
        act.use_frame_range = True
        act.frame_range = (1, n + 1)
    except Exception as e:
        print("frame_range", e)
    return act


# actions are named <character>__<action>, e.g. slasher_2_sack__wrong_walk
ACTS = {}
for i, (nm, _, _) in enumerate(MAKERS):
    n = i + 1
    for an, spec in action_specs(n).items():
        w = an.startswith("wrong")
        ACTS[(n, an)] = bake_action(nm + "__" + an, spec, RIGS[w][i], WRONG_STEP[n] if w else 1)


def play(kind):
    """kind: walk / run / grab: each normal twin plays its own kind, each wrong twin its own wrong_kind."""
    for w in (False, True):
        for i, r in enumerate(RIGS[w]):
            assign(r, ACTS[(i + 1, ("wrong_" if w else "") + kind)])


def rest():
    for w in (False, True):
        for r in RIGS[w]:
            if r.animation_data:
                r.animation_data.action = None
            for pb in r.pose.bones:
                pb.rotation_euler = (0, 0, 0); pb.location = (0, 0, 0)


# ------------------------------------------------------------ stage: floor, labels, lights, camera
fl = bpy.data.meshes.new("floor")
bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=9); bm.to_mesh(fl); bm.free()
fo = bpy.data.objects.new("floor", fl); scene.collection.objects.link(fo)
fl.materials.append(mat("floor_concrete", tex_cloth(90, (0.2, 0.2, 0.19), 0.6, 0.0)))
m_lab = mat("label", np.ones((4, 4, 3)) * 0.85, emit=True)


def label(txt, loc, size=0.15):
    cu = bpy.data.curves.new("label", "FONT"); cu.body = txt; cu.size = size; cu.align_x = "CENTER"
    o = bpy.data.objects.new("label_" + txt, cu); scene.collection.objects.link(o)
    o.location = loc; o.rotation_euler.x = math.radians(90); o.data.materials.append(m_lab)


for i, (_, lab, _) in enumerate(MAKERS):
    label(lab, (X[i], -0.5, 0.03))

w_ = bpy.data.worlds.get("World") or bpy.data.worlds.new("World")
scene.world = w_; w_.use_nodes = True
bg = next(n for n in w_.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs["Color"].default_value = (0.03, 0.03, 0.035, 1); bg.inputs["Strength"].default_value = 1.0


def add_light(name, loc, rot, energy, color):
    d = bpy.data.lights.new(name, "SUN"); d.energy = energy; d.color = color
    o = bpy.data.objects.new(name, d); scene.collection.objects.link(o)
    o.location = loc; o.rotation_euler = rot


add_light("key", (0, 0, 5), (math.radians(55), 0, math.radians(-25)), 2.6, (1.0, 0.88, 0.7))
add_light("fill", (0, 0, 5), (math.radians(70), 0, math.radians(150)), 0.6, (0.6, 0.7, 1.0))

cam_d = bpy.data.cameras.new("cam"); cam_d.lens = 35
cam = bpy.data.objects.new("cam", cam_d); scene.collection.objects.link(cam); scene.camera = cam
for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT", "BLENDER_WORKBENCH"):
    try:
        scene.render.engine = eng
        break
    except TypeError:
        pass
scene.render.filter_size = 0.0
scene.view_settings.view_transform = "Standard"
scene.render.fps = 24


def aim(loc, target):
    cam.location = loc
    cam.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()


def still(name, loc, target, res=(640, 360), up=3, frame=1):
    scene.frame_set(frame)
    aim(loc, target)
    scene.render.image_settings.file_format = "PNG"
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.resolution_percentage = 100
    path = os.path.join(OUT, name + "_lowres.png")
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    img = bpy.data.images.load(path)
    w2, h2 = img.size
    a = np.array(img.pixels[:], dtype=np.float32).reshape(h2, w2, 4)
    big = np.repeat(np.repeat(a, up, 0), up, 1)
    out = bpy.data.images.new(name, w2 * up, h2 * up, alpha=True)
    out.pixels.foreach_set(big.ravel())
    out.filepath_raw = os.path.join(OUT, name + ".png"); out.file_format = "PNG"; out.save()
    bpy.data.images.remove(img); bpy.data.images.remove(out)
    os.remove(path)
    print("saved", name)


def video(name, loc, target, frames, res=(960, 540)):
    aim(loc, target)
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.resolution_percentage = 100
    ims = scene.render.image_settings
    try:
        ims.media_type = "VIDEO"
    except Exception:
        pass
    ims.file_format = "FFMPEG"
    scene.render.ffmpeg.format = "MPEG4"
    scene.render.ffmpeg.codec = "H264"
    scene.render.ffmpeg.constant_rate_factor = "HIGH"
    scene.frame_start, scene.frame_end = 1, frames
    scene.render.filepath = os.path.join(OUT, name + ".mp4")
    bpy.ops.render.render(animation=True)
    try:
        ims.media_type = "IMAGE"
    except Exception:
        pass
    print("saved", name)


rest()
still("wrong_lineup_front", (0, -14.5, 1.5), (0, 0, 0.85))
for i, (nm, _, _) in enumerate(MAKERS):
    if os.environ.get("ONLY_POSES"):
        break
    cx = X[i]
    still("twins_" + nm, (cx + 0.35, -3.0, 1.65), (cx, 0, 1.2), res=(320, 240))
CAM_V = ((8.5, -11.5, 3.2), (0.3, 0, 0.8))
for kind, frames in (("walk", 72), ("run", 60), ("grab", 44)):
    play(kind)
    still("pose_" + kind, *CAM_V, frame={"walk": 9, "run": 6, "grab": 24}[kind])
    still("pose_" + kind + "_side", (X[0] - 3.6, -0.3, 1.2), (X[0], 0, 0.95), res=(320, 240), frame={"walk": 9, "run": 6, "grab": 24}[kind])
    if kind == "grab" and os.environ.get("ONLY_POSES"):
        still("debug_grab_top", (X[0] + 0.01, -0.4, 4.0), (X[0], -0.3, 1.0), res=(320, 240), frame=24)
    if os.environ.get("NO_VIDEO"):
        continue
    video("anim_" + kind, *CAM_V, frames)

rest()
scene.frame_set(1)
BLEND_DIR = os.path.dirname(os.path.abspath(__file__)) if "__file__" in globals() else OUT
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLEND_DIR, "character_candidates_rigged.blend"))
print("blend saved")
