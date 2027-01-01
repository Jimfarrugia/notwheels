"""Models the trophies and the turntable of the Collection. Exports assets/models/trophy/trophy.glb.
Run: blender -b --factory-startup -P blender/trophy.py
Sizes are the game's: 1 unit = 10 cm. Every part stands on the floor in the middle, and the trophy's front is towards -Y, +Z in the game.
Parts: a Plinth and a Cup (which stands on it) for Bronze, Silver and Gold, each larger and richer than the last, and the Turntable.
Four materials, Metal, Dark, Enamel and Wood: scripts/showcase.gd says how they look."""
import bmesh, bpy, math, os
from mathutils import Matrix, Vector

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "models", "trophy")
os.makedirs(OUT, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
METAL, DARK, ENAMEL, WOOD = 0, 1, 2, 3
LOOKS = [bpy.data.materials.new(name) for name in ("Metal", "Dark", "Enamel", "Wood")]
CHECKS = 32            # round the bronze cup


def turned(bm, outline, around, looks={}, lobes={}):
    """Turn an outline of (radius, height) on a lathe, from the bottom up. `looks` gives a material to the ring that starts at a point.
    `lobes` gives some points (how many, how deep) instead of a smooth round.
    Gives back its corners: bmesh doesn't keep them in the order they were made."""
    def corner(i, a):
        (r, z), (count, deep), turn = outline[i], lobes.get(i, (1, 0)), a * math.tau / around
        r *= 1 - deep * (1 - abs(math.sin(count * turn / 2)))
        return bm.verts.new((r * math.cos(turn), r * math.sin(turn), z))
    rings = [[corner(i, a) for a in range(around)] if r > 0 else [bm.verts.new((0, 0, z))] * around for i, (r, z) in enumerate(outline)]
    for i, (low, high) in enumerate(zip(rings, rings[1:])):
        for a in range(around):
            b = (a + 1) % around
            face = bm.faces.new(list(dict.fromkeys([low[a], low[b], high[b], high[a]])))
            look = looks.get(i, METAL)
            face.material_index = look(a) if callable(look) else look
    return list({v for ring in rings for v in ring})


def tube(bm, path, wide, thins=False):
    """A round bar along a path, a little flattened. Thickest in the middle, or thinning out towards its end."""
    rings = []
    for i, p in enumerate(path):
        along = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        side = Vector((0, 1, 0))
        out = along.cross(side)
        t = i / (len(path) - 1)
        r = wide * (1 - 0.5 * t if thins else 0.8 + 0.5 * math.sin(math.pi * t))
        rings.append([bm.verts.new(p + side * r * 1.25 * math.cos(a * math.tau / 12) + out * r * math.sin(a * math.tau / 12)) for a in range(12)])
    for low, high in zip(rings, rings[1:]):
        for a in range(12):
            bm.faces.new([low[a], low[(a + 1) % 12], high[(a + 1) % 12], high[a]])


def curve(points, steps):
    """Through every point."""
    p = [Vector((x, 0, z)) for x, z in points]
    p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
    out = []
    for i in range(1, len(p) - 2):
        for k in range(steps):
            t = k / steps
            out.append(0.5 * (2 * p[i] + (p[i + 1] - p[i - 1]) * t + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * t * t + (3 * p[i] - p[i - 1] - 3 * p[i + 1] + p[i + 2]) * t ** 3))
    return out + [p[-2]]


def ball(bm, at, size, look=METAL, fine=(10, 6)):
    made = bmesh.ops.create_uvsphere(bm, u_segments=fine[0], v_segments=fine[1], radius=1, matrix=Matrix.Translation(at) @ Matrix.Diagonal((*size, 1)))["verts"]
    for face in {f for v in made for f in v.link_faces}:
        face.material_index = look
    return made


def beads(bm, count, r, z, size, look=METAL, fine=(6, 4)):
    for k in range(count):
        a = (k + 0.5) * math.tau / count
        ball(bm, (r * math.cos(a), r * math.sin(a), z), (size,) * 3, look, fine)


def curl(bm, x, z, r, start, turns, wide):
    """The end of a scroll on either side of the cup, round (x, z), winding in to a knob. `start` is in degrees, and it winds clockwise on the right."""
    steps = round(18 * turns)
    for side in (-1, 1):
        path = []
        for k in range(steps + 1):
            a = math.radians(start) - math.tau * turns * k / steps
            path.append(Vector((side * (x + r * (1 - 0.72 * k / steps) * math.cos(a)), 0, z + r * (1 - 0.72 * k / steps) * math.sin(a))))
        tube(bm, path, wide, True)
        ball(bm, path[-1], (wide * 1.1, wide * 1.35, wide * 1.1))


def blade(bm, at, angle, long, wide, thick, bend=0.0, feather=False):
    """A leaf or a feather with a raised rib, lying flat: x and y are across the picture, z is towards you. Bends by `bend` degrees on its way."""
    steps = 7 if feather else 5
    here, a = Vector((*at, 0)), math.radians(angle)
    rows, made = [], []
    for k in range(steps + 1):
        t = k / steps
        w = wide / 2 * (min(1, 0.45 + 1.6 * t) * math.sqrt(1 - t ** 5) if feather else math.sin(math.pi * t ** 0.8) ** 0.8)
        across = Vector((-math.sin(a), math.cos(a), 0)) * w
        up = Vector((0, 0, thick * (1 - 0.6 * t)))
        rows.append([bm.verts.new(p) for p in ([here] if w < 1e-5 else [here + across, here + up, here - across, here - up])])
        made += rows[-1]
        here = here + Vector((math.cos(a), math.sin(a), 0)) * long / steps
        a += math.radians(bend) / steps
    for low, high in zip(rows, rows[1:]):
        for i in range(4):
            bm.faces.new(list(dict.fromkeys([low[i % len(low)], low[(i + 1) % 4 % len(low)], high[(i + 1) % 4 % len(high)], high[i % len(high)]])))
    if len(rows[0]) == 4:
        bm.faces.new(rows[0])
    return made


def slab(bm, points, thick):
    """A flat shape cut from a plate, lying as a blade does."""
    low, high = [[bm.verts.new((x, y, z)) for x, y in points] for z in (0, thick)]
    for i in range(len(points)):
        k = (i + 1) % len(points)
        bm.faces.new([low[i], low[k], high[k], high[i]])
    bm.faces.new(low)
    bm.faces.new(high)
    return low + high


def wreath(bm, r, leaves, long):
    """Two sprays of laurel that start at the bottom and nearly meet at the top, lying as a blade does."""
    made = []
    for side in (-1, 1):
        for k in range(leaves):
            a = math.radians(-96 + 158 * k / (leaves - 1))
            for lean, out in ((-24, 0.10), (20, -0.10)):
                spot = r * (1 + out)
                made += blade(bm, (side * spot * math.cos(a), spot * math.sin(a)), (math.degrees(a) + 90 + lean) if side > 0 else (90 - math.degrees(a) - lean), long * (1 - 0.3 * k / leaves), long * 0.40, long * 0.13)
    return made


def garland(bm, outline, z, r, gap, count, long):
    """Pairs of laurel leaves round the cup, with a gap for what's on the front and the back."""
    for turn in (0, math.pi):
        for side in (-1, 1):
            for k in range(count):
                u = gap + (math.pi / 2 * r - gap) * (k + 0.5) / count
                for lean in (-28, 28):
                    put_on(blade(bm, (side * (u - long * 0.45), 0), lean if side > 0 else 180 - lean, long, long * 0.42, long * 0.13), outline, z, turn, 0.002)


def put_on(made, outline, z, turn, lift=0.0):
    """Bend something that lies flat round the cup with this outline, with its middle at height z. `turn` is 0 for the front, pi for the back."""
    def wide(h):
        return next(r0 + (r1 - r0) * (h - z0) / (z1 - z0) for (r0, z0), (r1, z1) in zip(outline, outline[1:]) if z0 <= h < z1)
    for v in made:
        h, out = z + v.co.y, v.co.z + lift
        r, a = wide(h), turn - math.pi / 2 + v.co.x / wide(z)
        steep = (wide(h + 0.004) - wide(h - 0.004)) / 0.008
        v.co = Vector((r * math.cos(a), r * math.sin(a), h)) + Vector((math.cos(a), math.sin(a), -steep)).normalized() * out


def racer(bm, at, long, fine=False):
    """A little old racing car for the lid, a cigar with open wheels. Its nose is to the left, and a little to the front.
    A fine one has a grille, exhaust pipes, spokes, a tail fin and an enamel helmet."""
    body = turned(bm, [(0, -0.50), (0.075, -0.50), (0.088, -0.485), (0.088, -0.47), (0.105, -0.40), (0.128, -0.25), (0.138, -0.05), (0.135, 0.10), (0.115, 0.25), (0.075, 0.38), (0.035, 0.46), (0, 0.49)], 20, {0: DARK} if fine else {})
    for v in body:
        v.co = Vector((v.co.z, v.co.y, v.co.x * 0.92 + 0.19))
    for size, by in [((0.13, 0.12, 0.13), (0.06, 0, 0.325)), ((0.34, 0.13, 0.14), (0.24, 0, 0.275)), ((0.03, 0.17, 0.12), (-0.04, 0, 0.305))]:   # helmet, headrest, windscreen
        body += ball(bm, by, [s / 2 for s in size], ENAMEL if fine and by[0] == 0.06 else METAL, (16, 10))
    if fine:
        before = set(bm.verts)
        for side in (-1, 1):
            tube(bm, [Vector((x, side * y, z)) for x, y, z in [(-0.24, 0.10, 0.24), (-0.19, 0.155, 0.235), (-0.10, 0.165, 0.215), (0.20, 0.155, 0.20), (0.42, 0.13, 0.20), (0.50, 0.13, 0.225)]], 0.021)
        fin = blade(bm, (0.20, 0.24), 30, 0.30, 0.16, 0.02, -45, True)
        for v in fin:
            v.co = Vector((v.co.x, v.co.z, v.co.y))
        body += [v for v in bm.verts if v not in before]
    for x, r in ((-0.32, 0.135), (0.27, 0.15)):
        for side in (-1, 1):
            turn = Matrix.Translation((x, side * 0.235, r)) @ Matrix.Rotation(-side * math.pi / 2, 4, "X") @ Matrix.Translation((0, 0, -0.045))
            wheel = turned(bm, [(0, 0), (r - 0.02, 0), (r, 0.02), (r, 0.07), (r - 0.02, 0.09), (r - 0.045, 0.09), (r - 0.055, 0.075), (0.03, 0.075), (0.025, 0.095), (0, 0.095)], 24, {**dict.fromkeys(range(5), DARK), **({6: lambda a: DARK if a % 4 < 2 else METAL} if fine else {})})
            for v in wheel:
                v.co = turn @ v.co
            body += wheel
        body += bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=0.022, radius2=0.022, depth=0.47, matrix=Matrix.Translation((x, 0, r)) @ Matrix.Rotation(math.pi / 2, 4, "X"))["verts"]
    place = Matrix.Translation(at) @ Matrix.Rotation(math.radians(14), 4, "Z") @ Matrix.Scale(long, 4)
    for v in body:
        v.co = place @ v.co


def finish(bm, name, sharp=35):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.transform(Matrix.Scale(0.1, 4))   # the game imports metres
    me = bpy.data.meshes.new(name)
    for look in LOOKS:
        me.materials.append(look)
    bm.to_mesh(me)
    bm.free()
    me.shade_smooth()
    me.set_sharp_from_angle(angle=math.radians(sharp))
    bpy.context.scene.collection.objects.link(bpy.data.objects.new(name, me))


def plinth(steps):
    """Square steps of (half as wide, low, high, look), which leave a flat front for a plaque."""
    bm = bmesh.new()
    for half, low, high, look in steps:
        made = bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Translation((0, 0, (low + high) / 2)) @ Matrix.Diagonal((2 * half, 2 * half, high - low, 1)))["verts"]
        faces = {f for v in made for f in v.link_faces}
        for f in faces:
            f.material_index = look
        bmesh.ops.bevel(bm, geom=list({e for f in faces for e in f.edges}), offset=0.006 if look == DARK else 0.003, segments=2, affect="EDGES", material=-1)
    return bm


# --- bronze: a plinth in two steps, with a metal plate let in under the cup ---
STAND = 0.13           # how high the plinth is
finish(plinth([(0.150, 0, 0.035, DARK), (0.128, 0.035, STAND - 0.008, DARK), (0.108, STAND - 0.008, STAND, METAL)]), "PlinthBronze")

# --- its cup: foot, stem with a knob, bowl with a chequered band, lid and the car on top ---
bm = bmesh.new()
outline = [(0, 0), (0.088, 0), (0.092, 0.004), (0.092, 0.012), (0.084, 0.018), (0.062, 0.024), (0.040, 0.036), (0.026, 0.054), (0.021, 0.070),
           (0.026, 0.074), (0.034, 0.082), (0.036, 0.090), (0.034, 0.098), (0.026, 0.106), (0.022, 0.110), (0.030, 0.118), (0.054, 0.130), (0.080, 0.148),
           (0.100, 0.172), (0.113, 0.200), (0.119, 0.226), (0.123, 0.229), (0.123, 0.234), (0.1215, 0.237)]
band = len(outline) - 1
outline += [(0.1235, 0.2555), (0.1255, 0.274), (0.129, 0.277), (0.129, 0.282), (0.126, 0.285), (0.129, 0.302), (0.137, 0.312), (0.140, 0.318), (0.137, 0.324),
            (0.126, 0.326), (0.122, 0.332), (0.112, 0.342), (0.088, 0.352), (0.058, 0.360), (0.050, 0.366), (0.054, 0.374), (0.090, 0.380), (0.116, 0.382), (0.120, 0.385), (0.120, 0.391), (0.117, 0.394), (0, 0.394)]
turned(bm, [(r, z + STAND) for r, z in outline], CHECKS * 2, {band: lambda a: a // 2 % 2, band + 1: lambda a: 1 - a // 2 % 2})
ear = curve([(0.104, 0.186), (0.140, 0.182), (0.172, 0.200), (0.192, 0.236), (0.192, 0.274), (0.170, 0.300), (0.144, 0.300), (0.124, 0.284)], 5)
for side in (-1, 1):
    tube(bm, [Vector((p.x * side, 0, p.z + STAND)) for p in ear], 0.0095)
racer(bm, (0, 0, STAND + 0.393), 0.245)
finish(bm, "CupBronze")

# --- silver: three steps with silver edges ---
STAND = 0.165
finish(plinth([(0.180, 0, 0.032, DARK), (0.168, 0.032, 0.041, METAL), (0.152, 0.041, 0.118, DARK), (0.158, 0.118, 0.126, METAL), (0.134, 0.126, STAND - 0.007, DARK), (0.122, STAND - 0.007, STAND, METAL)]), "PlinthSilver")

# --- its cup: lobes on the foot, the bowl and the lid, rows of beads, laurel round a star, and handles that end in scrolls ---
bm = bmesh.new()
outline = [(0, 0), (0.108, 0), (0.113, 0.005), (0.113, 0.015), (0.102, 0.022), (0.098, 0.024), (0.074, 0.034), (0.048, 0.046), (0.032, 0.064), (0.025, 0.084),
           (0.031, 0.089), (0.043, 0.098), (0.046, 0.108), (0.043, 0.118), (0.031, 0.127), (0.026, 0.132), (0.034, 0.138), (0.034, 0.143),
           (0.038, 0.146), (0.072, 0.158), (0.102, 0.180), (0.122, 0.208), (0.1325, 0.236), (0.136, 0.239), (0.136, 0.246), (0.1335, 0.249),
           (0.137, 0.275), (0.141, 0.305), (0.1445, 0.325), (0.148, 0.328), (0.148, 0.333), (0.1455, 0.336), (0.1475, 0.3535), (0.1495, 0.371), (0.153, 0.374), (0.153, 0.380), (0.150, 0.383),
           (0.158, 0.392), (0.166, 0.400), (0.163, 0.407), (0.150, 0.409), (0.145, 0.415), (0.136, 0.424), (0.108, 0.438), (0.074, 0.448), (0.060, 0.454),
           (0.065, 0.463), (0.108, 0.469), (0.138, 0.472), (0.143, 0.476), (0.143, 0.483), (0.139, 0.487), (0, 0.487)]
outline = [(r, z + STAND) for r, z in outline]
LOBES = (16, 0.10)
turned(bm, outline, 96, {31: lambda a: a // 4 % 2, 32: lambda a: 1 - a // 4 % 2}, {6: LOBES, 7: LOBES, 8: (16, 0.05), 19: LOBES, 20: LOBES, 21: (16, 0.07), 42: (16, 0.05), 43: LOBES, 44: LOBES})
beads(bm, 40, 0.1365, STAND + 0.2425, 0.0055)
beads(bm, 48, 0.1645, STAND + 0.4005, 0.0055)
beads(bm, 40, 0.143, STAND + 0.4795, 0.0050)
for turn in (0, math.pi):
    put_on(wreath(bm, 0.040, 8, 0.027), outline, STAND + 0.284, turn, 0.003)
    star = [(0.021 * (1 if k % 2 == 0 else 0.42) * math.sin(k * math.pi / 5), 0.021 * (1 if k % 2 == 0 else 0.42) * math.cos(k * math.pi / 5)) for k in range(10)]
    star = slab(bm, star, 0.001)
    top = bmesh.ops.poke(bm, faces=[f for f in {f for v in star for f in v.link_faces} if len(f.verts) == 10 and all(v.co.z > 0 for v in f.verts)])["verts"]
    top[0].co.z = 0.008
    put_on(star + top, outline, STAND + 0.284, turn, 0.001)
garland(bm, outline, STAND + 0.289, 0.138, 0.058, 6, 0.030)
ear = curve([(0.118, 0.198), (0.160, 0.186), (0.206, 0.212), (0.232, 0.268), (0.226, 0.326), (0.192, 0.362), (0.148, 0.354)], 5)
for side in (-1, 1):
    tube(bm, [Vector((p.x * side, 0, p.z + STAND)) for p in ear], 0.0105)
    for lean, long in ((74, 0.062), (40, 0.050), (108, 0.046)):    # a leaf where a thumb would rest
        for v in blade(bm, (0.208, STAND + 0.352), lean, long, 0.020, 0.005):
            v.co = Vector((side * v.co.x, v.co.z, v.co.y))
curl(bm, 0.251, STAND + 0.306, 0.021, 190, 1.35, 0.0080)
curl(bm, 0.206, STAND + 0.180, 0.023, 120, 1.35, 0.0080)
racer(bm, (0, 0, STAND + 0.486), 0.285)
finish(bm, "CupSilver")

# --- gold: a tall plinth in tiers with gold edges, and a ball on each corner ---
STAND = 0.25
bm = plinth([(0.215, 0, 0.030, DARK), (0.204, 0.030, 0.041, METAL), (0.190, 0.041, 0.056, DARK), (0.176, 0.056, 0.064, METAL), (0.166, 0.064, 0.158, DARK), (0.172, 0.158, 0.165, METAL),
             (0.182, 0.165, 0.176, METAL), (0.140, 0.176, STAND - 0.018, DARK), (0.146, STAND - 0.018, STAND - 0.009, METAL), (0.136, STAND - 0.009, STAND, METAL)])
for x in (-0.158, 0.158):
    for y in (-0.158, 0.158):
        knob = turned(bm, [(0, 0.174), (0.016, 0.174), (0.016, 0.179), (0.007, 0.184), (0.007, 0.188), (0.014, 0.193), (0.0185, 0.203), (0.014, 0.214), (0.005, 0.220), (0.004, 0.226), (0, 0.230)], 14)
        for v in knob:
            v.co += Vector((x, y, 0))
finish(bm, "PlinthGold")

# --- its cup: all of that and wings, a red medal with a 1 on it, red stones, crossed flags and a finer car ---
bm = bmesh.new()
outline = [(0, 0), (0.122, 0), (0.128, 0.006), (0.128, 0.017), (0.116, 0.025), (0.111, 0.028), (0.084, 0.041), (0.055, 0.055), (0.037, 0.075), (0.029, 0.098),
           (0.033, 0.103), (0.048, 0.112), (0.053, 0.124), (0.048, 0.136), (0.033, 0.145), (0.029, 0.150), (0.039, 0.156), (0.039, 0.162),
           (0.043, 0.165), (0.082, 0.178), (0.115, 0.201), (0.137, 0.230), (0.149, 0.260), (0.153, 0.263), (0.153, 0.271), (0.1505, 0.274),
           (0.155, 0.305), (0.160, 0.345), (0.165, 0.377), (0.169, 0.380), (0.169, 0.386), (0.166, 0.389), (0.168, 0.4085), (0.1705, 0.428), (0.175, 0.431), (0.175, 0.437), (0.172, 0.440),
           (0.182, 0.450), (0.193, 0.459), (0.190, 0.467), (0.172, 0.469), (0.166, 0.476), (0.156, 0.487), (0.124, 0.505), (0.086, 0.517), (0.068, 0.524),
           (0.073, 0.534), (0.124, 0.541), (0.158, 0.544), (0.164, 0.549), (0.164, 0.558), (0.159, 0.562), (0, 0.562)]
outline = [(r, z + STAND) for r, z in outline]
LOBES = (20, 0.11)
turned(bm, outline, 120, {31: lambda a: a // 4 % 2, 32: lambda a: 1 - a // 4 % 2}, {6: LOBES, 7: LOBES, 8: (20, 0.05), 19: LOBES, 20: LOBES, 21: (20, 0.07), 42: (20, 0.05), 43: LOBES, 44: LOBES})
beads(bm, 44, 0.1535, STAND + 0.267, 0.0062)
beads(bm, 52, 0.1915, STAND + 0.4595, 0.0062)
beads(bm, 8, 0.051, STAND + 0.124, 0.0125, ENAMEL, (10, 6))
beads(bm, 20, 0.1625, STAND + 0.5535, 0.0085, ENAMEL, (10, 6))
for turn in (0, math.pi):
    at = STAND + 0.318
    put_on(wreath(bm, 0.068, 10, 0.038), outline, at, turn, 0.004)
    put_on(turned(bm, [(0, 0), (0.052, 0), (0.054, 0.003), (0.054, 0.009), (0.051, 0.0115), (0.047, 0.0115), (0.045, 0.008), (0.022, 0.0095), (0, 0.010)], 40, {6: ENAMEL, 7: ENAMEL}), outline, at, turn)
    one = slab(bm, [(-0.018, -0.030), (0.018, -0.030), (0.018, -0.021), (0.0075, -0.021), (0.0075, 0.031), (-0.002, 0.031), (-0.019, 0.019), (-0.014, 0.011), (-0.0055, 0.017), (-0.0055, -0.021), (-0.018, -0.021)], 0.006)
    put_on(one, outline, at, turn, 0.0085)

garland(bm, outline, STAND + 0.327, 0.157, 0.094, 5, 0.036)


def wing(rows):
    """Feathers on both sides of the cup, in layers of (how many, how long, how wide, how far from the middle)."""
    for side in (-1, 1):
        for count, long, wide, off in rows:
            for k in range(count):
                t = k / (count - 1)
                root = (0.158 + 0.052 * math.sin(math.pi * 0.5 * (1 - t)) * 0.9, 0.270 + 0.120 * (1 - t))
                for v in blade(bm, root, 74 - 84 * t, long * (1 - 0.56 * t ** 1.2), wide * (1 - 0.25 * t), 0.0055, -30 + 46 * t, True):
                    x = v.co.x
                    v.co = Vector((side * x, off * (1 - 0.5 * t) + v.co.z + 1.1 * max(0, x - 0.17) ** 2, v.co.y + STAND))

wing([(9, 0.265, 0.040, 0), (8, 0.165, 0.036, -0.009), (8, 0.165, 0.036, 0.009), (6, 0.088, 0.032, -0.017), (6, 0.088, 0.032, 0.017)])
ear = curve([(0.122, 0.205), (0.158, 0.204), (0.184, 0.232), (0.194, 0.282), (0.208, 0.335), (0.214, 0.390)], 5)
for side in (-1, 1):
    tube(bm, [Vector((p.x * side, 0, p.z + STAND)) for p in ear], 0.0135)
curl(bm, 0.204, STAND + 0.214, 0.028, 140, 1.4, 0.0100)
for side in (-1, 1):     # the flags, crossed behind the car
    lean = math.radians(33)
    along, out = Vector((side * math.sin(lean), 0, math.cos(lean))), Vector((side * math.cos(lean), 0, -math.sin(lean)))
    foot = Vector((-side * 0.030, 0.062 + side * 0.006, STAND + 0.560))
    tube(bm, [foot + along * 0.235 * k / 4 for k in range(5)], 0.0042)
    ball(bm, foot + along * 0.240, (0.0095,) * 3)
    COLS, ROWS = 12, 4
    sheets = [[[bm.verts.new(foot + along * (0.225 - 0.095 * r / ROWS) + out * 0.145 * c / COLS + Vector((0, y + 0.010 * math.sin(c / COLS * 7) * min(1, c / 3), -0.012 * math.sin(c / COLS * 5)))) for c in range(COLS + 1)] for r in range(ROWS + 1)] for y in (-0.002, 0.002)]
    for sheet in sheets:
        for r in range(ROWS):
            for c in range(COLS):
                bm.faces.new([sheet[r][c], sheet[r][c + 1], sheet[r + 1][c + 1], sheet[r + 1][c]]).material_index = (r + c // 2) % 2
    edge = [(0, c) for c in range(COLS)] + [(r, COLS) for r in range(ROWS)] + [(ROWS, c) for c in range(COLS, 0, -1)] + [(r, 0) for r in range(ROWS, 0, -1)]
    for (r, c), (r2, c2) in zip(edge, edge[1:] + edge[:1]):
        bm.faces.new([sheets[0][r][c], sheets[0][r2][c2], sheets[1][r2][c2], sheets[1][r][c]])
racer(bm, (0, -0.015, STAND + 0.561), 0.345, True)
finish(bm, "CupGold")

# --- the turntable: a wooden lazy Susan on a dark foot, glued from five boards and turned to a rounded edge with two grooves ---
BOARD, TILE = 0.29, 1.8    # how wide a board is, and how much one picture of the grain covers
bm = bmesh.new()
turned(bm, [(0, 0), (0.59, 0), (0.59, 0.016), (0, 0.016)], 64, dict.fromkeys(range(3), DARK))
turned(bm, [(0, 0.014), (0.635, 0.014), (0.672, 0.018), (0.693, 0.027), (0.700, 0.038), (0.695, 0.049), (0.682, 0.056), (0.672, 0.056), (0.669, 0.063), (0.662, 0.066),
            (0.622, 0.066), (0.619, 0.0635), (0.612, 0.0635), (0.609, 0.066), (0, 0.066)], 128, dict.fromkeys(range(14), WOOD))
for k in (-1.5, -0.5, 0.5, 1.5):
    bmesh.ops.bisect_plane(bm, geom=[*bm.verts, *bm.edges, *bm.faces], plane_co=(k * BOARD, 0, 0), plane_no=(1, 0, 0))
grain = bm.loops.layers.uv.new("UVMap")
for face in bm.faces:
    middle = face.calc_center_median()
    board = round(middle.x / BOARD)
    for loop in face.loops:
        x, y, z = loop.vert.co
        if abs(face.normal.z) > 0.5 or face.calc_area() > 0.01:
            loop[grain].uv = (y / TILE * (-1) ** board + board * 0.37, x / TILE + board * 0.21)
        else:       # round the side
            turn = math.atan2(y, x)
            turn += math.tau * round((math.atan2(middle.y, middle.x) - turn) / math.tau)
            loop[grain].uv = (turn * 0.70 / TILE, z / TILE)
finish(bm, "Turntable", 30)

bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "trophy.glb"), export_format="GLB", export_materials="EXPORT", export_animations=False)
for o in bpy.context.scene.objects:
    print("exported", o.name, sum(len(p.vertices) - 2 for p in o.data.polygons), "triangles,", tuple(round(d, 3) for d in o.dimensions))
