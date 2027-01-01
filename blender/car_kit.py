"""Shapes, paint and baking shared by the scripts that model the cars, such as not_rod.py.
A script builds its car out of separate parts, which are also the pieces it explodes into, then calls finish().
1 unit = 10 cm as in the game, the front towards +Y and the wheels on z = 0. Everything runs on the processor.

A material is a function that gets every texel wearing it, as a Skin, and returns its colour (as on the screen, 0 to 1),
roughness, metalness and height in units. So paint is worked out exactly where it lands, with no images in between."""
import bmesh, bpy, math, os
import numpy as np
from mathutils import Matrix, Vector

SIZE = int(os.environ.get("SIZE", 2048))     # texels across. Try SIZE=512 for a quick draft
ASSETS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "models")
MATERIALS = []      # functions, in the order of the "mat" attribute
RNG = np.random.default_rng(7)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


# --- shapes ---
def add(bm, mat, name="Part"):
    """An object from a bmesh, all in one material."""
    me = bpy.data.meshes.new(name)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    if "along" not in me.attributes:
        me.attributes.new("along", "FLOAT", "POINT")
    ob = bpy.data.objects.new(name, me)
    scene.collection.objects.link(ob)
    if "mat" not in me.attributes:
        me.attributes.new("mat", "INT", "FACE")
        wear(ob, mat)
    return ob


def slot(mat):
    if mat not in MATERIALS:
        MATERIALS.append(mat)
    return MATERIALS.index(mat)


def wear(ob, mat):
    ob.data.attributes["mat"].data.foreach_set("value", np.full(len(ob.data.polygons), slot(mat), np.int32))


def modify(ob, kind, **settings):
    m = ob.modifiers.new(kind, kind)
    for k, v in settings.items():
        setattr(m, k, v)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.modifier_apply(modifier=m.name)
    return ob


def bevel(ob, width, segments=2, angle=35):
    return modify(ob, "BEVEL", width=width, segments=segments, limit_method="ANGLE", angle_limit=math.radians(angle))


def cut(ob, *cutters, keep=False):
    """Take the cutters out of an object, or keep only what's inside them."""
    for c in cutters:
        modify(ob, "BOOLEAN", object=c, operation="INTERSECT" if keep else "DIFFERENCE", solver="EXACT")
        bpy.data.objects.remove(c)
    return ob


def copy(ob, mirrored=False):
    new = ob.copy()
    new.data = ob.data.copy()
    scene.collection.objects.link(new)
    if mirrored:
        new.data.transform(Matrix.Scale(-1, 4, (1, 0, 0)))
        new.data.flip_normals()
    return new


def both(ob):
    """The object and its mirror image on the car's other side."""
    return [ob, copy(ob, True)]


def move(ob, by=(0, 0, 0), turn=(0, 0, 0)):
    """Turned in degrees about x, y then z, and then moved."""
    m = Matrix.Translation(by)
    for angle, axis in reversed(list(zip(turn, "XYZ"))):
        m = m @ Matrix.Rotation(math.radians(angle), 4, axis)
    ob.data.transform(m)
    return ob


def join(name, *obs):
    """One part of the car, and one piece of its explosion."""
    flat = [o for ob in obs for o in (ob if isinstance(ob, (list, tuple)) else [ob])]
    bpy.ops.object.select_all(action="DESELECT")
    for o in flat:
        o.select_set(True)
    bpy.context.view_layer.objects.active = flat[0]
    if len(flat) > 1:
        bpy.ops.object.join()
    flat[0].name = name
    return flat[0]


def box(lo, hi, mat, round=0.003, segments=2):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        v.co = [lo[i] + (v.co[i] + 0.5) * (hi[i] - lo[i]) for i in range(3)]
    ob = add(bm, mat)
    return bevel(ob, round, segments) if round else ob


def prism(outline, axis, lo, hi, mat, round=0.0, segments=2):
    """A flat outline pushed through the car along x, y or z. The outline is in the other two axes, in their usual order."""
    bm = bmesh.new()
    a = "xyz".index(axis)
    ends = []
    for at in (lo, hi):
        ends.append([bm.verts.new([*p[:a], at, *p[a:]]) for p in outline])
    n = len(outline)
    bm.faces.new(ends[0])
    bm.faces.new(ends[1])
    for i in range(n):
        bm.faces.new([ends[0][i], ends[0][(i + 1) % n], ends[1][(i + 1) % n], ends[1][i]])
    ob = add(bm, mat)
    return bevel(ob, round, segments) if round else ob


def rounded(points, radius, steps=5):
    """An outline with its corners rounded off. Give one radius, or one for each corner."""
    out = []
    n = len(points)
    for i, p in enumerate(points):
        r = radius[i] if isinstance(radius, (list, tuple)) else radius
        p, a, b = Vector(p), Vector(points[i - 1]), Vector(points[(i + 1) % n])
        a, b = p + (a - p).normalized() * r, p + (b - p).normalized() * r
        out += [tuple(a.lerp(p, t).lerp(p.lerp(b, t), t)) for t in (k / steps for k in range(steps + 1))]
    return out


def smooth(keys, at):
    """Curves through every column of keys against the first one, without overshooting."""
    keys = np.array(sorted(map(tuple, keys)), float)
    t, v = keys[:, 0], keys[:, 1:]
    h = np.diff(t)[:, None]
    d = np.diff(v, axis=0) / h
    m = np.zeros_like(v)
    m[0], m[-1] = d[0], d[-1]
    same = d[:-1] * d[1:] > 0
    m[1:-1] = np.where(same, 2 * d[:-1] * d[1:] / np.where(same, d[:-1] + d[1:], 1), 0)
    at = np.clip(np.asarray(at, float), t[0], t[-1])
    i = np.clip(np.searchsorted(t, at, "right") - 1, 0, len(t) - 2)
    u = ((at - t[i]) / h[i, 0])[:, None]
    return ((1 + 2 * u) * (1 - u) ** 2 * v[i] + u * (1 - u) ** 2 * h[i] * m[i]
            + u * u * (3 - 2 * u) * v[i + 1] + u * u * (u - 1) * h[i] * m[i + 1])


def loft(axis, keys, mat, steps=40, around=64):
    """A smooth hull. Each key is where along the axis (y or z), then half its width, from and to in the third axis, and
    how square it is: 2 is an ellipse, 10 nearly a box."""
    ts = np.array(sorted(k[0] for k in keys))
    ts = np.unique(np.concatenate([ts, np.linspace(ts[0], ts[-1], steps)]))
    bm = bmesh.new()
    rings = []
    for t, (half, lo, hi, square) in zip(ts, smooth(keys, ts)):
        ring = []
        for k in range(around):
            a = math.tau * (k + 0.5) / around
            c, s = math.cos(a), math.sin(a)
            x = half * math.copysign(abs(c) ** (2 / square), c)
            o = (lo + hi) / 2 + (hi - lo) / 2 * math.copysign(abs(s) ** (2 / square), s)
            ring.append(bm.verts.new((x, t, o) if axis == "y" else (x, o, t)))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for k in range(around):
            bm.faces.new([a[k], a[(k + 1) % around], b[(k + 1) % around], b[k]])
    bm.faces.new(rings[0])
    bm.faces.new(rings[-1])
    return add(bm, mat)


def panels(rings, mat, round=0.004, segments=2):
    """An angular body: flat panels between rings of the same number of corners, each corner an (x, y, z)."""
    bm = bmesh.new()
    rows = [[bm.verts.new(p) for p in ring] for ring in rings]
    n = len(rows[0])
    for a, b in zip(rows, rows[1:]):
        for k in range(n):
            bm.faces.new([a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]])
    bm.faces.new(rows[0])
    bm.faces.new(rows[-1])
    ob = add(bm, mat)
    return bevel(ob, round, segments, 12) if round else ob


def wheel_arch(x, y, z, radius, mat):
    """Cuts room for a wheel out of the right-hand side, from x outwards. Goes in both()."""
    return move(lathe([(0, 0), (0, radius), (0.2, radius), (0.2, 0)], mat, 40), (x, y, z))


def lathe(profile, mat, around=48, axis="X", closed=False):
    """A profile of (along the axis, radius) points spun round it. Radius 0 closes an end."""
    bm = bmesh.new()
    rings = []
    for x, r in profile:
        n = around if r > 1e-6 else 1
        rings.append([bm.verts.new((x, r * math.cos(math.tau * k / around), r * math.sin(math.tau * k / around))) for k in range(n)])
    for a, b in zip(rings, rings[1:] + ([rings[0]] if closed else [])):
        for k in range(around):
            corners = [a[k % len(a)], a[(k + 1) % len(a)], b[(k + 1) % len(b)], b[k % len(b)]]
            corners = list(dict.fromkeys(corners))
            if len(corners) > 2:
                bm.faces.new(corners)
    if axis != "X":
        bmesh.ops.transform(bm, verts=bm.verts, matrix=Matrix.Rotation(math.pi / 2, 4, "Z" if axis == "Y" else "Y"))
    return add(bm, mat)


def _sweep(path, steps):
    """Evenly spread points along a curve through the path, with a pair of directions across it at each."""
    p = np.array(path, float)
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p[:, :3], axis=0), axis=1))])
    fine = smooth(np.column_stack([far, p]), np.linspace(0, far[-1], steps + 1))
    at = [Vector(q[:3]) for q in fine]
    side = None
    out = []
    for i, c in enumerate(at):
        ahead = (at[min(i + 1, steps)] - at[max(i - 1, 0)]).normalized()
        if side is None:
            side = ahead.orthogonal().normalized()
        side = (side - ahead * side.dot(ahead)).normalized()
        out.append((c, side, ahead.cross(side), ahead, fine[i]))
    return out


def tube(path, mat, around=16, steps=24, open_end=None, wall=0.14):
    """A pipe along (x, y, z, radius) points. With open_end, its last end is a hollow mouth lined with that material.
    "along" rises to 1 at that end, and falls away again inside."""
    bm = bmesh.new()
    heat = bm.verts.layers.float.new("along")
    skin = bm.faces.layers.int.new("mat")
    spine = _sweep(path, steps)
    rows = [(c, u, v, q[3], i / steps if open_end else 0, slot(mat)) for i, (c, u, v, _, q) in enumerate(spine)]
    if open_end:
        c, u, v, ahead, q = spine[-1]
        r = q[3]
        for k in range(1, 5):   # a rolled lip, then back inside
            a = math.pi * k / 4
            rows.append((c + ahead * r * wall / 2 * math.sin(a), u, v, r * (1 - wall / 2 + wall / 2 * math.cos(a)), 1, slot(mat)))
        for back in range(0, steps // 3, 2):    # following the pipe, so it never shows through
            c, u, v, _, q = spine[-1 - back]
            rows.append((c, u, v, q[3] * (1 - wall), 1 - 3 * back / steps, slot(open_end)))
    rings = []
    for c, u, v, r, h, m in rows:
        ring = []
        for k in range(around):
            a = math.tau * k / around
            ring.append(bm.verts.new(c + (u * math.cos(a) + v * math.sin(a)) * r))
            ring[-1][heat] = h
        if rings:
            for k in range(around):
                bm.faces.new([rings[-1][k], rings[-1][(k + 1) % around], ring[(k + 1) % around], ring[k]])[skin] = m
        rings.append(ring)
    bm.faces.new(rings[0])[skin] = slot(mat)
    bm.faces.new(rings[-1])[skin] = rows[-1][5]
    return add(bm, mat)


def ball(at, radius, mat, squash=(1, 1, 1), around=20):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=around, v_segments=around // 2, radius=1,
                              matrix=Matrix.Translation(at) @ Matrix.Diagonal((*(radius * s for s in squash), 1)))
    return add(bm, mat)


# --- paint ---
class Skin:
    """Texels to paint: where they are on the car (or on the wheel), which way they face, how open to light they are."""
    def __init__(self, at, facing, along, open):
        self.at, self.facing, self.along, self.open = at, facing, along, open
        self.x, self.y, self.z = at.T
        self.n = len(at)

    def coat(self, color, rough, metal=0.0, height=0.0):
        return (np.broadcast_to(np.asarray(color, float), (self.n, 3)).copy(), np.full(self.n, float(rough)),
                np.full(self.n, float(metal)), np.full(self.n, float(height)))


def step(lo, hi, v):
    t = np.clip((v - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    a, b, t = np.asarray(a, float), np.asarray(b, float), np.asarray(t, float)
    if t.ndim == 1 and max(a.ndim, b.ndim) == 2 or (t.ndim == 1 and a.shape == (3,)):
        t = t[:, None]
    return a + (b - a) * t


def ramp(t, *stops):
    """Colours along (where, colour) stops."""
    at = [s[0] for s in stops]
    return np.column_stack([np.interp(t, at, [s[1][i] for s in stops]) for i in range(3)])


_LATTICE = RNG.random((64, 64, 64))


def rough_noise(at, scale, octaves=4, seed=0):
    """Cloudy noise from 0 to 1. Scale is how many lumps to a unit, or one for each axis."""
    total = np.zeros(len(at))
    p = at * np.asarray(scale, float) + seed * 17.31
    size = 1.0
    for _ in range(octaves):
        i = np.floor(p).astype(int)
        f = p - i
        f = f * f * (3 - 2 * f)
        for corner in range(8):
            o = np.array([corner & 1, corner >> 1 & 1, corner >> 2])
            w = np.prod(np.where(o, f, 1 - f), axis=1)
            j = (i + o) & 63
            total += size * w * _LATTICE[j[:, 0], j[:, 1], j[:, 2]]
        p = p * 2.03 + 11.7
        size /= 2
    return total / (2 - 2 * size)


def distance(points, line, closed=False):
    """How far points are from a line of points, and how far along it (0 to 1) the nearest spot is."""
    line = np.array(line, float)
    if closed:
        line = np.vstack([line, line[:1]])
    best = np.full(len(points), np.inf)
    along = np.zeros(len(points))
    for i, (a, b) in enumerate(zip(line, line[1:])):
        d = b - a
        t = np.clip((points - a) @ d / max(d @ d, 1e-12), 0, 1)
        far = np.linalg.norm(points - a - t[:, None] * d, axis=1)
        near = far < best
        best[near] = far[near]
        along[near] = (i + t[near]) / (len(line) - 1)
    return best, along


def inside(points, outline):
    """How deep points are inside an outline. Negative outside."""
    line = np.array(outline, float)
    odd = np.zeros(len(points), bool)
    for a, b in zip(line, np.roll(line, -1, axis=0)):
        spans = (a[1] > points[:, 1]) != (b[1] > points[:, 1])
        if a[1] != b[1]:
            odd ^= spans & (points[:, 0] < (b[0] - a[0]) * (points[:, 1] - a[1]) / (b[1] - a[1]) + a[0])
    far, _ = distance(points, line, True)
    return np.where(odd, far, -far)


def _arc(cx, cy, rx, ry, start, end, steps=9):
    return [(cx + rx * math.cos(math.radians(a)), cy + ry * math.sin(math.radians(a))) for a in np.linspace(start, end, steps)]


LETTERS = {     # strokes of a brush, 1 high and about 0.6 wide
    "A": [[(0, 0), (0.3, 1), (0.6, 0)], [(0.12, 0.36), (0.48, 0.36)]],
    "B": [[(0, 0), (0, 1), (0.3, 1), *_arc(0.3, 0.76, 0.24, 0.24, 90, -90), (0, 0.52)], [(0.3, 0.52), *_arc(0.3, 0.26, 0.29, 0.26, 90, -90), (0, 0)]],
    "C": [_arc(0.33, 0.5, 0.33, 0.5, 50, 310, 14)],
    "D": [[(0, 0), (0, 1), (0.2, 1), *_arc(0.2, 0.5, 0.4, 0.5, 90, -90), (0, 0)]],
    "E": [[(0.52, 1), (0, 1), (0, 0), (0.54, 0)], [(0, 0.52), (0.42, 0.52)]],
    "F": [[(0.52, 1), (0, 1), (0, 0)], [(0, 0.52), (0.42, 0.52)]],
    "H": [[(0, 0), (0, 1)], [(0.56, 0), (0.56, 1)], [(0, 0.5), (0.56, 0.5)]],
    "I": [[(0.14, 0), (0.14, 1)]],
    "M": [[(0, 0), (0.04, 1), (0.36, 0.35), (0.68, 1), (0.72, 0)]],
    "N": [[(0, 0), (0, 1), (0.56, 0), (0.56, 1)]],
    "O": [_arc(0.33, 0.5, 0.33, 0.5, 90, 450, 18)],
    "R": [[(0, 0), (0, 1), (0.28, 1), *_arc(0.28, 0.74, 0.26, 0.26, 90, -90), (0, 0.48)], [(0.24, 0.48), (0.56, 0)]],
    "T": [[(0, 1), (0.6, 1)], [(0.3, 1), (0.3, 0)]],
    "U": [[(0, 1), (0, 0.3), *_arc(0.28, 0.28, 0.28, 0.28, 180, 360), (0.56, 1)]],
    "X": [[(0, 0), (0.58, 1)], [(0, 1), (0.58, 0)]],
    "Y": [[(0, 1), (0.3, 0.5), (0.6, 1)], [(0.3, 0.5), (0.3, 0)]],
}


def lettering(points, text, at, height, shaky=0.0, gap=0.3):
    """How far points are from the strokes of a word centred on a place, all in units. `shaky` is how badly it's painted."""
    dice = np.random.default_rng(len(text) * 7 + ord(text[0]))
    wide = [max(p[0] for stroke in LETTERS[c] for p in stroke) if c != " " else 0.3 for c in text]
    x = at[0] - (sum(wide) + gap * (len(text) - 1)) * height / 2
    best = np.full(len(points), np.inf)
    for c, w in zip(text, wide):
        turn, grow, lift = dice.normal(0, 0.12 * shaky), 1 + dice.normal(0, 0.10 * shaky), dice.normal(0, 0.07 * shaky)
        for stroke in LETTERS.get(c, []):
            line = [((px - w / 2) * grow + dice.normal(0, 0.025 * shaky), (py - 0.5) * grow + lift + dice.normal(0, 0.025 * shaky)) for px, py in stroke]
            line = [(x + (w / 2 + px * math.cos(turn) - py * math.sin(turn)) * height, at[1] + (px * math.sin(turn) + py * math.cos(turn)) * height) for px, py in line]
            best = np.minimum(best, distance(points, line)[0])
        x += (w + gap) * height
    return best


def bezier(a, b, c, d, steps=14):
    t = np.linspace(0, 1, steps)[:, None]
    a, b, c, d = (np.array(p, float) for p in (a, b, c, d))
    return ((1 - t) ** 3 * a + 3 * t * (1 - t) ** 2 * b + 3 * t * t * (1 - t) * c + t ** 3 * d).tolist()


# --- finishing ---
def _data_material(what):
    """Shows one kind of information about the surface, for baking."""
    m = bpy.data.materials.new(what)
    m.use_nodes = True
    nodes, link = m.node_tree.nodes, m.node_tree.links.new
    nodes.clear()
    glow, out = nodes.new("ShaderNodeEmission"), nodes.new("ShaderNodeOutputMaterial")
    link(glow.outputs[0], out.inputs[0])
    if what == "other":
        pack = nodes.new("ShaderNodeCombineColor")
        for i, name in enumerate(("mat", "along")):      # not "heat", which Cycles keeps for smoke
            a = nodes.new("ShaderNodeAttribute")
            a.attribute_name = name
            link(a.outputs["Fac"], pack.inputs[i])
        dark = nodes.new("ShaderNodeAmbientOcclusion")
        dark.samples = 24
        dark.inputs["Distance"].default_value = 0.12
        link(dark.outputs["AO"], pack.inputs[2])
        link(pack.outputs[0], glow.inputs[0])
    else:
        source = nodes.new("ShaderNodeTexCoord")
        shift = nodes.new("ShaderNodeVectorMath")
        shift.operation = "MULTIPLY_ADD"
        shift.inputs[1].default_value = (0.5,) * 3
        shift.inputs[2].default_value = (0.5,) * 3
        link(source.outputs["Object" if what == "at" else "Normal"], shift.inputs[0])
        link(shift.outputs[0], glow.inputs[0])
    return m


def _bake(what, wheels, body):
    image = bpy.data.images.new(what, SIZE, SIZE, alpha=True, float_buffer=True)
    image.colorspace_settings.name = "Non-Color"
    image.generated_color = (0, 0, 0, 0)
    m = _data_material(what)
    target = m.node_tree.nodes.new("ShaderNodeTexImage")
    target.image = image
    m.node_tree.nodes.active = target
    for ob in wheels + body:
        ob.data.materials.clear()
        ob.data.materials.append(m)
    scene.cycles.samples = 12 if what == "other" else 1
    for group, others in ((body, wheels), (wheels, body)):   # apart, or a turning wheel would carry the body's shade round with it
        for ob in group:
            ob.hide_render = False
        for ob in others:
            ob.hide_render = True
        bpy.ops.object.select_all(action="DESELECT")
        for ob in group:
            ob.select_set(True)
            bpy.context.view_layer.objects.active = ob
        if group:
            bpy.ops.object.bake(type="EMIT", margin=0, use_clear=group is body)
    pixels = np.empty(SIZE * SIZE * 4, np.float32)
    image.pixels.foreach_get(pixels)
    return pixels.reshape(SIZE, SIZE, 4)


def _save(name, rgb):
    """Colours are already as they should be on the screen, so nothing may convert them."""
    image = bpy.data.images.new(name, SIZE, SIZE, alpha=False)
    image.colorspace_settings.name = "Non-Color"
    pixels = np.ones((SIZE, SIZE, 4), np.float32)
    pixels[..., :3] = np.clip(rgb, 0, 1)
    image.pixels.foreach_set(pixels.ravel())
    image.filepath_raw = os.path.join(ASSETS, name.rsplit("_", 1)[0], name + ".png")
    image.file_format = "PNG"
    image.save()


def _bleed(images, solid, texels=10):
    """Spread colours past the edges of every patch, so no background shows at the seams."""
    for _ in range(texels):
        total = [np.zeros_like(im) for im in images]
        count = np.zeros(solid.shape, np.float32)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            near = np.roll(solid, (dy, dx), (0, 1))
            count += near
            for t, im in zip(total, images):
                t += np.roll(im, (dy, dx), (0, 1)) * near[..., None]
        fresh = ~solid & (count > 0)
        for t, im in zip(total, images):
            im[fresh] = t[fresh] / count[fresh][:, None]
        solid = solid | fresh


def _normals(at, height, solid):
    """Turn heights into a normal map, using how far apart neighbouring texels are on the car."""
    slopes = []
    for axis in (1, 0):
        ahead, behind = np.roll(at, -1, axis), np.roll(at, 1, axis)
        far = np.linalg.norm(ahead - behind, axis=2)
        fine = solid & np.roll(solid, -1, axis) & np.roll(solid, 1, axis) & (far > 1e-7) & (far < 0.012)
        rise = np.roll(height, -1, axis) - np.roll(height, 1, axis)
        slopes.append(np.where(fine, rise / np.where(fine, far, 1), 0))
    n = np.dstack([-slopes[0], -slopes[1], np.ones_like(height)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return (n * 0.5 + 0.5).astype(np.float32)


def finish(car, wheels, detail=None, loose=()):
    """Lay every part out on one set of textures, paint them, and export.
    Each of `wheels` is a wheel modelled round the origin with its outside towards +X, then every place its hub goes on
    the right-hand side. The game turns every object called Wheel... `detail` gives named parts more than their share of texels.
    The `loose` parts are ones that open: no shade falls between them and the rest."""
    hubs = {ob.name: places for ob, *places in wheels}
    wheels = [ob for ob, *_ in wheels]
    unique = sorted(scene.objects, key=lambda o: o.name)
    body = [ob for ob in unique if ob not in wheels]
    for ob in unique:
        ob.data.polygons.foreach_set("use_smooth", np.ones(len(ob.data.polygons), bool))
        ob.data.set_sharp_from_angle(angle=math.radians(38))
        modify(ob, "WEIGHTED_NORMAL", keep_sharp=True)
        modify(ob, "TRIANGULATE", keep_custom_normals=True)
    bpy.ops.object.select_all(action="DESELECT")
    for ob in unique:
        ob.data.uv_layers.new(name="UVMap")
        ob.select_set(True)
    bpy.context.view_layer.objects.active = unique[0]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.0015, area_weight=0.3)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.average_islands_scale()
    bpy.ops.object.mode_set(mode="OBJECT")
    for ob in unique:
        k = (detail or {}).get(ob.name, 1)
        if k != 1:
            uv = np.empty(len(ob.data.loops) * 2, np.float32)
            ob.data.uv_layers[0].uv.foreach_get("vector", uv)
            ob.data.uv_layers[0].uv.foreach_set("vector", uv * k)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True, margin_method="FRACTION", margin=0.0025)
    bpy.ops.object.mode_set(mode="OBJECT")

    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.use_denoising = False
    apart = wheels + [ob for ob in body if ob.name in loose]
    fixed = [ob for ob in body if ob not in apart]
    where = _bake("at", apart, fixed)
    solid = where[..., 3] > 0.5
    at = where[..., :3] * 2 - 1
    facing = _bake("facing", apart, fixed)[..., :3] * 2 - 1
    other = _bake("other", apart, fixed)
    color = np.zeros((SIZE, SIZE, 3), np.float32)
    orm = np.zeros((SIZE, SIZE, 3), np.float32)
    height = np.zeros((SIZE, SIZE), np.float32)
    worn = np.rint(other[..., 0]).astype(int)
    for i, mat in enumerate(MATERIALS):
        here = solid & (worn == i)
        if not here.any():
            continue
        skin = Skin(at[here].astype(float), facing[here].astype(float), other[..., 1][here].astype(float), other[..., 2][here].astype(float))
        c, *rest = mat(skin)
        r, m, h = (np.broadcast_to(np.asarray(v, float), (skin.n,)) for v in rest)
        shade = mix(np.where(m > 0.5, 0.3, 0.6), 1, step(0.0, 0.75, skin.open))   # reflections ignore corners, so darken those here
        color[here] = np.asarray(c) * np.reshape(shade, (-1, 1))
        orm[here] = np.column_stack([skin.open, r, m])
        height[here] = h
        print(f"{mat.__name__}: {here.sum() / solid.size:.1%} of the texture")
    normal = _normals(at, height, solid)
    normal[~solid] = (0.5, 0.5, 1)
    _bleed([color, orm, normal], solid)
    os.makedirs(os.path.join(ASSETS, car), exist_ok=True)
    _save(car + "_color", color)
    _save(car + "_orm", orm)
    _save(car + "_normal", normal)

    for ob in unique:
        ob.hide_render = False
        ob.data.materials.clear()
        for name in ("mat", "along"):
            ob.data.attributes.remove(ob.data.attributes[name])
    for ob in body:   # pieces of an explosion tumble round their middles
        middle = sum((Vector(c) for c in ob.bound_box), Vector()) / 8
        ob.data.transform(Matrix.Translation(-middle))
        ob.location = middle
    for ob in wheels:
        places = hubs[ob.name]
        for i, (x, y, z) in enumerate([*places, *((-x, y, z) for x, y, z in places)]):
            one = ob.copy() if i else ob
            one.location = (x, y, z)
            one.rotation_euler.z = math.pi if x < 0 else 0
            if i:
                scene.collection.objects.link(one)
    bpy.context.view_layer.update()
    parts = scene.objects
    corners = [ob.matrix_world @ Vector(c) for ob in parts for c in ob.bound_box]
    print("size", *(f"{min(c[i] for c in corners):.3f}..{max(c[i] for c in corners):.3f}" for i in range(3)))
    bpy.ops.export_scene.gltf(filepath=os.path.join(ASSETS, car, car + ".glb"), export_format="GLB", export_materials="NONE",
                              export_apply=False, export_tangents=False)
    print("exported", car, sum(len(p.vertices) - 2 for ob in parts for p in ob.data.polygons), "triangles in", len(parts), "parts")
