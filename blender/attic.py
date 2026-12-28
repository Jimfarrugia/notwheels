"""Models the attic: floor with an open hatch, the landing below it, roof, rafters, windows, beam, chimney, and what isn't
from Poly Haven: the table-tennis table, mattress, rolled carpet and dressmaker's dummy.
Exports assets/attic/attic.glb. Run: blender -b --factory-startup -P blender/attic.py
Places and sizes are the game's: 1 unit = 10 cm, x to the right, y up, z towards the front. Materials are named here and defined in Godot."""
import bmesh, bpy, math, os, random
from mathutils import Matrix, Vector

WIDE, KNEE, RIDGE = 39, 11, 39.4     # half the width of the floor, height of the low walls, and of the roof
FAR, NEAR = -20, 46                  # the two ends
PITCH = math.atan((RIDGE - KNEE) / WIDE)
HATCH = (-3.2, 18.2, 2.4, 9.6)       # x from and to, z from and to. This, STEEP and FOOT are as in scripts/attic_layout.gd
STEEP, FOOT = math.radians(34), 20 + 7 * math.tan(math.radians(17))
UNDER, LANDING = -2.6, -26           # the ceiling and the floor of the landing
WINDOW = (6.5, 15.5, 17, 27)         # in the far end: x from and to, y from and to
RAFTERS = range(FAR + 3, NEAR, 7)
SKYLIGHTS = [(z + 0.5, z + 6.5) for z in RAFTERS if -18 < z < 0]   # between rafters, in the right side of the roof
LIGHT = (20, 29)                     # how far up the roof they begin and end
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "attic", "attic.glb")

random.seed(3)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
TO_BLENDER = Matrix(((0.1, 0, 0), (0, 0, -0.1), (0, 0.1, 0)))


def add(name, bm, mat, sharp=35):
    bm.transform(TO_BLENDER.to_4x4())
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(bpy.data.materials.get(mat) or bpy.data.materials.new(mat))
    me.shade_smooth()
    me.set_sharp_from_angle(angle=math.radians(sharp))
    scene.collection.objects.link(bpy.data.objects.new(name, me))


def sheets(name, mat, facing, u, v, *shapes):
    """Flat shapes, welded where they meet so baked light has no seams, all facing one way. The picture runs along `u` and `v`, one a metre."""
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    for corners in shapes:
        f = bm.faces.new([bm.verts.new(c) for c in corners])
        f.normal_update()
        if f.normal.dot(facing) < 0:
            f.normal_flip()
        for corner in f.loops:
            corner[uv].uv = corner.vert.co.dot(u) / 10, corner.vert.co.dot(v) / 10
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    add(name, bm, mat)


def standing(x, y, z, yaw=0, size=None):
    """Where something stands: the middle of its foot."""
    return Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(yaw), 4, "Y")


def beside(at, along, out):
    """Where something lies on a slope: its x runs along it and its y stands out from it."""
    along, out = Vector(along).normalized(), Vector(out).normalized()
    m = Matrix((along, out, along.cross(out))).transposed().to_4x4()
    return Matrix.Translation(at) @ m


def boxes(name, mat, *parts, bevel=0.05, segments=2):
    """Boxes in one mesh. Each is where it stands, a matrix, and its size. The picture runs along the longest side of each face."""
    bm = bmesh.new()
    bm.loops.layers.uv.new("UVMap")
    for n, (at, size) in enumerate(parts):
        one = bmesh.new()
        layer = one.loops.layers.uv.new("UVMap")
        bmesh.ops.create_cube(one, size=1)
        size = Vector(size)
        for c in one.verts:
            c.co = Vector((c.co.x * size.x, (c.co.y + 0.5) * size.y, c.co.z * size.z))
        if bevel:
            bmesh.ops.bevel(one, geom=one.edges[:], offset=min(bevel, min(size) * 0.45), segments=segments, profile=0.6, affect="EDGES")
        for f in one.faces:
            flat = sorted((i for i in range(3) if i != max(range(3), key=lambda i: abs(f.normal[i]))), key=lambda i: -size[i])
            for corner in f.loops:
                corner[layer].uv = corner.vert.co[flat[0]] / 10 + n * 0.37, corner.vert.co[flat[1]] / 10 + n * 0.23   # so no two look the same
        one.transform(at)
        join(bm, one)
    add(name, bm, mat)


def join(bm, one):
    me = bpy.data.meshes.new("part")
    one.to_mesh(me)
    one.free()
    bm.from_mesh(me)
    bpy.data.meshes.remove(me)


def turned(name, mat, at, outline, sides=40, squash=1.0, bm=None):
    """Something turned on a lathe, from (radius, height) points, and maybe squashed from front to back."""
    keep = bm is not None
    bm = bm or bmesh.new()
    uv = bm.loops.layers.uv.verify()
    rings = [[bm.verts.new(at @ Vector((r * math.cos(math.tau * i / sides), y, squash * r * math.sin(math.tau * i / sides)))) for i in range(sides)] for r, y in outline]
    for a, b, (r0, y0), (r1, y1) in zip(rings, rings[1:], outline, outline[1:]):
        for i in range(sides):
            f = bm.faces.new([a[i], b[i], b[(i + 1) % sides], a[(i + 1) % sides]])
            for corner, (q, y) in zip(f.loops, ((i, y0), (i, y1), (i + 1, y1), (i + 1, y0))):
                corner[uv].uv = q / sides * math.tau * max(r0, r1) / 10, y / 10
    if not keep:
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
        add(name, bm, mat, 45)


def lying(x0, x1, z0, z1, y):
    return (x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)


def upright(x0, x1, y0, y1, z):
    return (x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)


def round_a_hole(x0, x1, z0, z1, hole):
    a, b, c, d = hole
    return [(x0, a, z0, z1), (b, x1, z0, z1), (a, b, z0, c), (a, b, d, z1)]


def roof_at(x):
    return RIDGE - abs(x) * math.tan(PITCH)


# --- floor and hatch ---
sheets("Floor", "floor", Y, Z, X, *[lying(*q, 0) for q in round_a_hole(-WIDE, WIDE, FAR, NEAR, HATCH)])
a, b, c, d = HATCH
boxes("HatchLining", "trim", *[(standing((a + b) / 2, UNDER - 0.15, z), (b - a + 0.6, -UNDER + 0.15 - 0.01, 0.3)) for z in (c - 0.15, d + 0.15)],
      *[(standing(x, UNDER - 0.15, (c + d) / 2), (0.3, -UNDER + 0.15 - 0.01, d - c)) for x in (a - 0.15, b + 0.15)], bevel=0.03)
boxes("HatchFrame", "trim", *[(standing((a + b) / 2, 0, z), (b - a + 1.6, 0.14, 0.8)) for z in (c - 0.4, d + 0.4)], bevel=0.05)
# its door, which has come off and lies by the wall
boxes("HatchDoor", "timber", (beside((38.1, 0.1, 24), (0.2, 1, 0), (-1, 0.2, 0)), (7, 0.35, 20.6)))

# --- the landing below ---
LX0, LX1, LZ0, LZ1 = -16, 32, -9, 21
sheets("LandingCeiling", "ceiling", -Y, X, Z, *[lying(*q, UNDER) for q in round_a_hole(LX0, LX1, LZ0, LZ1, HATCH)])
sheets("LandingFloor", "carpet", Y, X, Z, lying(LX0, LX1, LZ0, LZ1, LANDING))
sheets("LandingWalls", "paper", Z, X, Y, upright(LX0, LX1, LANDING, UNDER, LZ0))
sheets("LandingWallNear", "paper", -Z, X, Y, upright(LX0, LX1, LANDING, UNDER, LZ1))
for x, side in ((LX0, 1), (LX1, -1)):
    sheets("LandingWallLeft" if side > 0 else "LandingWallRight", "paper", X * side, Z, Y, [(x, y, z) for x, y, z in ((x, LANDING, LZ0), (x, LANDING, LZ1), (x, UNDER, LZ1), (x, UNDER, LZ0))])
door = [(standing(20, LANDING, LZ0 + 0.1), (8, 20, 0.3)), (standing(15.6, LANDING, LZ0 + 0.2), (0.8, 20.8, 0.6)), (standing(24.4, LANDING, LZ0 + 0.2), (0.8, 20.8, 0.6)), (standing(20, LANDING + 20, LZ0 + 0.2), (8, 0.8, 0.6))]
door += [(standing(20 + s * 1.9, LANDING + y, LZ0 + 0.2), (2.8, h, 0.3)) for s in (-1, 1) for y, h in ((1.4, 7), (10, 8.4))]
boxes("LandingTrim", "trim", *door, *[(standing(8, LANDING, z), (LX1 - LX0, 1.2, 0.3)) for z in (LZ0 + 0.1, LZ1 - 0.1)],
      *[(standing(x, LANDING, 6), (0.3, 1.2, LZ1 - LZ0)) for x in (LX0 + 0.1, LX1 - 0.1)])
# the ladder leans under the track
foot, top = Vector((6.4, LANDING, 6)), Vector((-2.7, -1.2, 6))
up = (top - foot).normalized()
long = (top - foot).length
rails = [(beside(foot + Z * s + up * long / 2 - Vector((up.y, -up.x, 0)) * 0.2, up, (up.y, -up.x, 0)), (long, 0.8, 0.3)) for s in (-2.0, 2.0)]
rungs = [(standing(*(foot + up * (long * (i + 0.6) / 13))), (0.9, 0.22, 3.8)) for i in range(13)]
boxes("Ladder", "timber", *rails, *rungs)

# --- walls and roof ---
for s in (-1, 1):
    sheets("KneeWallLeft" if s < 0 else "KneeWallRight", "wall", X * -s, Z, Y, ((s * WIDE, 0, FAR), (s * WIDE, 0, NEAR), (s * WIDE, KNEE, NEAR), (s * WIDE, KNEE, FAR)))
    slope = Vector((-s * math.cos(PITCH), math.sin(PITCH), 0))
    inward = Vector((-s * math.sin(PITCH), -math.cos(PITCH), 0))
    foot_, long = Vector((s * WIDE, KNEE, 0)), WIDE / math.cos(PITCH)

    def roof(u0, u1, z0, z1):
        return [foot_ + slope * u + Z * z for u, z in ((u0, z0), (u1, z0), (u1, z1), (u0, z1))]
    if s < 0:
        parts = [roof(0, long, FAR, NEAR)]
    else:
        parts = [roof(0, LIGHT[0], FAR, NEAR), roof(LIGHT[1], long, FAR, NEAR)]
        ends = [FAR] + [z for pane in SKYLIGHTS for z in pane] + [NEAR]
        parts += [roof(*LIGHT, z0, z1) for z0, z1 in zip(ends[::2], ends[1::2])]
        lining = []
        for z0, z1 in SKYLIGHTS:
            middle, wide = (z0 + z1) / 2, z1 - z0
            for u in (LIGHT[0] - 0.12, LIGHT[1] + 0.12):
                lining.append((beside(foot_ + slope * u + Z * middle - inward * 1.2, slope, inward), (0.25, 1.4, wide + 0.5)))
            for z in (z0 - 0.12, z1 + 0.12):
                lining.append((beside(foot_ + slope * sum(LIGHT) / 2 + Z * z - inward * 1.2, slope, inward), (LIGHT[1] - LIGHT[0], 1.4, 0.25)))
            lining.append((beside(foot_ + slope * sum(LIGHT) / 2 + Z * middle - inward * 1.1, slope, inward), (LIGHT[1] - LIGHT[0], 0.3, 0.25)))
        boxes("Skylights", "trim", *lining)
    sheets("RoofLeft" if s < 0 else "RoofRight", "boards", inward, slope, Z, *parts)
    boxes("RaftersLeft" if s < 0 else "RaftersRight", "beam", *[(beside(foot_ + slope * long / 2 + Z * z, slope, inward), (long, 1.3, 0.8)) for z in RAFTERS])
boxes("Ridge", "beam", (standing(0, RIDGE - 2.2, (FAR + NEAR) / 2), (0.8, 2.2, NEAR - FAR)),
      *[(standing(0, 29, z + 0.75), (2 * (RIDGE - 29.4) / math.tan(PITCH), 1.4, 0.6)) for z in RAFTERS if z < 14])
x0, x1, y0, y1 = WINDOW
sheets("GableFar", "boards", Z, X, Y, [(-WIDE, 0, FAR), (0, 0, FAR), (0, RIDGE, FAR), (-WIDE, KNEE, FAR)], [(0, 0, FAR), (x0, 0, FAR), (x0, roof_at(x0), FAR), (0, RIDGE, FAR)],
       upright(x0, x1, 0, y0, FAR), [(x0, y1, FAR), (x1, y1, FAR), (x1, roof_at(x1), FAR), (x0, roof_at(x0), FAR)], [(x1, 0, FAR), (WIDE, 0, FAR), (WIDE, KNEE, FAR), (x1, roof_at(x1), FAR)])
sheets("GableNear", "boards", -Z, X, Y, [(-WIDE, 0, NEAR), (WIDE, 0, NEAR), (WIDE, KNEE, NEAR), (0, RIDGE, NEAR), (-WIDE, KNEE, NEAR)])
xm, ym = (x0 + x1) / 2, (y0 + y1) / 2
frame = [(standing(x, y0 - 0.4, FAR - 0.2), (0.8, y1 - y0 + 0.8, 1.6)) for x in (x0 - 0.1, x1 + 0.1)] + [(standing(xm, y1 - 0.2, FAR - 0.2), (x1 - x0 + 1, 0.8, 1.6)), (standing(xm, y0 - 0.6, FAR + 0.2), (x1 - x0 + 2.4, 0.6, 2.6))]
boxes("Window", "trim", *frame, (standing(xm, y0, FAR - 0.5), (0.35, y1 - y0, 0.35)), *[(standing(xm, y0 + (y1 - y0) * k, FAR - 0.5), (x1 - x0, 0.35, 0.35)) for k in (1 / 3, 2 / 3)])

# --- the big beam with its posts, and the chimney ---
posts = [(standing(12, 0, z), (1.1, roof_at(12) - 0.2, 0.9)) for z in (-12.3, -7.7)] + [(standing(x, 0, -10), (1.2, 5.1, 1.2)) for x in (-24, 25)]
boxes("Beam", "beam", (standing(0, 5.0, -10), (2 * WIDE, 2.0, 2.0)), *posts, bevel=0.12)
bricks = []
for x0, x1, z0, z1, y0, y1 in ((-10, -1.5, -6.5, -0.2, 0, 38), (-10.4, -1.1, -6.9, 0.2, 0, 1.4)):
    around = ((x0, z1), (x1, z1), (x1, z0), (x0, z0))
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    run = 0.0
    for (ax, az), (bx, bz) in zip(around, around[1:] + around[:1]):
        wide = math.hypot(bx - ax, bz - az)
        f = bm.faces.new([bm.verts.new(p) for p in ((ax, y0, az), (bx, y0, bz), (bx, y1, bz), (ax, y1, az))])
        for corner, q in zip(f.loops, ((run, y0), (run + wide, y0), (run + wide, y1), (run, y1))):
            corner[uv].uv = q[0] / 10, q[1] / 10
        run += wide
    if y1 < 2:
        f = bm.faces.new([bm.verts.new((x, y1, z)) for x, z in around])
        for corner in f.loops:
            corner[uv].uv = corner.vert.co.x / 10, corner.vert.co.z / 10
    add("Chimney" if y1 > 2 else "ChimneyFoot", bm, "brick", 20)

# --- what the track climbs ---
def on_slope(side, up, z, below=0.0):
    along = Vector((side * math.cos(STEEP), math.sin(STEEP), 0))
    out = Vector((-side * math.sin(STEEP), math.cos(STEEP), 0))
    return beside(Vector((side * FOOT, 0, z)) + along * up - out * below, along, out)


THICK = 0.3
boxes("Table", "table", (on_slope(-1, 7.9, 15, THICK), (15.2, THICK, 27.4)), bevel=0.04)
lines = [(7.6 + s * 7.5, 15, 0.2, 27.4) for s in (-1, 1)] + [(7.6, 15 + s * 13.6, 15.2, 0.2) for s in (-1, 1)] + [(7.6, 15, 0.04, 27.4)]
boxes("TableLines", "white", *[(on_slope(-1, up + 0.3, z), (long, 0.012, wide)) for up, z, long, wide in lines], bevel=0)
boxes("TableFrame", "steel", *[(on_slope(-1, 7.9, z, THICK + 0.5), (14, 0.5, 0.3)) for z in (3, 14, 16, 27)], *[(on_slope(-1, up, 15, THICK + 0.5), (0.3, 0.5, 26)) for up in (1.4, 14.4)], bevel=0.03)
boxes("Mattress", "ticking", (on_slope(1, 9.6, 1, 1.9), (18, 1.9, 15)), bevel=0.55, segments=5)
boxes("MattressPiping", "piping", *[(on_slope(1, 9.6 + s * 8.7, 1, b), (0.14, 0.14, 13.9)) for s in (-1, 1) for b in (0.2, 1.85)], *[(on_slope(1, 9.6, 1 + s * 7.2, b), (16.9, 0.14, 0.14)) for s in (-1, 1) for b in (0.2, 1.85)], bevel=0.05)

# --- a rolled-up carpet, and a dummy ---
bm = bmesh.new()
uv = bm.loops.layers.uv.new("UVMap")
at = standing(-15, 0, 31, 8)
N, TURNS, FAT = 150, 5, 0.27
points = [(0.25 + FAT * TURNS * i / N, math.tau * TURNS * i / N) for i in range(N + 1)]
ring = [Vector((0, r * math.cos(t) + 1.62, r * math.sin(t))) for r, t in points]
inner = [Vector((0, (r - FAT * 0.75) * math.cos(t) + 1.62, (r - FAT * 0.75) * math.sin(t))) for r, t in points]
for i in range(N):
    for x0, x1, shape in ((-7.5, 7.5, ring), (7.5, -7.5, inner)):
        f = bm.faces.new([bm.verts.new(at @ (p + X * x)) for p, x in ((shape[i], x0), (shape[i + 1], x0), (shape[i + 1], x1), (shape[i], x1))])
        for corner, q in zip(f.loops, ((i, x0), (i + 1, x0), (i + 1, x1), (i, x1))):
            corner[uv].uv = q[0] * 0.03, q[1] / 10
    for x in (-7.5, 7.5):
        f = bm.faces.new([bm.verts.new(at @ (p + X * x)) for p in ((ring[i], inner[i], inner[i + 1], ring[i + 1]) if x < 0 else (ring[i + 1], inner[i + 1], inner[i], ring[i]))])
        for corner in f.loops:
            corner[uv].uv = 0.5, 0.5
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
add("Carpet", bm, "carpet", 50)
at = standing(24, 0, -15.5, -25)
turned("Dummy", "linen", at, [(0, 8.2), (1.2, 8.2), (1.75, 8.5), (1.85, 9.3), (1.6, 10.4), (1.28, 11.4), (1.35, 12.3), (1.75, 13.3), (1.8, 13.9), (1.62, 14.5), (1.2, 15.0), (0.7, 15.3), (0.52, 15.7), (0.5, 16.2), (0, 16.2)], squash=0.72)
turned("DummyStand", "timber", at, [(0, 0.3), (2.0, 0.3), (2.0, 0.6), (0.8, 0.8), (0.32, 1.2), (0.25, 4), (0.4, 4.4), (0.25, 4.8), (0.22, 8.2), (0.3, 8.21), (0.3, 8.3)], sides=20)
turned("DummyCap", "timber", at, [(0.56, 16.2), (0.56, 16.4), (0.2, 16.55), (0.32, 16.9), (0, 17.1)], sides=20)

# Solid outer blockers: they stop light leaking round the thin walls while it's baked. Only their shadows show
long = WIDE / math.cos(PITCH)
depth, mid = NEAR - FAR, (NEAR + FAR) / 2
blockers = {"Left": (standing(-WIDE - 1.2, -1, mid), (2, KNEE + 1, depth + 4)), "Right": (standing(WIDE + 1.2, -1, mid), (2, KNEE + 1, depth + 4)), "Near": (standing(0, -1, NEAR + 1.2), (2 * WIDE + 4, RIDGE + 3, 2)),
            "RoofLeft": (beside((-WIDE / 2, (KNEE + RIDGE) / 2 + 0.25, mid), (math.cos(PITCH), math.sin(PITCH), 0), (-math.sin(PITCH), math.cos(PITCH), 0)), (long + 3, 1.5, depth + 4)),
            "LandingUnder": (standing(8, LANDING - 2.2, 6), (54, 2, 36)), "LandingFar": (standing(8, LANDING, LZ0 - 1.2), (54, 23, 2)), "LandingNear": (standing(8, LANDING, LZ1 + 1.2), (54, 23, 2)),
            "LandingLeft": (standing(LX0 - 1.2, LANDING, 6), (2, 23, 34)), "LandingRight": (standing(LX1 + 1.2, LANDING, 6), (2, 23, 34))}
for name, part in blockers.items():
    boxes("Blocker" + name, "trim", part, bevel=0)
# those with holes in them
for name, y, hole in (("Floor", -1.3, (a - 0.35, b + 0.35, c - 0.35, d + 0.35)),):
    boxes("Blocker" + name, "trim", *[(standing((q[0] + q[1]) / 2, y - 1, (q[2] + q[3]) / 2), (q[1] - q[0], 2, q[3] - q[2])) for q in round_a_hole(-WIDE - 2, WIDE + 2, FAR - 2, NEAR + 2, hole)], bevel=0)
x0, x1, y0, y1 = WINDOW
columns = [(x, x + 2) for x in range(-40, 40, 2)]   # just over the roof but no higher, or it would keep the sun off the skylights
parts = []
for left, right in columns:
    top, middle = max(roof_at(left), roof_at(right)) + 0.5, (left + right) / 2
    if right > x0 and left < x1:
        a, b = max(left, x0 - 0.3), min(right, x1 + 0.3)
        parts += [(standing(middle, -1, FAR - 1.9), (2, y0 + 0.7, 1.6)), (standing(middle, y1 + 0.3, FAR - 1.9), (2, top - y1 - 0.3, 1.6))]
        parts += [(standing((c + d) / 2, y0 - 0.3, FAR - 1.9), (d - c, y1 - y0 + 0.6, 1.6)) for c, d in ((left, a), (b, right)) if d - c > 0.01]
    else:
        parts.append((standing(middle, -1, FAR - 1.9), (2, top + 1, 1.6)))
boxes("BlockerFar", "trim", *parts, bevel=0)
slope, out = Vector((-math.cos(PITCH), math.sin(PITCH), 0)), Vector((math.sin(PITCH), math.cos(PITCH), 0))
hole = (LIGHT[0] - 0.4, LIGHT[1] + 0.4, SKYLIGHTS[0][0] - 0.4, SKYLIGHTS[-1][1] + 0.4)
over = [(beside(Vector((WIDE, KNEE, 0)) + slope * (q[0] + q[1]) / 2 + Z * (q[2] + q[3]) / 2 + out * 0.25, slope, out), (q[1] - q[0], 1.5, q[3] - q[2])) for q in round_a_hole(-1.5, long + 1.5, FAR - 2, NEAR + 2, hole)]
over += [(beside(Vector((WIDE, KNEE, 0)) + slope * sum(LIGHT) / 2 + Z * (p[1] + q[0]) / 2 + out * 0.25, slope, out), (LIGHT[1] - LIGHT[0] + 1, 1.5, 0.5)) for p, q in zip(SKYLIGHTS, SKYLIGHTS[1:])]
boxes("BlockerRoofRight", "trim", *over, bevel=0)

os.makedirs(os.path.dirname(OUT), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_apply=True, export_materials="EXPORT", export_image_format="NONE")
print("exported", OUT, sum(len(o.data.polygons) for o in scene.objects), "faces")
