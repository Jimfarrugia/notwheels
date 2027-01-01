"""Models the recording studio: the room with its control room behind glass, the drum kit, amplifiers, guitars, keyboard and pedals.
Exports assets/recording_studio/recording_studio.glb. Run: blender -b --factory-startup -P blender/recording_studio.py
Places and sizes are the game's: 1 unit = 10 cm, x to the right, y up, z towards the front wall. Materials are named here and defined in Godot.
Everything has to fit the track in scripts/recording_studio_layout.gd. The prints come from tools/build_studio_prints.py."""
import bmesh, bpy, math, os, random
from contextlib import contextmanager
from mathutils import Euler, Matrix, Vector

LEFT, RIGHT, BACK, FRONT, H = -39, 41, -31, 66, 42
WINDOW = (11, 37, 9, 21)                # to the control room: from x to x, and from y to y
CRASH = (7.0, 9.45, 0.0)                # what the crash cymbal rocks on. As in scripts/crash_cymbal.gd
CRASH_R, CRASH_BOW = 2.95, 0.28
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "recording_studio")
random.seed(3)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
parts = {}                              # a mesh for each (place in the room, material)
M, zone = Matrix(), "Room"


@contextmanager
def at(x=0, y=0, z=0, yaw=0, pitch=0, roll=0):
    """What is made inside stands here, turned by these degrees: pitch tips its top to the front, yaw turns its front to the right."""
    global M
    was = M
    M = M @ Matrix.Translation((x, y, z)) @ Euler((math.radians(pitch), math.radians(yaw), math.radians(roll)), "XYZ").to_matrix().to_4x4()
    yield
    M = was


@contextmanager
def along(foot, way):
    """Like at(), with up pointing this way."""
    global M
    was = M
    M = M @ Matrix.Translation(foot) @ Vector((0, 1, 0)).rotation_difference(Vector(way)).to_matrix().to_4x4()
    yield
    M = was


def place(name):
    global zone
    zone = name


def give(bm, mat, uv=None, name=None):
    """Adds a piece to the mesh it belongs to. Without uv, its texture is laid on from whichever side each face is on, one a metre."""
    layer = bm.loops.layers.uv.verify()
    if uv != "done":
        for f in bm.faces:
            f.normal_update()
            a, b = [i for i in range(3) if i != max(range(3), key=lambda i: abs(f.normal[i]))]
            for corner in f.loops:
                corner[layer].uv = uv(corner.vert.co) if uv else (corner.vert.co[a] / 10, corner.vert.co[b] / 10)
    bm.transform(M)
    me = bpy.data.meshes.new("part")
    bm.to_mesh(me)
    bm.free()
    into = parts.setdefault((name or zone, mat), bmesh.new())
    into.from_mesh(me)
    bpy.data.meshes.remove(me)


def box(x, y, z, sx, sy, sz, mat, bevel=0.05, segments=2, uv=None, name=None):
    """By the middle of its foot, and its size."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        v.co = Vector((x + v.co.x * sx, y + (v.co.y + 0.5) * sy, z + v.co.z * sz))
    if bevel:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(bevel, min(sx, sy, sz) * 0.45), segments=segments, profile=0.5, affect="EDGES")
    give(bm, mat, uv, name)


def lathe(profile, mat, sides=32, uv=None, name=None, closed=True):
    """An outline of (radius, height) turned round the upright axis. Its ends are closed if they aren't on the axis and it isn't a ring."""
    bm = bmesh.new()
    rings = []
    for r, y in profile:
        rings.append([bm.verts.new((0, y, 0))] if r < 1e-4 else [bm.verts.new((r * math.cos(math.tau * k / sides), y, r * math.sin(math.tau * k / sides))) for k in range(sides)])
    for a, b in zip(rings, rings[1:]):
        for k in range(sides):
            j = (k + 1) % sides
            corners = [a[k % len(a)], a[j % len(a)], b[j % len(b)], b[k % len(b)]]
            if len(set(corners)) > 2:
                bm.faces.new(list(dict.fromkeys(corners)))
    for ring in (rings[0], rings[-1]):
        if len(ring) > 1 and closed:
            bm.faces.new(ring)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    give(bm, mat, uv, name)


def tube(points, r, mat, sides=10):
    bm = bmesh.new()
    points = [Vector(p) for p in points]
    rings, side = [], None
    for i, p in enumerate(points):
        way = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        side = (side - way * side.dot(way) if side else way.cross(Vector((0, 1, 0)) if abs(way.y) < 0.9 else Vector((1, 0, 0)))).normalized()
        up = side.cross(way)
        rings.append([bm.verts.new(p + (side * math.cos(a) + up * math.sin(a)) * r) for a in (math.tau * k / sides for k in range(sides))])
    for a, b in zip(rings, rings[1:]):
        for k in range(sides):
            bm.faces.new((a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]))
    bm.faces.new(rings[0])
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    give(bm, mat)


def smooth(points, steps=6, closed=False):
    """A curve through these points."""
    n = len(points)
    q = [Vector(p) for p in points]
    get = (lambda i: q[i % n]) if closed else (lambda i: q[max(0, min(n - 1, i))])
    out = []
    for i in range(n if closed else n - 1):
        a, b, c, d = get(i - 1), get(i), get(i + 1), get(i + 2)
        for k in range(steps):
            t = k / steps
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out if closed else out + [q[-1]]


UNDER = -0.1    # the height of a cable where the track lies on it: pressed flat, so not to be seen


def cable(points, r=0.07):
    tube(smooth([(x, y if y == UNDER else max(y, r), z) for x, y, z in points], 8), r, "rubber", 7)


def plate(outline, thick, mat, bevel=0.06, segments=2, z=0.0):
    """A flat shape of (x, y), this thick, with its back at z."""
    bm = bmesh.new()
    face = bm.faces.new([bm.verts.new((p[0], p[1], z)) for p in outline])
    top = bmesh.ops.extrude_face_region(bm, geom=[face])
    for v in (v for v in top["geom"] if isinstance(v, bmesh.types.BMVert)):
        v.co.z += thick
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bevel:
        bmesh.ops.bevel(bm, geom=[e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) < 1e-5], offset=bevel, segments=segments, profile=0.5, affect="EDGES")
    give(bm, mat)


def sheet(corners, mat, facing, uvs=None, name=None):
    """A flat sheet that can only be seen, and only throws a shadow, from one side."""
    bm = bmesh.new()
    layer = bm.loops.layers.uv.verify()
    f = bm.faces.new([bm.verts.new(c) for c in corners])
    f.normal_update()
    if uvs:
        for corner, uv in zip(f.loops, uvs):
            corner[layer].uv = uv
    if f.normal.dot(Vector(facing)) < 0:
        f.normal_flip()
    give(bm, mat, "done" if uvs else None, name)


def knob(x, y, z, r=0.16, mat="black", turn=0, front=True):
    """On a panel that faces the front, or up."""
    with at(x, y, z, pitch=90 if front else 0):
        lathe([(r * 1.15, 0), (r * 1.1, r * 0.35), (r * 0.9, r * 0.45), (r * 0.82, r * 1.25), (r * 0.7, r * 1.35), (0, r * 1.35)], mat, 16)
        a = math.radians(turn - 90)
        box(r * 0.45 * math.cos(a), r * 1.33, r * 0.45 * math.sin(a), r * 0.16 if abs(math.cos(a)) < 0.7 else r * 0.7, 0.012, r * 0.7 if abs(math.cos(a)) < 0.7 else r * 0.16, "white", 0)


# --- the room ---
place("Room")
corners = lambda x0, x1, y0, y1, z: [(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)]
side = lambda x, y0, y1, z0, z1: [(x, y0, z0), (x, y0, z1), (x, y1, z1), (x, y1, z0)]
level = lambda y, x0, x1, z0, z1: [(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)]
sheet(level(0, LEFT, RIGHT, BACK, FRONT), "floor", (0, 1, 0), name="Floor")
sheet(level(H, LEFT, RIGHT, BACK, FRONT), "ceiling", (0, -1, 0), name="Ceiling")
x0, x1, y0, y1 = WINDOW
for quad in (corners(LEFT, x0, 0, H, BACK), corners(x1, RIGHT, 0, H, BACK), corners(x0, x1, 0, y0, BACK), corners(x0, x1, y1, H, BACK)):
    sheet(quad, "wall", (0, 0, 1), name="WallBack")
sheet(corners(LEFT, RIGHT, 0, H, FRONT), "wall", (0, 0, -1), name="WallFront")
sheet(side(RIGHT, 0, H, BACK, FRONT), "wall", (-1, 0, 0), name="WallRight")
sheet(side(LEFT, 0, H, BACK, FRONT), "felt", (1, 0, 0), name="WallLeft")
for k in range(int((FRONT - BACK) / 1.1)):
    box(LEFT + 0.25, 1.2, BACK + 0.55 + k * 1.1, 0.5, H - 1.2, 0.72, "slat", 0.04, 1, name="Slats")
for x, z, sx, sz in ((1, BACK + 0.15, 80, 0.3), (1, FRONT - 0.15, 80, 0.3), (RIGHT - 0.15, 17.5, 0.3, 97), (LEFT + 0.3, 17.5, 0.6, 97)):
    box(x, 0, z, sx, 1.2, sz, "trim", 0, name="Skirting")

# the control room behind its window
deep = BACK - 11
for quad, facing in ((corners(x0 - 3, x1 + 3, 0, 26, deep), (0, 0, 1)), (side(x0 - 3, 0, 26, deep, BACK), (1, 0, 0)), (side(x1 + 3, 0, 26, deep, BACK), (-1, 0, 0)), (level(26, x0 - 3, x1 + 3, deep, BACK), (0, -1, 0)), (level(5, x0 - 3, x1 + 3, deep, BACK), (0, 1, 0))):
    sheet(quad, "control", facing, name="ControlRoom")
for y, sy in ((y0 - 0.9, 0.9), (y1, 0.9)):
    box((x0 + x1) / 2, y, BACK, x1 - x0 + 1.8, sy, 1.6, "wood", 0.12, name="Frame")
for x in (x0 - 0.45, x1 + 0.45):
    box(x, y0 - 0.1, BACK, 0.9, y1 - y0 + 0.2, 1.6, "wood", 0.12, name="Frame")
box((x0 + x1) / 2, y0 - 0.2, BACK - 1.2, x1 - x0, 0.35, 2.2, "wood", 0.05, name="Frame")
place("Control")
box(24, 5, -36, 21, 4.3, 4, "black", 0.2)
box(24, 9.3, -37.6, 21, 2.0, 0.7, "trim", 0.1)
for k in range(24):
    lit = random.randint(2, 7)
    box(14.6 + k * 0.82, 9.55, -37.2, 0.42, 1.5, 0.06, "black", 0)
    for j in range(lit):
        box(14.6 + k * 0.82, 9.65 + j * 0.18, -37.15, 0.3, 0.11, 0.04, "green_led" if j < 5 else "led", 0)
for k in range(24):
    for j in range(3):
        with at(14.6 + k * 0.82, 9.3, -37 + j * 0.55):
            lathe([(0.13, 0), (0.11, 0.25), (0, 0.25)], ("orange", "white", "blue")[j], 10)
for x in (17, 31):
    box(x, 11.3, -38, 3, 4.6, 2.6, "black", 0.15)
    for y, r in ((12.6, 1.05), (14.6, 0.45)):
        with at(x, y, -36.7, pitch=90):
            lathe([(r, 0), (r, 0.08), (r * 0.92, 0.1), (r * 0.8, -0.02), (r * 0.35, -0.2), (r * 0.3, -0.1), (0, -0.05)], "cone", 24)
box(24, 11.3, -38.4, 7, 4, 0.3, "black", 0.1)
box(24, 11.6, -38.23, 6.4, 3.4, 0.04, "screen", 0)
for x in (12.6, 35.4):   # racks of effects
    box(x, 5, -39, 4.4, 13, 3.4, "trim", 0.1)
    for k in range(9):
        box(x, 5.6 + k * 1.35, -37.3, 4.0, 1.15, 0.12, ("black", "steel")[k % 3 == 1], 0.02)
        for j in range(4):
            box(x - 1.4 + j * 0.9, 6.0 + k * 1.35, -37.2, 0.16, 0.16, 0.06, random.choice(("green_led", "led", "glow")), 0)

# foam on the walls, lamps and sails under the ceiling, and the door at the front
place("Foam")
def foam(x, y, yaw=0, z=0):
    with at(x, y, z, yaw=yaw):
        box(0, -2.95, 0.1, 5.9, 5.9, 0.2, "foam", 0)
        bm = bmesh.new()
        for i in range(6):
            for j in range(6):
                cx, cy = -2.45 + i * 0.983, -2.45 + j * 0.983
                ring = [bm.verts.new((cx + a * 0.49, cy + b * 0.49, 0.2)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
                tip = bm.verts.new((cx, cy, 0.72))
                for k in range(4):
                    bm.faces.new((ring[k], ring[(k + 1) % 4], tip))
        give(bm, "foam")
for x in (-34, -27.5, -21):
    for y in (15, 21.5):
        foam(x, y, 0, BACK)
for z in (20, 26.5, 33):
    for y in (15, 21.5):
        foam(RIGHT, y, -90, z)
for x in (-30, -23.5, -17, -10.5):
    for y in (15, 21.5):
        foam(x, y, 180, FRONT)
place("Hung")
for x in (-26, 1, 28):
    for z in (-16, 14, 44):
        box(x, H - 2.6, z, 20, 0.9, 20, "sail", 0.15)
for x in (-24, 1, 28):
    with at(x, 35, -6):
        tube([(0, 2.1, 0), (0, H - 35, 0)], 0.05, "rubber", 6)
        lathe([(2.1, 0), (2.0, 0.35), (1.2, 1.5), (0.45, 2.1), (0.3, 2.6), (0, 2.6)], "shade", 32)
        lathe([(0, 0.1), (1.95, 0.1), (1.9, 0.2), (0, 0.2)], "lamp", 24)
tube([(-34, 37, 56), (36, 37, 56)], 0.22, "black")
for k in range(8):   # the lights that the sun stands in for
    x = -30 + k * 8.6
    with along((x, 36.4, 56), Vector((0.35, -0.8, -0.45)).normalized()):
        lathe([(0.5, -1.6), (0.75, -1.3), (0.8, 1.2), (0.95, 1.25), (0.95, 1.4), (0.8, 1.4), (0.78, 0.9), (0, 0.9)], "black", 20)
        lathe([(0, 1.0), (0.76, 1.0), (0.76, 0.95), (0, 0.95)], "lamp", 20)
place("Door")
for x in (17.6, 22.4):
    box(x, 0.1, FRONT - 0.25, 4.7, 21, 0.5, "door", 0.08)
    box(x, 11.5, FRONT - 0.53, 1.6, 6, 0.1, "black", 0.05)
    box(x + (1.9 if x < 20 else -1.9), 8.6, FRONT - 0.75, 0.25, 3, 0.25, "chrome", 0.08)
for x, sx in ((15, 0.7), (25, 0.7)):
    box(x, 0, FRONT - 0.35, sx, 21.9, 0.7, "wood", 0.08)
box(20, 21.2, FRONT - 0.35, 10.7, 0.8, 0.7, "wood", 0.08)
box(20, 22.6, FRONT - 0.4, 6, 1.7, 0.6, "black", 0.1)
box(20, 22.85, FRONT - 0.74, 5.4, 1.2, 0.1, "led", 0.02)

# rugs, each with its place in rugs.jpg
def rug(name, x, z, sx, sz, top, bottom, high):
    box(x, 0, z, sx, high, sz, "rug", 0, uv=lambda p: ((p.x - x) / sx + 0.5, 1 - (top + (bottom - top) * ((p.z - z) / sz + 0.5)) / 1408), name=name)
    for end in (-1, 1):
        for k in range(int(sz / 0.22)):
            box(x + end * (sx / 2 + 0.25), 0, z - sz / 2 + 0.11 + k * 0.22, 0.5, 0.03, 0.09, "fringe", 0, name="RugFringe")
rug("Rug", 15.5, -1, 26, 17, 0, 672, 0.05)
rug("RugGuitars", -17, -3, 17, 12.2, 672, 1408, 0.06)

# --- the drum kit ---
place("Kit")
def drum(middle, r, h, way=(0, 1, 0), lugs=6, hoops="chrome", front=None):
    with along(middle, way):
        t = h / 2
        lathe([(r, -t + 0.02), (r, t - 0.02)], "shell", 56, closed=False)
        for s in (-1, 1):
            lathe([(r * 1.01, s * (t - 0.28)), (r * 1.055, s * (t - 0.28)), (r * 1.055, s * (t + 0.07)), (r * 1.01, s * (t + 0.07)), (r * 1.01, s * (t - 0.28))], hoops, 56, closed=False)
            head = [(0, s * t), (r * 1.015, s * t), (r * 1.015, s * (t - 0.1)), (0, s * (t - 0.1))]   # with a back, or its faces don't know which way is out
            if front and s == 1:
                lathe(head, front, 56, uv=lambda p: ((1600 + 300 * p.x / r) / 1920, 1 - (1232 + 300 * p.z / r) / 1824))
            else:
                lathe(head, "head", 56)
        for k in range(lugs):
            with at(yaw=360 * (k + 0.5) / lugs):
                x = r * 1.05 + 0.05
                tube([(x, -t + 0.1, 0), (x, t - 0.1, 0)], 0.035, "chrome", 6)
                for s in (-1, 1):
                    box(r + 0.06, s * (t * 0.45) - 0.2, 0, 0.2, 0.4, 0.2, "chrome", 0.05, 1)
                    box(x, s * (t - 0.14) - 0.09, 0, 0.16, 0.18, 0.2, "chrome", 0.03, 1)

def stand(x, z, y, turn=0.5, spread=1.5):
    tube([(x, 0.7, z), (x, y * 0.55, z)], 0.13, "chrome")
    tube([(x, y * 0.5, z), (x, y, z)], 0.085, "chrome")
    for h in (1.0, 2.0, y * 0.55):
        box(x, h - 0.16, z, 0.4, 0.32, 0.4, "chrome", 0.1)
    box(x + 0.3, y * 0.55 - 0.05, z, 0.35, 0.1, 0.18, "chrome", 0.04, 1)
    for k in range(3):
        a = math.tau * k / 3 + turn
        c, s = math.cos(a), math.sin(a)
        for j in (-0.07, 0.07):
            tube([(x + 0.12 * c - j * s, 2.0, z + 0.12 * s + j * c), (x + spread * c - j * s, 0.12, z + spread * s + j * c)], 0.045, "chrome", 6)
            tube([(x + 0.1 * c - j * s, 1.0, z + 0.1 * s + j * c), (x + spread * 0.56 * c - j * s, 0.95, z + spread * 0.56 * s + j * c)], 0.04, "chrome", 6)
        with along((x + (spread - 0.08) * c, 0.05, z + (spread - 0.08) * s), (c, 0.15, s)):
            lathe([(0.1, -0.1), (0.13, 0), (0.13, 0.16), (0.08, 0.2)], "rubber", 10)

def cymbal(r, bow, name=None, bell=0.5):
    """Its middle is where the bell meets the rest. That falls away by `bow` to its edge."""
    top = [(0.05, 0.25), (bell * 0.55, 0.22), (bell * 0.85, 0.12), (bell, 0.02)] + [(bell + (r - bell) * k / 9, -bow * ((bell + (r - bell) * k / 9) / r) ** 2) for k in range(1, 10)]
    lathe(top + [(a, b - 0.035) for a, b in reversed(top)], "brass", 72, uv=lambda p: (0.01 + 0.98 * min(1, math.hypot(p.x, p.z) / r), math.atan2(p.z, p.x) / math.tau * 4), name=name)

def nut(name=None):
    lathe([(0.24, 0.22), (0.24, 0.42), (0.2, 0.46), (0, 0.46)], "felt", 16, name=name)
    lathe([(0.1, 0.4), (0.1, 0.72), (0, 0.74)], "chrome", 10, name=name)
    box(0, 0.5, 0, 0.5, 0.14, 0.08, "chrome", 0.03, 1, name=name)

drum((15.5, 2.95, 3), 2.8, 4.2, (0, 0, 1), 10, "shell_dark", "posters")
for s in (-1, 1):
    tube([(15.5 + s * 2.72, 2.5, 4.1), (15.5 + s * 3.5, 0.15, 5.0)], 0.09, "chrome")
    with at(15.5 + s * 3.5, 0, 5.0):
        lathe([(0.15, 0), (0.15, 0.25), (0.1, 0.3)], "rubber", 12)
# its pedal, toward the drummer
box(15.5, 0.08, -0.35, 1.0, 0.08, 2.4, "steel", 0.03, 1)
with at(15.5, 0.25, -0.35, pitch=14):
    box(0, 0, 0, 0.75, 0.1, 2.0, "steel", 0.03, 1)
    for k in range(6):
        box(0, 0.1, -0.7 + k * 0.28, 0.6, 0.03, 0.1, "rubber", 0)
for s in (-0.5, 0.5):
    tube([(15.5 + s, 0.1, 0.55), (15.5 + s, 1.5, 0.55)], 0.07, "steel")
tube([(15, 1.5, 0.55), (16, 1.5, 0.55)], 0.06, "chrome")
tube([(15.5, 1.5, 0.55), (15.5, 2.9, 0.35)], 0.04, "chrome", 6)
with along((15.5, 2.9, 0.15), (0, 0, 1)):
    lathe([(0, 0), (0.28, 0), (0.28, 0.35), (0, 0.4)], "felt", 16)
# the toms on it
drum((13.5, 7.5, 2.4), 1.5, 2.0, (0.1, 1, -0.35), 6)
drum((17.5, 7.5, 2.4), 1.65, 2.2, (-0.1, 1, -0.35), 6)
tube([(15.5, 5.6, 2.8), (15.5, 7.6, 2.8)], 0.15, "chrome")
box(15.5, 5.6, 2.8, 0.9, 0.3, 0.9, "chrome", 0.1)
for s in (-1, 1):
    tube([(15.5, 7.3, 2.8), (15.5 + s * 0.42, 7.5, 2.7)], 0.12, "chrome")
# snare, with two sticks lying on it
drum((18.8, 5.8, 0.9), 1.75, 1.3, (0, 1, -0.06), 10)
stand(18.8, 0.9, 4.6)
for k in range(3):
    a = math.tau * k / 3 + 0.5
    tube([(18.8, 4.5, 0.9), (18.8 + 1.7 * math.cos(a), 5.0, 0.9 + 1.7 * math.sin(a)), (18.8 + 1.9 * math.cos(a), 5.35, 0.9 + 1.9 * math.sin(a))], 0.06, "chrome", 6)
for p, q in (((17.0, 6.62, 0.2), (21.0, 6.72, 1.0)), ((17.3, 6.64, 1.5), (21.1, 6.74, 0.9))):
    with along(p, Vector(q) - Vector(p)):
        lathe([(0, 0), (0.05, 0.02), (0.07, 0.15), (0.04, 0.3), (0.075, 1.0), (0.08, 4.0), (0.05, 4.1), (0, 4.1)], "maple", 10)
# The floor tom. Four lanes run between its legs, along z -3: one leg stands behind them, and two on the kit's side
TOM = (11.5, 5.2, -2.375)
drum(TOM, 2.1, 3.3, (0, 1, 0), 8)
for a in (30, 150, 270):
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
    x, z = TOM[0] + 2.5 * c, TOM[2] + 2.5 * s
    tube([(x, 0.2, z), (x, 2.9, z), (TOM[0] + 2.27 * c, 3.6, TOM[2] + 2.27 * s), (TOM[0] + 2.27 * c, 6.1, TOM[2] + 2.27 * s)], 0.1, "chrome")
    box(TOM[0] + 2.24 * c, 4.6, TOM[2] + 2.24 * s, 0.34, 0.6, 0.34, "chrome", 0.08)
    with at(x, 0, z):
        lathe([(0.17, 0), (0.17, 0.25), (0.11, 0.35)], "rubber", 12)
# hi-hat, ride, and what the crash hangs on
stand(22.6, 1.4, 8.9)
with at(22.6, 7.75, 1.4):
    cymbal(1.8, 0.2)
    with at(0, 0.05, 0):
        nut()
    with at(0, -0.42, 0, pitch=180):
        cymbal(1.8, 0.2)
stand(20, 5.4, 11.2)
with at(20, 11.2, 5.4, pitch=-14, roll=4):
    cymbal(2.5, 0.26)
    nut()
stand(10.6, 1.2, 8.1, 0.5, 1.4)
tube([(11.5, 7.35, 1.45), (CRASH[0], CRASH[1] - 0.15, CRASH[2])], 0.075, "chrome")
box(10.6, 7.5, 1.2, 0.5, 0.5, 0.5, "chrome", 0.14)
with along((11.3, 7.44, 1.38), (1, -0.45, 0.3)):
    lathe([(0.22, 0), (0.22, 0.7), (0.12, 0.8)], "black", 16)
M = Matrix()
cymbal(CRASH_R, CRASH_BOW, "CrashCymbal")
nut("CrashNut")
# the stool
with at(15.5, 0, -7.0):
    lathe([(0, 4.15), (1.6, 4.15), (1.72, 4.3), (1.72, 4.8), (1.5, 5.05), (0, 5.1)], "black", 40)
stand(15.5, -7.0, 4.2)

# --- amplifiers ---
def case(w, h, d, mat="tolex", lip=0.35):
    """A covered box, open at the front where the cloth or the panel sits."""
    box(0, 0, -lip / 2, w, h, d - lip, mat, 0.16, 3)
    for x, y, sx, sy in ((0, 0, w, 0.36), (0, h - 0.36, w, 0.36), (-w / 2 + 0.18, 0, 0.36, h), (w / 2 - 0.18, 0, 0.36, h)):
        box(x, y, d / 2 - lip / 2 - 0.1, sx, sy, lip + 0.2, mat, 0.14, 2)
    for x in (-1, 1):
        for y in (0, 1):
            box(x * (w / 2 - 0.2), y * (h - 0.5), d / 2 - 0.2, 0.5, 0.5, 0.5, "corner", 0.14, 2)

def cab(w, h, d, cones, open_=False, y=0):
    with at(0, y, 0):
        case(w, h, d)
        z = d / 2 - 0.22
        box(0, 0.3, z - 0.1, w - 0.6, h - 0.6, 0.1, "black" if open_ else "cloth", 0, uv=lambda p: (p.x * 1.6, p.y * 1.6))
        loop = [(-w / 2 + 0.42, 0.42, z + 0.03), (w / 2 - 0.42, 0.42, z + 0.03), (w / 2 - 0.42, h - 0.42, z + 0.03), (-w / 2 + 0.42, h - 0.42, z + 0.03)]
        for p, q in zip(loop, loop[1:] + loop[:1]):
            tube([p, q], 0.06, "gold", 6)
        for cx, cy, r in cones:
            with at(cx, cy, z, pitch=90):
                if open_:
                    lathe([(r, 0), (r, 0.1), (r * 0.93, 0.13), (r * 0.9, 0.02), (r * 0.84, 0.09), (r * 0.78, 0.0), (r * 0.36, -0.06), (r * 0.33, 0.07), (r * 0.2, 0.13), (0, 0.15)], "cone", 32)
                    lathe([(r * 1.0, 0.02), (r * 1.06, 0.02), (r * 1.06, 0.1), (r * 1.0, 0.13), (r * 1.0, 0.02)], "steel", 32, closed=False)
                else:
                    lathe([(0, 0.006), (r, 0.006), (r, -0.05), (0, -0.05)], "cloth_dark", 32, uv=lambda p: (p.x * 1.6, p.z * 1.6))
        for s in (-1, 1):
            box(s * w / 2, h * 0.55, 0, 0.12, 0.5, 1.5, "black", 0.05, 1)

def head(w, y=0, d=2.7, knobs=8):
    with at(0, y, 0):
        for x in (-1, 1):
            box(x * (w / 2 - 0.6), 0, 0, 0.5, 0.12, d - 0.6, "rubber", 0.03, 1)
        with at(0, 0.1, 0):
            h = 2.6
            case(w, h, d, lip=0.45)
            z = d / 2 - 0.3
            box(0, 1.45, z - 0.1, w - 0.6, 0.85, 0.1, "cloth", 0, uv=lambda p: (p.x * 1.6, p.y * 1.6))
            box(0, 0.32, z - 0.06, w - 0.7, 1.05, 0.14, "gold", 0.03, 1)
            for k in range(knobs):
                knob(-w / 2 + 1.0 + k * (w - 3.2) / (knobs - 1), 0.78, z + 0.08, 0.2, turn=random.randint(-120, 120))
            for k in (0, 1):
                box(w / 2 - 1.65 + k * 0.45, 0.62, z + 0.06, 0.2, 0.36, 0.16, "black", 0.04, 1)
            with at(w / 2 - 0.75, 0.8, z + 0.06, pitch=90):
                lathe([(0.2, 0), (0.2, 0.08), (0.16, 0.1)], "chrome", 16)
                lathe([(0.15, 0.08), (0.13, 0.2), (0, 0.24)], "led", 12)
            tube(smooth([(-1.1, h, 0), (-0.9, h + 0.28, 0), (0, h + 0.34, 0), (0.9, h + 0.28, 0), (1.1, h, 0)], 4), 0.13, "rubber", 8)

four = [(a, b, 1.5) for a in (-1.72, 1.72) for b in (2.1, 5.55)]
def stack(heads=True):
    cab(7.7, 7.7, 3.6, four)
    if heads:
        head(7.5, 7.7)
def bass():
    cab(6.4, 11, 4, [(a, 1.75 + k * 2.5, 1.18) for a in (-1.45, 1.45) for k in range(4)], True)
    head(6.3, 11, knobs=6)
def two(y=0):
    cab(7, 4.6, 3, [(a, 2.3, 1.45) for a in (-1.65, 1.65)], y=y)
def combo(y=0):
    with at(0, y, 0):
        cab(5.6, 3.7, 2.8, [(0, 1.85, 1.35)])
        with at(0, 3.55, 0):
            box(0, 0, 0, 5.6, 1.3, 2.8, "tolex", 0.16, 3)
            box(0, 0.25, 1.38, 5.0, 0.8, 0.1, "gold", 0.03, 1)
            for k in range(6):
                knob(-2 + k * 0.6, 0.65, 1.43, 0.17, turn=random.randint(-120, 120))
            with at(2.1, 0.65, 1.42, pitch=90):
                lathe([(0.15, 0), (0.13, 0.14), (0, 0.18)], "led", 12)
            tube(smooth([(-0.9, 1.3, 0), (-0.7, 1.55, 0), (0.7, 1.55, 0), (0.9, 1.3, 0)], 4), 0.11, "rubber", 8)

# --- guitars ---
ROUND = [(0, 0), (1.1, .1), (1.62, .9), (1.45, 1.9), (1.12, 2.5), (1.22, 3.1), (1.42, 3.72), (1.2, 4.05), (.8, 3.75), (.42, 3.35), (-.42, 3.35), (-.65, 3.8), (-1.0, 4.4), (-1.38, 4.45), (-1.42, 3.6), (-1.15, 2.6), (-1.5, 1.8), (-1.6, .85), (-1.05, .1)]
SINGLE = [(0, 0), (1.2, .15), (1.68, 1.0), (1.38, 2.0), (1.12, 2.6), (1.28, 3.15), (1.4, 3.7), (1.05, 3.68), (.72, 3.3), (.35, 3.1), (-.35, 3.75), (-.8, 4.0), (-1.25, 3.6), (-1.15, 2.7), (-1.38, 2.0), (-1.68, 1.0), (-1.2, .15)]
def guitar(paint, shape=ROUND, scale=6.5, strings=6, guard="white"):
    with at(0, 0.95, 0.75, pitch=-12):
        outline = [(p.x, p.y) for p in smooth([(x, y, 0) for x, y in shape], 5, True)]
        plate(outline, 0.42, paint, 0.09, 3)
        if guard:   # the plate under the strings
            plate([(p.x, p.y) for p in smooth([(0.1, 0.9, 0), (1.0, 0.7, 0), (1.15, 1.5, 0), (0.85, 2.4, 0), (0.95, 3.2, 0), (0.45, 3.1, 0), (-0.45, 3.1, 0), (-0.85, 3.0, 0), (-0.7, 2.2, 0)], 4, True)], 0.03, guard, 0, z=0.42)
        nut_y = 1.15 + scale
        plate([(-0.29, 2.9), (0.29, 2.9), (0.21, nut_y), (-0.21, nut_y)], 0.26, "maple", 0.08, 2, z=0.24)
        plate([(-0.28, 2.7), (0.28, 2.7), (0.205, nut_y), (-0.205, nut_y)], 0.05, "rosewood", 0.01, 1, z=0.5)
        for k in range(1, 20):
            y = nut_y - scale * (1 - 2 ** (-k / 12))
            box(0, y - 0.012, 0.555, 0.44 + 0.006 * k, 0.024, 0.02, "chrome", 0)
            if k in (3, 5, 7, 9, 12, 15, 17):
                with at(0, y + 0.1, 0.55, pitch=90):
                    lathe([(0, 0.004), (0.05, 0.004), (0.05, -0.02), (0, -0.02)], "white", 10)
        box(0, nut_y, 0.5, 0.42, 0.06, 0.1, "white", 0)
        long = 1.5 if strings == 6 else 1.7
        plate([(p.x, p.y) for p in smooth([(-0.22, nut_y, 0), (-0.36, nut_y + 0.35, 0), (-0.38, nut_y + long * 0.8, 0), (-0.15, nut_y + long, 0), (0.25, nut_y + long * 0.95, 0), (0.42, nut_y + long * 0.6, 0), (0.3, nut_y + 0.25, 0), (0.22, nut_y, 0)], 4, True)], 0.17, "maple" if shape is ROUND else paint, 0.04, 1, z=0.3)
        for k in range(strings):
            y = nut_y + 0.3 + (long - 0.55) * (k if strings < 6 else k % 3 if shape is SINGLE else k) / (strings - 1 if strings < 6 or shape is ROUND else 2)
            s = 1 if shape is SINGLE and k > 2 else -1
            with at(s * 0.24, y, 0.47, pitch=90):
                lathe([(0.055, 0), (0.05, 0.14), (0, 0.15)], "chrome", 8)
            box(s * 0.52, y - 0.07, 0.38, 0.16, 0.14, 0.08, "chrome", 0.03, 1)
            x = (k / (strings - 1) - 0.5)
            tube([(x * 0.5, 1.0, 0.64), (x * 0.34, nut_y + 0.03, 0.62), (s * 0.24, y, 0.55)], 0.011, "chrome", 4)
        box(0, 0.85, 0.42, 0.85, 0.34, 0.2, "chrome", 0.05, 1)
        for y in ((1.5, 2.05, 2.6) if shape is ROUND else (1.55, 2.5)):
            box(0, y - 0.12, 0.43, 0.8, 0.22 if shape is ROUND else 0.38, 0.13, "black" if guard == "white" else "chrome", 0.04, 1)
        for x, y in ((0.85, 1.35), (0.98, 0.95), (1.05, 0.55)):
            knob(x, y, 0.44, 0.1, "black" if guard != "white" else "white")
    for s in (-1, 1):   # its stand
        tube([(s * 0.75, 1.0, 1.35), (s * 0.75, 0.95, 0.5), (s * 0.35, 1.2, 0.0), (0, 4.6, -0.5)], 0.07, "black", 8)
        tube([(s * 0.35, 1.3, 0.0), (s * 1.3, 0.05, 1.2)], 0.07, "black", 8)
    tube([(0, 4.6, -0.5), (0, 0.05, -2.0)], 0.07, "black", 8)
    tube([(-0.35, 5.4, -0.55), (0.35, 5.4, -0.55)], 0.07, "black", 8)
    tube([(0, 4.5, -0.5), (0, 5.4, -0.55)], 0.06, "black", 8)

place("Back")
with at(-8, 0, -26.5):
    stack(False)
    with at(0, 7.7, 0):
        stack()
with at(-19, 0, -26.6):
    bass()
with at(1.5, 0, -27):
    combo()
place("Left")
for z, what in ((-16, bass), (-8.5, stack), (-2.7, lambda: guitar("blue")), (3.2, two), (8.8, lambda: guitar("sunburst", SINGLE, 6.2, guard=None)), (14.5, combo), (24, lambda: (two(), two(4.6)))):
    with at(LEFT + 2.9, 0, z, yaw=90):
        what()
place("Right")
for z, what in ((-23, stack), (-16.7, lambda: guitar("cream", SINGLE, 6.2, guard=None)), (-10.5, lambda: (two(), combo(4.6))), (-4.6, lambda: guitar("red", ROUND, 8.2, 4)), (1.7, bass), (10.5, combo)):
    with at(RIGHT - 2.3, 0, z, yaw=-90):
        what()
place("Middle")
for x, z, what in ((-24.5, -5, lambda: guitar("orange_paint")), (-20, -5.5, lambda: guitar("green", ROUND, 8.2, 4)), (-15.5, -5, lambda: guitar("white_paint", SINGLE, 6.2, guard="black"))):
    with at(x, 0.06, z):
        what()

# the keyboard, on its crossed stand
with at(-19, 7, 5.5):
    box(0, 0, 0, 13, 0.55, 3.6, "red", 0.14, 3)
    box(0, 0.5, -1.05, 13, 0.55, 1.5, "red", 0.14, 3)
    box(0, 1.03, -1.05, 12.2, 0.05, 1.1, "black", 0.02, 1)
    box(0, 1.07, -1.05, 2.6, 0.03, 0.7, "screen", 0)
    for k in range(7):
        for s in (-1, 1):
            knob(s * (2.2 + k * 0.55), 1.07, -1.05, 0.13, "white" if k < 3 else "black", random.randint(-120, 120), False)
    for k in range(33):
        box(-5.78 + k * 0.361, 0.5, 0.72, 0.335, 0.2, 1.95, "white", 0.03, 1)
        if k % 7 not in (2, 6) and k < 32:
            box(-5.6 + k * 0.361, 0.62, 0.36, 0.2, 0.22, 1.2, "black", 0.04, 1)
    for s in (-1, 1):
        for z in (-1.2, 1.2):
            tube([(-4.5 * s, -6.85, z * 0.92 + 0.08 * s), (4.5 * s, -0.05, z * 0.92 + 0.08 * s)], 0.15, "black")
        tube([(4.5 * s, -0.08, -1.7), (4.5 * s, -0.08, 1.7)], 0.16, "black")
        tube([(4.5 * s, -6.85, -1.9), (4.5 * s, -6.85, 1.9)], 0.16, "black")
    with at(0, -3.45, 0, pitch=90):
        lathe([(0.4, -1.3), (0.4, 1.3)], "black", 16)
# the microphone
stand(-12.6, 2, 12.6, 0.2, 1.9)
tube([(-11.6, 11.9, 2), (-15.4, 14.6, 2)], 0.07, "chrome")
box(-12.6, 12.35, 2, 0.45, 0.5, 0.45, "black", 0.12)
with along((-15.2, 14.45, 2), (-1, -0.25, 0)):
    lathe([(0.1, -0.4), (0.15, 0), (0.24, 1.1), (0.27, 1.2)], "black", 20)
    lathe([(0.27, 1.2), (0.4, 1.32), (0.43, 1.55), (0.33, 1.85), (0, 2.0)], "steel", 20)
cable([(-14.9, 14.3, 2), (-14, 13.2, 2.1), (-12.8, 11.5, 2.2), (-12.75, 6, 2.15), (-12.8, 1.2, 2.2), (-12.3, 0.1, 4), (-9.5, 0.07, 3), (-8.5, 0.07, -8), (-12, 0.07, -15.5), (-13, 0.07, -18), (-13.2, UNDER, -18.7), (-13.5, UNDER, -20.6), (-13.8, UNDER, -22.4), (-14, 0.07, -23), (-14.3, 0.07, -26), (-15.3, 1.5, -27.5)])

# --- the pedals ---
place("Pedals")
def pedal(i):
    u, v = i % 4 / 4, 1 - i // 4 / 3
    plain = lambda p: (u + 0.02, v - 0.325)
    bm = bmesh.new()   # the body, seen from the side
    outline = [(-0.725, 0.04), (-0.725, 0.5), (-0.02, 0.44), (0.02, 0.36), (0.7, 0.22), (0.725, 0.04)]
    ends = [[bm.verts.new((s * 0.41, y, z)) for z, y in outline] for s in (-1, 1)]
    for k in range(len(outline)):
        j = (k + 1) % len(outline)
        bm.faces.new((ends[0][k], ends[0][j], ends[1][j], ends[1][k]))
    for end in ends:
        bm.faces.new(end)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=0.03, segments=2, profile=0.5, affect="EDGES")
    give(bm, "pedals", plain)
    sheet([(-0.38, 0.5, -0.7), (0.38, 0.5, -0.7), (0.38, 0.4435, -0.03), (-0.38, 0.4435, -0.03)], "pedals", (0, 1, 0), [(u + 0.006, v - 0.006), (u + 0.244, v - 0.006), (u + 0.244, v - 0.29), (u + 0.006, v - 0.29)])
    with at(0, 0.38, 0.35, pitch=14):
        box(0, 0, 0, 0.8, 0.13, 0.7, "pedals", 0.04, 2, plain)
        box(0, 0.12, 0.02, 0.66, 0.05, 0.56, "rubber", 0.03, 1)
        for k in range(6):
            box(0, 0.165, -0.19 + k * 0.085, 0.58, 0.018, 0.04, "rubber", 0)
    for k in range(3):
        with at((k - 1) * 0.235 - 0.008, 0.475, -0.48, pitch=5):
            knob(0, 0, 0, 0.085, turn=random.randint(-120, 120), front=False)
    with at(0, 0.475, -0.36):
        lathe([(0.03, 0), (0.025, 0.03), (0, 0.035)], "led", 10)
    box(0, 0, 0, 0.78, 0.05, 1.4, "rubber", 0)
    for s in (-1, 1):
        with along((s * 0.41, 0.27, -0.45), (s, 0, 0)):
            lathe([(0.075, 0), (0.075, 0.05), (0.06, 0.05), (0.06, 0.2), (0, 0.2)], "chrome", 10)
FIRST, GAP_ = -23.6, 1.28
for i in range(12):
    with at(FIRST + i * GAP_, 0, 17.1):
        pedal(i)
        if i:
            tube(smooth([(-0.55, 0.27, -0.45), (-0.64, 0.3, -0.6), (-0.64, 0.42, -0.85), (-0.64, 0.3, -0.6 - 0.02), (-0.73, 0.27, -0.45)][:1] + [(-0.6, 0.33, -0.62), (-0.64, 0.4, -0.72), (-0.68, 0.33, -0.62), (-0.73, 0.27, -0.45)], 4), 0.035, "rubber", 6)
last = FIRST + 11 * GAP_
cable([(last + 0.55, 0.27, 16.65), (last + 1.4, 0.1, 16.4), (-6.5, 0.07, 14), (-5, 0.07, 7), (-7.5, 0.07, -2), (-9.5, 0.07, -10), (-5.5, 0.07, -14), (-4, 0.07, -15.8), (-3.8, UNDER, -16.5), (-3.6, UNDER, -18.3), (-3.4, UNDER, -20.2), (-3.2, 0.07, -21), (-2.8, 0.07, -24), (-3.2, 0.07, -27.5), (-4.3, 1.5, -28.4)])
cable([(FIRST - 0.55, 0.27, 16.65), (-25.4, 0.07, 16.2), (-26.5, 0.07, 12), (-24, 0.07, 6), (-26.2, 0.07, 0), (-25.2, 0.3, -3.3), (-24.2, 1.6, -3.9)])

# --- at the front, behind the start: flight cases and a coil of cable ---
place("Cases")
def flight(w, h, d, paint):
    box(0, 0.45, 0, w, h, d, paint, 0.05, 1)
    for x in (-1, 1):
        for z in (-1, 1):
            box(x * (w / 2 - 0.05), 0.45, z * (d / 2 - 0.05), 0.24, h, 0.24, "steel", 0.03, 1)
            with at(x * (w / 2 - 0.5), 0, z * (d / 2 - 0.5)):
                lathe([(0.12, 0.3), (0.3, 0.38), (0.3, 0.45)], "steel", 12)
                with along((-0.1, 0.24, 0), (1, 0, 0)):
                    lathe([(0, 0), (0.22, 0), (0.22, 0.2), (0, 0.2)], "rubber", 14)
            for y in (0.4, 0.45 + h - 0.4):
                box(x * (w / 2 - 0.15), y, z * (d / 2 - 0.15), 0.5, 0.45, 0.5, "steel", 0.1, 1)
    for y in (0.4, 0.45 + h * 0.72, h + 0.33):
        for z in (-1, 1):
            box(0, y, z * d / 2, w, 0.16, 0.1, "steel", 0, 1)
        for x in (-1, 1):
            box(x * w / 2, y, 0, 0.1, 0.16, d, "steel", 0, 1)
    for x in (-0.28, 0.28):
        box(x * w, 0.45 + h * 0.72 - 0.35, d / 2 + 0.04, 0.8, 0.9, 0.1, "chrome", 0.04, 1)
for x, z, yaw, size in ((33.5, 48, -84, (9, 6.5, 5.5, "black")), (34, 36, -95, (7, 5, 5, "navy")), (-32, 52, 82, (10, 5.5, 5.5, "black")), (-33, 39, 94, (6, 8, 5, "navy"))):
    with at(x, 0, z, yaw=yaw):
        flight(*size)
for k in range(5):
    with at(-26 + k * 0.1, 0, 44 - k * 0.13, yaw=40 * k):
        tube([(1.5 * math.cos(t) * (1 + 0.04 * k), 0.09 + k * 0.15, 1.35 * math.sin(t)) for t in (math.tau * j / 30 for j in range(31))], 0.09, "rubber", 6)

# --- the posters ---
place("Posters")
def poster(x, y, z, yaw, i, big=1.0):
    with at(x, y, z, yaw=yaw):
        w, h = 6.6 * big, 9.4 * big
        box(0, -h / 2 - 0.12, 0.08, w + 0.24, h + 0.24, 0.16, "black", 0.03, 1)
        u, v = i % 3 / 3, 1 - i // 3 / 2
        sheet(corners(-w / 2, w / 2, -h / 2, h / 2, 0.175), "posters", (0, 0, 1), [(u + 0.001, v - 0.499), (u + 0.3323, v - 0.499), (u + 0.3323, v - 0.001), (u + 0.001, v - 0.001)])
GRAVEL, TOAST, VOLT, KETTLES, COMETS = range(5)
for x, y, i in ((6.2, 18.5, GRAVEL), (-14, 24, TOAST), (-1.4, 24.5, VOLT), (-0.9, 12.2, COMETS), (-36.2, 31, KETTLES)):
    poster(x, y, BACK, 0, i)
for z, y, i in ((-14, 21.5, KETTLES), (-4.5, 18, COMETS), (4.5, 18, GRAVEL), (13.5, 18, TOAST), (24, 20, VOLT)):
    poster(LEFT + 0.5, y, z, 90, i)
for z, y, i in ((-23.5, 19, COMETS), (-14.5, 19, VOLT), (-5.5, 19, TOAST), (3.5, 21, KETTLES), (12.5, 19, GRAVEL)):
    poster(RIGHT, y, z, -90, i)
poster(4, 17, FRONT, 180, KETTLES, 1.3)

os.makedirs(OUT, exist_ok=True)
turn = Matrix(((0.1, 0, 0, 0), (0, 0, -0.1, 0), (0, 0.1, 0, 0), (0, 0, 0, 1)))
for (where, mat), bm in parts.items():
    bm.transform(turn)
    if where in ("WallBack", "ControlRoom"):
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    alone = where in ("Floor", "Ceiling", "WallBack", "WallFront", "WallRight", "WallLeft", "Rug", "RugGuitars", "Slats", "Skirting", "CrashCymbal")
    me = bpy.data.meshes.new(where)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(bpy.data.materials.get(mat) or bpy.data.materials.new(mat))
    me.shade_smooth()
    me.set_sharp_from_angle(angle=math.radians(35))
    ob = bpy.data.objects.new(where if alone else where + "_" + mat, me)
    if where.startswith("Crash"):
        ob.location = Vector((CRASH[0], -CRASH[2], CRASH[1])) / 10
    scene.collection.objects.link(ob)
out = os.path.join(OUT, "recording_studio.glb")
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_apply=True, export_materials="EXPORT", export_image_format="NONE")
for ob in sorted(scene.objects, key=lambda o: -len(o.data.loop_triangles) or 0):
    ob.data.calc_loop_triangles()
print("exported", out, sum(len(o.data.loop_triangles) for o in scene.objects), "triangles in", len(scene.objects))
for ob in sorted(scene.objects, key=lambda o: -len(o.data.loop_triangles))[:14]:
    print("  ", ob.name, len(ob.data.loop_triangles))
