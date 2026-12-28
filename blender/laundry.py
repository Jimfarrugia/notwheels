"""Models the laundry: the room, washer, dryer, sink, pipes, the basket of washing and the lost socks.
Exports assets/laundry/laundry.glb and the floor's picture. Run: blender -b --factory-startup -P blender/laundry.py
Places and sizes are the game's: 1 unit = 10 cm, x to the right, y up, z towards the front wall. Materials are named here and defined in Godot.
The machines have to fit the track in scripts/laundry_layout.gd, which goes through the washer and close behind the others."""
import bmesh, bpy, math, os, random
import numpy as np
from mathutils import Euler, Matrix, Vector, noise

random.seed(5)
LEFT, RIGHT, BACK, FRONT, H = -24, 20.5, -14, 18.5, 24      # the walls and the ceiling
WINDOWS = ((LEFT, -12.5, -2), (LEFT, 3, 17.5), (RIGHT, -12.5, -3.5))   # which wall, and from z to z. Without the last, the machines keep all daylight from behind them
SILL, LINTEL, REVEAL = 9.5, 20.5, 1.4
WX, WY = -1.5, 4.1                                          # the middle of the washer's door, x and y
DOOR, DRUM = 3.32, 3.55                                     # the radius of its opening, and of the barrel
WIDE, TALL, DEEP = 7.9, 9.6, 7.9                            # the washer
BASKET = (-14.93, 8.8)
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "laundry")
os.makedirs(OUT, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


def place(x, y, z):
    return Vector((x, -z, y)) / 10


def add(name, bm, mat, sharp=35):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(bpy.data.materials.get(mat) or bpy.data.materials.new(mat))
    me.shade_smooth()
    if sharp:
        me.set_sharp_from_angle(angle=math.radians(sharp))
    ob = bpy.data.objects.new(name, me)
    scene.collection.objects.link(ob)
    return ob


def join(bm, one):
    me = bpy.data.meshes.new("part")
    one.to_mesh(me)
    one.free()
    bm.from_mesh(me)
    bpy.data.meshes.remove(me)


def flat_uv(bm):
    """One UV unit a metre, seen from whichever side each face is on."""
    uv = bm.loops.layers.uv.verify()
    for f in bm.faces:
        f.normal_update()
        a, b = [i for i in range(3) if i != max(range(3), key=lambda i: abs(f.normal[i]))]
        for corner in f.loops:
            corner[uv].uv = corner.vert.co[a], corner.vert.co[b]


def sheets(name, mat, facing, *quads):
    """Flat walls, welded where they meet so baked light has no seams, all facing one way."""
    bm = bmesh.new()
    facing = place(*facing).normalized()
    for corners in quads:
        f = bm.faces.new([bm.verts.new(place(*c)) for c in corners])
        f.normal_update()
        if f.normal.dot(facing) < 0:
            f.normal_flip()
    flat_uv(bm)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    return add(name, bm, mat)


def boxes(name, mat, *parts, bevel=0.05, segments=2):
    """Boxes in one mesh. Each is (x, y, z) of the middle of its foot, its size, and its turn in degrees if it has one."""
    bm = bmesh.new()
    bm.loops.layers.uv.new("UVMap")
    for at, size, *turn in parts:
        one = bmesh.new()
        one.loops.layers.uv.new("UVMap")
        bmesh.ops.create_cube(one, size=1)
        size = Vector((size[0], size[2], size[1])) / 10
        for v in one.verts:
            v.co = Vector((v.co.x * size.x, v.co.y * size.y, (v.co.z + 0.5) * size.z))
        if bevel:
            bmesh.ops.bevel(one, geom=one.edges[:], offset=min(bevel / 10, min(size) * 0.45), segments=segments, profile=0.5, affect="EDGES")
        flat_uv(one)
        x, y, z = turn[0] if turn else (0, 0, 0)
        one.transform(Matrix.Translation(place(*at)) @ Euler((math.radians(x), math.radians(-z), math.radians(y))).to_matrix().to_4x4())
        join(bm, one)
    return add(name, bm, mat)


def tubes(name, mat, *runs, sides=14):
    """Round bars through a list of points. Each run is (points, radius), or a radius for each point."""
    bm = bmesh.new()
    bm.loops.layers.uv.new("UVMap")
    for points, radius in runs:
        one = bmesh.new()
        layer = one.loops.layers.uv.new("UVMap")
        points = [place(*p) for p in points]
        n = len(points)
        radii = [radius] * n if isinstance(radius, (int, float)) else radius
        rings, along, side = [], 0.0, None
        for i, p in enumerate(points):
            way = (points[min(i + 1, n - 1)] - points[max(i - 1, 0)]).normalized()
            side = (side - way * side.dot(way) if side else way.cross(Vector((0, 0, 1)) if abs(way.z) < 0.9 else Vector((1, 0, 0)))).normalized()
            up = side.cross(way)
            rings.append([one.verts.new(p + (side * math.cos(a) + up * math.sin(a)) * radii[i] / 10) for a in (math.tau * k / sides for k in range(sides))])
        for i in range(n - 1):
            step = (points[i + 1] - points[i]).length
            for k in range(sides):
                f = one.faces.new((rings[i][k], rings[i][(k + 1) % sides], rings[i + 1][(k + 1) % sides], rings[i + 1][k]))
                for corner, (u, v) in zip(f.loops, ((along, k), (along, k + 1), (along + step, k + 1), (along + step, k))):
                    corner[layer].uv = u, v / sides * radii[i] * 0.63
            along += step
        one.faces.new(rings[0])
        one.faces.new(rings[-1])
        bmesh.ops.recalc_face_normals(one, faces=one.faces)
        join(bm, one)
    return add(name, bm, mat)


def curve(*points, steps=8):
    """A smooth line through these points."""
    p = [Vector(q) for q in points]
    p = [p[0] * 2 - p[1], *p, p[-1] * 2 - p[-2]]
    out = []
    for i in range(1, len(p) - 2):
        for k in range(steps):
            t = k / steps
            out.append(0.5 * (2 * p[i] + (p[i + 1] - p[i - 1]) * t + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * t * t + (3 * p[i] - p[i - 1] - 3 * p[i + 1] + p[i + 2]) * t ** 3))
    return [tuple(q) for q in out + [p[-2]]]


def turned(name, mat, at, profile, axis="z", around=96, closed=True, sharp=35):
    """Something round. The profile is (radius, how far along the axis) and goes all the way round the solid part when it's closed.
    Its picture runs once round for every metre of its edge, and along the profile."""
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    n = len(profile)
    size = max(r for r, _ in profile)
    rows = []
    for k in range(around):
        a = math.tau * k / around
        c, s = math.cos(a), math.sin(a)
        rows.append([bm.verts.new(place(*(((at[0] + r * c, at[1] + r * s, at[2] + d)) if axis == "z" else (at[0] + r * c, at[1] + d, at[2] + r * s)))) for r, d in profile])
    along = [0.0]
    for i in range(n):
        along.append(along[-1] + math.dist(profile[i], profile[(i + 1) % n]) / 10)
    turns = round(math.tau * size / 10 * 4) / 4
    for k in range(around):
        for i in range(n if closed else n - 1):
            j = (i + 1) % n
            corners = [rows[k][i], rows[(k + 1) % around][i], rows[(k + 1) % around][j], rows[k][j]]
            if profile[i][0] < 1e-6:
                corners.pop(1)
            elif profile[j][0] < 1e-6:
                corners.pop(3)
            f = bm.faces.new(corners)
            for corner in f.loops:
                far = corner.vert in (rows[(k + 1) % around][i], rows[(k + 1) % around][j])
                corner[uv].uv = (k + far) / around * turns, along[i + 1] if corner.vert in (rows[k][j], rows[(k + 1) % around][j]) else along[i]
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return add(name, bm, mat, sharp)


def upright(x0, x1, y0, y1, z):
    return (x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)


def lying(x0, x1, z0, z1, y):
    return (x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)


def across(z0, z1, y0, y1, x):
    return (x, y0, z0), (x, y0, z1), (x, y1, z1), (x, y1, z0)


# --- the room ---
sheets("Floor", "floor", (0, 1, 0), lying(LEFT, RIGHT, BACK, FRONT, 0))
sheets("Ceiling", "ceiling", (0, -1, 0), lying(LEFT, RIGHT, BACK, FRONT, H))
sheets("WallBack", "wall", (0, 0, 1), upright(LEFT, RIGHT, 0, H, BACK))
sheets("WallFront", "wall", (0, 0, -1), upright(LEFT, RIGHT, 0, H, FRONT))
ys = (0, SILL, LINTEL, H)
for name, wall in (("WallLeft", LEFT), ("WallRight", RIGHT)):
    holes = [(a, b) for x, a, b in WINDOWS if x == wall]
    zs = sorted({BACK, FRONT, *(z for hole in holes for z in hole)})
    sheets(name, "wall", (-wall, 0, 0), *[across(a, b, c, d, wall) for a, b in zip(zs, zs[1:]) for c, d in zip(ys, ys[1:]) if not ((a, b) in holes and c == SILL)])
for i, (wall, a, b) in enumerate(WINDOWS):
    out, middle, panes = math.copysign(1, wall), (a + b) / 2, round((b - a) / 5)
    x = wall + out * REVEAL / 2
    boxes(f"Reveal{i}", "trim", ((x, SILL, a - 0.05), (REVEAL, LINTEL - SILL, 0.1)), ((x, SILL, b + 0.05), (REVEAL, LINTEL - SILL, 0.1)), ((x, LINTEL, middle), (REVEAL, 0.1, b - a)), bevel=0)
    boxes(f"Sill{i}", "trim", ((x - out * 0.4, SILL - 0.35, middle), (REVEAL + 0.8, 0.35, b - a + 1)), bevel=0.1)
    x = wall + out * 0.95
    bars = [((x, SILL, a + 0.3), (0.55, LINTEL - SILL, 0.6)), ((x, SILL, b - 0.3), (0.55, LINTEL - SILL, 0.6)), *[((x, SILL, a + (b - a) * k / panes), (0.55, LINTEL - SILL, 0.6)) for k in range(1, panes)]]
    bars += [((x, y, middle), (0.55, 0.6, b - a)) for y in (SILL, LINTEL - 0.6)] + [((x, (SILL + LINTEL) / 2 - 0.15, middle), (0.35, 0.3, b - a))]
    boxes(f"Window{i}", "trim", *bars, bevel=0.06)
boxes("Skirting", "trim", ((-1.75, 0, BACK + 0.12), (RIGHT - LEFT, 1.1, 0.24)), ((-1.75, 0, FRONT - 0.12), (RIGHT - LEFT, 1.1, 0.24)),
      ((LEFT + 0.12, 0, 2.25), (0.24, 1.1, FRONT - BACK)), ((RIGHT - 0.12, 0, 2.25), (0.24, 1.1, FRONT - BACK)), bevel=0)   # a rounded foot is thinner than a light sample, which then lands under the floor and bakes as bright as the sky

TILED = 8.4                         # tiles up to here
sheets("TilesBack", "tiles", (0, 0, 1), upright(LEFT, RIGHT, 0, TILED, BACK + 0.08))
sheets("TilesFront", "tiles", (0, 0, -1), upright(LEFT, RIGHT, 0, TILED, FRONT - 0.08))
sheets("TilesLeft", "tiles", (1, 0, 0), across(BACK, FRONT, 0, TILED, LEFT + 0.08))
sheets("TilesRight", "tiles", (-1, 0, 0), across(BACK, FRONT, 0, TILED, RIGHT - 0.08))
boxes("TilesEdge", "trim", ((-1.75, TILED, BACK + 0.1), (RIGHT - LEFT, 0.3, 0.2)), ((-1.75, TILED, FRONT - 0.1), (RIGHT - LEFT, 0.3, 0.2)),
      ((LEFT + 0.1, TILED, 2.25), (0.2, 0.3, FRONT - BACK)), ((RIGHT - 0.1, TILED, 2.25), (0.2, 0.3, FRONT - BACK)), bevel=0.07)

# Solid outer blockers: they stop light leaking round the thin walls while it's baked. Only their shadows show
mx, mz, wx, wz = (LEFT + RIGHT) / 2, (BACK + FRONT) / 2, RIGHT - LEFT, FRONT - BACK
for n, (at, size) in {"Back": ((mx, -1, BACK - 1.1), (wx + 4, H + 3, 2)), "Front": ((mx, -1, FRONT + 1.1), (wx + 4, H + 3, 2)),
        "Top": ((mx, H + 0.1, mz), (wx + 6, 2, wz + 4)), "Under": ((mx, -3, mz), (wx + 6, 2.99, wz + 4))}.items():
    boxes("Blocker" + n, "trim", (at, size), bevel=0)

# The way in, shut, in the front wall
boxes("RoomDoor", "trim", ((10, 0, FRONT - 0.15), (8.4, 20, 0.3)), *[((10 + s * 1.95, y, FRONT - 0.3), (3.0, h, 0.16)) for s in (-1, 1) for y, h in ((1.8, 6.6), (10.2, 8))],
      ((5.4, 0, FRONT - 0.2), (0.8, 20.8, 0.5)), ((14.6, 0, FRONT - 0.2), (0.8, 20.8, 0.5)), ((10, 20, FRONT - 0.2), (10, 0.8, 0.5)), bevel=0.1)
turned("RoomDoorKnob", "chrome", (6.8, 10, FRONT - 0.3), [(0, -0.95), (0.25, -0.9), (0.36, -0.7), (0.3, -0.5), (0.12, -0.4), (0.12, -0.08), (0.42, -0.05), (0.42, 0), (0, 0)], closed=False, around=32)


# --- the washer, with its back panel off ---
def front_panel(name, x, wide, y0, y1, middle, radius, z, mat, around=96):
    """An upright rectangle with a round hole."""
    bm = bmesh.new()
    corners = [math.atan2(y - middle, dx) for dx in (-wide / 2, wide / 2) for y in (y0, y1)]
    angles = sorted({*(-math.pi + math.tau * k / around for k in range(around)), *corners})
    rings = [[], []]
    for a in angles:
        c, s = math.cos(a), math.sin(a)
        far = min((wide / 2 / abs(c) if abs(c) > 1e-9 else 1e9), ((y1 - middle) / s if s > 1e-9 else (y0 - middle) / s if s < -1e-9 else 1e9))
        for ring, r in zip(rings, (radius, far)):
            ring.append(bm.verts.new(place(x + r * c, middle + r * s, z)))
    for i in range(len(angles)):
        j = (i + 1) % len(angles)
        f = bm.faces.new((rings[0][i], rings[1][i], rings[1][j], rings[0][j]))
        f.normal_update()
        if f.normal.y > 0:
            f.normal_flip()
    flat_uv(bm)
    add(name, bm, mat)


half = WIDE / 2
boxes("WasherSides", "enamel", *[((WX + s * (half - 0.075), 0.35, -DEEP / 2), (0.15, TALL - 0.75, DEEP)) for s in (-1, 1)], bevel=0.06)
boxes("WasherTop", "enamel", ((WX, TALL - 0.42, -DEEP / 2 + 0.05), (WIDE + 0.1, 0.42, DEEP + 0.3)), bevel=0.18, segments=4)
front_panel("WasherFront", WX, WIDE - 0.02, 0.35, 8.15, WY, 3.5, 0, "enamel")
boxes("WasherFeet", "rubber", *[((WX + s * (half - 0.7), 0, z), (0.8, 0.36, 0.8)) for s in (-1, 1) for z in (-0.8, -DEEP + 0.8)], bevel=0.08)
boxes("WasherRails", "steel", ((WX, 0.35, -DEEP + 0.15), (WIDE - 0.3, 0.7, 0.2)), ((WX, TALL - 1.2, -DEEP + 0.15), (WIDE - 0.3, 0.75, 0.2)), bevel=0.04)   # what the back panel was screwed to
turned("WasherSeal", "rubber", (WX, WY, 0), [(3.52, 0.05), (3.46, 0.16), (3.38, 0.16), (DOOR, 0.05), (DOOR, -0.3), (3.4, -0.36), (3.4, -0.44), (3.35, -0.5), (3.4, -0.62), (DRUM + 0.02, -0.7), (3.6, -0.1)])
turned("WasherRing", "chrome", (WX, WY, 0), [(3.52, -0.05), (3.52, 0.1), (3.58, 0.17), (3.68, 0.17), (3.76, 0.08), (3.76, -0.05)])
drum = [(DRUM, -0.7)]
for z in (-2.2, -3.8, -5.4):   # pressed rings
    drum += [(DRUM, z + 0.2), (DRUM - 0.05, z + 0.1), (DRUM - 0.05, z - 0.1), (DRUM, z - 0.2)]
turned("WasherDrum", "drum", (WX, WY, 0), [*drum, (DRUM, -6.7), (DRUM + 0.04, -6.8)], closed=False, around=128)
bpy.data.objects["WasherDrum"].data.flip_normals()   # inwards. Light is only baked on the front of a sheet
turned("WasherTub", "tub", (WX, WY, 0), [(DRUM + 0.04, -6.8), (DRUM + 0.16, -6.8), (DRUM + 0.16, -0.6), (DRUM + 0.04, -0.6)])
paddles = []
for k in range(3):   # what tumbles the washing. Low, to stay clear of the track
    a = math.tau * k / 3 + 0.55
    paddles.append(((WX + (DRUM - 0.1) * math.cos(a), WY + (DRUM - 0.1) * math.sin(a), -3.75), (0.7, 0.26, 5.4), (0, 0, 0), a))
bm = bmesh.new()
bm.loops.layers.uv.new("UVMap")
for at, size, _, a in paddles:
    one = bmesh.new()
    one.loops.layers.uv.new("UVMap")
    bmesh.ops.create_cube(one, size=1)
    for v in one.verts:   # across, along the barrel, and inwards, where it's narrower
        v.co = Vector((v.co.x * size[0] * (0.5 if v.co.z > 0 else 1), v.co.y * size[2], v.co.z * size[1])) / 10
    bmesh.ops.bevel(one, geom=one.edges[:], offset=0.008, segments=3, profile=0.5, affect="EDGES")
    flat_uv(one)
    inwards = Vector((-math.cos(a), 0, -math.sin(a)))
    one.transform(Matrix.Translation(place(*at)) @ Matrix((Vector((0, 1, 0)).cross(inwards), (0, 1, 0), inwards)).transposed().to_4x4())
    join(bm, one)
add("WasherPaddles", bm, "tub")


def controls(name, x, wide, z, dial):
    """A dark strip along the top of the front, with a dial, buttons and a display."""
    boxes(name + "Strip", "gloss", ((x, 8.17, z - 0.05), (wide - 0.04, 1.0, 0.24)), bevel=0.07, segments=3)
    turned(name + "Dial", "chrome", (x + dial, 8.67, z + 0.06), [(0, 0.42), (0.27, 0.42), (0.33, 0.36), (0.36, 0.06), (0.42, 0.02), (0.42, 0)], closed=False, around=40)
    boxes(name + "Buttons", "chrome", *[((x + dial + d, 8.55, z + 0.1), (0.24, 0.24, 0.1)) for d in (0.95, 1.4, 1.85)], bevel=0.05)
    boxes(name + "Display", "display", ((x + dial - 1.6, 8.4, z + 0.075), (1.4, 0.55, 0.02)), bevel=0)


controls("Washer", WX, WIDE, 0, 0.9)
boxes("WasherDrawer", "enamel", ((WX - 2.65, 8.27, 0.08), (2.2, 0.8, 0.14)), bevel=0.06)

# Its door, folded right back against the dryer
DX = 6.6
turned("DoorRing", "chrome", (DX - 0.35, WY, 0.35), [(2.45, 0.1), (2.45, 0.55), (2.55, 0.66), (3.0, 0.72), (3.3, 0.6), (3.42, 0.35), (3.42, 0.1), (3.3, 0), (2.6, 0)])
turned("DoorGlass", "glass", (DX - 0.35, WY, 0.35), [(2.46, 0.4), (2.4, 0.9), (2.1, 1.25), (1.5, 1.42), (0.8, 1.48), (0, 1.5)], closed=False, sharp=0)
boxes("DoorHinge", "chrome", ((2.55, WY - 1.0, 0.2), (0.5, 0.7, 0.5)), ((2.55, WY + 0.4, 0.2), (0.5, 0.7, 0.5)), bevel=0.08)

# --- the dryer ---
WIDE_D, DEEP_D = 7.7, 7.6
boxes("DryerBody", "enamel", ((DX, 0.35, -DEEP_D / 2), (WIDE_D, TALL - 0.75, DEEP_D)), bevel=0.12, segments=3)
boxes("DryerTop", "enamel", ((DX, TALL - 0.42, -DEEP_D / 2 + 0.05), (WIDE_D + 0.1, 0.42, DEEP_D + 0.3)), bevel=0.18, segments=4)
boxes("DryerFeet", "rubber", *[((DX + s * 3.1, 0, z), (0.8, 0.36, 0.8)) for s in (-1, 1) for z in (-0.8, -DEEP_D + 0.8)], bevel=0.08)
boxes("DryerBack", "steel", ((DX, 0.9, -DEEP_D - 0.02), (WIDE_D - 0.8, TALL - 2.2, 0.08)), bevel=0.03)
controls("Dryer", DX, WIDE_D, 0, 0.8)
ribs = curve((DX + 1.6, 6.6, -DEEP_D), (DX + 1.6, 6.7, -DEEP_D - 1.4), (DX + 1.7, 7.6, -DEEP_D - 3.0), (DX + 1.7, 9.0, -DEEP_D - 4.4), (DX + 1.7, 10.0, BACK + 0.1), steps=40)
tubes("DryerHose", "foil", (ribs, [0.62 + 0.07 * (i % 4 in (1, 2)) for i in range(len(ribs))]), sides=24)

# --- the sink ---
SX, SW, SF, SB = 13.05, 4.9, -0.7, -7.8     # its middle, width, front and back
mid, deep = (SF + SB) / 2, SF - SB
boxes("SinkCabinet", "cabinet", *[((SX + s * (SW / 2 - 0.1), 0.9, mid), (0.2, 6.95, deep)) for s in (-1, 1)], *[((SX, 0.9, z), (SW, 6.95, 0.2)) for z in (SF - 0.1, SB + 0.1)], bevel=0.05)
boxes("SinkPlinth", "rubber", ((SX, 0, mid - 0.2), (SW - 0.3, 0.92, deep - 0.6)), bevel=0)
boxes("SinkDoors", "cabinet", *[((SX + s * (SW / 4 - 0.02), 1.05, SF + 0.09), (SW / 2 - 0.14, 6.55, 0.18)) for s in (-1, 1)], bevel=0.06)
boxes("SinkPanels", "cabinet", *[((SX + s * (SW / 4 - 0.02), 1.75, SF + 0.19), (SW / 2 - 1.0, 5.15, 0.06)) for s in (-1, 1)], bevel=0.05)
tubes("SinkHandles", "chrome", *[(curve((SX + s * 0.32, 6.4, SF + 0.15), (SX + s * 0.32, 6.3, SF + 0.5), (SX + s * 0.32, 5.2, SF + 0.5), (SX + s * 0.32, 5.1, SF + 0.15)), 0.07) for s in (-1, 1)])
x0, x1, z0, z1, top, rim = SX - SW / 2 - 0.12, SX + SW / 2 + 0.12, SB, SF + 0.3, 8.5, 0.42
bx0, bx1, bz0, bz1, low = x0 + rim, x1 - rim, z0 + 1.5, z1 - rim, 5.4
bm = bmesh.new()   # the basin and its rim in one piece, rounded off everywhere
outer = [bm.verts.new(place(x, y, z)) for y in (7.8, top) for x, z in ((x0, z0), (x1, z0), (x1, z1), (x0, z1))]
inner = [bm.verts.new(place(x + dx * d, y, z + dz * d)) for y, d in ((top, 0), (low, 0.35)) for x, z, dx, dz in ((bx0, bz0, 1, 1), (bx1, bz0, -1, 1), (bx1, bz1, -1, -1), (bx0, bz1, 1, -1))]
for k in range(4):
    j = (k + 1) % 4
    bm.faces.new((outer[k], outer[j], outer[4 + j], outer[4 + k]))
    bm.faces.new((outer[4 + k], outer[4 + j], inner[j], inner[k]))
    bm.faces.new((inner[k], inner[j], inner[4 + j], inner[4 + k]))
bm.faces.new(inner[4:])
bm.faces.new(outer[:4])
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
bmesh.ops.bevel(bm, geom=bm.edges[:], offset=0.016, segments=4, profile=0.5, affect="EDGES")
flat_uv(bm)
add("SinkBasin", bm, "ceramic")
tap = (SX, top, z0 + 0.75)
tubes("Tap", "chrome", (curve((tap[0], top, tap[2]), (tap[0], top + 2.2, tap[2]), (tap[0], top + 3.0, tap[2] + 0.5), (tap[0], top + 2.9, tap[2] + 1.5), (tap[0], top + 2.2, tap[2] + 1.9)), 0.17), (((tap[0], top, tap[2]), (tap[0], top + 0.35, tap[2])), 0.34),
      *[(((SX + s * 1.1, top, tap[2]), (SX + s * 1.1, top + 0.55, tap[2])), 0.2) for s in (-1, 1)], *[(((SX + s * 1.1 - 0.4, top + 0.55, tap[2]), (SX + s * 1.1 + 0.4, top + 0.55, tap[2])), 0.12) for s in (-1, 1)], sides=20)
turned("Drain", "chrome", (SX, low + 0.03, (bz0 + bz1) / 2), [(0, -0.02), (0.22, -0.02), (0.26, 0.04), (0.4, 0.02)], axis="y", closed=False, around=32)

# --- behind the machines ---
PIPE = BACK + 0.55
tubes("Pipes", "pipe", (((-6.4, 0, PIPE), (-6.4, 13, PIPE)), 0.3), (curve((-6.4, 2.3, PIPE), (-6.0, 1.75, PIPE), (-5, 1.7, PIPE), (12, 1.7, PIPE), (13, 1.8, PIPE), (13.4, 2.6, PIPE), (13.4, 9, PIPE), steps=6), 0.22), sides=16)
tubes("PipeJoints", "pipe", (((-6.4, 12.2, PIPE), (-6.4, 13.1, PIPE)), 0.4), (((-6.4, 2.0, PIPE), (-6.4, 3.0, PIPE)), 0.38), *[(((x, 1.7, PIPE), (x + 0.6, 1.7, PIPE)), 0.29) for x in (-3, 3.6, 9.8)], sides=16)
copper = []
for x in (-3.2, -1.9):
    copper += [(((x, 11.2, PIPE), (x, H, PIPE)), 0.14)]
tubes("Copper", "copper", *copper)
tubes("Taps", "chrome", *[(((x, 10.6, PIPE), (x, 11.4, PIPE)), 0.24) for x in (-3.2, -1.9)], *[(((x, 11, PIPE), (x, 11, PIPE + 0.7)), 0.12) for x in (-3.2, -1.9)])
for name, mat, x in (("HandleHot", "red", -3.2), ("HandleCold", "blue", -1.9)):
    turned(name, mat, (x, 11, PIPE + 0.7), [(0, 0.12), (0.3, 0.12), (0.4, 0.06), (0.4, -0.02), (0.3, -0.06), (0, -0.06)], closed=False, around=24)
tubes("Hoses", "rubber", (curve((-3.2, 10.7, PIPE), (-3.2, 9.7, PIPE + 0.1), (-3.6, 8.3, PIPE + 1.6), (-3.8, 8.2, -9.6), (-3.8, 8.8, -DEEP + 0.1)), 0.15),
      (curve((-1.9, 10.7, PIPE), (-1.9, 9.6, PIPE + 0.1), (-2.2, 8.0, PIPE + 1.8), (-2.9, 8.0, -9.7), (-3.0, 8.8, -DEEP + 0.1)), 0.15),
      (curve((-5.2, 8.2, -DEEP + 0.1), (-5.5, 9.0, -9.0), (-6.1, 13.2, -11.5), (-6.4, 14.2, PIPE + 0.6), (-6.4, 13.6, PIPE), (-6.4, 12.6, PIPE)), 0.2))
boxes("Sockets", "trim", ((1.4, 11.2, BACK + 0.08), (1.6, 0.95, 0.16)), bevel=0.05)

# --- a shelf over the machines, and a rail to hang things from ---
boxes("Shelf", "wood", ((3.6, 15.2, BACK + 1.5), (21, 0.35, 3)), bevel=0.06)
boxes("Brackets", "steel", *[((x, 12.9, BACK + 0.12), (0.25, 2.3, 0.2)) for x in (-5.5, 3.6, 12.7)], *[((x, 14.95, BACK + 1.35), (0.25, 0.25, 2.6)) for x in (-5.5, 3.6, 12.7)],
      *[((x, 13.25, BACK + 0.2), (0.18, 2.75, 0.14), (-46, 0, 0)) for x in (-5.5, 3.6, 12.7)], bevel=0.04)


# --- washing ---
def rag(name, mat, wide, long, over, folds, seed, sheet=0.02):
    """A piece of cloth laid over whatever `over` says, which gives the height at any x and z. It creases where it's crowded together."""
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    n = 44
    grid = []
    for i in range(n + 1):
        for j in range(n + 1):
            u, v = i / n - 0.5, j / n - 0.5
            grid.append((bm.verts.new(over(u * wide, v * long, seed, folds)), (u * wide / 10, v * long / 10)))
    for i in range(n):
        for j in range(n):
            four = [grid[a * (n + 1) + b] for a, b in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))]
            f = bm.faces.new([c[0] for c in four])
            for corner, c in zip(f.loops, four):
                corner[uv].uv = c[1]
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if sum(f.normal.z for f in bm.faces) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return add(name, bm, mat, sharp=0)


def heap(x, z, tilt, turn, lift):
    """Over a mound in the basket, starting from a point on it."""
    def over(u, v, seed, folds):
        a = math.radians(turn)
        px, pz = x + u * math.cos(a) - v * math.sin(a), z + u * math.sin(a) + v * math.cos(a)
        far = math.hypot(px, pz)
        squeeze = 1 / (1 + (far / 3.6) ** 3) ** (1 / 3)          # what would hang over the rim is gathered up
        px, pz = px * squeeze, pz * squeeze
        at = Vector((u * 0.32, v * 0.32, seed * 7.3))
        crease = 1 - abs(noise.noise(at * 1.4)) * 2
        crease2 = 1 - abs(noise.noise(at * 3.1 + Vector((9, 4, 2)))) * 2
        high = 5.3 - (px * px + pz * pz) * 0.135 + lift + folds * (0.55 * crease + 0.25 * crease2) + tilt * u * 0.1
        return place(BASKET[0] + px + 0.25 * noise.noise(at * 2.2), high, BASKET[1] + pz + 0.25 * noise.noise(at * 2.2 + Vector((5, 5, 5))))
    return over


for i, (mat, wide, long, x, z, turn, lift) in enumerate((("terry", 7, 6.5, 0, 0, 10, -0.5), ("waffle", 5, 4.4, -1.3, 1.0, 40, 0.05), ("denim", 5, 3.4, 1.5, 0.9, -30, 0.1), ("gingham", 4.6, 4.6, 0.7, -1.4, 65, 0.15),
        ("linen", 4.2, 3.4, -1.2, -1.2, 20, 0.3), ("rose", 3.4, 3.2, 0.3, 0.5, 80, 0.5))):
    rag(f"Washing{i}", mat, wide, long, heap(x, z, random.uniform(-1, 1), turn, lift), 1.0, i + 1)

ribs = []   # the basket: hoops and staves, open between them
tall, r0, r1 = 4.0, 2.75, 3.35
for y, r in ((0.05, 0.16), (1.1, 0.1), (2.4, 0.1), (3.95, 0.2)):
    at = r0 + (r1 - r0) * y / tall
    ribs.append(([(BASKET[0] + at * math.cos(a), y + 0.05, BASKET[1] + at * math.sin(a)) for a in (math.tau * k / 48 for k in range(49))], r))
tubes("BasketHoops", "basket", *ribs, sides=10)
staves = []
for k in range(30):
    a = math.tau * k / 30
    staves.append(((BASKET[0] + (r0 + r1) / 2 * math.cos(a), 0.05, BASKET[1] + (r0 + r1) / 2 * math.sin(a)), (0.1, 4.0, 0.36), a))
bm = bmesh.new()
bm.loops.layers.uv.new("UVMap")
for (x, y, z), size, a in staves:
    one = bmesh.new()
    one.loops.layers.uv.new("UVMap")
    bmesh.ops.create_cube(one, size=1)
    for v in one.verts:
        high = v.co.z + 0.5
        r = r0 + (r1 - r0) * high + v.co.x * size[0]
        w = v.co.y * size[2]
        v.co = place(BASKET[0] + r * math.cos(a) - w * math.sin(a), y + high * size[1], BASKET[1] + r * math.sin(a) + w * math.cos(a))
    bmesh.ops.recalc_face_normals(one, faces=one.faces)
    flat_uv(one)
    join(bm, one)
add("BasketStaves", bm, "basket")
turned("BasketFloor", "basket", (*BASKET[:1], 0.1, BASKET[1]), [(0, 0.1), (r0, 0.1), (r0, 0), (0, 0)], axis="y", closed=False, around=48)


def sock(name, mat, x, z, turn, flip=1, y=0.0, size=1.0):
    """Lying flat on the floor, a little rumpled."""
    line = curve((0, 0, 0), (0.05, 0, 0.9), (0.0, 0, 1.7), (0.35, 0, 2.35), (1.1, 0, 2.55), (1.75, 0, 2.6), steps=8)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    rows, n = [], 14
    for i, (px, _, pz) in enumerate(line):
        t = i / (len(line) - 1)
        before, after = line[max(i - 1, 0)], line[min(i + 1, len(line) - 1)]
        way = Vector((after[0] - before[0], after[2] - before[2])).normalized()
        wide = (0.5 + 0.1 * math.exp(-((t - 0.62) / 0.12) ** 2)) * (1 if t < 0.86 else math.sqrt(max(0.02, 1 - ((t - 0.86) / 0.145) ** 2)))
        row = []
        for k in range(n):
            a = math.tau * k / n
            w, h = math.cos(a) * wide, 0.1 + 0.1 * math.sin(a)
            h *= 1 + 0.9 * noise.noise(Vector((px * 1.5, pz * 1.5, turn))) + (0.35 if t < 0.05 else 0)
            qx, qz = (px - way.y * w) * flip * size, (pz + way.x * w) * size
            c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
            row.append(bm.verts.new(place(x + qx * c - qz * s, y + max(0.005, h * size), z + qx * s + qz * c)))
        rows.append(row)
    for i in range(len(rows) - 1):
        for k in range(n):
            f = bm.faces.new((rows[i][k], rows[i][(k + 1) % n], rows[i + 1][(k + 1) % n], rows[i + 1][k]))
            for corner, (a, b) in zip(f.loops, ((i, k), (i, k + 1), (i + 1, k + 1), (i + 1, k))):
                corner[uv].uv = b / n * 0.24, a * 0.012
    bm.faces.new(rows[0])
    bm.faces.new(rows[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    add(name, bm, mat, sharp=60)


for i, (mat, x, z, turn, flip) in enumerate((("rose", -3.6, -11.6, 65, 1), ("stripes", 7.6, -8.6, 100, -1), ("stripes", -1.2, 10.2, 20, 1), ("terry", -7.5, 14.6, 150, 1), ("waffle", -20.6, -4.8, 60, -1), ("rose", -8.2, 0.4, 250, 1))):
    sock(f"Sock{i}", mat, x, z, turn, flip)

sock("SockInBarrel", "stripes", WX + 0.1, -4.6, 8, 1, WY - DRUM + 0.06, 0.8)   # there's always one left

# --- small things ---
def writing(name, text, mat, at, high):
    """Raised letters on the front of something. `at` is their middle."""
    font = bpy.data.fonts.load(os.path.join(ROOT, "assets", "fonts", "Rubik.ttf"), check_existing=True)
    letters = bpy.data.curves.new(name, "FONT")
    letters.body, letters.font, letters.size, letters.extrude = text, font, high / 7, 0.0012
    letters.align_x = letters.align_y = "CENTER"
    letters.resolution_u = 3
    ob = bpy.data.objects.new(name, letters)
    scene.collection.objects.link(ob)
    bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(ob)
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.transform(Matrix.Translation(place(*at)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
    flat_uv(bm)
    add(name, bm, mat)


writing("WasherName", "NOT DIRTY", "gloss", (WX - 2.65, 8.67, 0.155), 0.34)
writing("DryerName", "NOT WET", "chrome", (DX - 2.6, 8.67, 0.075), 0.42)
marks = []   # round the dials
for x, z in ((WX + 0.9, 0.06), (DX + 0.8, 0.06)):
    for k in range(11):
        a = math.radians(-30 + 24 * k)
        marks.append(((x + 0.5 * math.cos(a), 8.65 + 0.42 * math.sin(a), z + 0.015), (0.05, 0.05, 0.02)))
boxes("DialMarks", "enamel", *marks, bevel=0)
screws = [(WX + s * (half - 0.5), y, -DEEP + 0.05) for s in (-1, 1) for y in (0.7, TALL - 0.82)]
screws += [(DX + s * 3.2, y, -DEEP_D - 0.06) for s in (-1, 1) for y in (1.3, 4.8, 8.0)]
boxes("Screws", "chrome", *[((x, y - 0.09, z), (0.18, 0.18, 0.06), (0, 0, 45)) for x, y, z in screws], bevel=0.03)
boxes("DryerVents", "rubber", *[((DX - 1.6, 2.0 + 0.36 * k, -DEEP_D - 0.065), (2.6, 0.13, 0.02)) for k in range(9)], bevel=0)
boxes("DryerSticker", "enamel", ((DX - 1.6, 6.2, -DEEP_D - 0.065), (1.7, 1.1, 0.02)), bevel=0)
tubes("Cables", "rubber", (curve((DX - 2.9, 8.4, -DEEP_D), (DX - 3.0, 7.7, -9.0), (2.9, 8.2, BACK + 1.6), (1.9, 10.4, BACK + 0.4), (1.8, 11.6, BACK + 0.35)), 0.08),
      (curve((WX + 3.2, 9.0, -DEEP + 0.1), (1.9, 8.3, -9.4), (1.2, 9.4, BACK + 1.2), (1.0, 11.2, BACK + 0.5), (1.0, 11.6, BACK + 0.35)), 0.08))
boxes("Plugs", "rubber", *[((x, 11.4, BACK + 0.32), (0.42, 0.5, 0.34)) for x in (1.0, 1.8)], bevel=0.08)

boards, springs = {"red": [], "blue": [], "wood": []}, []   # clothes pegs, dropped all over
for x, z, turn, mat in ((-9.6, 6.6, 25, "red"), (-9.0, 5.7, 140, "wood"), (1.2, 6.4, 70, "wood"), (5.6, 6.3, 160, "blue"), (13.6, 6.4, 35, "red"), (-20.6, 15.2, 80, "wood"),
        (-6.8, -4.6, 15, "blue"), (4.4, -8.4, 60, "wood"), (11.6, -8.7, 130, "red"), (-10.9, 1.7, 100, "wood"), (19.4, 6.2, 10, "blue"), (-4.4, 9.4, 50, "wood")):
    c, s_ = math.cos(math.radians(turn)), math.sin(math.radians(turn))
    for side in (-1, 1):
        lean = 3.5 * side
        boards[mat].append(((x - 0.075 * side * s_, 0, z + 0.075 * side * c), (0.75, 0.1, 0.1), (0, turn + lean, 0)))
    springs.append(((x + 0.05 * c, 0.0, z + 0.05 * s_), (0.1, 0.125, 0.27), (0, turn, 0)))
for mat, parts in boards.items():
    boxes("Pegs" + mat.capitalize(), mat, *parts, bevel=0.02)
boxes("PegSprings", "steel", *springs, bevel=0.03)

turned("Hook", "chrome", (-8.4, 14.2, BACK), [(0, 0.9), (0.16, 0.88), (0.2, 0.75), (0.1, 0.66), (0.1, 0.08), (0.35, 0.05), (0.35, 0)], closed=False, around=24)


def hanging(u, v, seed, folds):
    """From one hook, gathered at the top."""
    down = v / 5.6 + 0.5
    spread = 0.10 + 0.75 * down ** 0.6
    wave = math.sin(u * 5.2 + 0.6 * down) * (0.10 + 0.30 * down) + 0.12 * noise.noise(Vector((u * 0.9, v * 0.7, seed)))
    return place(-8.4 + u * spread * 0.85, 14.45 - down * 5.6 + 0.5 * abs(u / 1.7) * (1 - down) - 0.35 * abs(u / 1.7), BACK + 0.62 + wave * 0.9)


rag("HandTowel", "gingham", 3.4, 5.6, hanging, 1, 3)
turned("LampShade", "lamp", (-2, H - 0.8, 3), [(0, -0.35), (1.6, -0.3), (2.5, -0.05), (2.7, 0.3), (2.7, 0.55), (0, 0.55)], axis="y", closed=False, around=64)

# Folded towels on the dryer
for i, (mat, wide, long, high, turn) in enumerate((("rose", 4.4, 3.4, 0.62, 2), ("linen", 4.3, 3.3, 0.5, -3), ("terry", 4.2, 3.3, 0.6, 4), ("waffle", 4.0, 3.2, 0.55, -2))):
    y = TALL + sum((0.62, 0.5, 0.6, 0.55)[:i])
    boxes(f"Towel{i}", mat, *[((DX + 0.4, y + k * high / 2, -4.3), (wide - 0.06 * k, high / 2 - 0.01, long - 0.05 * k), (0, turn, 0)) for k in range(2)], bevel=0.14, segments=4)


# --- the floor's picture: the tiles of floor_tiles_06 in blue and white, and much cleaner ---
picture = bpy.data.images.load(os.path.join(ROOT, "assets", "textures", "floor_tiles_06", "floor_tiles_06_diff.jpg"))
w, h = picture.size
pixels = np.empty(w * h * 4, np.float32)
picture.pixels.foreach_get(pixels)
pixels = pixels.reshape(h, w, 4)[::-1]
grey = pixels[..., :3] @ np.array([0.3, 0.59, 0.11], np.float32)
across_, down = np.meshgrid((np.arange(w) + 0.5) / w, (np.arange(h) + 0.5) / h)
white = (np.floor((across_ - 0.0052) * 4) + np.floor((down - 0.1801) * 4)) % 2 == 1
for tiles, colour in ((white, (0.86, 0.87, 0.85)), (~white, (0.36, 0.53, 0.60))):
    wear = np.clip(1 + (grey[tiles] / np.median(grey[tiles]) - 1) * (0.45 if tiles is white else 0.22), 0.55, 1.12)
    pixels[tiles, :3] = np.clip(np.array(colour, np.float32) * wear[:, None], 0, 1)
new = bpy.data.images.new("tiles", w, h)
new.pixels.foreach_set(pixels[::-1].ravel())
new.filepath_raw = os.path.join(OUT, "tiles.jpg")
new.file_format = "JPEG"
new.save(quality=92)

# What lies flat against the floor and walls, or beyond them, looks straight out of the room: it bakes as bright as the sky, and that leaks
for name in ("Skirting", "TilesEdge", "RoomDoor", "Shelf", "Brackets", "WasherFeet", "DryerFeet"):
    me = bpy.data.objects[name].data
    bm = bmesh.new()
    bm.from_mesh(me)
    outside = [lambda x, y, z: x < LEFT + 0.03, lambda x, y, z: x > RIGHT - 0.03, lambda x, y, z: z < BACK + 0.03, lambda x, y, z: z > FRONT - 0.03, lambda x, y, z: y < 0.03]
    spots = lambda f: [(v.co.x * 10, v.co.z * 10, -v.co.y * 10) for v in f.verts]
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if any(all(side(*at) for at in spots(f)) for side in outside)], context="FACES")
    bm.to_mesh(me)
    bm.free()

out = os.path.join(OUT, "laundry.glb")
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_apply=True, export_materials="EXPORT", export_image_format="NONE")
print("exported", out, sum(len(o.data.polygons) for o in scene.objects), "faces")
