"""Models the back yard: lawn, fences, the house's wall, swings, monkey bars, playset with its slide, pool, kennel, tree and bushes.
Exports assets/back_yard/back_yard.glb and the picture its leaves are cut from. Run: blender -b --factory-startup -P blender/back_yard.py
Places and sizes are the game's: 1 unit = 10 cm, x towards the house, y up, z away from the back fence. Materials are named here and defined in Godot."""
import bmesh, bpy, math, os, random
import numpy as np
from mathutils import Euler, Matrix, Vector

random.seed(11)
LEFT, RIGHT, BACK, FRONT = -58, 80, -50, 54          # the fences, and the house on the right
POOL = (17, 56, -41, -16)                            # x and z of the water
WATER = -0.35
TOP = 13.0                                           # the platform and the monkey bars, right under the track
TRACK_Z = -28                                        # where it runs along them, down the slide and over the pool
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "back_yard")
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


# --- the ground ---
RIM = (POOL[0] - 2, POOL[1] + 2, POOL[2] - 2, POOL[3] + 2)
PATIO = (61.5, RIGHT, -34, 30)
sheets("Lawn", "lawn", (0, 1, 0), *around(LEFT - 1, RIGHT, BACK - 1, FRONT + 1, POOL, 0))
# What lies beyond the fences, up to where the sky's own picture takes over: lawns, and hedges and trees further down
BEYOND = 190
sheets("Beyond", "beyond", (0, 1, 0), *around(LEFT - BEYOND, RIGHT + BEYOND, BACK - BEYOND, FRONT + BEYOND, (LEFT - 1, RIGHT, BACK - 1, FRONT + 1), -0.05))
sheets("Patio", "patio", (0, 1, 0), lying(PATIO[0], PATIO[1], PATIO[2], PATIO[3], 0.03))
boxes("PatioEdge", "stone", *[((PATIO[0], -0.3, PATIO[2] + 4 * (i + 0.5)), (0.5, 0.34, 3.96)) for i in range(16)],
      *[((PATIO[0] + 0.25 + 3.65 * (i + 0.5), -0.3, z), (3.6, 0.34, 0.5)) for i in range(5) for z in (PATIO[2], PATIO[3])], shades=0.15)

# --- the pool. Its inside is drawn by the water's own shader ---
stones = []
for i in range(11):
    long = (RIM[1] - RIM[0]) / 11
    stones += [((RIM[0] + long * (i + 0.5), -0.6, z), (long - 0.05, 0.63, 2.1)) for z in (POOL[2] - 0.95, POOL[3] + 0.95)]
for i in range(6):
    long = (POOL[3] - POOL[2]) / 6
    stones += [((x, -0.6, POOL[2] + long * (i + 0.5)), (2.1, 0.63, long - 0.05)) for x in (POOL[0] - 0.95, POOL[1] + 0.95)]
boxes("Coping", "stone", *stones, bevel=0.12, shades=0.12)
sheets("Water", "water", (0, 1, 0), lying(*POOL, WATER))


def rail(z):
    return [(58.5, 0, z), (58.5, 4.6, z), (58.0, 5.6, z), (57.0, 6.0, z), (56.0, 5.6, z), (55.5, 4.6, z), (55.5, -1, z)]


tubes("Ladder", "steel", (rail(-22), 0.2), (rail(-18.6), 0.2))
COLOURS = ("pink", "yellow", "green")
for c, colour in enumerate(COLOURS):
    tubes("Noodles" + colour.capitalize(), colour, *[([(19.2 + 4.1 * i, WATER + 0.03, TRACK_Z - 6.4 + random.uniform(-1, 1)), (19.2 + 4.1 * i, WATER + 0.03, TRACK_Z + 6.4 + random.uniform(-1, 1))], 0.32)
        for i in range(9) if i % 3 == c])


def lilo():
    """An air bed of round ribs, with a pillow."""
    x0, z0 = 26, -37.0
    runs = [([(x0 - 7.5, 0.1, z0 + 1.05 * i), (x0 - 7.2, 0.1, z0 + 1.05 * i), (x0 + 7.2, 0.1, z0 + 1.05 * i), (x0 + 7.5, 0.1, z0 + 1.05 * i)], 0.62) for i in range(-3, 4)]
    tubes("FloatLilo", "yellow", *runs, ([(x0 - 6.6, 0.75, z0 - 3), (x0 - 6.6, 0.75, z0 + 3)], 0.8), pivot=(x0, WATER, z0))


lilo()
ring = [(46 + 2.9 * math.cos(a), 0.15, -20.8 + 2.9 * math.sin(a)) for a in (math.tau * i / 32 for i in range(32))]
tubes("FloatRing", "pink", (ring, 1.05, True), sides=16, pivot=(46, WATER, -20.8))


# --- fences: boards with their corners cut off ---
def fence(name, a, b):
    bm = bmesh.new()
    layers(bm)
    a, b = Vector(a), Vector(b)
    count = round((b - a).length / 1.5)
    way = (b - a) / count
    for i in range(count):
        one = bmesh.new()
        uv, _ = layers(one)
        w, h, ear = way.length * 0.48, 18 + random.uniform(-0.12, 0.12), 0.42
        outline = [(-w, 0.15), (w, 0.15), (w, h - ear), (w - ear, h), (-w + ear, h), (-w, h - ear)]
        middle = a + way * (i + 0.5)
        lean = random.uniform(-0.05, 0.05)
        side, thick = way.normalized(), Vector((-way.y, way.x)).normalized() * 0.1
        shift = random.uniform(-0.04, 0.04)
        rows = []
        for s in (-1, 1):
            rows.append([one.verts.new(place(*(lambda p: (p.x, y, p.y))(middle + side * (x + lean * y / h) + thick * (s + shift)))) for x, y in outline])
        faces = [one.faces.new(rows[0]), one.faces.new(rows[1][::-1])]
        faces += [one.faces.new((rows[0][k], rows[1][k], rows[1][(k + 1) % 6], rows[0][(k + 1) % 6])) for k in range(6)]
        for f in faces:
            for corner in f.loops:
                k = corner.vert.index
                p = corner.vert.co
                corner[uv].uv = p.z * 0.9 + i * 0.37, (p.x * side.x - p.y * side.y) * 0.9 + i * 0.31
        bmesh.ops.recalc_face_normals(one, faces=one.faces)
        join(bm, one, random.uniform(0.72, 1.0))
    add(name, bm, "fence", sharp=20)


fence("FenceBack", (LEFT, BACK), (RIGHT, BACK))
fence("FenceLeft", (LEFT, FRONT), (LEFT, BACK))
fence("FenceFront", (RIGHT, FRONT), (LEFT, FRONT))
posts = [((LEFT + 0.6, 0, z), (0.9, 18.6, 0.9)) for z in range(BACK + 1, FRONT, 26)] + [((x, 0, BACK + 0.6), (0.9, 18.6, 0.9)) for x in range(LEFT + 24, RIGHT, 23)]
boxes("FencePosts", "fence", *posts, *[((x, 18.6, z), (1.2, 0.25, 1.2)) for (x, _, z), _ in posts], shades=0.2)

# --- the house: a wall with a glass door and a window, under the edge of its roof ---
DOOR, WINDOW, WALL = (0, 19, 0.6, 21.5), (34, 46, 9.5, 21), 27     # z from and to, y from and to
zs, ys = (BACK - 1, DOOR[0], DOOR[1], WINDOW[0], WINDOW[1], FRONT + 1), (0, DOOR[2], WINDOW[2], WINDOW[3], DOOR[3], WALL)
wall = []
for i in range(5):
    for j in range(5):
        if not (i == 1 and 1 <= j <= 3) and not (i == 3 and j == 2):
            wall.append(((RIGHT, ys[j], zs[i]), (RIGHT, ys[j], zs[i + 1]), (RIGHT, ys[j + 1], zs[i + 1]), (RIGHT, ys[j + 1], zs[i])))
sheets("HouseWall", "siding", (-1, 0, 0), *wall)
sheets("HouseGlass", "glass", (-1, 0, 0), *[((RIGHT + 0.7, o[2], o[0]), (RIGHT + 0.7, o[2], o[1]), (RIGHT + 0.7, o[3], o[1]), (RIGHT + 0.7, o[3], o[0])) for o in (DOOR, WINDOW)])
frame = []
for o in (DOOR, WINDOW):
    middle, wide, high = (o[0] + o[1]) / 2, o[1] - o[0], o[3] - o[2]
    frame += [((RIGHT + 0.2, o[2] - 0.6, z), (1.1, high + 1.2, 0.9)) for z in (o[0] - 0.3, o[1] + 0.3)]
    frame += [((RIGHT + 0.2, y, middle), (1.1, 0.8, wide)) for y in (o[2] - 0.6, o[3] - 0.1)]
    frame += [((RIGHT + 0.5, o[2], middle), (0.5, high, 0.7))]
boxes("HouseFrames", "trim", *frame, ((RIGHT - 0.6, WINDOW[2] - 0.9, (WINDOW[0] + WINDOW[1]) / 2), (2, 0.5, WINDOW[1] - WINDOW[0] + 3)))
boxes("DoorStep", "stone", ((RIGHT - 1.4, 0, (DOOR[0] + DOOR[1]) / 2), (3, 0.55, 22)), bevel=0.1)
long, middle = FRONT - BACK + 6, (FRONT + BACK) / 2
boxes("HouseEaves", "trim", ((RIGHT - 1.5, WALL - 0.4, middle), (4, 0.4, long)), ((RIGHT - 3.4, WALL - 0.4, middle), (0.3, 1.9, long)))
tubes("Gutter", "trim", ([(RIGHT - 4.1, WALL + 1, BACK - 3), (RIGHT - 4.1, WALL + 1, FRONT + 3)], 0.62), ([(RIGHT - 4.1, WALL + 0.8, BACK + 3), (RIGHT - 0.6, WALL - 3, BACK + 3), (RIGHT - 0.6, 0, BACK + 3)], 0.4))
sheets("HouseRoof", "slates", (-0.4, 1, 0), ((RIGHT - 4.4, WALL + 1.6, BACK - 3), (RIGHT - 4.4, WALL + 1.6, FRONT + 3), (RIGHT + 24, WALL + 16, FRONT + 3), (RIGHT + 24, WALL + 16, BACK - 3)))

# --- the swings: each one hangs from the middle of its bar ---
BEAM, Z0 = 24, 0
ends = (-43, -8)
frame = [([(ends[0], BEAM, Z0), (ends[1], BEAM, Z0)], 0.55)]
for x, s in zip(ends, (-1, 1)):
    frame += [([(x, BEAM, Z0), (x + s * 1.2, 0, Z0 + d)], 0.5) for d in (-8.5, 8.5)] + [([(x + s * 0.72, 9.6, Z0 - 5.1), (x + s * 0.72, 9.6, Z0 + 5.1)], 0.32)]
tubes("SwingFrame", "red", *frame, sides=16)
for name, x in (("SwingNear", -31), ("SwingOver", -18)):      # the second hangs over the track
    seat = 5.2
    tubes(name + "Chains", "steel", *[([(x + d, BEAM - 0.5, Z0), (x + d, seat + 0.2, Z0)], 0.09) for d in (-2.1, 2.1)], sides=6, pivot=(x, BEAM - 0.5, Z0))
    boxes(name + "Seat", "blue", ((x, seat, Z0), (5, 0.35, 1.9)), bevel=0.12, pivot=(x, BEAM - 0.5, Z0))

# --- monkey bars, with the track along the top ---
X0, X1, HALF = -45, -23.6, 4.2
bars = [([(X0, TOP - 0.35, TRACK_Z + d), (X1, TOP - 0.35, TRACK_Z + d)], 0.42) for d in (-HALF, HALF)]
bars += [([(X0 + 0.5, TOP - 0.35, TRACK_Z + d), (X0 - 0.4, 0, TRACK_Z + d * 1.25)], 0.45) for d in (-HALF, HALF)]
bars += [([(X0 + 0.05, 5, TRACK_Z - HALF * 1.15), (X0 + 0.05, 5, TRACK_Z + HALF * 1.15)], 0.3)]
tubes("MonkeyBars", "red", *bars, sides=16)
rungs = 11
tubes("Rungs", "yellow", *[([(X0 + 0.9 + 2.0 * i, TOP - 0.24, TRACK_Z - HALF), (X0 + 0.9 + 2.0 * i, TOP - 0.24, TRACK_Z + HALF)], 0.24) for i in range(rungs)])

# --- the playset ---
PX, PZ = (-23.5, -10.5), (TRACK_Z - 5.5, TRACK_Z + 5.5)
RIDGE, EAVE = 31, 25.5
timber = [((x, 0, z), (1, EAVE, 1)) for x in PX for z in PZ]
timber += [((-17, TOP - 1.35, z), (14, 1.1, 0.5)) for z in PZ] + [((x, TOP - 1.35, TRACK_Z), (0.5, 1.1, 11)) for x in PX]
timber += [((-17, y, z), (12, 0.8, 0.35)) for z in PZ for y in (TOP + 1.4, TOP + 3.0, TOP + 4.6)]
timber += [((x, y, TRACK_Z + s * 3.9), (0.35, 0.8, 3)) for x in PX for s in (-1, 1) for y in (TOP + 1.4, TOP + 3.0, TOP + 4.6)]
timber += [((-17, EAVE - 0.9, z), (14, 0.9, 0.5)) for z in PZ]
boxes("PlaysetFrame", "timber", *timber, bevel=0.08, shades=0.2)
boxes("Platform", "timber", *[((-23.35 + 1.155 * (i + 0.5), TOP - 0.27, TRACK_Z), (1.1, 0.25, 11.6)) for i in range(11)], shades=0.25)
pitch = math.degrees(math.atan2(RIDGE - EAVE, 6.8))
slats = []
for s in (-1, 1):
    for i in range(6):
        f = (i + 0.5) / 6
        slats.append(((-17, RIDGE + (EAVE - 0.7 - RIDGE) * f, TRACK_Z + s * 7.4 * f), (16, 0.22, 1.6), (s * pitch, 0, 0)))
boxes("PlaysetRoof", "blue", *slats, bevel=0.05)
gable = []
for x in PX:
    for i in range(4):
        gable.append(((x, EAVE + 1.1 * i, TRACK_Z), (0.35, 1.05, 10.2 - 2.7 * i)))
boxes("Gables", "timber", *gable, shades=0.2)
steps = []
for s in (-1, 1):
    steps.append(((-13 + s * 1.7, 0, PZ[1] + 4.4), (0.5, TOP + 1.2, 0.9), (-16.5, 0, 0)))
for i in range(6):
    y = 1.9 + 1.95 * i
    steps.append(((-13, y, PZ[1] + 4.4 - y * 0.296), (3.2, 0.4, 0.9)))
boxes("Steps", "timber", *steps, shades=0.2)


def slide():
    """A trough under the track, which runs down it."""
    bm = bmesh.new()
    uv, _ = layers(bm)
    a, b = -10.6, 15.2
    outline = [(-2.9, 1.7), (-2.62, 1.72), (-2.35, 1.5), (-2.1, 0.45), (-1.7, 0.06), (0, 0), (1.7, 0.06), (2.1, 0.45), (2.35, 1.5), (2.62, 1.72), (2.9, 1.7), (2.62, 1.45), (2.4, 0.3), (1.85, -0.2), (0, -0.25), (-1.85, -0.2), (-2.4, 0.3), (-2.62, 1.45)]
    rings = []
    for i in range(45):
        x = a + (b - a) * i / 44
        t = min(1, max(0, (x + 10) / 25))
        f = t * t * (3 - 2 * t)
        slope = 6 * t * (1 - t) * -13 / 25
        way = Vector((1, slope)).normalized()
        y = 13.1 - 13 * f - 0.125
        rings.append([bm.verts.new(place(x - way.y * h, y + way.x * h, TRACK_Z + s)) for s, h in outline])
    n = len(outline)
    for i in range(44):
        for k in range(n):
            f = bm.faces.new((rings[i][k], rings[i + 1][k], rings[i + 1][(k + 1) % n], rings[i][(k + 1) % n]))
            for corner, (u, v) in zip(f.loops, ((i, k), (i + 1, k), (i + 1, k + 1), (i, k + 1))):
                corner[uv].uv = u * 0.07, v * 0.06
    bm.faces.new(rings[0])
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    white(bm)
    add("Slide", bm, "slide", sharp=50)


def white(bm):
    tint = bm.loops.layers.color["Tint"]
    for f in bm.faces:
        for corner in f.loops:
            corner[tint] = (1, 1, 1, 1)


slide()
tubes("SlideLegs", "red", *[([(1.5, 6.6 - 0.45, TRACK_Z + d * 0.5), (1.5, 0, TRACK_Z + d)], 0.35) for d in (-3, 3)], ([(1.5, 6.15, TRACK_Z - 1.6), (1.5, 6.15, TRACK_Z + 1.6)], 0.3),
      *[([(-10.2, TOP, TRACK_Z + s * 2.9), (-10.0, TOP + 3.6, TRACK_Z + s * 2.9), (-9.0, TOP + 4.6, TRACK_Z + s * 2.9), (-7.9, TOP + 3.9, TRACK_Z + s * 2.9), (-7.4, TOP + 1.2, TRACK_Z + s * 2.9)], 0.22) for s in (-1, 1)])

# --- the kennel, its door towards the track ---
KX, KZ, W, D, H, PEAK = 1, 7, 9, 11, 7, 11.5          # middle, size, height of the walls and of the roof
wall = [((KX + s * (W / 2 - 0.2), 0.4 + 1.1 * i, KZ), (0.4, 1.04, D)) for s in (-1, 1) for i in range(6)] + [((KX, 0.4 + 1.1 * i, KZ - D / 2 + 0.2), (W, 1.04, 0.4)) for i in range(6)]
wall += [((KX + s * 3.45, 0.4 + 1.1 * i, KZ + D / 2 - 0.2), (2.1, 1.04, 0.4)) for s in (-1, 1) for i in range(6)]
for z in (KZ - D / 2 + 0.2, KZ + D / 2 - 0.2):
    wall += [((KX, 7 + 1.1 * i, z), (W * (1 - (i + 0.45) / 4), 1.04, 0.4)) for i in range(4)]
boxes("Kennel", "red_wood", *wall, shades=0.15)
boxes("KennelFloor", "timber", ((KX, 0, KZ), (W - 0.3, 0.45, D - 0.3)))
boxes("KennelTrim", "trim", *[((KX + s * 2.5, 0.4, KZ + D / 2 + 0.05), (0.5, 6.6, 0.3)) for s in (-1, 1)], ((KX, 6.7, KZ + D / 2 + 0.05), (5.5, 0.55, 0.3)), ((KX, 7.5, KZ + D / 2 + 0.05), (3.4, 1.1, 0.25)))
pitch = math.degrees(math.atan2(PEAK - H, W / 2))
slats = []
for s in (-1, 1):
    for i in range(5):
        f = (i + 0.5) / 5
        slats.append(((KX + s * 5.6 * f, PEAK + 0.15 - (PEAK - H) * 5.6 / 4.5 * f, KZ), (1.55, 0.25, D + 1.6), (0, 0, -s * pitch)))
boxes("KennelRoof", "dark_wood", *slats, ((KX, PEAK + 0.1, KZ), (0.9, 0.3, D + 1.7)), shades=0.2)

# --- plants ---
SIZE = 512


def leaf_picture():
    """Left half: a spray of leaves. Right half: a cluster of flowers. Both are cut out of what's transparent."""
    rng = np.random.default_rng(4)
    big = SIZE * 2
    y, x = np.mgrid[0:big, 0:big] / big * 2 - 1
    halves = []
    for flowers in (False, True):
        colour = np.zeros((big, big, 3)) + (np.array([0.20, 0.34, 0.09]))
        cover = np.zeros((big, big))
        def leaf(cx, cy, angle, long, wide, tint):
            left, top = (max(0, int((c - long * 1.05 + 1) / 2 * big)) for c in (cx, cy))   # only the patch it's in
            patch = np.s_[top:top + int(long * 1.1 * big) + 2, left:left + int(long * 1.1 * big) + 2]
            px, py = x[patch] - cx, y[patch] - cy
            u, v = px * math.cos(angle) + py * math.sin(angle), py * math.cos(angle) - px * math.sin(angle)
            t = np.clip(u / long, 0, 1)
            inside = (u > 0) & (u < long) & (np.abs(v) < wide * np.sin(np.pi * t ** 0.75) * (1 - 0.25 * t))
            shade = 0.82 + 0.1 * np.sign(v) + 0.2 * t - 0.22 * (np.abs(v) < 0.006 + 0.006 * (1 - t))
            colour[patch][inside] = np.array(tint) * shade[inside][:, None]
            cover[patch][inside] = 1

        count = 230 if flowers else 330
        for i in range(count):
            r, a = 0.8 * math.sqrt(1 - i / count) * rng.uniform(0.8, 1), rng.uniform(0, math.tau)
            green = np.array([0.34, 0.52, 0.15]) * rng.uniform(0.55, 1.2) + np.array([0.09, 0.05, 0.0]) * rng.uniform(0, 1)
            leaf(r * math.cos(a), r * math.sin(a), a + rng.uniform(-0.9, 0.9), rng.uniform(0.12, 0.19), rng.uniform(0.032, 0.05), green)
        if flowers:
            for i in range(60):
                r, a = 0.8 * math.sqrt(rng.uniform(0, 1)), rng.uniform(0, math.tau)
                cx, cy, turn, size = r * math.cos(a), r * math.sin(a), rng.uniform(0, math.tau), rng.uniform(0.07, 0.10)
                pink = np.array([0.95, 0.30, 0.52]) * rng.uniform(0.75, 1.05) + rng.uniform(0, 0.12)
                for k in range(5):
                    leaf(cx, cy, turn + math.tau * k / 5, size, size * 0.42, np.clip(pink, 0, 1))
                middle = (x - cx) ** 2 + (y - cy) ** 2 < (size * 0.2) ** 2
                colour[middle] = (0.95, 0.75, 0.2)
        shape = (SIZE, 2, SIZE, 2)
        weight = cover.reshape(shape).sum(axis=(1, 3))
        mean = (colour * cover[..., None]).reshape(*shape, 3).sum(axis=(1, 3)) / np.maximum(weight, 1)[..., None]
        mean[weight == 0] = colour[cover > 0].mean(axis=0) * np.array([0.8, 0.9, 0.8]) if not flowers else (0.3, 0.36, 0.15)
        halves.append(np.dstack([mean, weight / 4]))
    both = np.concatenate(halves, axis=1)
    image = bpy.data.images.new("leaves", SIZE * 2, SIZE, alpha=True)
    image.alpha_mode = "STRAIGHT"
    image.pixels = both.astype(np.float32).ravel()
    image.filepath_raw = os.path.join(OUT, "leaves.png")
    image.file_format = "PNG"
    image.save()


leaf_picture()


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


TREE = (-46, 24)
trunk = [([(TREE[0], -0.5, TREE[1]), (TREE[0] + 0.3, 6, TREE[1]), (TREE[0] - 0.2, 14, TREE[1] + 0.3), (TREE[0] + 0.4, 22, TREE[1]), (TREE[0], 32, TREE[1] - 0.5)], 1.9)]
crown = [((TREE[0], 36, TREE[1]), (9, 7.5, 9), 90, 6.5)]
for i in range(7):
    a = math.tau * i / 7 + 0.3
    r, y = random.uniform(9, 11.5), random.uniform(24, 32)
    tip = (TREE[0] + math.cos(a) * r, y, TREE[1] + math.sin(a) * r)
    trunk.append(([(TREE[0], 12 + i, TREE[1]), (TREE[0] + math.cos(a) * r * 0.45, y - 6.5, TREE[1] + math.sin(a) * r * 0.45), tip], 0.7))
    crown.append((tip, (7, 5.5, 7), 56, 6.0))
tubes("Trunk", "bark", *trunk, sides=14)
foliage("LeavesTree", crown)

bushes = []
for x, r, h in ((-51, 4.5, 6), (-36, 3.2, 4), (6, 3.8, 5), (13, 5, 7.5), (24, 4, 5), (33, 5, 6.5), (43, 4.4, 5.2), (52, 5.4, 8), (63, 4.6, 6), (73, 5, 7)):
    bushes.append(((x, h * 0.75, BACK + 4 if x > 0 else BACK + 2.6), (r, h * 0.8, 2.6 if x > 0 else 1.6), 46, 3.6))
foliage("LeavesBack", [b for i, b in enumerate(bushes) if i % 3], 0.0)
foliage("LeavesFlowers", [b for i, b in enumerate(bushes) if not i % 3], 0.6)
side = [((LEFT + 3.4, h * 0.75, z), (2.6, h * 0.8, r), 46, 3.6) for z, r, h in ((-20, 5, 7), (-9, 4, 5), (2, 5, 6.5), (41, 5, 7))]
foliage("LeavesLeft", side, 0.12)
front = [((x, h * 0.75, FRONT - 3), (r, h * 0.8, 2.2), 40, 3.4) for x, r, h in ((-30, 5, 6), (-8, 4, 5), (48, 5, 6), (66, 4.5, 7))]
foliage("LeavesFront", front, 0.25)
hedges = [((x + random.uniform(-3, 3), 9, z + random.uniform(-3, 3)), (13, 13, 9), 34, 13) for x, z in
          [(-70 + 21 * i, BACK - 62) for i in range(10)] + [(LEFT - 60, -90 + 21 * i) for i in range(8)]]
trees = [((x, y, z), (r, r * 0.8, r), 70, 13) for x, y, z, r in ((-96, 33, -92, 17), (-20, 30, -132, 19), (38, 36, -118, 18), (92, 28, -100, 15), (-128, 32, -14, 18))]
foliage("LeavesBeyond", hedges + trees)
tubes("TrunksBeyond", "bark", *[([(x, 0, z), (x, y, z)], 1.8) for (x, y, z), *_ in trees], sides=8)
# In the pots beside the track, and in the planters along the house: tools/build_back_yard.gd puts those there
POTS = [(69.7, -9.5), (64.4, 1), (69.7, 11.5), (64.4, 21.5)]
foliage("LeavesPots", [((x, 3.6, z), (1.75, 1.7, 1.75), 34, 2.1) for x, z in POTS], 0.75)
foliage("LeavesPlanters", [((RIGHT - 3, 5.2, z + d), (1.6, 1.7, 2.0), 20, 2.3) for z in (-26, -14) for d in (-2.4, 0, 2.4)] + [((RIGHT - 4.4, 9.6, 27.5 + d), (1.9, 1.7, 2.0), 20, 2.3) for d in (-2.4, 0, 2.4)], 0.35)

for o in scene.objects:
    o.data.color_attributes.active_color = o.data.color_attributes["Tint"]
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "back_yard.glb"), export_format="GLB", export_apply=True, export_materials="EXPORT", export_image_format="NONE",
                          export_vertex_color="ACTIVE", export_all_vertex_colors=False)
for o in sorted(scene.objects, key=lambda o: -len(o.data.loops)):
    print("%-16s %6d triangles" % (o.name, sum(len(p.vertices) - 2 for p in o.data.polygons)))
print("exported", sum(len(p.vertices) - 2 for o in scene.objects for p in o.data.polygons), "triangles")
