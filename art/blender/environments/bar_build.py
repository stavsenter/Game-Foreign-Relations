# Builds the run-down bar blockout in Blender (run inside Blender: exec(open(path).read())).
# Layout and look come from Stav's answers in docs/notes/art_bar.md:
#   alley at night, one weak streetlight, a few drinkers; walls mix cracked concrete,
#   peeling pastel plaster, brick + corrugated metal, torn posters (one fixed set);
#   rough concrete steps go down underground and bend; small rectangular main room,
#   rough concrete, uneven hand-dug ceiling, one warm weak bare bulb, counter = planks on
#   barrels, cracked sun-faded plastic patio tables/chairs crowding the way to 3 hidden
#   rooms lit by weak candles: gambling, smugglers, and a blank one.
# People are stand-ins only (character design lives in another thread).
# Blender is Z-up; the glTF export turns it Y-up for Godot.
import bpy, bmesh, random, math
import numpy as np
from mathutils import Vector, Matrix

R = random.Random(7)

# ---------------------------------------------------------------- reset
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)
for coll in (bpy.data.meshes, bpy.data.materials, bpy.data.images, bpy.data.lights):
    for d in list(coll):
        coll.remove(d)
for c in list(bpy.data.collections):
    bpy.data.collections.remove(c)
scene = bpy.context.scene


def coll(name):
    c = bpy.data.collections.new(name)
    scene.collection.children.link(c)
    return c


C_ALLEY = coll("alley")
C_STAIRS = coll("stairs")
C_MAIN = coll("main_room")
C_GAMB = coll("room_gambling")
C_SMUG = coll("room_smugglers")
C_BLANK = coll("room_blank")
C_PEOPLE = coll("standins")
C_MARK = coll("markers")

# ---------------------------------------------------------------- textures
TS = 64


def _noise(size, cell, seed):
    rng = np.random.default_rng(seed)
    n = int(size / cell) + 1
    g = rng.random((n, n))
    g[-1, :] = g[0, :]
    g[:, -1] = g[:, 0]
    xs = np.linspace(0, n - 1, size, endpoint=False)
    i = xs.astype(int)
    t = xs - i
    t = t * t * (3 - 2 * t)
    a = g[i][:, i]
    b = g[i][:, (i + 1) % n]
    c = g[(i + 1) % n][:, i]
    d = g[(i + 1) % n][:, (i + 1) % n]
    tx = t[None, :]
    ty = t[:, None]
    return (a * (1 - tx) + b * tx) * (1 - ty) + (c * (1 - tx) + d * tx) * ty


def fbm(size, seed, cells=(16, 8, 4, 2)):
    v = np.zeros((size, size))
    amp, tot = 1.0, 0.0
    for k, c in enumerate(cells):
        v += _noise(size, c, seed + k * 31) * amp
        tot += amp
        amp *= 0.5
    return v / tot


def make_image(name, rgb):
    """rgb: HxWx3 floats 0..1 (row 0 = bottom)."""
    h, w, _ = rgb.shape
    img = bpy.data.images.new(name, w, h, alpha=True)
    px = np.ones((h, w, 4), dtype=np.float32)
    px[:, :, :3] = np.clip(rgb, 0, 1)
    img.pixels.foreach_set(px.ravel())
    img.pack()
    return img


def col(c):
    return np.array(c, dtype=float)[None, None, :]


def tex_concrete(seed, base=(0.42, 0.41, 0.39), crack=True, damp=True):
    n = fbm(TS, seed)
    rgb = col(base) * (0.75 + 0.5 * n[..., None])
    rng = np.random.default_rng(seed)
    if damp:
        d = fbm(TS, seed + 5, (32, 16, 8))
        rgb *= (1 - 0.35 * np.clip((d - 0.5) * 3, 0, 1))[..., None]
    if crack:
        for _ in range(3):
            x, y = rng.integers(0, TS, 2)
            for _ in range(rng.integers(20, 50)):
                rgb[y % TS, x % TS] *= 0.45
                x += rng.integers(-1, 2)
                y += rng.integers(0, 2)
    return rgb


def tex_plaster(seed, pastel):
    n = fbm(TS, seed)
    peel = fbm(TS, seed + 9, (16, 8, 4))
    concrete = tex_concrete(seed + 2, crack=False)
    paint = col(pastel) * (0.85 + 0.2 * n[..., None])
    m = (peel > 0.55)[..., None]
    rgb = np.where(m, concrete, paint)
    edge = (np.abs(peel - 0.55) < 0.02)[..., None]
    return np.where(edge, rgb * 0.6, rgb)


def tex_brick(seed):
    rgb = np.zeros((TS, TS, 3))
    n = fbm(TS, seed, (8, 4, 2))
    rng = np.random.default_rng(seed)
    bh, bw = 8, 16
    for r in range(TS // bh):
        off = (bw // 2) * (r % 2)
        for cidx in range(-1, TS // bw + 1):
            tint = col((0.45, 0.22, 0.16)) * rng.uniform(0.7, 1.15)
            x0 = cidx * bw + off
            for y in range(r * bh, r * bh + bh):
                for x in range(x0, x0 + bw):
                    rgb[y, x % TS] = tint[0, 0]
        rgb[r * bh, :] = (0.33, 0.31, 0.28)
        for cidx in range(TS // bw + 1):
            rgb[r * bh:r * bh + bh, (cidx * bw + off) % TS] = (0.33, 0.31, 0.28)
    return rgb * (0.8 + 0.35 * n[..., None])


def tex_metal(seed):
    x = np.arange(TS)
    ridge = 0.75 + 0.25 * np.sin(x / TS * math.tau * 8)
    n = fbm(TS, seed)
    rust = fbm(TS, seed + 3, (16, 8, 4))
    base = col((0.45, 0.47, 0.48)) * ridge[None, :, None] * (0.85 + 0.25 * n[..., None])
    rustc = col((0.42, 0.22, 0.1)) * (0.8 + 0.4 * n[..., None])
    m = np.clip((rust - 0.5) * 4, 0, 1)[..., None]
    return base * (1 - m) + rustc * m


def tex_poster(seed, c1, c2):
    n = fbm(TS, seed)
    rgb = np.ones((TS, TS, 3)) * col((0.78, 0.72, 0.58))
    rgb[TS // 2:, :] = col(c1)[0, 0]
    rgb[8:24, 10:54] = col(c2)[0, 0]
    rgb[40:56, 20:44] = col((0.9, 0.85, 0.7))[0, 0]
    tear = fbm(TS, seed + 4, (16, 8, 4)) > 0.62
    rgb[tear] = tex_concrete(seed + 1, crack=False)[tear]
    return rgb * (0.8 + 0.25 * n[..., None])


def tex_wood(seed, base=(0.36, 0.25, 0.15)):
    n = fbm(TS, seed, (32, 8, 2))
    y = np.arange(TS)
    grain = 0.85 + 0.15 * np.sin(y[:, None] * 0.9 + n * 12)
    rgb = col(base) * grain[..., None] * (0.8 + 0.3 * n[..., None])
    rgb[::16, :] *= 0.5
    return rgb


def tex_plastic(seed, base):
    n = fbm(TS, seed)
    rgb = col(base) * (0.9 + 0.15 * n[..., None])
    rng = np.random.default_rng(seed)
    for _ in range(4):
        x, y = rng.integers(0, TS, 2)
        for _ in range(rng.integers(10, 30)):
            rgb[y % TS, x % TS] *= 0.55
            x += rng.integers(-1, 2)
            y += 1
    return rgb


def tex_flat(base, seed=1, amt=0.2):
    n = fbm(TS, seed)
    return col(base) * (1 - amt / 2 + amt * n[..., None])


def tex_cards(seed):
    rgb = tex_flat((0.2, 0.28, 0.2), seed)
    rng = np.random.default_rng(seed)
    for _ in range(9):
        x, y = rng.integers(2, TS - 12, 2)
        rgb[y:y + 10, x:x + 7] = (0.85, 0.83, 0.75)
        rgb[y + 3:y + 6, x + 2:x + 4] = (0.6, 0.1, 0.1)
    for _ in range(6):
        x, y = rng.integers(2, TS - 10, 2)
        rgb[y:y + 4, x:x + 9] = (0.45, 0.5, 0.35)
    return rgb


MATS = {}


def mat(name, rgb, emit=False, scale=1.0):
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
        bsdf.inputs["Emission Strength"].default_value = 3.0
        m["self_lit"] = 1
    m["uv_scale"] = scale
    MATS[name] = m
    return m


mat("concrete", tex_concrete(1))
mat("concrete_dark", tex_concrete(2, base=(0.3, 0.29, 0.27)))
mat("concrete_steps", tex_concrete(3, base=(0.38, 0.37, 0.34)))
mat("plaster_pink", tex_plaster(4, (0.86, 0.64, 0.62)))
mat("plaster_teal", tex_plaster(5, (0.55, 0.76, 0.72)))
mat("brick", tex_brick(6))
mat("metal", tex_metal(7))
mat("poster_red", tex_poster(8, (0.62, 0.12, 0.1), (0.85, 0.75, 0.3)))
mat("poster_blue", tex_poster(9, (0.2, 0.3, 0.5), (0.7, 0.15, 0.12)))
mat("asphalt", tex_concrete(10, base=(0.22, 0.22, 0.23), damp=False))
mat("puddle", tex_flat((0.06, 0.07, 0.09), 11, 0.1))
mat("trash", tex_flat((0.12, 0.12, 0.11), 12, 0.6))
mat("wood", tex_wood(13))
mat("wood_dark", tex_wood(14, (0.22, 0.15, 0.09)))
mat("barrel", tex_metal(15))
mat("plastic_white", tex_plastic(16, (0.82, 0.8, 0.72)))
mat("plastic_green", tex_plastic(17, (0.48, 0.6, 0.5)))
mat("cloth", tex_flat((0.55, 0.5, 0.42), 18, 0.4))
mat("cloth_blue", tex_flat((0.3, 0.36, 0.48), 19, 0.4))
mat("cardtable", tex_cards(20))
mat("bottle", tex_flat((0.2, 0.35, 0.22), 21, 0.3))
mat("wire", tex_flat((0.05, 0.05, 0.05), 22, 0.0))
mat("bulb", tex_flat((1.0, 0.78, 0.45), 23, 0.0), emit=True)
mat("flame", tex_flat((1.0, 0.7, 0.3), 24, 0.0), emit=True)
mat("wax", tex_flat((0.85, 0.8, 0.65), 25, 0.1))
mat("lamp_glass", tex_flat((1.0, 0.85, 0.55), 26, 0.0), emit=True)
mat("standin", tex_flat((0.35, 0.33, 0.3), 27, 0.2))
mat("film", tex_flat((0.75, 0.6, 0.15), 28, 0.2))
mat("portrait_blank", tex_flat((0.8, 0.76, 0.64), 29, 0.04))  # placeholder until the Leader is designed
mat("lamp_cold", tex_flat((0.85, 0.92, 1.0), 30, 0.0), emit=True)
mat("frame_black", tex_flat((0.06, 0.06, 0.065), 31, 0.05))  # official-issue frame

# ---------------------------------------------------------------- geometry helpers


def box_uv(bm, scale=1.0):
    uv = bm.loops.layers.uv.verify()
    for f in bm.faces:
        n = f.normal
        ax = max(range(3), key=lambda i: abs(n[i]))
        for l in f.loops:
            co = l.vert.co
            if ax == 0:
                u, v = co.y, co.z
            elif ax == 1:
                u, v = co.x, co.z
            else:
                u, v = co.x, co.y
            l[uv].uv = (u / (2.0 * scale), v / (2.0 * scale))


def obj_from_bm(name, bm, material, collection, uv_scale=1.0, world_uv=True):
    me = bpy.data.meshes.new(name)
    if world_uv:
        box_uv(bm, uv_scale)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(MATS[material] if isinstance(material, str) else material)
    o = bpy.data.objects.new(name, me)
    collection.objects.link(o)
    return o


def box(name, c, size, material, collection, jitter=0.0, rot_z=0.0, cuts=0, uv=1.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    if cuts:
        bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=cuts, use_grid_fill=True)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    if jitter:
        for v in bm.verts:
            v.co += Vector((R.uniform(-1, 1), R.uniform(-1, 1), R.uniform(-1, 1))) * jitter
    bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=Matrix.Rotation(rot_z, 3, "Z"))
    bmesh.ops.translate(bm, vec=Vector(c), verts=bm.verts)
    bm.normal_update()
    return obj_from_bm(name, bm, material, collection, uv)


def cyl(name, base, radius, height, material, collection, sides=8, r_top=None, rot=None, jitter=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=sides, radius1=radius,
                          radius2=radius if r_top is None else r_top, depth=height)
    bmesh.ops.translate(bm, vec=Vector((0, 0, height / 2)), verts=bm.verts)
    if jitter:
        for v in bm.verts:
            v.co += Vector((R.uniform(-1, 1), R.uniform(-1, 1), R.uniform(-1, 1))) * jitter
    if rot is not None:
        bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=rot)
    bmesh.ops.translate(bm, vec=Vector(base), verts=bm.verts)
    bm.normal_update()
    return obj_from_bm(name, bm, material, collection)


def quad(name, corners, material, collection, uv_full=False):
    bm = bmesh.new()
    vs = [bm.verts.new(c) for c in corners]
    f = bm.faces.new(vs)
    bm.normal_update()
    if uv_full:
        uv = bm.loops.layers.uv.verify()
        for l, t in zip(f.loops, [(0, 0), (1, 0), (1, 1), (0, 1)]):
            l[uv].uv = t
        return obj_from_bm(name, bm, material, collection, world_uv=False)
    return obj_from_bm(name, bm, material, collection)


def ceiling(name, x0, x1, y0, y1, z, material, collection, nx, ny, amp):
    """Uneven hand-dug ceiling: a grid with random heights, thick enough to close the room."""
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=nx, y_segments=ny, size=0.5)
    for v in bm.verts:
        fx, fy = v.co.x + 0.5, v.co.y + 0.5
        v.co.x = x0 + fx * (x1 - x0)
        v.co.y = y0 + fy * (y1 - y0)
        v.co.z = z + R.uniform(-amp, amp * 0.5)
    bmesh.ops.reverse_faces(bm, faces=bm.faces[:])  # face down into the room
    ret = bmesh.ops.extrude_face_region(bm, geom=bm.faces[:])
    top = [g for g in ret["geom"] if isinstance(g, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, vec=Vector((0, 0, 0.35)), verts=top)
    bm.normal_update()
    return obj_from_bm(name, bm, material, collection)


def floor(name, x0, x1, y0, y1, z, material, collection, amp=0.03, nx=4, ny=4):
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=nx, y_segments=ny, size=0.5)
    for v in bm.verts:
        fx, fy = v.co.x + 0.5, v.co.y + 0.5
        v.co.x = x0 + fx * (x1 - x0)
        v.co.y = y0 + fy * (y1 - y0)
        v.co.z = z + R.uniform(-amp, amp)
    ret = bmesh.ops.extrude_face_region(bm, geom=bm.faces[:])
    bot = [g for g in ret["geom"] if isinstance(g, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, vec=Vector((0, 0, -0.3)), verts=bot)
    bm.normal_update()
    return obj_from_bm(name, bm, material, collection)


def wall_x(name, x, y0, y1, z0, z1, gaps, material, collection, t=0.3, jitter=0.05):
    """Wall along Y at x, with door gaps [(ya, yb, top_z or None)]."""
    segs = []
    cur = y0
    for ya, yb, top in sorted(gaps):
        if ya > cur:
            segs.append((cur, ya, z0, z1))
        if top is not None and top < z1:
            segs.append((ya, yb, top, z1))
        cur = yb
    if cur < y1:
        segs.append((cur, y1, z0, z1))
    for i, (a, b, za, zb) in enumerate(segs):
        box(f"{name}_{i}", (x, (a + b) / 2, (za + zb) / 2), (t, b - a, zb - za), material, collection,
            jitter=jitter, cuts=1)


def wall_y(name, y, x0, x1, z0, z1, gaps, material, collection, t=0.3, jitter=0.05):
    segs = []
    cur = x0
    for xa, xb, top in sorted(gaps):
        if xa > cur:
            segs.append((cur, xa, z0, z1))
        if top is not None and top < z1:
            segs.append((xa, xb, top, z1))
        cur = xb
    if cur < x1:
        segs.append((cur, x1, z0, z1))
    for i, (a, b, za, zb) in enumerate(segs):
        box(f"{name}_{i}", ((a + b) / 2, y, (za + zb) / 2), (b - a, t, zb - za), material, collection,
            jitter=jitter, cuts=1)


def marker(name, loc, **props):
    e = bpy.data.objects.new(name, None)
    e.empty_display_type = "PLAIN_AXES"
    e.empty_display_size = 0.2
    e.location = loc
    for k, v in props.items():
        e[k] = v
    C_MARK.objects.link(e)
    return e


def preview_light(name, loc, color, energy, radius):
    ld = bpy.data.lights.new(name, "POINT")
    ld.color = color
    ld.energy = energy
    ld.shadow_soft_size = 0.05
    ld.use_custom_distance = True
    ld.cutoff_distance = radius
    o = bpy.data.objects.new(name, ld)
    o.location = loc
    C_MARK.objects.link(o)


def light(name, loc, color, power, radius, flicker=0.0):
    """Marker Godot reads (name light_*), plus a Blender point light for previews."""
    marker(name, loc, light_r=color[0], light_g=color[1], light_b=color[2],
           light_power=power, light_radius=radius, light_flicker=flicker)
    preview_light("prev_" + name, loc, color, power * 40.0, radius)


def standin(name, loc, rot_z=0.0, sitting=False, h=1.7, collection=C_PEOPLE):
    """Plain grey mannequin, a placeholder only. Character design is another thread."""
    x, y, z = loc
    rot = Matrix.Rotation(rot_z, 3, "Z")
    if sitting:
        parts = [((0, 0, 0.62), (0.34, 0.22, 0.5)),  # torso
                 ((0, 0.18, 0.42), (0.3, 0.4, 0.14)),  # thighs
                 ((0, 0.36, 0.2), (0.26, 0.12, 0.42)),  # shins
                 ((0, 0.02, 1.0), (0.2, 0.2, 0.24))]  # head
        z_off = 0.0
    else:
        s = h / 1.7
        parts = [((0, 0, 0.45 * s), (0.28, 0.18, 0.9 * s)),
                 ((0, 0, 1.15 * s), (0.38, 0.22, 0.55 * s)),
                 ((0, 0, 1.56 * s), (0.2, 0.2, 0.24 * s))]
        z_off = 0.0
    bm = bmesh.new()
    for c, sz in parts:
        tmp = bmesh.ops.create_cube(bm, size=1.0)
        vs = tmp["verts"]
        bmesh.ops.scale(bm, vec=Vector(sz), verts=vs)
        bmesh.ops.translate(bm, vec=Vector(c), verts=vs)
    for v in bm.verts:
        v.co += Vector((R.uniform(-1, 1), R.uniform(-1, 1), R.uniform(-1, 1))) * 0.015
    bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=rot)
    bmesh.ops.translate(bm, vec=Vector((x, y, z + z_off)), verts=bm.verts)
    bm.normal_update()
    o = obj_from_bm(name, bm, "standin", collection)
    o["standin"] = 1
    return o


def patio_table(name, x, y, z, collection, color="plastic_white", tip=0.0):
    rot = Matrix.Rotation(tip, 3, "X") if tip else None
    cyl(name + "_top", (x, y, z + 0.68), 0.45, 0.04, color, collection, sides=10, jitter=0.01)
    cyl(name + "_leg", (x, y, z), 0.05, 0.68, color, collection, sides=6)
    cyl(name + "_foot", (x, y, z), 0.25, 0.03, color, collection, sides=6)


def patio_chair(name, x, y, z, rz, collection, color="plastic_white", fallen=False):
    bm = bmesh.new()
    pieces = [((0, 0, 0.42), (0.46, 0.44, 0.04)),  # seat
              ((0, -0.22, 0.68), (0.46, 0.04, 0.5)),  # back
              ((-0.2, 0.18, 0.21), (0.04, 0.04, 0.42)), ((0.2, 0.18, 0.21), (0.04, 0.04, 0.42)),
              ((-0.2, -0.2, 0.21), (0.04, 0.04, 0.42)), ((0.2, -0.2, 0.21), (0.04, 0.04, 0.42)),
              ((-0.23, 0.0, 0.58), (0.03, 0.4, 0.03)), ((0.23, 0.0, 0.58), (0.03, 0.4, 0.03))]
    for c, sz in pieces:
        vs = bmesh.ops.create_cube(bm, size=1.0)["verts"]
        bmesh.ops.scale(bm, vec=Vector(sz), verts=vs)
        bmesh.ops.translate(bm, vec=Vector(c), verts=vs)
    if fallen:
        bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=Matrix.Rotation(math.radians(95), 3, "X"))
        bmesh.ops.translate(bm, vec=Vector((0, 0, 0.24)), verts=bm.verts)
    bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=Matrix.Rotation(rz, 3, "Z"))
    bmesh.ops.translate(bm, vec=Vector((x, y, z)), verts=bm.verts)
    bm.normal_update()
    return obj_from_bm(name, bm, color, collection)


def candle(name, x, y, z, collection, h=0.12):
    cyl(name + "_wax", (x, y, z), 0.025, h, "wax", collection, sides=5)
    box(name + "_flame", (x, y, z + h + 0.025), (0.02, 0.02, 0.05), "flame", collection)


def bottle(name, x, y, z, collection):
    cyl(name, (x, y, z), 0.035, 0.22, "bottle", collection, sides=5, r_top=0.015)


# ================================================================= ALLEY (z = 0)
AL_X0, AL_X1 = -1.5, 1.5
AL_Y0, AL_Y1 = 0.0, 16.0
AL_H = 7.0
STAIR_Y0, STAIR_Y1 = 9.0, 10.2  # entrance gap in the right (east) wall

floor("alley_ground", AL_X0 - 0.2, AL_X1 + 0.2, AL_Y0 - 3, AL_Y1, 0.0, "asphalt", C_ALLEY, 0.04, 3, 10)
# west wall: a patchwork of the four looks Stav named (one fixed set)
west = [(0.0, 3.0, "concrete"), (3.0, 6.5, "plaster_pink"), (6.5, 9.0, "brick"),
        (9.0, 12.0, "plaster_teal"), (12.0, 16.0, "concrete")]
for i, (a, b, m) in enumerate(west):
    box(f"alley_west_{i}", (AL_X0 - 0.15, (a + b) / 2, AL_H / 2), (0.3, b - a, AL_H), m, C_ALLEY, 0.04, cuts=2)
# east wall with the stairwell gap; the gap has a low lintel
east = [(0.0, 4.0, "brick"), (4.0, 9.0, "plaster_pink"), (10.2, 13.0, "concrete"), (13.0, 16.0, "brick")]
for i, (a, b, m) in enumerate(east):
    box(f"alley_east_{i}", (AL_X1 + 0.15, (a + b) / 2, AL_H / 2), (0.3, b - a, AL_H), m, C_ALLEY, 0.04, cuts=2)
box("alley_east_lintel", (AL_X1 + 0.15, (STAIR_Y0 + STAIR_Y1) / 2, (2.0 + AL_H) / 2),
    (0.3, STAIR_Y1 - STAIR_Y0, AL_H - 2.0), "concrete_dark", C_ALLEY, 0.03, cuts=1)
# dead end
box("alley_end", (0, AL_Y1 + 0.15, AL_H / 2), (AL_X1 - AL_X0 + 0.6, 0.3, AL_H), "brick", C_ALLEY, 0.04, cuts=2)
# corrugated metal patches over the walls
for i, (y, z, w, h, side) in enumerate([(2.0, 1.1, 1.6, 2.2, -1), (7.6, 1.2, 1.2, 2.4, -1),
                                         (12.0, 1.0, 1.8, 2.0, 1), (14.5, 3.5, 1.4, 1.6, -1)]):
    x = (AL_X0 + 0.03) if side < 0 else (AL_X1 - 0.03)
    box(f"alley_metal_{i}", (x, y, z), (0.05, w, h), "metal", C_ALLEY, 0.02, rot_z=R.uniform(-0.03, 0.03))
# torn propaganda posters, some painted over
for i, (y, z, side, m) in enumerate([(4.5, 1.6, -1, "poster_red"), (5.4, 1.7, -1, "poster_red"),
                                     (11.0, 1.5, 1, "poster_blue"), (8.3, 1.4, 1, "poster_red"),
                                     (13.6, 1.8, -1, "poster_blue")]):
    x = (AL_X0 + 0.02) if side < 0 else (AL_X1 - 0.02)
    w, h = 0.6, 0.85
    if side < 0:
        corners = [(x, y - w / 2, z - h / 2), (x, y + w / 2, z - h / 2), (x, y + w / 2, z + h / 2), (x, y - w / 2, z + h / 2)]
    else:
        corners = [(x, y + w / 2, z - h / 2), (x, y - w / 2, z - h / 2), (x, y - w / 2, z + h / 2), (x, y + w / 2, z + h / 2)]
    quad(f"alley_poster_{i}", corners, m, C_ALLEY, uv_full=True)
# laundry lines overhead
for i, (y, z) in enumerate([(3.5, 3.4), (6.0, 3.8), (11.5, 3.2)]):
    cyl(f"alley_line_{i}", (AL_X0, y, z), 0.01, AL_X1 - AL_X0, "wire", C_ALLEY, sides=4,
        rot=Matrix.Rotation(math.radians(90), 3, "Y"))
    for j in range(3):
        cx = AL_X0 + 0.5 + j * 0.9 + R.uniform(-0.15, 0.15)
        w, h = R.uniform(0.35, 0.6), R.uniform(0.4, 0.7)
        quad(f"alley_cloth_{i}_{j}", [(cx - w / 2, y, z - h), (cx + w / 2, y, z - h), (cx + w / 2, y, z), (cx - w / 2, y, z)],
             "cloth" if (i + j) % 2 else "cloth_blue", C_ALLEY)
# puddles, trash, crates
for i, (x, y, s) in enumerate([(-0.5, 2.5, 0.9), (0.6, 6.8, 1.2), (-0.2, 11.8, 0.8), (0.4, 14.2, 1.0)]):
    quad(f"alley_puddle_{i}", [(x - s / 2, y - s * 0.4, 0.012), (x + s / 2, y - s * 0.35, 0.012),
                               (x + s * 0.4, y + s * 0.4, 0.012), (x - s * 0.45, y + s * 0.3, 0.012)], "puddle", C_ALLEY)
for i, (x, y) in enumerate([(-1.1, 1.0), (-1.2, 1.5), (1.15, 13.5), (-1.1, 15.3), (1.1, 15.4)]):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=0.3)
    for v in bm.verts:
        v.co *= R.uniform(0.75, 1.15)
    bmesh.ops.scale(bm, vec=Vector((1, 1, 0.75)), verts=bm.verts)
    bmesh.ops.translate(bm, vec=Vector((x, y, 0.22)), verts=bm.verts)
    bm.normal_update()
    obj_from_bm(f"alley_trash_{i}", bm, "trash", C_ALLEY)
crates = [(-1.05, 7.2, 0.0), (-1.05, 7.9, 0.2), (-1.0, 7.5, 0.5), (1.05, 5.0, 0.1), (0.4, 8.3, 0.4), (1.0, 14.6, 0.0)]
for i, (x, y, r) in enumerate(crates):
    zc = 0.22 if i != 2 else 0.66
    box(f"alley_crate_{i}", (x, y, zc), (0.5, 0.5, 0.44), "wood", C_ALLEY, 0.01, rot_z=r)
# streetlight: one weak light at the alley mouth
cyl("street_pole", (AL_X1 - 0.35, 1.2, 0), 0.07, 4.6, "metal", C_ALLEY, sides=6)
box("street_arm", (AL_X1 - 0.75, 1.2, 4.55), (0.9, 0.08, 0.08), "metal", C_ALLEY)
box("street_lamp", (AL_X1 - 1.1, 1.2, 4.45), (0.32, 0.22, 0.14), "lamp_glass", C_ALLEY)
light("light_street", (AL_X1 - 1.1, 1.2, 4.2), (1.0, 0.82, 0.55), 0.7, 9.0, 0.15)
# a faint glow coming up the stairwell
light("light_stair_spill", (5.2, (STAIR_Y0 + STAIR_Y1) / 2, -1.0), (1.0, 0.6, 0.3), 0.5, 5.0, 0.0)
# a few people drinking (stand-ins)
standin("standin_alley_0", (-1.05, 7.2, 0.44), math.radians(-90), sitting=True)
standin("standin_alley_1", (-0.65, 8.2, 0.0), math.radians(-120))
standin("standin_alley_2", (1.05, 5.0, 0.44), math.radians(90), sitting=True)
for i, (x, y, z) in enumerate([(-1.0, 7.5, 0.88), (0.45, 8.3, 0.44), (1.15, 5.3, 0.0)]):
    bottle(f"alley_bottle_{i}", x, y, z, C_ALLEY)
marker("spawn", (0.0, -1.5, 0.0), facing=0.0)

# ================================================================= STAIRS (rough concrete)
RISE = 0.17
F1_N = 10
F1_X0, F1_X1 = AL_X1 + 0.3, 4.6
LAND_X0, LAND_X1 = 4.6, 5.9
F2_N = 10
F2_Y1, F2_Y0 = STAIR_Y0, 6.2  # flight 2 goes from y=9.0 down to 6.2 (toward -Y)
SW = STAIR_Y1 - STAIR_Y0
z_land = -RISE * F1_N
z_main = z_land - RISE * F2_N
# entry floor between the alley wall and the first step
box("stair_sill", ((AL_X1 + F1_X0) / 2 + 0.0, (STAIR_Y0 + STAIR_Y1) / 2, -0.15), (F1_X0 - AL_X1 + 0.3, SW, 0.3),
    "concrete_steps", C_STAIRS, 0.01)
run1 = (F1_X1 - F1_X0) / F1_N
for i in range(F1_N):
    top = -RISE * (i + 1) + R.uniform(-0.03, 0.03)  # uneven step heights
    x = F1_X0 + run1 * (i + 0.5)
    box(f"stair1_{i}", (x, (STAIR_Y0 + STAIR_Y1) / 2, top - 0.25), (run1 + 0.02, SW, 0.5), "concrete_steps", C_STAIRS, 0.02)
box("stair_landing", ((LAND_X0 + LAND_X1) / 2, (STAIR_Y0 + STAIR_Y1) / 2, z_land - 0.25),
    (LAND_X1 - LAND_X0, SW, 0.5), "concrete_steps", C_STAIRS, 0.02)
run2 = (F2_Y1 - F2_Y0) / F2_N
for i in range(F2_N):
    top = z_land - RISE * (i + 1) + R.uniform(-0.03, 0.03)
    y = F2_Y1 - run2 * (i + 0.5)
    box(f"stair2_{i}", ((LAND_X0 + LAND_X1) / 2, y, top - 0.25), (LAND_X1 - LAND_X0, run2 + 0.02, 0.5),
        "concrete_steps", C_STAIRS, 0.02)
# flight 1 tunnel walls + stepped low ceiling
box("stair1_wall_n", ((AL_X1 + LAND_X1) / 2 + 0.15, STAIR_Y1 + 0.15, -0.6), (LAND_X1 - AL_X1 + 0.3, 0.3, 4.4),
    "concrete_dark", C_STAIRS, 0.05, cuts=2)
box("stair1_wall_s", ((AL_X1 + LAND_X0) / 2, STAIR_Y0 - 0.15, -0.6), (LAND_X0 - AL_X1, 0.3, 4.4),
    "concrete_dark", C_STAIRS, 0.05, cuts=2)
for i in range(F1_N + 1):
    x = F1_X0 + run1 * i
    zc = 2.0 - RISE * i + 0.2
    box(f"stair1_ceil_{i}", (x, (STAIR_Y0 + STAIR_Y1) / 2, zc + 0.2), (run1 + 0.05, SW + 0.3, 0.4), "concrete_dark", C_STAIRS, 0.04)
# landing walls (east) and the low bend you duck under
box("landing_wall_e", (LAND_X1 + 0.15, (STAIR_Y0 + STAIR_Y1) / 2 - 1.2, z_land), (0.3, SW + 2.6 + 0.3, 4.4),
    "concrete_dark", C_STAIRS, 0.05, cuts=2)
box("landing_ceil", ((LAND_X0 + LAND_X1) / 2, (STAIR_Y0 + STAIR_Y1) / 2, z_land + 2.05), (LAND_X1 - LAND_X0 + 0.3, SW + 0.3, 0.3),
    "concrete_dark", C_STAIRS, 0.05)
# flight 2 walls (west side) + ceiling
box("stair2_wall_w", (LAND_X0 - 0.15, (F2_Y0 + F2_Y1) / 2, z_land - 0.6), (0.3, F2_Y1 - F2_Y0, 4.0),
    "concrete_dark", C_STAIRS, 0.05, cuts=2)
for i in range(F2_N + 1):
    y = F2_Y1 - run2 * i
    zc = z_land + 2.0 - RISE * i
    box(f"stair2_ceil_{i}", ((LAND_X0 + LAND_X1) / 2, y, zc + 0.2), (LAND_X1 - LAND_X0 + 0.3, run2 + 0.05, 0.4),
        "concrete_dark", C_STAIRS, 0.04)

# ================================================================= MAIN ROOM (rough concrete, uneven ceiling)
MX0, MX1 = 1.8, 8.6
MY0, MY1 = 1.6, 6.2
floor("main_floor", MX0, MX1, MY0, MY1, z_main, "concrete", C_MAIN, 0.04, 6, 4)
ceiling("main_ceiling", MX0 - 0.2, MX1 + 0.2, MY0 - 0.2, MY1 + 0.2, z_main + 2.35, "concrete_dark", C_MAIN, 7, 5, 0.3)
DOOR_H = z_main + 1.75
# north wall: the stairs come in here
wall_y("main_wall_n", MY1 + 0.15, MX0 - 0.3, MX1 + 0.3, z_main - 0.1, z_main + 2.8,
       [(LAND_X0, LAND_X1, z_main + 2.0)], "concrete", C_MAIN)
# east wall: narrow gap to the gambling room
G_Y0, G_Y1 = 3.52, 4.48
wall_x("main_wall_e", MX1 + 0.15, MY0 - 0.3, MY1 + 0.3, z_main - 0.1, z_main + 2.8,
       [(G_Y0, G_Y1, DOOR_H)], "concrete", C_MAIN)
# south wall: gaps to the smugglers' room and the blank room
S_X0, S_X1 = 6.18, 7.12
B_X0, B_X1 = 2.28, 3.22
wall_y("main_wall_s", MY0 - 0.15, MX0 - 0.3, MX1 + 0.3, z_main - 0.1, z_main + 2.8,
       [(S_X0, S_X1, DOOR_H), (B_X0, B_X1, DOOR_H)], "concrete", C_MAIN)
wall_x("main_wall_w", MX0 - 0.15, MY0 - 0.3, MY1 + 0.3, z_main - 0.1, z_main + 2.8, [], "concrete", C_MAIN)
# counter: planks laid across barrels, along the west side
CX = 2.9
for i, y in enumerate([2.6, 3.9, 5.2]):
    cyl(f"counter_barrel_{i}", (CX, y, z_main), 0.3, 0.95, "barrel", C_MAIN, sides=8, jitter=0.01)
for i in range(3):
    box(f"counter_plank_{i}", (CX + (i - 1) * 0.2, 3.9, z_main + 0.98), (0.19, 3.2, 0.05), "wood",
        C_MAIN, 0.01, rot_z=R.uniform(-0.02, 0.02))
for i in range(5):
    bottle(f"counter_bottle_{i}", CX + R.uniform(-0.2, 0.2), 2.7 + i * 0.6, z_main + 1.005, C_MAIN)
standin("standin_barman", (MX0 + 0.35, 3.9, z_main), math.radians(-90))
# the Leader's portrait above the counter, clean and perfectly kept (blank canvas until the Leader is designed)
box("portrait_frame", (MX0 + 0.03, 3.9, z_main + 1.55), (0.05, 0.72, 0.88), "frame_black", C_MAIN)
quad("portrait_canvas", [(MX0 + 0.065, 3.6, z_main + 1.17), (MX0 + 0.065, 4.2, z_main + 1.17),
                         (MX0 + 0.065, 4.2, z_main + 1.93), (MX0 + 0.065, 3.6, z_main + 1.93)], "portrait_blank", C_MAIN, uv_full=True)
# under glass, with its own small light that is brighter than the bulb (cold clean white, like a museum or office)
box("portrait_lamp_arm", (MX0 + 0.1, 3.9, z_main + 2.0), (0.16, 0.03, 0.03), "metal", C_MAIN)
box("portrait_lamp", (MX0 + 0.2, 3.9, z_main + 1.98), (0.06, 0.4, 0.05), "lamp_cold", C_MAIN)
light("light_portrait", (MX0 + 0.35, 3.9, z_main + 1.9), (0.82, 0.9, 1.0), 1.5, 2.2, 0.0)  # cold clean white
# one bare bulb on a wire, warm but weak
BULB = ((MX0 + MX1) / 2 + 0.3, (MY0 + MY1) / 2, z_main + 1.75)
cyl("bulb_wire", (BULB[0], BULB[1], BULB[2] + 0.06), 0.006, 0.6, "wire", C_MAIN, sides=4)
box("bulb", BULB, (0.07, 0.07, 0.1), "bulb", C_MAIN)
light("light_bulb", BULB, (1.0, 0.72, 0.42), 1.0, 6.5, 0.0)  # no flicker; it cuts out now and then (Godot toy)
# too many plastic patio tables and chairs, crowding the way to the hidden rooms
tables = [(4.6, 3.0), (5.9, 2.4), (7.4, 2.6), (6.6, 4.0), (7.6, 5.2), (5.1, 4.9), (4.5, 2.05)]
# narrow squeeze lanes to the hidden rooms stay free of the random chairs (x0, x1, y0, y1)
LANES = [(7.4, 8.7, 3.6, 4.4), (6.3, 7.0, 1.5, 3.3), (2.3, 3.9, 1.5, 2.3), (3.3, 4.05, 2.0, 5.9)]
for i, (x, y) in enumerate(tables):
    patio_table(f"table_{i}", x, y, z_main, C_MAIN, "plastic_white" if i % 3 else "plastic_green")
    n = R.randint(2, 4)
    for j in range(n):
        a = R.uniform(0, math.tau)
        cx, cy = x + math.cos(a) * 0.62, y + math.sin(a) * 0.62
        if not (MX0 + 0.3 < cx < MX1 - 0.3 and MY0 + 0.3 < cy < MY1 - 0.3) or any(a - 0.2 < cx < b + 0.2 and c - 0.2 < cy < d + 0.2 for a, b, c, d in LANES):
            continue
        patio_chair(f"chair_{i}_{j}", cx, cy, z_main, a + math.pi / 2 + R.uniform(-0.4, 0.4), C_MAIN,
                    "plastic_white" if (i + j) % 4 else "plastic_green", fallen=(R.random() < 0.12))
    for k in range(R.randint(0, 2)):
        bottle(f"table_bottle_{i}_{k}", x + R.uniform(-0.25, 0.25), y + R.uniform(-0.25, 0.25), z_main + 0.72, C_MAIN)
# extra stacked/fallen chairs right in front of the hidden-room gaps
patio_chair("chair_block_g0", MX1 - 0.45, G_Y0 - 0.1, z_main, 0.3, C_MAIN)
patio_chair("chair_block_g1", MX1 - 0.5, G_Y1 + 0.35, z_main, 2.0, C_MAIN, fallen=True)
patio_chair("chair_block_s0", S_X0 - 0.2, MY0 + 0.45, z_main, 1.2, C_MAIN, "plastic_green")
# patrons (stand-ins): workers, too-young kids (shorter), an out-of-place one
standin("standin_main_0", (4.6, 3.62, z_main), math.radians(180), sitting=True)
standin("standin_main_1", (5.9, 1.95, z_main), math.radians(10), sitting=True)
standin("standin_main_2", (3.35, 5.75, z_main), math.radians(90))
standin("standin_kid_0", (6.6, 3.4, z_main), math.radians(20), h=1.35)
standin("standin_kid_1", (7.2, 4.35, z_main), math.radians(200), h=1.3)
standin("standin_main_3", (7.85, 5.6, z_main), math.radians(220), sitting=True)

# ================================================================= HIDDEN ROOMS (weak candles, lower ceilings)
# gambling: east
GX0, GX1, GY0, GY1 = MX1 + 0.3, 11.6, 2.4, 5.6
floor("gamb_floor", GX0 - 0.3, GX1, GY0, GY1, z_main, "concrete", C_GAMB, 0.04, 3, 3)
ceiling("gamb_ceiling", GX0 - 0.3, GX1 + 0.2, GY0 - 0.2, GY1 + 0.2, z_main + 2.0, "concrete_dark", C_GAMB, 4, 4, 0.2)
wall_x("gamb_wall_e", GX1 + 0.15, GY0 - 0.3, GY1 + 0.3, z_main - 0.1, z_main + 2.5, [], "concrete", C_GAMB)
wall_y("gamb_wall_n", GY1 + 0.15, GX0 - 0.3, GX1 + 0.3, z_main - 0.1, z_main + 2.5, [], "concrete", C_GAMB)
wall_y("gamb_wall_s", GY0 - 0.15, GX0 - 0.3, GX1 + 0.3, z_main - 0.1, z_main + 2.5, [], "concrete", C_GAMB)
box("gamb_table", (10.3, 4.0, z_main + 0.72), (1.3, 0.9, 0.05), "cardtable", C_GAMB, 0.01)
for i, (dx, dy) in enumerate([(-0.55, -0.35), (0.55, -0.35), (-0.55, 0.35), (0.55, 0.35)]):
    cyl(f"gamb_table_leg_{i}", (10.3 + dx, 4.0 + dy, z_main), 0.03, 0.7, "wood_dark", C_GAMB, sides=4)
for i, (x, y, r) in enumerate([(9.4, 4.0, -math.pi / 2), (11.2, 4.1, math.pi / 2), (10.3, 4.85, math.pi), (10.2, 3.15, 0)]):
    patio_chair(f"gamb_chair_{i}", x, y, z_main, r, C_GAMB, "plastic_white")
for i in range(2):
    box(f"gamb_die_{i}", (10.0 + i * 0.1, 3.9, z_main + 0.765), (0.04, 0.04, 0.04), "wax", C_GAMB, rot_z=R.uniform(0, 1))
candle("gamb_candle_0", 9.95, 4.2, z_main + 0.745, C_GAMB)
candle("gamb_candle_1", 11.4, 5.35, z_main, C_GAMB, 0.18)
light("light_candle_gamb_0", (9.95, 4.2, z_main + 0.95), (1.0, 0.65, 0.3), 0.45, 2.6, 0.25)
light("light_candle_gamb_1", (11.4, 5.35, z_main + 0.25), (1.0, 0.62, 0.28), 0.3, 2.0, 0.25)
standin("standin_gamb_0", (11.2, 4.1, z_main), math.radians(90), sitting=True)
standin("standin_gamb_1", (10.3, 4.85, z_main), math.radians(180), sitting=True)

# smugglers: south of the main room, through the gap by the patio tables
SX0, SX1, SY0, SY1 = 5.4, 8.8, -1.6, MY0 - 0.3
floor("smug_floor", SX0, SX1, SY0, SY1 + 0.3, z_main, "concrete", C_SMUG, 0.04, 3, 3)
ceiling("smug_ceiling", SX0 - 0.2, SX1 + 0.2, SY0 - 0.2, SY1 + 0.3, z_main + 1.95, "concrete_dark", C_SMUG, 4, 3, 0.2)
wall_x("smug_wall_e", SX1 + 0.15, SY0 - 0.3, SY1 + 0.15, z_main - 0.1, z_main + 2.5, [], "concrete", C_SMUG)
wall_x("smug_wall_w", SX0 - 0.15, SY0 - 0.3, SY1 + 0.15, z_main - 0.1, z_main + 2.5, [], "concrete", C_SMUG)
wall_y("smug_wall_s", SY0 - 0.15, SX0 - 0.3, SX1 + 0.3, z_main - 0.1, z_main + 2.5, [], "concrete", C_SMUG)
crate_spots = [(5.85, -1.15, 0), (6.45, -1.15, 0), (5.85, -1.15, 1), (8.35, -1.1, 0), (8.35, -0.5, 0), (8.35, -1.1, 1), (7.2, -1.2, 0)]
for i, (x, y, lvl) in enumerate(crate_spots):
    box(f"smug_crate_{i}", (x, y, z_main + 0.25 + lvl * 0.5), (0.55, 0.55, 0.5), "wood", C_SMUG, 0.01, rot_z=R.uniform(-0.15, 0.15))
for i in range(6):  # foreign bottles on a crate
    bottle(f"smug_bottle_{i}", 7.05 + (i % 3) * 0.12, -1.3 + (i // 3) * 0.15, z_main + 0.5, C_SMUG)
for i in range(4):  # film rolls
    cyl(f"smug_film_{i}", (8.2 + (i % 2) * 0.1, -0.6 + (i // 2) * 0.12, z_main + 0.5), 0.03, 0.06, "film", C_SMUG, sides=6)
candle("smug_candle_0", 6.15, -1.1, z_main + 1.0, C_SMUG)
candle("smug_candle_1", 8.3, -0.3, z_main + 0.5, C_SMUG)
light("light_candle_smug_0", (6.15, -1.1, z_main + 1.2), (1.0, 0.63, 0.3), 0.4, 2.4, 0.25)
light("light_candle_smug_1", (8.3, -0.3, z_main + 0.7), (1.0, 0.6, 0.28), 0.3, 2.0, 0.25)
standin("standin_smug_0", (7.4, -0.4, z_main), math.radians(140))

# blank room: south-west, left empty for now (Stav: "blank for now")
BX0, BX1, BY0, BY1 = MX0, 5.1, -1.3, MY0 - 0.3
floor("blank_floor", BX0, BX1, BY0, BY1 + 0.3, z_main, "concrete", C_BLANK, 0.04, 3, 3)
ceiling("blank_ceiling", BX0 - 0.2, BX1 + 0.2, BY0 - 0.2, BY1 + 0.3, z_main + 1.9, "concrete_dark", C_BLANK, 3, 3, 0.2)
wall_x("blank_wall_w", BX0 - 0.15, BY0 - 0.3, BY1 + 0.15, z_main - 0.1, z_main + 2.5, [], "concrete", C_BLANK)
wall_x("blank_wall_e", BX1 + 0.15, BY0 - 0.3, BY1 + 0.15, z_main - 0.1, z_main + 2.5, [], "concrete", C_BLANK)
wall_y("blank_wall_s", BY0 - 0.15, BX0 - 0.3, BX1 + 0.3, z_main - 0.1, z_main + 2.5, [], "concrete", C_BLANK)

# ---------------------------------------------------------------- preview world
w = bpy.data.worlds.get("World") or bpy.data.worlds.new("World")
scene.world = w
w.use_nodes = True
bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs["Color"].default_value = (0.01, 0.012, 0.02, 1)
bg.inputs["Strength"].default_value = 1.0
scene["z_main"] = z_main
print("built", len(bpy.data.objects), "objects; main floor z =", round(z_main, 2))
