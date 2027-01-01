"""Models the park's play area: lawn, matting, path, rope pyramid, monkey bars, the slide's pole and tower, concrete pipe, roundabout,
swings, sandpit, seesaw, hedge and trees. The slide itself follows the track, so tools/build_park.gd makes it.
Exports assets/park/park.glb. Its leaves are cut from the Back Yard's picture. Run: blender -b --factory-startup -P blender/park.py
Places and sizes are the game's: 1 unit = 10 cm, x to the right, y up, z towards the front. Materials are named here and defined in Godot."""
import bmesh, bpy, math, os, random
from mathutils import Euler, Matrix, Vector, noise

random.seed(7)
# As in scripts/park_layout.gd and scripts/swing.gd
BEAM, SWING_Z = 24, 20                               # what the swings hang from
LONG = 19.354                                        # from there to the underside of a seat
PYRAMID = (-32, 11)
BARS_X, BARS_Z, BARS_Y = (-31, 17), -24, 15.4
SLIDE = (18, -31)
PIPE_X, PIPE_Z = 11, (-15, -4)
LEFT, RIGHT, BACK, FRONT = -90, 90, -66, 62          # the lawn that gets light of its own
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "park")
os.makedirs(OUT, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


def place(x, y, z):
    return Vector((x, -z, y)) / 10


def add(name, bm, mat, pivot=(0, 0, 0), sharp=35):
    """`pivot` is the point it turns round in the game."""
    me = bpy.data.meshes.new(name)
    bm.transform(Matrix.Translation(-place(*pivot)))
    bm.to_mesh(me)
    bm.free()
    me.materials.append(bpy.data.materials.get(mat) or bpy.data.materials.new(mat))
    me.shade_smooth()
    if sharp:
        me.set_sharp_from_angle(angle=math.radians(sharp))
    ob = bpy.data.objects.new(name, me)
    ob.location = place(*pivot)
    scene.collection.objects.link(ob)
    return ob


def layers(bm):
    return bm.loops.layers.uv.new("UVMap"), bm.loops.layers.color.new("Tint")


def join(bm, one, shade=1.0):
    tint = one.loops.layers.color.get("Tint") or one.loops.layers.color.new("Tint")
    for f in one.faces:
        for corner in f.loops:
            corner[tint] = (shade, shade, shade, 1)
    me = bpy.data.meshes.new("part")
    one.to_mesh(me)
    one.free()
    bm.from_mesh(me)
    bpy.data.meshes.remove(me)


def sheets(name, mat, facing, *quads):
    """Flat surfaces, welded where they meet, all facing one way. One UV unit a metre."""
    bm = bmesh.new()
    uv, _ = layers(bm)
    facing = place(*facing).normalized()
    a, b = [i for i in range(3) if i != max(range(3), key=lambda i: abs(facing[i]))]
    for corners in quads:
        f = bm.faces.new([bm.verts.new(place(*c)) for c in corners])
        f.normal_update()
        if f.normal.dot(facing) < 0:
            f.normal_flip()
        for corner in f.loops:
            corner[uv].uv = corner.vert.co[a], corner.vert.co[b]
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    add(name, bm, mat)


def lying(x0, x1, z0, z1, y):
    return (x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)


def around(x0, x1, z0, z1, hole, y):
    """A flat rectangle with a rectangular hole."""
    xs, zs = (x0, hole[0], hole[1], x1), (z0, hole[2], hole[3], z1)
    return [lying(xs[i], xs[i + 1], zs[j], zs[j + 1], y) for i in range(3) for j in range(3) if (i, j) != (1, 1)]


def boxes(name, mat, *parts, bevel=0.05, shades=0.0, pivot=(0, 0, 0)):
    """Boxes in one mesh. Each is (x, y, z) of the middle of its foot, its size, and its turn in degrees if it has one.
    The grain runs along each box, and `shades` makes some darker than others."""
    bm = bmesh.new()
    layers(bm)
    for at, size, *turn in parts:
        one = bmesh.new()
        layer, _ = layers(one)
        bmesh.ops.create_cube(one, size=1)
        size = Vector((size[0], size[2], size[1])) / 10
        for v in one.verts:
            v.co = Vector((v.co.x * size.x, v.co.y * size.y, (v.co.z + 0.5) * size.z))
        if bevel:
            bmesh.ops.bevel(one, geom=one.edges[:], offset=min(bevel / 10, min(size) * 0.3), segments=2, profile=0.6, affect="EDGES")
        for f in one.faces:
            flat = sorted((i for i in range(3) if i != max(range(3), key=lambda i: abs(f.normal[i]))), key=lambda i: -size[i])
            for corner in f.loops:
                corner[layer].uv = corner.vert.co[flat[0]] + at[0] * 0.13, corner.vert.co[flat[1]] + at[2] * 0.17
        x, y, z = turn[0] if turn else (0, 0, 0)
        spin = Euler((math.radians(x), math.radians(-z), math.radians(y))).to_matrix().to_4x4()
        one.transform(Matrix.Translation(place(*at)) @ spin)
        join(bm, one, 1 - random.random() * shades)
    return add(name, bm, mat, pivot)


def tubes(name, mat, *runs, sides=12, pivot=(0, 0, 0), shades=0.0):
    """Round bars through a list of points. Each run is (points, radius)."""
    bm = bmesh.new()
    layers(bm)
    for points, radius, *closed in runs:
        one = bmesh.new()
        layer, _ = layers(one)
        points = [place(*p) for p in points]
        n = len(points)
        rings, along = [], 0.0
        for i, p in enumerate(points):
            before, after = (points[i - 1], points[(i + 1) % n]) if closed else (points[max(i - 1, 0)], points[min(i + 1, n - 1)])
            way = (after - before).normalized()
            side = way.cross(Vector((0, 0, 1)) if abs(way.z) < 0.9 else Vector((1, 0, 0))).normalized()
            up = side.cross(way)
            rings.append([one.verts.new(p + (side * math.cos(a) + up * math.sin(a)) * radius / 10) for a in (math.tau * k / sides for k in range(sides))])
        for i in range(n if closed else n - 1):
            step = (points[(i + 1) % n] - points[i]).length
            for k in range(sides):
                f = one.faces.new((rings[i][k], rings[i][(k + 1) % sides], rings[(i + 1) % n][(k + 1) % sides], rings[(i + 1) % n][k]))
                for corner, (u, v) in zip(f.loops, ((along, k), (along, k + 1), (along + step, k + 1), (along + step, k))):
                    corner[layer].uv = u, v / sides * radius * 0.63
            along += step
        if not closed:
            one.faces.new(rings[0])
            one.faces.new(rings[-1])
        bmesh.ops.recalc_face_normals(one, faces=one.faces)
        join(bm, one, 1 - random.random() * shades)
    return add(name, bm, mat, pivot)


def ring(x, z, r, y, count=24, r2=None):
    return [(x + r * math.cos(a), y, z + (r2 or r) * math.sin(a)) for a in (math.tau * i / count for i in range(count))]


def disc(name, mat, x, z, r, y, r2=None, count=64):
    """A flat round patch on the ground."""
    bm = bmesh.new()
    uv, tint = layers(bm)
    f = bm.faces.new([bm.verts.new(place(*p)) for p in ring(x, z, r, y, count, r2)])
    f.normal_update()
    if f.normal.z < 0:
        f.normal_flip()
    for corner in f.loops:
        corner[uv].uv = corner.vert.co.x, corner.vert.co.y
        corner[tint] = (1, 1, 1, 1)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    add(name, bm, mat)


def turned(name, mat, x, z, outline, sides=40, closed=False):
    """Something round and upright: an outline of (radius, height), from the top down."""
    bm = bmesh.new()
    uv, tint = layers(bm)
    rows = [[bm.verts.new(place(*p)) for p in ring(x, z, max(r, 0.001), y, sides)] for r, y in outline]
    along = 0.0
    for a, b, (r0, y0), (r1, y1) in zip(rows, rows[1:], outline, outline[1:]):
        step = math.hypot(r1 - r0, y1 - y0) / 10
        for k in range(sides):
            f = bm.faces.new((a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]))
            for corner, (u, v) in zip(f.loops, ((k, along), (k + 1, along), (k + 1, along + step), (k, along + step))):
                corner[uv].uv = u / sides * max(r0, r1) * 0.63, v
                corner[tint] = (1, 1, 1, 1)
        along += step
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return add(name, bm, mat)


# --- the ground ---
PATH = (38, 47)
sheets("Lawn", "lawn", (0, 1, 0), *(lying(LEFT, RIGHT, z0, z1, 0) for z0, z1 in ((BACK, PATH[0]), (PATH[1], FRONT))))
BEYOND = 190
sheets("Beyond", "beyond", (0, 1, 0), *around(LEFT - BEYOND, RIGHT + BEYOND, BACK - BEYOND, FRONT + BEYOND, (LEFT, RIGHT, BACK, FRONT), -0.05))
sheets("Path", "path", (0, 1, 0), lying(LEFT, RIGHT, *PATH, -0.1))
boxes("Kerbs", "stone", *[((LEFT + 7.5 * (i + 0.5), -0.5, z), (7.42, 0.62, 0.7)) for i in range(24) for z in PATH], bevel=0.1, shades=0.2)
disc("MatPyramid", "red_mat", *PYRAMID, 18, 0.03)
disc("MatSwings", "blue_mat", -3, SWING_Z, 10.7, 0.03, r2=12.5)
disc("MatRoundabout", "blue_mat", 34, 17, 13, 0.03)
disc("MatSlide", "red_mat", *SLIDE, 13, 0.03)
sheets("MatBars", "blue_mat", (0, 1, 0), lying(-36, 4.8, BARS_Z - 6.5, BARS_Z + 6.5, 0.03))
sheets("PipeFloor", "sand", (0, 1, 0), lying(PIPE_X - 2, PIPE_X + 2, *PIPE_Z, 0.02))

# --- the sandpit: sand with a mound, inside a ring of logs ---
SX, SZ, RX, RZ = -5, -3, 10, 7.2
bm = bmesh.new()
uv, tint = layers(bm)
rows = []
for i in range(17):
    row = []
    for k in range(48):
        a, r = math.tau * k / 48, i / 16
        x, z = SX + RX * r * math.cos(a), SZ + RZ * r * math.sin(a)
        high = 0.25 + 0.28 * noise.noise(Vector((x * 0.35, z * 0.35, 0))) * (1 - r ** 4) + 1.5 * math.exp(-((x + 7.5) ** 2 / 9 + (z + 4) ** 2 / 5))
        row.append(bm.verts.new(place(x, high, z)))
    rows.append(row)
for a, b in zip(rows, rows[1:]):
    for k in range(48):
        f = bm.faces.new((a[k], a[(k + 1) % 48], b[(k + 1) % 48], b[k]))
        for corner in f.loops:
            corner[uv].uv = corner.vert.co.x, corner.vert.co.y
            corner[tint] = (1, 1, 1, 1)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
add("Sand", bm, "sand")
edge = ring(SX, SZ, RX + 0.4, 0.35, 14, RZ + 0.4)
tubes("SandpitLogs", "timber", *[([a, b], 0.55) for a, b in zip(edge, edge[1:] + edge[:1])], sides=10, shades=0.25)
turned("SandCastle", "sand", -2.2, -5.2, [(0, 1.75), (0.72, 1.75), (1.0, 0.3)], 20)
turned("ToyBucket", "red", 1.2, -0.6, [(0.0, 0.45), (0.5, 0.45), (0.75, 1.75), (0.85, 1.75), (0.85, 1.6), (0.58, 0.3), (0, 0.3)], 24)

# --- the rope pyramid ---
AX, AZ = PYRAMID
POLE, NET = 24, 12                                   # how high its pole is, and how wide its net at the ground
turned("PyramidPole", "red", AX, AZ, [(0, POLE + 0.5), (0.45, POLE + 0.3), (0.62, POLE - 0.1), (0.62, POLE - 0.9), (0.45, POLE - 1), (0.45, 0.5), (1.3, 0.3), (1.3, 0)], 24)
ropes = []
for k in range(12):
    a = math.tau * k / 12
    ropes.append(([(AX + NET * math.cos(a), 0, AZ + NET * math.sin(a)), (AX + 0.5 * math.cos(a), POLE - 0.5, AZ + 0.5 * math.sin(a))], 0.11))
for j in range(1, 9):
    f = j / 9.5
    ropes.append((ring(AX, AZ, NET * (1 - f), (POLE - 0.5) * f, 12), 0.085, True))
tubes("PyramidRopes", "rope", *ropes, sides=6)
boxes("PyramidFeet", "steel", *[((x, 0, z), (0.7, 0.35, 0.7)) for x, _, z in ring(AX, AZ, NET, 0, 12)])

# --- monkey bars, with the track hanging under them ---
posts = (-31, -16, -2, 7)
bars = [([(BARS_X[0] - 0.4, BARS_Y, BARS_Z + s), (BARS_X[1] + 0.4, BARS_Y, BARS_Z + s)], 0.3) for s in (-3.8, 3.8)]
bars += [([(x, BARS_Y, BARS_Z + s), (x, 0, BARS_Z + s)], 0.32) for x in posts for s in (-3.8, 3.8)]
tubes("MonkeyBars", "frame", *bars, sides=16)
tubes("Rungs", "lime", *[([(BARS_X[0] + 3 * k, BARS_Y, BARS_Z - 3.8), (BARS_X[0] + 3 * k, BARS_Y, BARS_Z + 3.8)], 0.2) for k in range(17)], sides=10)

# --- the slide's pole, and the tower it starts from ---
turned("SlidePole", "red", *SLIDE, [(0, 18.9), (0.5, 18.7), (0.7, 18.2), (0.7, 0.5), (1.5, 0.3), (1.5, 0)], 24)
TX, TZ, FLOOR = (28, 36), (-37, -29), 12.2
boxes("TowerPosts", "timber", *[((x, 0, z), (0.9, 21.3, 0.9)) for x in TX for z in TZ], shades=0.2)
boxes("TowerFloor", "timber", *[((27.7 + 0.96 * (i + 0.5), FLOOR - 0.35, -33), (0.9, 0.35, 9)) for i in range(9)],
      *[((32, FLOOR - 1.15, z), (8, 0.8, 0.4)) for z in TZ], shades=0.25)
boxes("TowerPanels", "lime", ((32, FLOOR + 0.6, TZ[0]), (7, 3, 0.3)), ((32, FLOOR + 0.6, TZ[1]), (7, 3, 0.3)))
slats = []
pitch = math.degrees(math.atan2(4.6, 5.6))
for s in (-1, 1):
    for i in range(5):
        f = (i + 0.5) / 5
        slats.append(((32 + s * 5.9 * f, 25.9 - 4.85 * f, -33), (1.62, 0.25, 11), (0, 0, -s * pitch)))
boxes("TowerRoof", "green", *slats)
tubes("TowerLadder", "frame", *[([(38.6, 0, -33 + s), (36.5, FLOOR + 0.2, -33 + s), (36.3, FLOOR + 3.6, -33 + s)], 0.24) for s in (-1.7, 1.7)], sides=10)
tubes("TowerRungs", "steel", *[([(38.6 - 2.1 * y / FLOOR, y, -34.7), (38.6 - 2.1 * y / FLOOR, y, -31.3)], 0.18) for y in (1.5 + 1.7 * k for k in range(7))], sides=8)

# --- the concrete pipe, sunk a little into the ground ---
bm = bmesh.new()
uv, tint = layers(bm)
outline = [(2.9, 0.15), (3.0, 0.0), (3.45, 0.0), (3.55, 0.12), (3.55, 10.88), (3.45, 11.0), (3.0, 11.0), (2.9, 10.85)]
rows = [[bm.verts.new(place(PIPE_X + r * math.cos(a), 2.3 + r * math.sin(a), PIPE_Z[0] + along)) for a in (math.tau * k / 48 for k in range(48))] for r, along in outline]
for i, a in enumerate(rows):
    b = rows[(i + 1) % len(rows)]
    for k in range(48):
        f = bm.faces.new((a[k], a[(k + 1) % 48], b[(k + 1) % 48], b[k]))
        for corner, (u, v) in zip(f.loops, ((k, 0), (k + 1, 0), (k + 1, 1), (k, 1))):
            r, along = outline[(i + v) % len(rows)]
            corner[uv].uv = u / 48 * 2.1, (along + r) / 10
            corner[tint] = (1, 1, 1, 1)
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
add("Pipe", bm, "concrete")

# --- the roundabout ---
MX, MZ = 34, 17
turned("RoundaboutDeck", "red", MX, MZ, [(0, 1.15), (5.7, 1.15), (6.1, 1.1), (6.2, 0.95), (6.1, 0.72), (5.6, 0.68), (0, 0.68)], 64)
turned("RoundaboutRing", "blue", MX, MZ, [(3.0, 1.15), (3.05, 1.19), (4.3, 1.19), (4.35, 1.15)], 64)
turned("RoundaboutHub", "steel", MX, MZ, [(0, 4.75), (0.45, 4.7), (0.6, 4.4), (0.6, 1.5), (0.95, 1.15), (0.95, 0)], 24)
rails = []
for k in range(6):
    c, s = math.cos(math.tau * k / 6), math.sin(math.tau * k / 6)
    rails.append(([(MX + r * c, y, MZ + r * s) for r, y in ((5.6, 1.1), (5.6, 3.5), (5.53, 3.8), (5.33, 4.04), (5.05, 4.18), (4.75, 4.22), (0.4, 4.4))], 0.17))
tubes("RoundaboutRails", "yellow", *rails)

# --- the swings. The first hangs beside the track, and sweeps across it: see scripts/swing.gd ---
ends = (-16, 7)
frame = [([(ends[0] - 0.5, BEAM, SWING_Z), (ends[1] + 0.5, BEAM, SWING_Z)], 0.42)] + [([(x, BEAM, SWING_Z), (x, 0, SWING_Z + d)], 0.36) for x in ends for d in (-10.6, 10.6)]
tubes("SwingFrame", "frame", *frame, sides=16)
for name, x in (("SwingOver", -8), ("SwingBeside", 1)):
    tubes(name + "Chains", "steel", *[([(x + d, BEAM, SWING_Z), (x + d, BEAM - LONG + 0.25, SWING_Z)], 0.09) for d in (-2, 2)], sides=6, pivot=(x, BEAM, SWING_Z))
    boxes(name + "Seat", "rubber", ((x, BEAM - LONG, SWING_Z), (4.4, 0.3, 1.8)), bevel=0.1, pivot=(x, BEAM, SWING_Z))

# --- the seesaw ---
WX, WZ = -6, -14.2
tubes("SeesawFoot", "frame", *[([(WX, 2.5, WZ + s * 0.7), (WX + d, 0, WZ + s * 0.9)], 0.22) for s in (-1, 1) for d in (-1.3, 1.3)], ([(WX, 2.5, WZ - 0.9), (WX, 2.5, WZ + 0.9)], 0.25))
tip = math.degrees(math.atan2(1.2, 8))
boxes("SeesawPlank", "red", ((WX, 2.65, WZ), (17, 0.4, 1.3), (0, 0, tip)), bevel=0.1)
tubes("SeesawHandles", "yellow", *[([(WX + s * 5.8, 2.9 - s * 0.87, WZ - 0.6), (WX + s * 5.8, 4.6 - s * 0.87, WZ - 0.6), (WX + s * 5.8, 4.6 - s * 0.87, WZ + 0.6), (WX + s * 5.8, 2.9 - s * 0.87, WZ + 0.6)], 0.14) for s in (-1, 1)], sides=8)

# --- posts for the lamps ---
LAMPS = [(-56, 35), (58, 35)]                       # as in tools/build_park.gd
tubes("LampPosts", "iron", *[([(x, 0, z), (x, 33, z)], 0.42) for x, z in LAMPS], *[([(x, 0, z), (x, 2.5, z)], 0.75) for x, z in LAMPS], sides=12)


# --- plants ---
def foliage(name, clumps, flowers=0.0):
    """Cards of leaves over the outside of some balls: each is (x, y, z), its three radii, how many cards, and their size. Shaded as if round."""
    bm = bmesh.new()
    uv, tint = layers(bm)
    normals = []
    for at, radii, count, size in clumps:
        for i in range(count):
            y = 1 - 2 * (i + 0.5) / count
            a = i * 2.39996 + random.uniform(-0.2, 0.2)
            out = Vector((math.cos(a) * math.sqrt(1 - y * y), y, math.sin(a) * math.sqrt(1 - y * y)))
            depth = random.uniform(0.72, 1.0)
            p = Vector([at[k] + out[k] * radii[k] * depth for k in range(3)])
            face = (out + Vector([random.uniform(-0.55, 0.55) for _ in range(3)])).normalized()
            side = face.cross(Vector((random.uniform(-1, 1), random.uniform(-1, 1), random.uniform(-1, 1)))).normalized()
            up = face.cross(side)
            s = size * random.uniform(0.75, 1.2) / 2
            f = bm.faces.new([bm.verts.new(place(*(p + side * s * u + up * s * v))) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
            half = 0.5 if random.random() < flowers else 0
            shade = (0.55 + 0.45 * (depth - 0.72) / 0.28) * (0.8 + 0.2 * (out.y + 1) / 2) * random.uniform(0.85, 1.0)
            for corner, (u, v) in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))):
                corner[uv].uv = half + (0.01 + 0.98 * u) / 2, 0.01 + 0.98 * v
                corner[tint] = (shade, shade, shade, 1)
            normals += [place(*(out + Vector((0, 0.35, 0)))).normalized()] * 4
    ob = add(name, bm, "leaves", sharp=0)
    ob.data.normals_split_custom_set(normals)


# The hedge has a dark middle, so nobody sees through it
boxes("HedgeCore", "hedge", *[((-74.4 + 16.5 * i, 0, -61), (16.5, 8, 2.6)) for i in range(10)], bevel=0)
foliage("LeavesHedge", [((-78 + 8 * i, 4.6, -61), (5.2, 4.9, 2.9), 44, 4.2) for i in range(21)])
trunks, crowns = [], [[], []]
for i, (x, z, h) in enumerate(((-64, -40, 36), (-44, -50, 32), (-21, -53, 38), (1, -52, 31), (23, -55, 35), (45, -51, 36), (64, -36, 32), (-70, -4, 30), (72, 2, 31))):
    lean = random.uniform(-1, 1)
    trunks.append(([(x, -0.5, z), (x + lean * 0.3, h * 0.25, z), (x - lean * 0.4, h * 0.5, z), (x, h * 0.78, z)], 1.5))
    crown = crowns[i % 2]
    crown.append(((x, h * 0.82, z), (h * 0.24, h * 0.2, h * 0.24), 60, 7.5))
    for k in range(5):
        a = math.tau * k / 5 + i
        r, y = h * random.uniform(0.2, 0.26), h * random.uniform(0.55, 0.72)
        top = (x + math.cos(a) * r, y, z + math.sin(a) * r)
        trunks.append(([(x, h * 0.36, z), (x + math.cos(a) * r * 0.5, y - h * 0.1, z + math.sin(a) * r * 0.5), top], 0.55))
        crown.append((top, (h * 0.19, h * 0.15, h * 0.19), 36, 7))
tubes("Trunks", "bark", *trunks, sides=10)
foliage("LeavesTreesA", crowns[0])
foliage("LeavesTreesB", crowns[1])
bushes = [((x, h * 0.72, z), (r, h * 0.8, r * 0.8), 40, 3.6) for x, z, r, h in ((-58, -56, 5, 7), (-32, -56, 4.4, 6), (11, -56, 4.6, 6), (34, -56, 5, 7), (56, -55, 5, 7.5), (-66, 22, 4.5, 6), (66, 26, 4.5, 6))]
foliage("LeavesBushes", bushes, 0.35)
hedges = [((x + random.uniform(-3, 3), 9, z + random.uniform(-3, 3)), (14, 13, 10), 30, 14) for x, z in
          [(-120 + 24 * i, -128) for i in range(11)] + [(s * 140, -100 + 24 * i) for s in (-1, 1) for i in range(9)]]
far = [((x, y, z), (r, r * 0.8, r), 60, 14) for x, y, z, r in ((-104, 32, -96, 18), (-52, 33, -118, 19), (22, 34, -122, 20), (84, 30, -98, 17), (-128, 30, -20, 18), (126, 31, -8, 18), (-122, 30, 60, 17), (120, 30, 70, 17))]
far += [((-150 + 33 * i + random.uniform(-5, 5), 36, -140), (23, 19, 23), 60, 16) for i in range(10)]   # from up high, they hide the houses in the sky's picture
foliage("LeavesBeyond", hedges + far)
tubes("TrunksBeyond", "bark", *[([(x, 0, z), (x, y, z)], 1.8) for (x, y, z), *_ in far], sides=8)

for o in scene.objects:
    o.data.color_attributes.active_color = o.data.color_attributes["Tint"]
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "park.glb"), export_format="GLB", export_apply=True, export_materials="EXPORT", export_image_format="NONE",
                          export_vertex_color="ACTIVE", export_all_vertex_colors=False)
for o in sorted(scene.objects, key=lambda o: -len(o.data.loops)):
    print("%-16s %6d triangles" % (o.name, sum(len(p.vertices) - 2 for p in o.data.polygons)))
print("exported", sum(len(p.vertices) - 2 for o in scene.objects for p in o.data.polygons), "triangles")
