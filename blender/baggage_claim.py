"""Models the baggage claim: the hall, the steel wall with its flaps, the carousel, the belt behind it, the chute, and the bags.
Exports assets/baggage_claim/baggage_claim.glb. Run: blender -b --factory-startup -P blender/baggage_claim.py
Places and sizes are the game's: 1 unit = 10 cm, x to the right, y up, z towards the front wall. Materials are named here and defined in Godot.
Everything has to fit the track in scripts/baggage_claim_layout.gd. The bags are as high as the track above them."""
import bmesh, bpy, math, os
from mathutils import Euler, Matrix, Vector

LEFT, RIGHT, BACK, FRONT, H = -57, 57, -44, 78, 46
WINDOW = (-12, 70, 7, 32)                    # in the left wall: from z to z, and from y to y
WALL, TALL = -16, 8.0                        # the steel wall, and how high it is
CX, CZ = 24, -4                              # the middle of the carousel's round end
BELT_IN, BELT_OUT, RIM = 5.0, 13.7, 14.6
BELT, END = 4.2, -33.5                       # the height of the belts, and how far back the carousel's go
CLIMB, CHUTE = -40, -12                      # x of the straights over the bags and down the chute
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "baggage_claim")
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


def sweep(name, mat, outline, stations, sharp=35, closed=True):
    """An outline of (across, up) carried through stations of (place, which way is across). Closed ones are solid, others a sheet."""
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    n = len(outline)
    rings = [[bm.verts.new(place(at[0] + way[0] * a, at[1] + b, at[2] + way[1] * a)) for a, b in outline] for at, way in stations]
    along = [0.0]
    for (p, _), (q, _) in zip(stations, stations[1:]):
        along.append(along[-1] + max(0.01, math.dist(p, q)))
    round_ = [0.0]
    for k in range(n):
        round_.append(round_[-1] + math.dist(outline[k], outline[(k + 1) % n]))
    for i in range(len(rings) - 1):
        for k in range(n if closed else n - 1):
            f = bm.faces.new((rings[i][k], rings[i][(k + 1) % n], rings[i + 1][(k + 1) % n], rings[i + 1][k]))
            for corner, (u, v) in zip(f.loops, ((i, k), (i, k + 1), (i + 1, k + 1), (i + 1, k))):
                corner[uv].uv = along[u] / 10, round_[v] / 10
    if closed:
        bm.faces.new(rings[0])
        bm.faces.new(rings[-1])
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return add(name, bm, mat, sharp)


def text(name, mat, words, at, size, turn=0, align="LEFT"):
    """Flat letters, facing the front unless turned."""
    line = bpy.data.curves.new(name, "FONT")
    line.body, line.size, line.align_x, line.extrude, line.resolution_u = words, size / 10, align, 0.002, 2
    ob = bpy.data.objects.new(name, line)
    scene.collection.objects.link(ob)
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(ob)
    bm = bmesh.new()
    bm.from_mesh(me)
    flat_uv(bm)
    bm.transform(Matrix.Translation(place(*at)) @ Matrix.Rotation(math.radians(turn), 4, "Z") @ Matrix.Rotation(math.pi / 2, 4, "X"))
    return add(name, bm, mat)


def case(name, mat, at, size, yaw=0, wheels=True):
    """A hard suitcase lying flat: `size` is its length, its thickness, and its width. Its handle is on its right, before it's turned."""
    long, high, wide = size
    turn = (0, yaw, 0)
    c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    spot = lambda x, y, z: (at[0] + x * c + z * s, at[1] + y, at[2] - x * s + z * c)
    foot = 0.0
    parts = [(spot(0, foot, 0), (long, high, wide), turn)]
    boxes(name, mat, *parts, bevel=min(0.42, high * 0.3), segments=4)
    ribs = max(3, round(wide / 0.8))
    ridges = [(spot(0, high - 0.05, (k + 0.5) / ribs * (wide - 1.2) - (wide - 1.2) / 2), (long - 1.3, 0.09, 0.28), turn) for k in range(ribs)]
    boxes(name + "Ribs", mat, *ridges, bevel=0.04, segments=2)
    dark = [(spot(0, high / 2 - 0.06, 0), (long + 0.05, 0.12, wide + 0.05), turn)]                       # its zip, and its handles
    dark += [(spot(long / 2 + 0.16, high / 2 - 0.11, 0), (0.14, 0.22, 1.5), turn)] + [(spot(long / 2 + 0.06, high / 2 - 0.11, k), (0.26, 0.22, 0.2), turn) for k in (-0.7, 0.7)]
    dark += [(spot(0, high / 2 - 0.11, wide / 2 + 0.16), (1.5, 0.22, 0.14), turn)] + [(spot(k, high / 2 - 0.11, wide / 2 + 0.06), (0.2, 0.22, 0.26), turn) for k in (-0.7, 0.7)]
    if wheels:
        dark += [(spot(-long / 2 - 0.18, y, k), (0.42, 0.42, 0.26), turn) for y in (0.12, high - 0.54) for k in (-wide * 0.36, wide * 0.36)]
    boxes(name + "Trim", "black", *dark, bevel=0.06, segments=2)


# --- the hall ---
# The back of the hall has its own floor. Sheets face into the hall
sheets("Floor", "floor", (0, 1, 0), [(LEFT, 0, WALL), (RIGHT, 0, WALL), (RIGHT, 0, FRONT), (LEFT, 0, FRONT)])
sheets("FloorBack", "concrete", (0, 1, 0), [(LEFT, 0, BACK), (RIGHT, 0, BACK), (RIGHT, 0, WALL), (LEFT, 0, WALL)])
sheets("Ceiling", "ceiling", (0, -1, 0), [(LEFT, H, BACK), (RIGHT, H, BACK), (RIGHT, H, FRONT), (LEFT, H, FRONT)])
sheets("WallBack", "backwall", (0, 0, 1), [(LEFT, 0, BACK), (RIGHT, 0, BACK), (RIGHT, H, BACK), (LEFT, H, BACK)])
sheets("WallFront", "wall", (0, 0, -1), [(LEFT, 0, FRONT), (RIGHT, 0, FRONT), (RIGHT, H, FRONT), (LEFT, H, FRONT)])
sheets("WallRight", "wall", (-1, 0, 0), [(RIGHT, 0, BACK), (RIGHT, 0, FRONT), (RIGHT, H, FRONT), (RIGHT, H, BACK)])
z0, z1, y0, y1 = WINDOW
pane = lambda a, b, c, d: [(LEFT, c, a), (LEFT, c, b), (LEFT, d, b), (LEFT, d, a)]
sheets("WallLeft", "wall", (1, 0, 0), pane(BACK, z0, 0, y0), pane(BACK, z0, y0, y1), pane(BACK, z0, y1, H), pane(z0, z1, 0, y0), pane(z0, z1, y1, H),
       pane(z1, FRONT, 0, y0), pane(z1, FRONT, y0, y1), pane(z1, FRONT, y1, H))
# Solid blocks behind it all, which nobody sees, or the sky shines in at every corner of a bake
mid, deep = (BACK + FRONT) / 2, FRONT - BACK
for n, (at, size) in {"Back": ((0, -1, BACK - 1.1), (RIGHT - LEFT + 4, H + 3, 2)), "Front": ((0, -1, FRONT + 1.1), (RIGHT - LEFT + 4, H + 3, 2)), "Right": ((RIGHT + 1.1, -1, mid), (2, H + 3, deep + 4)),
        "Top": ((0, H + 0.1, mid), (RIGHT - LEFT + 6, 2, deep + 4)), "Under": ((0, -3, mid), (RIGHT - LEFT + 6, 2.99, deep + 4)),
        "LeftLow": ((LEFT - 1.1, -1, mid), (2, y0 + 0.4, deep + 4)), "LeftHigh": ((LEFT - 1.1, y1 + 0.6, mid), (2, H - y1 + 1, deep + 4)),
        "LeftFar": ((LEFT - 1.1, -1, (BACK - 2 + z0 - 0.6) / 2), (2, H + 3, z0 - 0.6 - BACK + 2)), "LeftNear": ((LEFT - 1.1, -1, (z1 + 0.6 + FRONT + 2) / 2), (2, H + 3, FRONT + 2 - z1 - 0.6))}.items():
    boxes("Blocker" + n, "frame", (at, size), bevel=0)
bars = 9
boxes("WindowFrame", "frame", *[((LEFT + 0.1, y0, z0 + (z1 - z0) * k / bars), (1.0, y1 - y0, 0.55)) for k in range(bars + 1)],
      *[((LEFT + 0.1, y, (z0 + z1) / 2), (1.0, 0.55, z1 - z0)) for y in (y0 - 0.25, (y0 + y1) / 2 + 3, y1 - 0.3)], bevel=0.06)
boxes("Skirting", "frame", ((0, 0, BACK + 0.25), (RIGHT - LEFT, 1.0, 0.5)), ((RIGHT - 0.25, 0, (WALL + FRONT) / 2), (0.5, 1.0, FRONT - WALL - 1)), ((LEFT + 0.25, 0, (WALL + FRONT) / 2), (0.5, 1.0, FRONT - WALL - 1)))
boxes("Lamps", "lamp", *[((x, H - 0.5, z), (14, 0.5, 2.4)) for x in (-38, -13, 13, 38) for z in (-30, 4, 32, 60)], bevel=0.05)
boxes("RailsBack", "steel", *[((0, y, BACK + 0.4), (RIGHT - LEFT, 0.5, 0.5)) for y in (9, 20, 31)])

# --- the steel wall, with openings where the track comes and goes ---
holes = ((CLIMB - 3.5, CLIMB + 3.5), (CHUTE - 3.5, CHUTE + 3.5), (CX - RIM, CX - BELT_IN), (CX + BELT_IN, CX + RIM))
panels, caps, x = [], [], LEFT
for a, b in (*holes, (RIGHT, RIGHT)):
    n = max(1, round((a - x) / 7))
    wide = (a - x) / n
    low = 5.2 if x > CX - 6 and a < CX + 6 else 0.5                  # the carousel's middle goes through under it
    panels += [((x + wide * (k + 0.5), low, WALL), (wide - 0.06, TALL - low, 0.7)) for k in range(n)]
    caps.append((((x + a) / 2, TALL, WALL), (a - x, 0.3, 1.0)))
    x = b
boxes("Wall", "steel", *panels, bevel=0.05)
boxes("WallFoot", "black", *[((at[0], 0, WALL), (size[0], 0.5, 0.6)) for at, size in caps if abs(at[0] - CX) > 6], bevel=0.02)
boxes("WallCap", "frame", *caps, *[(((a + b) / 2, 7.4, WALL), (b - a, 1.6, 1.0)) for a, b in (holes[0], *holes[2:])], *[((CHUTE + k * 3.3, 0, WALL), (0.5, 11.6, 0.9)) for k in (-1, 1)],
      ((CHUTE, 10.4, WALL), (7.1, 1.6, 1.0)), *[((x, 0.0, WALL), (0.4, 7.5, 0.9)) for x in (CLIMB - 3.4, CLIMB + 3.4)], bevel=0.05)
boxes("Posts", "frame", *[((x, TALL, WALL), (0.5, H - TALL, 0.5)) for x in (-50, -26, 0, 24, 48)], ((0, 22, WALL), (RIGHT - LEFT, 0.5, 0.5)), bevel=0.04)
flaps = []
for (a, b), head, track_x, over, foot in ((holes[0], 7.5, CLIMB, 5.35, 3.95), (holes[1], 10.5, CHUTE, 8.35, 7.9), (holes[2], 7.5, CX - 12, 5.6, 4.35), (holes[3], 7.5, CX + 12, 5.6, 4.35)):
    n = round((b - a - 1) / 0.72)
    for k in range(n):   # those over the track are cut short
        x = a + 0.5 + (b - a - 1) * (k + 0.5) / n
        low = over if abs(x - track_x) < 1.85 else foot
        flaps.append(((x, low, WALL + 0.06 * (-1) ** k), ((b - a - 1) / n - 0.04, head - low, 0.07), ((-1) ** k * 1.5, 0, 0)))
boxes("Flaps", "rubber", *flaps, bevel=0.02, segments=1)

# --- the carousel ---
def bend(back=END, steps=36):
    """Round the carousel from the back left, as stations for sweep(): across is away from its middle."""
    out = [((CX, 0, back + (CZ - back) * k / 6), (-1, 0)) for k in range(6)]
    out += [((CX, 0, CZ), (-math.cos(math.pi * k / steps), math.sin(math.pi * k / steps))) for k in range(steps + 1)]
    return out + [((CX, 0, CZ + (back - CZ) * (k + 1) / 6), (1, 0)) for k in range(6)]


sweep("CarouselRim", "steel", [(13.72, 0.5), (13.72, 4.4), (13.85, 4.5), (14.4, 4.5), (14.6, 4.3), (14.6, 0.5)], bend())
sweep("CarouselFoot", "black", [(13.75, 0), (13.75, 0.5), (14.3, 0.5), (14.3, 0)], bend())
sweep("CarouselBumper", "rubber", [(14.58, 2.7), (14.58, 3.3), (14.8, 3.2), (14.8, 2.8)], bend(WALL))
sweep("CarouselMiddle", "steel", [(4.95, 3.6), (4.95, 5.0), (4.7, 5.25), (0.01, 5.25), (0.01, 3.6)], bend())
wedge = bmesh.new()
wedge.loops.layers.uv.new("UVMap")
slats = []
for i in range(20):   # the belt's plates overlap a little, like scales
    one = bmesh.new()
    one.loops.layers.uv.new("UVMap")
    a0, a1 = math.pi * i / 20 + 0.004, math.pi * (i + 1) / 20 + 0.03
    ring = [(r, a) for r, a in ((BELT_IN - 0.1, a0), (BELT_OUT, a0), (BELT_OUT, (a0 + a1) / 2), (BELT_OUT, a1), (BELT_IN - 0.1, a1))]
    high = lambda a: BELT - 0.10 * (a - a0) / (a1 - a0)
    top = [one.verts.new(place(CX - math.cos(a) * r, high(a), CZ + math.sin(a) * r)) for r, a in ring]
    low = [one.verts.new(place(CX - math.cos(a) * r, high(a) - 0.12, CZ + math.sin(a) * r)) for r, a in ring]
    one.faces.new(top)
    one.faces.new(low)
    for k in range(5):
        one.faces.new((top[k], top[(k + 1) % 5], low[(k + 1) % 5], low[k]))
    bmesh.ops.recalc_face_normals(one, faces=one.faces)
    flat_uv(one)
    join(wedge, one)
add("BeltRound", wedge, "belt")
n = 12
step = (CZ - END) / n
across, middle = BELT_OUT - BELT_IN + 0.1, (BELT_OUT + BELT_IN) / 2
boxes("BeltStraight", "belt", *[((CX + side * middle, BELT - 0.17, END + step * (k + 0.5)), (across, 0.12, step + 0.05), (side * 1.2, 0, 0)) for side in (-1, 1) for k in range(n)], bevel=0.02, segments=1)
boxes("SignPost", "frame", ((CX, 5.2, -11), (0.8, 9, 0.8)), ((CX, 5.2, -11), (2.4, 0.25, 2.4)))
boxes("SignBoard", "board", ((CX, 13.2, -11), (16, 7.4, 0.8)), bevel=0.12)
boxes("SignBand", "yellow", ((CX, 18.6, -10.56), (15.6, 1.8, 0.1)), bevel=0.02)
text("SignTitle", "board", "3  BAGGAGE CLAIM", (CX - 7.2, 18.95, -10.48), 1.5)
for k, words in enumerate(("NW 007  MARTINI BAY    LAST BAG", "NW 088  HILL VALLEY      DELAYED", "NW 404  BAGS NOT FOUND")):
    line = text(f"SignLine{k}", "glow", words, (CX - 7.2, 17.0 - 1.5 * k, -10.55), 0.88)
    assert max(v.co.x for v in line.data.vertices) * 10 < CX + 7.3, "the board is 8 wide each way: " + words
boxes("BeaconFoot", "black", ((27.6, 5.2, -2), (1.5, 0.3, 1.5)), bevel=0.05)

# --- behind the wall ---
boxes("Feeder", "belt", ((-12.4, BELT - 0.4, -28), (45.2, 0.4, 5.6)), bevel=0.08)
boxes("FeederRails", "steel", *[((-12.4, BELT - 0.7, z), (45.4, 0.85, 0.3)) for z in (-30.95, -25.05)], *[((x, 0, z), (0.5, BELT - 0.6, 0.5)) for x in range(-34, 11, 8) for z in (-30.9, -25.1)])
carts, wheels = [], []
for k, (x, top) in enumerate(((24, 6.28), (15.5, 6.93), (7, 7.58), (-1.5, 8.18))):   # a train of carts carries the way back
    carts += [((x, 1.15, -36), (7.4, 0.3, 5.4)), ((x + 4.1, 1.2, -36), (1.4, 0.16, 0.3))] + [((x + s * 3.55, 1.45, -36 + e), (0.2, 1.1, 0.2)) for s in (-1, 1) for e in (-2.5, 2.5)]
    wheels += [((x + s * 2.5, 0, -36 + e), (1.15, 1.15, 0.45)) for s in (-1, 1) for e in (-2.2, 2.2)]
    each = (top - 1.45) / 3
    for i in range(3):
        case(f"CartCase{k}{i}", ("teal", "navy", "sand", "purple", "red", "green")[(k * 2 + i) % 6], (x, 1.45 + each * i, -36), (5.7 - 0.3 * i, each - 0.09, 4.2 - 0.2 * i), (-1) ** (i + k) * 3, False)
boxes("Carts", "frame", *carts)
boxes("CartWheels", "rubber", *wheels, bevel=0.4, segments=4)

# --- other people's bags, under the climb ---
for k, (z, mat, long) in enumerate(((11, "teal", 5.2), (6.2, "red", 5.6), (1.4, "sand", 5.4), (-3.4, "navy", 5.8), (-8.2, "purple", 5.6), (-12.9, "green", 5.6))):
    top = 2.65 - 0.1215 * (z + 2.2) - 0.14
    case(f"RowCase{k}", mat, (CLIMB, 0, z), (long, top, 4.2), (-1) ** k * 2 + (180 if k % 3 == 1 else 0))

# --- the chute for odd-sized bags ---
def drop(z):
    """Height of the track, as _lift() in the layout has it."""
    f, e = min(1, max(0, (z + 22) / 33)), 0.15
    y = f * f / (2 * e) if f < e else (f - e / 2 if f < 1 - e else 1 - e - (1 - f) ** 2 / (2 * e))
    return 8.5 - 8.4 * y / (1 - e)


down = [((CHUTE, drop(z * 0.5) - 0.17, z * 0.5), (1, 0)) for z in range(-52, 17) if drop(z * 0.5) > 0.5]
sweep("Chute", "steel", [(-2.7, -0.22), (-2.7, 0), (2.7, 0), (2.7, -0.22)], down)
for side in (-1, 1):
    sweep("ChuteSide" + "LR"[side > 0], "steel", [(side * 2.7, -0.3), (side * 2.7, 1.25), (side * 2.78, 1.4), (side * 2.95, 1.4), (side * 3.02, 1.25), (side * 3.02, -0.3)], down)
legs = []
for z in (-24, -18.5, -12, -6, -0.5):
    y = drop(z) - 0.45
    legs += [((CHUTE + k * 2.6, 0, z), (0.45, y, 0.45)) for k in (-1, 1)] + [((CHUTE, y - 0.35, z), (5.2, 0.35, 0.35))]
boxes("ChuteLegs", "frame", *legs)
boxes("ChuteSign", "yellow", ((CHUTE, 12.0, WALL), (6.6, 1.6, 0.3)), bevel=0.05)
text("ChuteWords", "board", "ODD-SIZED", (CHUTE, 12.45, WALL + 0.17), 1.15, align="CENTER")

# --- bags on the carousel, on its inner half ---
for k, (angle, mat, size) in enumerate(((158, "red", (4.4, 1.7, 2.8)), (108, "teal", (4.8, 1.9, 2.9)), (52, "purple", (4.3, 1.6, 2.8)))):
    a = math.radians(angle)
    case(f"RoundCase{k}", mat, (CX + math.cos(a) * 7.25, BELT, CZ + math.sin(a) * 7.25), size, 90 - angle)
case("LegCaseA", "navy", (16.9, BELT, -11), (4.6, 1.8, 2.8), 86)
case("LegCaseB", "green", (30.9, BELT, -2.2), (4.2, 1.6, 2.7), 94)
case("GrabCase", "sun", (0, 0, 0), (4.6, 2.0, 3.1), 0)   # scripts/bag_grab.gd moves this one. Its handle points to +x

# --- in the hall ---
frames, grips, dark, trays = [], [], [], []
for i in range(5):   # trolleys, one in another
    x, z = -30 + 2.5 * i, 6
    for s in (-1, 1):
        frames += [([(x - 2.7, 1.0, z + s * 1.2), (x + 3.0, 1.0, z + s * 1.6), (x + 3.5, 1.5, z + s * 1.6), (x + 4.7, 9.2, z + s * 1.6)], 0.13), ([(x + 3.9, 4.0, z + s * 1.6), (x + 1.4, 5.4, z + s * 1.4)], 0.1)]
        dark += [((x - 2.3, 0, z + s * 1.1), (0.9, 0.9, 0.35)), ((x + 2.8, 0, z + s * 1.55), (0.9, 0.9, 0.35))]
    frames += [([(x + 1.4, 5.4, z - 1.4), (x + 1.4, 5.4, z + 1.4)], 0.1), ([(x + 4.1, 5.5, z - 1.6), (x + 4.1, 5.5, z + 1.6)], 0.1)]
    frames += [([(x - 2.6, 1.0, z + k), (x + 3.2, 1.0, z + k * 1.3)], 0.07) for k in (-0.6, 0, 0.6)]
    grips.append(([(x + 4.7, 9.2, z - 1.75), (x + 4.7, 9.2, z + 1.75)], 0.24))
    trays.append(((x + 4.25, 6.3, z), (0.15, 1.9, 2.7), (0, 0, 9)))
tubes("Trolleys", "chrome", *frames, sides=8)
tubes("TrolleyGrips", "red", *grips, sides=10)
boxes("TrolleyBoards", "yellow", *trays, bevel=0.04)
boxes("TrolleyWheels", "rubber", *dark, bevel=0.3, segments=3)
case("TrolleyCase", "purple", (-30.6, 1.15, 6), (4.6, 1.7, 2.7), 0)
case("LostCase", "navy", (2, 0, 9), (4.8, 2.0, 3.2), 24)
seats, backs, beams = [], [], []
for block in (-26, 0, 26):
    for k in range(4):
        x = block + (k - 1.5) * 5.4
        seats.append(((x, 4.1, 50), (4.8, 0.45, 4.4), (4, 0, 0)))
        backs.append(((x, 4.6, 52.4), (4.8, 4.6, 0.45), (12, 0, 0)))
    beams += [((block, 3.3, 50.4), (21.5, 0.6, 0.7))] + [((block + s * 8, 0, 50.4), (0.5, 3.4, 0.5)) for s in (-1, 1)] + [((block + s * 8, 0, 50.4), (0.7, 0.25, 5)) for s in (-1, 1)]
boxes("Seats", "seat", *seats, bevel=0.2, segments=3)
boxes("SeatBacks", "seat", *backs, bevel=0.2, segments=3)
boxes("SeatBeams", "chrome", *beams)
boxes("Lines", "yellow", ((CX - 18.6, 0, -5), (0.5, 0.015, 21)), ((CX + 20.6, 0, -5), (0.5, 0.015, 21)), bevel=0)
posts, straps = [], []
for k in range(4):   # a belt barrier by the way out
    z = -6 + 7 * k
    posts += [((51, 0, z), (0.45, 9.2, 0.45)), ((51, 0, z), (2.6, 0.25, 2.6))]
    if k < 3:
        straps.append(((51, 8.2, z + 3.5), (0.05, 0.6, 7)))
boxes("BarrierPosts", "black", *posts, bevel=0.08)
boxes("BarrierStraps", "navy", *straps, bevel=0)
boxes("ExitFrame", "frame", *[((RIGHT - 0.3, 0, z), (0.9, 23, 0.9)) for z in (30, 43, 56)], ((RIGHT - 0.3, 22.2, 43), (0.9, 0.9, 27)))
boxes("ExitDoors", "door", ((RIGHT - 0.2, 0, 36.5), (0.3, 22.2, 12.2)), ((RIGHT - 0.2, 0, 49.5), (0.3, 22.2, 12.2)), bevel=0.03)
boxes("ExitSign", "exit", ((RIGHT - 0.6, 24.4, 43), (0.6, 3.6, 25)), bevel=0.1)
text("ExitWords", "white", "NOTHING TO DECLARE", (RIGHT - 0.94, 25.5, 43), 1.95, -90, "CENTER")
tubes("HangingRods", "frame", *[([(x, 31, -15), (x, H, -15)], 0.12) for x in (-36, -20, -14, 2)])
boxes("HangingSign", "yellow", ((-17, 26, -15), (40, 5, 0.6)), bevel=0.1)
text("HangingWords", "board", "BAGGAGE CLAIM", (-34.5, 27.3, -14.66), 3.6)
text("HangingArrow", "board", ">", (-2.5, 27.0, -14.66), 4.4)

# What lies flat against the floor, or beyond it, bakes as bright as the sky, and that leaks
for ob in scene.objects:
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if ob.name != "Floor" and ob.name != "FloorBack" and not ob.name.startswith("GrabCase") and all(v.co.z < 0.002 for v in f.verts) and f.normal.z < 0], context="FACES")
    bm.to_mesh(ob.data)
    bm.free()

out = os.path.join(OUT, "baggage_claim.glb")
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_apply=True, export_materials="EXPORT", export_image_format="NONE")
print("exported", out, sum(len(o.data.polygons) for o in scene.objects), "faces")
