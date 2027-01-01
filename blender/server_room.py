"""Models the server room: the racks, the patch cabinets that the track runs through, the desk with its PC, the drum of cable and the chair.
Exports assets/server_room/server_room.glb. Run: blender -b --factory-startup -P blender/server_room.py
Places and sizes are the game's: 1 unit = 10 cm, x to the right, y up, z towards the front wall. Materials are named here and defined in Godot.
Everything has to fit the track in scripts/server_room_layout.gd. What moves is modelled round (0, 0, 0): scripts/rack_door.gd puts it in its place."""
import bmesh, bpy, math, os, random
from mathutils import Euler, Matrix, Vector

LEFT, RIGHT, BACK, FRONT, H = -49, 49, -36, 72, 46
DESK = 7.6                                   # its top
PC = (30, -19.5)
RACKS = (-28.6, (-10, -4, 2, 8))             # where their fronts are, and the middle of each. The last has the door in the way
CABINETS, TZ = (-7, -13), -18                # x of both, and z of the track through them
DRUM = (-34, 26)
UNIT = 0.95                                  # the height of one server
TALL = 21
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "server_room")
os.makedirs(OUT, exist_ok=True)
random.seed(7)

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


def tubes(name, mat, *runs, sides=14, sharp=35):
    """Round bars through a list of points. Each run is (points, radius), or a radius for each point. With few sides, sharp has to be more than the angle between two."""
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
    return add(name, bm, mat, sharp)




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


def spot(at, yaw, a, y, b):
    """A place seen from the front of something turned by yaw: a to the side, y up, b out of its front."""
    c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    return at[0] + a * c + b * s, y, at[1] - a * s + b * c


def lights(name, *parts):
    """Little lamps, all in one mesh. Each is (x, y, z) of its middle, its turn, its width and height, and its kind. Where the
    picture would go stands which lamp it is and its kind: effects/blink.gdshader makes them blink by that."""
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    for at, yaw, wide, high, kind in parts:
        own = random.random()
        corners = [spot((at[0], at[2]), yaw, a * wide / 2, at[1] + b * high / 2, 0) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        f = bm.faces.new([bm.verts.new(place(*c)) for c in corners])
        for corner in f.loops:
            corner[uv].uv = own, 1 - (kind + 0.5) / 4
    return add(name, bm, "blink", 0)


GREEN, BLUE, AMBER, FAN = range(4)

# --- what the racks are full of ---
plates, darks, bays, pulls, lamps = [], [], [], [], []


def server(at, yaw, y, wide=5.0):
    """One server or switch, its front 0.1 behind the front of the rack."""
    put = lambda a, up, b, w, h, d: (spot(at, yaw, a, y + up, b), (w, h, d), (0, yaw, 0))
    lamp = lambda a, up, kind, b=-0.07, w=0.15, h=0.11: lamps.append((spot(at, yaw, a, y + up, b), yaw, w, h, kind))
    kind = random.choice("AABBCD")
    plates.append(put(0, 0.04, -0.25, wide, UNIT - 0.1, 0.3))
    half = wide / 2
    if kind == "A":      # eight disks side by side
        for k in range(8):
            a = -half + 0.45 + k * 0.5
            bays.append(put(a, 0.14, -0.1, 0.44, UNIT - 0.3, 0.06))
            pulls.append(put(a, 0.17, -0.07, 0.30, 0.07, 0.05))
            lamp(a, 0.62, random.choice((GREEN, GREEN, GREEN, BLUE)), -0.06)
        lamp(half - 0.35, 0.6, BLUE, -0.09, 0.2, 0.14)
        lamp(half - 0.35, 0.3, AMBER if random.random() < 0.5 else GREEN, -0.09, 0.2, 0.14)
    elif kind == "B":    # a switch: two rows of sockets
        for k in range(12):
            a = -half + 0.5 + k * 0.33
            darks.extend(put(a, up, -0.1, 0.23, 0.2, 0.03) for up in (0.16, 0.44))
            if random.random() < 0.75:
                lamp(a, 0.75, GREEN if random.random() < 0.8 else AMBER, -0.08, 0.14, 0.1)
        lamp(half - 0.35, 0.5, BLUE, -0.09, 0.2, 0.14)
    elif kind == "C":    # nothing but air holes
        darks.extend(put(0, 0.16 + k * 0.15, -0.1, wide - 0.9, 0.07, 0.02) for k in range(4))
        lamp(half - 0.25, 0.5, GREEN, -0.09, 0.18, 0.13)
    else:                # twelve narrow disks
        for k in range(12):
            a = -half + 0.4 + k * 0.345
            bays.append(put(a, 0.12, -0.1, 0.29, UNIT - 0.28, 0.06))
            pulls.append(put(a, 0.3, -0.07, 0.06, 0.32, 0.06))
            if k % 2:
                lamp(a, 0.68, GREEN if random.random() < 0.85 else AMBER, -0.06, 0.12, 0.1)


shells, rims, hinges = [], [], []


def rack(x, z, yaw):
    at = (x, z)
    put = lambda a, y, b, w, h, d: (spot(at, yaw, a, y, b), (w, h, d), (0, yaw, 0))
    shells.extend((put(0, 0.0, -4.7, 5.92, TALL, 8.3), put(0, 0.0, -0.35, 5.92, 0.27, 0.7), put(0, TALL - 0.5, -0.35, 5.92, 0.5, 0.7)))
    rims.extend(put(k * 2.78, 0.27, -0.3, 0.36, TALL - 0.77, 0.6) for k in (-1, 1))
    hinges.extend(put(-2.82, y, 0.16, 0.18, 0.9, 0.3) for y in (2.2, 10, 18))
    for k in range(21):
        server(at, yaw, 0.35 + k * UNIT)


def door(prefix, *doors):
    """Doors of steel and glass, as (x, z, yaw) of their hinge. They reach 5.8 to their right, and 0.27 from the floor: just over the rails."""
    steel, glass, grip, strip = [], [], [], []
    for x, z, yaw in doors:
        put = lambda a, y, b, w, h, d: (spot((x, z), yaw, a, y, b), (w, h, d), (0, yaw, 0))
        steel += [put(2.9, 0.27, 0, 5.8, 1.5, 0.22), put(2.9, 19.5, 0, 5.8, 0.9, 0.22), put(0.25, 1.7, 0, 0.5, 17.9, 0.22), put(5.55, 1.7, 0, 0.5, 17.9, 0.22)]
        glass.append(put(2.9, 1.72, 0, 4.85, 17.8, 0.05))
        grip += [put(5.5, 9.2, 0.16, 0.34, 2.6, 0.14), put(5.5, 9.5, 0.34, 0.2, 2.0, 0.16)]
        strip += [put(2.9, 1.0, 0.115, 2.2, 0.35, 0.02)]
    boxes(prefix + "Steel", "door", *steel, bevel=0.04)
    boxes(prefix + "Glass", "glass", *glass, bevel=0)
    boxes(prefix + "Grip", "black", *grip, bevel=0.06)
    boxes(prefix + "Strip", "steel", *strip, bevel=0)


# --- the room ---
sheets("Floor", "floor", (0, 1, 0), [(LEFT, 0, BACK), (RIGHT, 0, BACK), (RIGHT, 0, FRONT), (LEFT, 0, FRONT)])
sheets("Ceiling", "ceiling", (0, -1, 0), [(LEFT, H, BACK), (RIGHT, H, BACK), (RIGHT, H, FRONT), (LEFT, H, FRONT)])
sheets("WallBack", "wall", (0, 0, 1), [(LEFT, 0, BACK), (RIGHT, 0, BACK), (RIGHT, H, BACK), (LEFT, H, BACK)])
sheets("WallFront", "wall", (0, 0, -1), [(LEFT, 0, FRONT), (RIGHT, 0, FRONT), (RIGHT, H, FRONT), (LEFT, H, FRONT)])
sheets("WallRight", "wall", (-1, 0, 0), [(RIGHT, 0, BACK), (RIGHT, 0, FRONT), (RIGHT, H, FRONT), (RIGHT, H, BACK)])
sheets("WallLeft", "wall", (1, 0, 0), [(LEFT, 0, BACK), (LEFT, 0, FRONT), (LEFT, H, FRONT), (LEFT, H, BACK)])
# Solid blocks behind it all, which nobody sees, or light leaks in at every corner of a bake. The ceiling is left open for it
mid, deep = (BACK + FRONT) / 2, FRONT - BACK
for n, (at, size) in {"Back": ((0, -1, BACK - 1.1), (RIGHT - LEFT + 4, H + 1, 2)), "Front": ((0, -1, FRONT + 1.1), (RIGHT - LEFT + 4, H + 1, 2)), "Right": ((RIGHT + 1.1, -1, mid), (2, H + 1, deep + 4)),
        "Left": ((LEFT - 1.1, -1, mid), (2, H + 1, deep + 4)), "Under": ((0, -3, mid), (RIGHT - LEFT + 6, 2.99, deep + 4))}.items():
    boxes("Blocker" + n, "steel", (at, size), bevel=0)
boxes("Skirting", "trim", ((0, 0, BACK + 0.25), (RIGHT - LEFT, 1.0, 0.5)), ((0, 0, FRONT - 0.25), (RIGHT - LEFT, 1.0, 0.5)), ((RIGHT - 0.25, 0, mid), (0.5, 1.0, deep - 1)), ((LEFT + 0.25, 0, mid), (0.5, 1.0, deep - 1)))
boxes("WallBand", "band", ((0, 12.4, BACK + 0.04), (RIGHT - LEFT, 1.6, 0.06)), ((0, 12.4, FRONT - 0.04), (RIGHT - LEFT, 1.6, 0.06)), ((RIGHT - 0.04, 12.4, mid), (0.06, 1.6, deep)), ((LEFT + 0.04, 12.4, mid), (0.06, 1.6, deep)), bevel=0)
boxes("CeilingGrid", "trim", *[((x, H - 0.12, mid), (0.3, 0.12, deep)) for x in range(-42, 49, 12)], *[((0, H - 0.12, z), (RIGHT - LEFT, 0.12, 0.3)) for z in range(-24, 72, 12)], bevel=0)
boxes("Lamps", "lamp", *[((x, H - 0.3, z), (11.4, 0.25, 2.8)) for x in (-36, -12, 12, 36) for z in (-18, 6, 30, 54)], bevel=0.05)

# --- the racks, and the patch cabinets round the track ---
for z in RACKS[1]:
    rack(RACKS[0], z, 90)
for k in range(7):   # more of them along the front wall, which a car sees as it comes past the first row
    rack(-34 + k * 6, FRONT - 9.5, 180)
door("Doors", *[(RACKS[0] + 0.25, z + 2.9, 90) for z in RACKS[1] if z != 8], *[(-34 + k * 6 - 2.9 + 5.8, FRONT - 9.75, 180) for k in range(7)])
door("RackDoor", (0, 0, 0))
for name, mat, k in (("RackDoorYellow", "cabley", 0), ("RackDoorBlack", "black", 1)):      # stripes at the height of a car, on both sides, so that it's seen coming
    boxes(name, mat, *[((0.29 + 0.58 * i, 0.42, b), (0.58, 0.95, 0.03)) for i in range(k, 10, 2) for b in (-0.12, 0.12)], bevel=0)


def track_at(x):
    """Height of the track on its way down, as _lift() in the layout has it."""
    f, e = min(1, max(0, (5.04 - x) / 28.07)), 0.15
    y = f * f / (2 * e) if f < e else (f - e / 2 if f < 1 - e else 1 - e - (1 - f) ** 2 / (2 * e))
    return 7.7 - 7.6 * y / (1 - e)


COLOURS = ("cableb", "cabley", "cabler", "cableg")
runs = {group + c[-1].upper(): [] for group in ("Cables", "TrayCables") for c in COLOURS}
cable = lambda colour, points, radius=0.11, steps=5, group="Cables": runs[group + COLOURS[colour % 4][-1].upper()].append((curve(*points, steps=steps), radius))
posts, cases, panels, plugs = [], [], [], []
for x in CABINETS:
    low, high = track_at(x - 3) - 0.7, track_at(x + 3) + 3     # open between these, with servers above and below
    posts += [((x + a, 0, TZ + b), (0.35, TALL, 0.35)) for a in (-2.78, 2.78) for b in (-4.1, 4.1)]
    posts += [((x, y, TZ + b), (5.5, 0.3, 0.3)) for y in (0, TALL - 0.3) for b in (-4.1, 4.1)] + [((x + a, y, TZ), (0.3, 0.3, 8)) for y in (0, TALL - 0.3) for a in (-2.78, 2.78)]
    for y0, y1 in ((0.0, low), (high, TALL)):
        rows = int((y1 - y0 - 0.25) / UNIT)
        if rows < 1:
            continue
        cases.append(((x, y0 + 0.02, TZ - 0.15), (5.7, y1 - y0 - 0.04, 7.9)))
        for k in range(rows):
            y = y0 + 0.15 + k * UNIT
            if k % 3 == 2 and y0 > 0:       # a patch panel: a row of sockets, some with a plug
                plates.append(((x, y + 0.04, TZ + 3.9), (5.0, UNIT - 0.1, 0.3)))
                for i in range(12):
                    darks.append(((x - 2.1 + i * 0.38, y + 0.3, TZ + 4.05), (0.25, 0.25, 0.03)))
            else:
                server((x, TZ + 4.15), 0, y)
    for k in range(36):   # down both sides of the track, from the servers above to the ones below
        side = (-1) ** k
        a0 = x + random.uniform(-2.5, 2.5)
        a1 = max(x - 2.5, min(x + 2.5, a0 + random.uniform(-1.6, 1.6)))
        z0, z1, z2 = (TZ + side * random.uniform(*r) for r in ((2.1, 3.7), (2.1, 3.6), (2.1, 3.7)))
        cable(k // 2, ((a0, high + 0.2, z0), ((a0 + a1) / 2 + random.uniform(-0.3, 0.3), (low + high) / 2, z1), (a1, low - 0.1 if low - 0.25 >= UNIT else 0, z2)))   # or into the floor, where there is no room for a server
    for k in range(9):    # hanging in loops over it
        a0 = x + random.uniform(-2.4, 2.4)
        z0 = random.uniform(1.4, 3.2)
        bottom = max(track_at(a0) + random.uniform(1.8, 2.3), high - 1.3)
        cable(k, ((a0, high + 0.2, TZ - z0), (a0 + random.uniform(-0.3, 0.3), bottom, TZ), (a0 + random.uniform(-0.6, 0.6), high + 0.2, TZ + z0)))
    for k in range(22):   # and from socket to socket on the front
        a0, a1 = random.uniform(-2.1, 2.1), random.uniform(-2.3, 2.3)
        y0 = random.uniform(high + 3, TALL - 1)
        y1 = max(high + 0.4, y0 - random.uniform(1.5, 6))
        out = TZ + random.uniform(4.7, 5.4)
        cable(k, ((x + a0, y0, TZ + 4.05), (x + a0, y0 - 0.25, TZ + 4.5), (x + (a0 + a1) / 2, (y0 + y1) / 2 - 0.8, out), (x + a1, y1 - 0.15, TZ + 4.5), (x + a1, y1, TZ + 4.05)), 0.09, 4)
        plugs += [((x + a, y - 0.1, TZ + 4.15), (0.22, 0.2, 0.3)) for a, y in ((a0, y0), (a1, y1))]

boxes("RackShells", "rack", *shells, bevel=0.05, segments=1)
boxes("RackRims", "rim", *rims, bevel=0.03, segments=1)
boxes("RackHinges", "black", *hinges, bevel=0.04, segments=1)
boxes("CabinetPosts", "rim", *posts, bevel=0.03, segments=1)
boxes("CabinetCases", "rack", *cases, bevel=0.03, segments=1)
boxes("Plugs", "white", *plugs, bevel=0)

# --- cables along the walls, and down to the cabinets ---
tray = [((-4, 24.5, z), (86, 0.9, 0.12)) for z in (BACK + 1.6, BACK + 4.9)] + [((x, 24.5, BACK + 3.25), (0.25, 0.15, 3.3)) for x in range(-46, 39, 2)]
tray += [((x, 24.5, 15), (0.12, 0.9, 94)) for x in (LEFT + 1.6, LEFT + 4.9)] + [((LEFT + 3.25, 24.5, z), (3.3, 0.15, 0.25)) for z in range(-30, 62, 2)]
tray += [((x, 21, BACK + 3.25), (0.25, 3.5, 0.25)) for x in ()] + [((x, 23.9, BACK + 2.5), (0.4, 0.5, 5)) for x in range(-40, 39, 13)] + [((LEFT + 2.5, 23.9, z), (5, 0.5, 0.4)) for z in range(-24, 62, 14)]
boxes("Tray", "steel", *tray, bevel=0)
boxes("TrayShade", "steel", ((-4, 24.5, BACK + 2.8), (88, 0.5, 5.6)), ((LEFT + 2, 24.5, 15), (4, 0.5, 97)), bevel=0)   # throws the shadow of it all, and only that is seen. Just so wide that the shadow ends in the blue band, which hides its rough edge
for k in range(8):
    o = k * 0.36
    cable(k // 2, ((38, 24.95, BACK + 1.95 + o), (10, 25.0, BACK + 1.9 + o), (-20, 24.95, BACK + 2.0 + o), (-44, 24.95, BACK + 2.3 + o), (LEFT + 2.0 + o, 24.95, BACK + 6), (LEFT + 2.0 + o, 25, 10), (LEFT + 1.9 + o, 24.95, 62)), 0.17, 6, "TrayCables")
for x in CABINETS:
    for k in range(6):
        o = (k - 2.5) * 0.3
        cable(k + x, ((x + o + 1.5, 24.9, BACK + 4.4), (x + o, 25.2, BACK + 6), (x + o, 23.6, TZ - 5), (x + o, TALL - 0.1, TZ - 2)), 0.13, 6, "TrayCables")

# --- the desk ---
DX, DZ, WIDE, DEEP = 23.15, -21.7, 37.7, 18.6
boxes("DeskTop", "oak", ((DX, DESK - 0.45, DZ), (WIDE, 0.45, DEEP)), bevel=0.08, segments=3)
boxes("DeskFrame", "frame", *[((x, 0, z), (0.7, DESK - 0.45, 0.7)) for x in (5.0, 41.2) for z in (-30.2, -13.2)], *[((x, 0, DZ), (0.7, 0.4, 17.5)) for x in (5.0, 41.2)],
      *[((x, DESK - 1.15, DZ), (0.6, 0.7, 17)) for x in (5.0, 23, 41.2)], ((DX, DESK - 1.15, -30.2), (36, 0.7, 0.6)), bevel=0.05)
boxes("Drawers", "drawer", ((20.5, 0.5, -20), (4.6, 6.2, 7.5)), bevel=0.08)
boxes("DrawerFronts", "drawer", *[((20.5, y, -16.2), (4.3, h, 0.2)) for y, h in ((0.7, 2.7), (3.55, 1.45), (5.15, 1.45))], bevel=0.05)
boxes("DrawerGrips", "black", *[((20.5, y, -16.05), (1.6, 0.15, 0.2)) for y in (2.9, 4.65, 6.25)], bevel=0.03)
# the monitor. The code on its screen is effects/typing_code.gdshader
boxes("MonitorStand", "black", ((11, DESK, -23.6), (5, 0.2, 3.6)), ((11, DESK + 0.1, -24.5), (1.1, 3.4, 0.45)), bevel=0.07)
boxes("Monitor", "black", ((11, DESK + 1.6, -23.45), (13, 7.7, 0.5)), ((11, DESK + 2.6, -24.0), (7, 4.6, 0.8)), bevel=0.1)
screen = bmesh.new()
uv = screen.loops.layers.uv.new("UVMap")
corners = (((4.75, DESK + 1.95), (0, 0)), ((17.25, DESK + 1.95), (1, 0)), ((17.25, DESK + 9.05), (1, 1)), ((4.75, DESK + 9.05), (0, 1)))
f = screen.faces.new([screen.verts.new(place(x, y, -23.185)) for (x, y), _ in corners])
for corner, (_, at) in zip(f.loops, corners):
    corner[uv].uv = at
add("Screen", screen, "code", 0)
# keyboard, mouse and mug, on the near side of the track
boxes("Keyboard", "black", ((11, DESK, -14.85), (9.2, 0.28, 3.2), (3, 0, 0)), bevel=0.08)
keys = []
for row in range(5):
    z, y = -16.05 + row * 0.6, DESK + 0.34 - 0.032 * row
    keys += [((7.0 + i * 0.62 + row * 0.02, y, z), (0.53, 0.16, 0.5), (3, 0, 0)) for i in range(14) if row < 4 or i < 3 or i > 10]
keys.append(((11.05, y, z), (4.1, 0.16, 0.5), (3, 0, 0)))
boxes("Keys", "keys", *keys, bevel=0.05, segments=1)
mouse = bmesh.new()
bmesh.ops.create_uvsphere(mouse, u_segments=24, v_segments=12, radius=1)
mouse.transform(Matrix.Translation(place(18, DESK, -14.6)) @ Matrix.Diagonal((0.055, 0.09, 0.05, 1)))
bmesh.ops.delete(mouse, geom=[v for v in mouse.verts if v.co.z < DESK / 10 - 0.001], context="VERTS")
mouse.loops.layers.uv.new("UVMap")
add("Mouse", mouse, "black", 60)
turned("Mug", "mug", (5.9, DESK, -14.2), [(0, 0), (0.42, 0), (0.46, 0.06), (0.46, 1.02), (0.43, 1.05), (0.40, 1.02), (0.40, 0.1), (0, 0.1)], "y", 40, False)
tubes("MugGrip", "mug", (curve((5.5, DESK + 0.85, -14.2), (5.18, DESK + 0.82, -14.2), (5.1, DESK + 0.5, -14.2), (5.2, DESK + 0.22, -14.2), (5.5, DESK + 0.2, -14.2), steps=5), 0.07), sides=8)
turned("Coffee", "coffee", (5.9, DESK + 0.86, -14.2), [(0, 0), (0.41, 0)], "y", 32, False)

# --- the PC that the track goes round ---
px, pz = PC
boxes("PCCase", "black", ((px, DESK + 0.3, pz - 4.7), (4.6, 10.2, 0.2)), ((px + 2.2, DESK + 0.3, pz), (0.2, 10.2, 9.6)), ((px, DESK + 0.3, pz), (4.6, 0.25, 9.6)), ((px, DESK + 10.3, pz), (4.6, 0.25, 9.6)),
      ((px, DESK + 0.3, pz + 4.7), (0.5, 10.2, 0.2)), *[((px + k * 2.1, DESK + 0.3, pz + 4.7), (0.4, 10.2, 0.25)) for k in (-1, 1)], *[((px, y, pz + 4.7), (4.5, 0.25, 0.2)) for y in (DESK + 0.5, DESK + 3.65, DESK + 6.85, DESK + 10.05)],
      *[((px + a, DESK, pz + b), (0.7, 0.3, 0.9)) for a in (-1.7, 1.7) for b in (-3.9, 3.9)], ((px, DESK + 0.5, pz), (4.3, 2.0, 9.3)), ((px - 2.2, DESK + 0.3, pz - 4.55), (0.15, 10.2, 0.3)), bevel=0.04)
boxes("PCBoard", "board", ((px + 1.95, DESK + 2.8, pz - 0.9), (0.1, 7, 6.6)), bevel=0)
boxes("PCParts", "unit", ((px + 0.5, DESK + 4.3, pz - 0.6), (2.6, 0.55, 6.0)), ((px + 1.2, DESK + 7.1, pz - 1.5), (1.4, 1.9, 1.9)), *[((px + 1.5, DESK + 6.7, pz + 0.5 + k * 0.35), (0.7, 2.6, 0.12)) for k in range(4)], bevel=0.05)
boxes("PCGlass", "glass", ((px - 2.26, DESK + 0.45, pz), (0.05, 9.9, 9.0)), bevel=0)
blades, hubs = [], []
for y in (DESK + 2.15, DESK + 5.3, DESK + 8.45):
    for k in range(9):
        a = math.tau * k / 9
        blades.append(([(px + math.cos(a + b) * r, y + math.sin(a + b) * r, pz + 4.55) for r, b in ((0.3, 0), (0.7, 0.25), (1.05, 0.6))], 0.13))
    hubs.append(((px, y - 0.35, pz + 4.55), (0.7, 0.7, 0.3)))
tubes("PCBlades", "unit", *blades, sides=6)
boxes("PCHubs", "black", *hubs, bevel=0.15)


def glowing(name, runs, sides=8):
    """Tubes that glow like a lamp, by the same shader."""
    ob = tubes(name, "blink", *runs, sides=sides)
    for corner in ob.data.uv_layers[0].data:
        corner.uv = 0.5, 1 - (FAN + 0.5) / 4
    return ob


circle = lambda x, y, z, r: [(x + math.cos(math.tau * k / 40) * r, y + math.sin(math.tau * k / 40) * r, z) for k in range(41)]
glowing("FanGlow", [(circle(px, y, pz + 4.72, 1.25), 0.1) for y in (DESK + 2.15, DESK + 5.3, DESK + 8.45)] + [([(px + 1.5, DESK + 9.35, pz + 0.5 + k * 0.35), (px + 1.5, DESK + 9.36, pz + 0.55 + k * 0.35)], 0.07) for k in range(4)]
        + [([(px - 0.85, DESK + 4.6, pz - 3.3), (px - 0.85, DESK + 4.6, pz + 2.2)], 0.06)])
for k, (dx, y) in enumerate(((-1.4, 2.4), (-0.7, 3.4), (0, 1.8), (0.7, 4.4), (1.4, 2.8))):   # out of its back, high over the track and down behind the desk
    tubes(f"CablePC{k}", ("cableb", "black", "cabley", "black", "cabler")[k], (curve((px + dx, DESK + y, pz - 4.8), (px + dx * 1.1, DESK + y + 2.3, pz - 6.6), (px + dx * 1.2, DESK + y + 1.6, pz - 9.6), (px + dx * 1.2 - 1, DESK + 0.8, BACK + 4.2), (px + dx * 1.2 - 1, 1, BACK + 4.2)), 0.15), sides=12)

# --- the chair. scripts/rack_door.gd rolls it back as they get up. Its seat is over (0, 0, 0), facing the desk ---
rays = [math.tau * k / 5 + 0.3 for k in range(5)]
tubes("ChairFoot", "black", *[([(0, 1.1, 0), (math.cos(a) * 1.5, 0.95, math.sin(a) * 1.5), (math.cos(a) * 2.9, 0.7, math.sin(a) * 2.9)], [0.34, 0.28, 0.2]) for a in rays], ([(0, 0.8, 0), (0, 2.4, 0)], 0.42), sides=10)
tubes("ChairLift", "chrome", ([(0, 2.3, 0), (0, 4.0, 0)], 0.24), sides=12)
boxes("ChairWheels", "black", *[((math.cos(a) * 2.9 + s * 0.16 * math.sin(a), 0, math.sin(a) * 2.9 - s * 0.16 * math.cos(a)), (0.55, 0.55, 0.2), (0, -math.degrees(a), 0)) for a in rays for s in (-1, 1)], bevel=0.14, segments=3)
boxes("ChairSeat", "seat", ((0, 4.0, 0.1), (4.7, 0.75, 4.6)), bevel=0.32, segments=4)
boxes("ChairBack", "seat", ((0, 5.9, 2.35), (4.3, 5.4, 0.5), (8, 0, 0)), bevel=0.24, segments=4)
boxes("ChairSpine", "black", ((0, 3.7, 2.45), (0.9, 4.2, 0.3), (6, 0, 0)), ((0, 3.75, 1.2), (1.2, 0.3, 2.6)), bevel=0.08)

# --- the drum of cable in the round bend ---
dx, dz = DRUM
ring = lambda r, y, count=56: [(dx + math.cos(math.tau * k / count) * r, y, dz + math.sin(math.tau * k / count) * r) for k in range(count + 1)]
for n, y in (("Low", 0.05), ("High", 5.0)):
    turned("DrumPlate" + n, "ply", (dx, y, dz), [(0.9, 0), (5.2, 0), (5.25, 0.05), (5.25, 0.5), (5.2, 0.55), (0.9, 0.55)], "y", 72)
turned("DrumCore", "black", (dx, 0.1, dz), [(0.9, 0), (0.9, 5.3), (0.8, 5.3), (0.8, 0)], "y", 32)
tubes("DrumCable", "cableb", *[(ring(4.35 + 0.12 * (k % 2), 0.95 + k * 0.58), 0.31) for k in range(7)], sides=16)
cable(0, ((dx + 4.5, 4.2, dz - 1.2), (dx + 4.9, 2.6, dz - 2.6), (dx + 4.4, 0.6, dz - 3.9), (dx + 2.6, 0.3, dz - 4.9), (dx + 0.5, 0.3, dz - 5.6)), 0.3, 8)
boxes("DrumBolts", "steel", *[((dx + math.cos(a) * 3.3, 5.5, dz + math.sin(a) * 3.3), (0.4, 0.16, 0.4)) for a in (math.tau * k / 6 for k in range(6))], bevel=0.06)

for name, lines in runs.items():
    if lines:
        tubes(name, "cable" + name[-1].lower(), *lines, sides=8, sharp=50)

# --- on the walls ---
boxes("AirCon", "white", ((30, 20, BACK + 1.9), (15, 5.5, 3.4)), bevel=0.5, segments=4)
boxes("AirConSlots", "trim", *[((30, 20.5 + k * 0.5, BACK + 3.62), (13, 0.22, 0.12)) for k in range(4)], bevel=0.02)
lamps.append(((36.2, 24.6, BACK + 3.63), 0, 0.3, 0.16, BLUE))
wx, wz = RIGHT - 0.25, 18
boxes("Whiteboard", "white", ((wx, 9, wz), (0.3, 11, 20)), bevel=0.02)
boxes("WhiteboardRim", "steel", *[((wx - 0.05, y, wz), (0.5, 0.35, 20.4)) for y in (8.8, 19.9)], *[((wx - 0.05, 8.8, wz + k * 10.1), (0.5, 11.4, 0.35)) for k in (-1, 1)], ((wx - 0.5, 8.9, wz), (0.9, 0.15, 9)), bevel=0.04)
ink = []
for z, y in ((wz + 7, 15.5), (wz + 2.2, 17.2), (wz + 2.2, 13.6), (wz - 3, 15.5)):      # boxes, and lines between them
    ink += [((wx - 0.17, y - 1, z), (0.02, 0.12, 3.2)), ((wx - 0.17, y + 1, z), (0.02, 0.12, 3.2)), ((wx - 0.17, y - 1, z - 1.6), (0.02, 2.1, 0.12)), ((wx - 0.17, y - 1, z + 1.6), (0.02, 2.1, 0.12))]
ink += [((wx - 0.17, y, z), (0.02, 0.12, long), (tilt, 0, 0)) for y, z, long, tilt in ((16.3, wz + 4.6, 2.0, 35), (14.5, wz + 4.6, 2.0, -35), (16.3, wz - 0.4, 2.3, -35), (14.5, wz - 0.4, 2.3, 35))]
boxes("Ink", "band", *ink, bevel=0)
text("InkWords", "cabler", "DO NOT UNPLUG", (wx - 0.18, 10.3, wz), 1.7, -90, "CENTER")
boxes("DoorFrame", "trim", *[((x, 0, FRONT - 0.3), (0.8, 23, 0.8)) for x in (19, 41)], ((30, 22.4, FRONT - 0.3), (22.8, 0.8, 0.8)))
boxes("RoomDoors", "drawer", *[((x, 0.1, FRONT - 0.15), (10.3, 22.2, 0.3)) for x in (24.7, 35.3)], bevel=0.03)
boxes("RoomDoorBars", "chrome", *[((x, 9.5, FRONT - 0.7), (0.35, 4, 0.35)) for x in (28.8, 31.2)], bevel=0.1)
text("RoomWords", "cableb", "SERVER ROOM", (30, 25.5, FRONT - 0.06), 2.6, 180, "CENTER")

boxes("Plates", "unit", *plates, bevel=0)
boxes("Sockets", "black", *darks, bevel=0)
boxes("Bays", "bay", *bays, bevel=0)
boxes("Pulls", "steel", *pulls, bevel=0)
lights("Blink", *lamps)

# What lies flat against the floor, or beyond it, bakes as bright as the sky, and that leaks
for ob in scene.objects:
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if ob.name != "Floor" and not ob.name.startswith(("RackDoor", "Chair")) and all(v.co.z < 0.002 for v in f.verts) and f.normal.z < 0], context="FACES")
    bm.to_mesh(ob.data)
    bm.free()

out = os.path.join(OUT, "server_room.glb")
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_apply=True, export_materials="EXPORT", export_image_format="NONE")
print("exported", out, sum(len(o.data.polygons) for o in scene.objects), "faces,", len(lamps), "lamps")
