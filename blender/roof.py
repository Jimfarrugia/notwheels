"""Models the roof of a house, what stands on it, and what is seen from up there: garden, hedges, trees and neighbours.
Exports assets/roof/roof.glb. Run: blender -b --factory-startup -P blender/roof.py
Places and sizes are the game's: 1 unit = 10 cm, x to the right, y up, z towards the front. Heights are from the eaves.
Materials are named here and defined in Godot. Everything of one material is one mesh, so there is little to draw."""
import bpy, math, os, random
from mathutils import Matrix, Vector

TOP, PITCH, EAVES, LONG, EARTH = 13.6, 0.4, 34, 48, -58   # as in scripts/roof_layout.gd
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "roof", "roof.glb")
random.seed(7)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


class Shape:
    """Faces of one material, each a list of corners (x, y, z), with a (u, v) for each and maybe a direction to be lit from."""

    def __init__(self, name, mat, smooth=False):
        self.name, self.mat, self.smooth = name, mat, smooth
        self.points, self.faces, self.uvs, self.normals = [], [], [], []

    def face(self, corners, uvs, normal=None):
        """`corners` go anticlockwise as seen from outside."""
        start = len(self.points)
        self.points += [Vector((x, -z, y)) / 10 for x, y, z in corners]
        self.faces.append(range(start, start + len(corners)))
        self.uvs += uvs
        self.normals += [Vector((normal[0], -normal[2], normal[1])) if normal else None] * len(corners)

    def box(self, foot, size, turn=None, unit=0.1, only=None):
        """`foot` is the middle of its underside. `turn` is a matrix, about the foot."""
        w, h, d = size[0] / 2, size[1], size[2] / 2
        for side, (a, b, c) in enumerate([((1, 0, 0), (0, 0, -1), (0, 1, 0)), ((-1, 0, 0), (0, 0, 1), (0, 1, 0)), ((0, 1, 0), (1, 0, 0), (0, 0, -1)),
                                          ((0, -1, 0), (1, 0, 0), (0, 0, 1)), ((0, 0, 1), (1, 0, 0), (0, 1, 0)), ((0, 0, -1), (-1, 0, 0), (0, 1, 0))]):
            if only and side not in only:
                continue
            half = Vector((w, h / 2, d))
            a, b, c = Vector(a) * half, Vector(b) * half, Vector(c) * half
            corners, uvs = [], []
            for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                p = a + s * b + t * c + Vector((0, h / 2, 0))
                corners.append(Vector(foot) + (turn @ p if turn else p))
                uvs.append((s * b.length * unit, t * c.length * unit))
            self.face(corners, uvs)

    def tube(self, a, b, r0, r1=None, sides=12, ends=True, unit=0.1):
        a, b = Vector(a), Vector(b)
        r1 = r0 if r1 is None else r1
        along = (b - a).normalized()
        u = along.cross(Vector((0, 0, 1)) if abs(along.z) < 0.9 else Vector((1, 0, 0))).normalized()
        v = along.cross(u)
        ring = [u * math.cos(math.tau * i / sides) + v * math.sin(math.tau * i / sides) for i in range(sides + 1)]
        for i in range(sides):
            p, q = ring[i], ring[i + 1]
            self.face([a + p * r0, a + q * r0, b + q * r1, b + p * r1], [(i / sides * math.tau * r0 * unit, 0), ((i + 1) / sides * math.tau * r0 * unit, 0),
                      ((i + 1) / sides * math.tau * r0 * unit, (b - a).length * unit), (i / sides * math.tau * r0 * unit, (b - a).length * unit)])
        if ends:
            self.face([b + p * r1 for p in ring[:-1]], [(0, 0)] * sides)
            self.face([a + p * r0 for p in reversed(ring[:-1])], [(0, 0)] * sides)

    def sweep(self, outline, x0, x1, side):
        """An outline of (z, y) points, drawn along the front (side 1) or the back (-1) of the house. Seen from the right of the drawing's direction."""
        for (z0, y0), (z1, y1) in zip(outline, outline[1:]):
            n = max(1, round((x1 - x0) / 24))
            for i in range(n):
                a, b = x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n
                corners = [(a, y0, z0 * side), (b, y0, z0 * side), (b, y1, z1 * side), (a, y1, z1 * side)]
                self.face(corners if side > 0 else corners[::-1], [(0, 0), (1, 0), (1, 1), (0, 1)])

    def done(self):
        me = bpy.data.meshes.new(self.name)
        me.from_pydata(self.points, [], self.faces)
        uv = me.uv_layers.new(name="UVMap")
        for i, at in enumerate(self.uvs):
            uv.data[i].uv = at
        me.materials.append(bpy.data.materials.get(self.mat) or bpy.data.materials.new(self.mat))
        if self.normals[0]:
            me.normals_split_custom_set(self.normals)
        elif self.smooth:
            import bmesh
            bm = bmesh.new()
            bm.from_mesh(me)
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
            bm.to_mesh(me)
            me.shade_smooth()
            me.set_sharp_from_angle(angle=math.radians(40))
        scene.collection.objects.link(bpy.data.objects.new(self.name, me))


def roof_at(z):
    return TOP - PITCH * abs(z)


def on_slope(side):
    """Turns something upright to stand on the front (1) or back (-1) slope."""
    return Matrix.Rotation(side * math.atan(PITCH), 3, "X")


# --- the slates: 26 rows, each a little thicker at its lower edge. The picture's rows, without the metal strip at its top ---
ROWS, V0, V1, THICK = 26, 1 - 0.0673, 1 - 0.9643, 0.07
WIDE = math.hypot(EAVES, TOP) / (V0 - V1)      # how much roof one picture covers
for side, name in ((1, "SlatesFront"), (-1, "SlatesBack")):
    slates = Shape(name, "slate")
    for row in range(ROWS):
        z0, z1 = EAVES * row / ROWS, EAVES * (row + 1) / ROWS
        v0, v1 = V0 + (V1 - V0) * row / ROWS, V0 + (V1 - V0) * (row + 1) / ROWS
        for i in range(4):
            a, b = -LONG + 24 * i, -LONG + 24 * (i + 1)
            ua, ub = (a / WIDE + (0.37 if side < 0 else 0)), (b / WIDE + (0.37 if side < 0 else 0))
            y0, y1 = roof_at(z0) - THICK, roof_at(z1)
            low = [(a, y1, z1 * side), (b, y1, z1 * side), (b, y0, z0 * side), (a, y0, z0 * side)]
            step = [(a, y1 - THICK, z1 * side), (b, y1 - THICK, z1 * side), (b, y1, z1 * side), (a, y1, z1 * side)]
            for corners, uvs in ((low, [(ua, v1), (ub, v1), (ub, v0), (ua, v0)]), (step, [(ua, v1), (ub, v1), (ub, v1 + 0.002), (ua, v1 + 0.002)])):
                slates.face(corners if side > 0 else corners[::-1], uvs if side > 0 else uvs[::-1])
    slates.done()

# Ridge tiles, but flat lead where the first track crosses low over the top
ridge = Shape("RidgeTiles", "ridge", smooth=True)
x = -LONG - 0.3
while x < LONG:
    if not 2 < x + 1.5 < 14:
        for i in range(8):
            a0, a1 = math.radians(-15 + 210 * i / 8), math.radians(-15 + 210 * (i + 1) / 8)
            r0, r1 = 0.62, 0.55
            y = TOP - 0.42
            ridge.face([(x, y + r0 * math.sin(a0), r0 * math.cos(a0)), (x + 3.1, y + r1 * math.sin(a0), r1 * math.cos(a0)),
                        (x + 3.1, y + r1 * math.sin(a1), r1 * math.cos(a1)), (x, y + r0 * math.sin(a1), r0 * math.cos(a1))], [(0, 0), (1, 0), (1, 1), (0, 1)])
    x += 3
ridge.done()
lead = Shape("Lead", "lead")
for side in (1, -1):
    lead.sweep([(0.62, roof_at(0.62) + 0.02), (0, TOP + 0.02)], 1.5, 13.6, side)

# --- gutters wide enough for the track, and the edge of the roof ---
gutter = Shape("Gutters", "gutter")
trim = Shape("Trim", "trim")
for side in (1, -1):
    gutter.sweep([(33.8, -0.75), (36.75, -0.75), (36.75, 0.22), (36.62, 0.22), (36.62, -0.3), (33.7, -0.3), (33.7, -0.08)][0:2][::-1], -LONG - 0.6, LONG + 0.6, side)
    gutter.sweep([(36.5, -0.3), (33.7, -0.3), (33.7, -0.08)], -LONG - 0.6, LONG + 0.6, side)      # inside
    gutter.sweep([(36.62, 0.24), (36.5, 0.24), (36.5, -0.3)], -LONG - 0.6, LONG + 0.6, side)      # the lip
    gutter.sweep([(36.75, -0.75), (36.75, 0.16), (36.62, 0.24)], -LONG - 0.6, LONG + 0.6, side)   # outside
    for end in (-1, 1):
        gutter.box((end * (LONG + 0.65), -0.75, 35.2 * side), (0.12, 0.99, 3.1))
    for i in range(9):                                                                            # a clip round each joint
        x = -LONG + 12 * i
        gutter.box((x, -0.82, 35.24 * side), (0.7, 0.1, 3.1))
        gutter.box((x, -0.8, 36.78 * side), (0.7, 1.08, 0.12))
    for i in range(32):                                                                           # and the brackets under it
        x = -46.5 + 3 * i
        trim.box((x, -1.25, 33.95 * side), (0.18, 0.5, 0.5))
        trim.box((x, -0.9, 35.2 * side), (0.18, 0.15, 3.0))
    trim.box((0, -2.6, 33.3 * side), (2 * LONG + 0.4, 2.4, 0.8))                                  # the board behind the gutter
    trim.box((0, -2.8, 31.5 * side), (2 * LONG + 0.4, 0.25, 4))
    for end in (-1, 1):                                                                           # boards up the gables
        for zz in (0, 1, 2, 3):
            z = (zz + 0.5) * EAVES / 4
            trim.box((end * (LONG + 0.15), roof_at(z) - 1.75, z * side), (0.45, 1.6, EAVES / 4 / math.cos(math.atan(PITCH)) + 0.05), on_slope(side))
gutter.done()

# --- the house under it ---
walls = Shape("Walls", "siding")
for side in (1, -1):
    walls.box((0, EARTH, 31 * side), (92, -EARTH - 2.6, 1), only=[4 if side > 0 else 5])
    x = 46 * side
    gable = [(x, EARTH, 31.5), (x, EARTH, -31.5), (x, roof_at(31.5) - 0.6, -31.5), (x, TOP - 0.6, 0), (x, roof_at(31.5) - 0.6, 31.5)]
    walls.face(gable if side > 0 else gable[::-1], [((p[2]) * 0.1, p[1] * 0.1) for p in (gable if side > 0 else gable[::-1])])
walls.done()
panes = Shape("HousePanes", "pane")
for side in (1, -1):
    for y in (-24, -50):
        for x in (-32, -11, 11, 32):
            for (wx, wy, dy) in ((11, 0.8, -0.8), (11, 0.8, 14)):
                trim.box((x, y + dy, 31.7 * side), (wx, wy, 0.6))
            for dx in (-5.2, 0, 5.2):
                trim.box((x + dx, y, 31.7 * side), (0.7, 14, 0.5))
            panes.box((x, y, 31.45 * side), (10, 14, 0.3), only=[4 if side > 0 else 5])
panes.done()
trim.done()

# --- chimney ---
X, Z = -35, -7
bricks = Shape("Chimney", "brick")
bricks.box((X, roof_at(Z) - 3, Z), (9, 14, 7), unit=0.09)
bricks.box((X, roof_at(Z) + 11, Z), (10, 1.6, 8), unit=0.09)
bricks.done()
stone = Shape("ChimneyTop", "stone")
stone.box((X, roof_at(Z) + 12.6, Z), (10.8, 0.7, 8.8))
stone.done()
pots = Shape("ChimneyPots", "clay", smooth=True)
for dx in (-2.4, 2.4):
    y = roof_at(Z) + 13.3
    pots.tube((X + dx, y, Z), (X + dx, y + 4, Z), 1.35, 1.1, 18, ends=False)
    pots.tube((X + dx, y + 4, Z), (X + dx, y + 4.7, Z), 1.4, 1.4, 18, ends=False)
    pots.tube((X + dx, y + 4.7, Z), (X + dx, y + 0.5, Z), 1.1, 0.9, 18, ends=False)
    pots.tube((X + dx, y + 4.05, Z), (X + dx, y + 4, Z), 1.4, 1.1, 18, ends=False)
    pots.tube((X + dx, y + 4.65, Z), (X + dx, y + 4.7, Z), 1.4, 1.1, 18, ends=False)
pots.done()
for dz in (-1, 1):                                                                                # lead where it meets the slates
    lead.box((X, roof_at(Z + dz * 3.6) + 0.02, Z + dz * 3.75), (9.8, 0.9, 0.35), on_slope(-1))
for dx in (-1, 1):
    lead.box((X + dx * 4.7, roof_at(Z) - 0.1, Z), (0.35, 1.0, 7.8), on_slope(-1))

# --- aerial, dish, vent pipes ---
metal = Shape("Metalwork", "steel", smooth=True)
ax, az = -28.6, -5
metal.tube((ax, roof_at(az) - 0.5, az), (ax, roof_at(az) + 17, az), 0.17, sides=8)
top = roof_at(az) + 15.6
metal.tube((ax - 5, top, az), (ax + 7, top, az), 0.12, sides=6)
for i in range(9):
    long = 2.9 - 0.15 * i
    metal.tube((ax - 4.4 + 1.3 * i, top + 0.1, az - long), (ax - 4.4 + 1.3 * i, top + 0.1, az + long), 0.055, sides=6)
dx, dz = 39, 6
foot, hub = Vector((dx, roof_at(dz) - 0.2, dz)), Vector((dx, roof_at(dz) + 3.4, dz + 0.6))
metal.tube(foot, hub, 0.22, sides=10)
look = Vector((0.5, 0.55, 0.75)).normalized()                                                     # up at the satellite
u = look.cross(Vector((0, 1, 0))).normalized()
w = u.cross(look)
middle = hub + look * 0.4
dish = Shape("Dish", "paint", smooth=True)
rings = [0, 0.8, 1.6, 2.4, 3.0]
for r0, r1 in zip(rings, rings[1:]):
    for i in range(28):
        a, b = math.tau * i / 28, math.tau * (i + 1) / 28
        def at(r, t):
            return middle + u * r * math.cos(t) + w * r * 1.08 * math.sin(t) + look * (0.09 * r * r)
        corners, uvs = ([at(r0, a), at(r1, a), at(r1, b), at(r0, b)] if r0 else [middle, at(r1, a), at(r1, b)]), [(0, 0)] * (4 if r0 else 3)
        dish.face(corners[::-1], uvs)
        dish.face([p - look * 0.07 for p in corners], uvs)
dish.done()
metal.tube(middle - w * 2.7 + look * 0.5, middle + look * 3.6, 0.09, sides=8)
metal.tube(middle + look * 3.9, middle + look * 3.2, 0.32, sides=12)
for px, pz in ((-3, -13), (43, 17)):
    metal.tube((px, roof_at(pz) - 0.5, pz), (px, roof_at(pz) + 3.2, pz), 0.75, sides=18)
    metal.tube((px, roof_at(pz) + 3.7, pz), (px, roof_at(pz) + 4.4, pz), 1.2, 0.3, sides=18)
    metal.tube((px, roof_at(pz) + 3.2, pz), (px, roof_at(pz) + 3.8, pz), 0.35, sides=8)
    lead.tube((px, roof_at(pz) - 0.45, pz), (px, roof_at(pz) + 0.75, pz), 1.5, 0.85, sides=18)
metal.done()
lead.done()

# --- skylights and solar panels ---
frames, glass = Shape("SkylightFrames", "frame"), Shape("SkylightGlass", "glass")
for x, z in ((14, 11.5), (30, 11.5)):
    spin = on_slope(1)
    mid = Vector((x, roof_at(z) - 0.2, z))
    for off, size in (((-3.9, 0, 0), (0.8, 0.85, 10)), ((3.9, 0, 0), (0.8, 0.85, 10)), ((0, 0, -4.6), (7, 0.85, 0.8)), ((0, 0, 4.6), (7, 0.85, 0.8))):
        frames.box(mid + spin @ Vector(off), size, spin)
    glass.box(mid + spin @ Vector((0, 0, 0)), (7.1, 0.62, 8.5), spin, only=[2])
frames.done()
glass.done()
cells, rails = Shape("SolarPanels", "cells"), Shape("SolarFrames", "steel")
for i in range(3):
    for j in range(2):
        spin = on_slope(-1)
        mid = Vector((32, roof_at(-15), -15)) + spin @ Vector(((i - 1) * 7.4, 0.45, (j - 0.5) * 11.6))
        rails.box(mid, (7.1, 0.35, 11.3), spin)
        at = mid + spin @ Vector((0, 0.36, 0))
        cells.face([at + spin @ Vector((s * 3.4, 0, t * 5.5)) for s, t in ((-1, 1), (1, 1), (1, -1), (-1, -1))], [(0, 0), (6, 0), (6, 10), (0, 10)])
for j in (-0.72, -0.28, 0.28, 0.72):
    spin = on_slope(-1)
    rails.box(Vector((32, roof_at(-15), -15)) + spin @ Vector((0, 0, j * 11.6)), (22, 0.45, 0.35), spin)
cells.done()
rails.done()

# --- a frisbee ---
frisbee = Shape("Frisbee", "pink", smooth=True)
spin, mid = on_slope(1), Vector((8, roof_at(28), 28))
profile = [(0, 0.3), (0.9, 0.3), (1.15, 0.27), (1.32, 0.16), (1.36, 0.02), (1.28, 0.02), (1.22, 0.14), (1.05, 0.21), (0, 0.24)]
for (r0, y0), (r1, y1) in zip(profile, profile[1:]):
    for i in range(32):
        a, b = math.tau * i / 32, math.tau * (i + 1) / 32
        pts = [(r1 * math.cos(b), y1, r1 * math.sin(b)), (r1 * math.cos(a), y1, r1 * math.sin(a)), (r0 * math.cos(a), y0, r0 * math.sin(a)), (r0 * math.cos(b), y0, r0 * math.sin(b))]
        pts = [p for k, p in enumerate(pts) if not (r0 == 0 and k == 3) and not (r1 == 0 and k == 0)]
        frisbee.face([mid + spin @ Vector(p) for p in pts], [(0, 0)] * len(pts))
frisbee.done()

# --- the garden and beyond ---
def land(x, z):
    """A valley: level round the house, rising to hills that hide where the world ends."""
    r = math.hypot(x, z)
    t = min(1, max(0, (r - 215) / 330))
    return EARTH + (62 + 9 * math.sin(3 * math.atan2(z, x) + 1) + 5 * math.sin(7 * math.atan2(z, x))) * t * t * (3 - 2 * t)


lawn = Shape("Lawn", "lawn")
rim = [Vector((140 * math.cos(math.tau * i / 48), 0, 140 * math.sin(math.tau * i / 48))) for i in range(48)]
lawn.face([(p.x, EARTH, p.z) for p in reversed(rim)], [(p.x / 10, p.z / 10) for p in reversed(rim)])
lawn.done()
hills = Shape("Hills", "fields", smooth=True)
rings = [140, 215, 260, 310, 370, 440, 545]
for r0, r1 in zip(rings, rings[1:]):
    for i in range(48):
        a, b = math.tau * i / 48, math.tau * (i + 1) / 48
        spots = [(r * math.cos(t), r * math.sin(t)) for r, t in ((r0, a), (r0, b), (r1, b), (r1, a))]
        hills.face([(x, land(x, z), z) for x, z in spots], [(x / 545, z / 545) for x, z in spots])
hills.done()
road = Shape("Road", "stone")
road.box((0, EARTH - 0.1, 118), (440, 0.4, 34))
road.box((22, EARTH, 66), (16, 0.3, 70))
road.box((0, EARTH, -46), (70, 0.4, 28))
road.done()

edges = Shape("NeighbourTrim", "trim")
chimneys = Shape("NeighbourChimneys", "brick")
near, brick, roofs = Shape("NeighbourWalls", "render"), Shape("NeighbourPanes", "pane"), Shape("NeighbourRoofs", "tiles")
for x, z, half, deep, high, turn in ((-150, -8, 40, 30, 50, 0), (152, 4, 42, 31, 54, 0), (-120, 190, 44, 30, 52, 0), (10, 196, 40, 32, 50, 0), (140, 188, 42, 30, 55, 0),
                                     (-90, -190, 44, 30, 52, 0), (36, -200, 42, 32, 50, 0), (165, -184, 40, 30, 54, 0),
                                     (-290, -60, 40, 30, 50, 0), (-270, -230, 44, 30, 52, 0), (-60, -330, 42, 32, 50, 0), (100, -345, 40, 30, 52, 0), (260, -260, 44, 30, 50, 0), (310, -30, 42, 30, 52, 0)):
    ground = min(land(x + a * half, z + b * deep) for a in (-1, 1) for b in (-1, 1))
    eave, peak = ground + high, ground + high + deep * 0.62
    near.box((x, ground, z), (2 * half, high, 2 * deep))
    for s in (-1, 1):
        tri = [(x + s * half, eave, z + deep), (x + s * half, eave, z - deep), (x + s * half, peak, z)]
        near.face(tri if s > 0 else tri[::-1], [(0, 0), (1, 0), (0.5, 1)])
        slope = [(x - half - 2, eave - 1.8, z + s * (deep + 3)), (x + half + 2, eave - 1.8, z + s * (deep + 3)), (x + half + 2, peak, z), (x - half - 2, peak, z)]
        length = math.hypot(deep, peak - eave)
        roofs.face(slope if s > 0 else slope[::-1], [(0, 0), (2 * half / 20, 0), (2 * half / 20, length / 20), (0, length / 20)][::1 if s > 0 else -1])
        for y in (8, 32):
            for wx in (-0.6, 0, 0.6):
                if y == 8 and wx == 0:
                    brick.box((x, ground, z + s * (deep + 0.2)), (9, 19, 0.4), only=[4 if s > 0 else 5])
                    edges.box((x, ground, z + s * (deep + 0.1)), (11, 20, 0.3), only=[4 if s > 0 else 5])
                    continue
                at = x + wx * half
                edges.box((at, ground + y - 1, z + s * (deep + 0.05)), (12, 14, 0.4), only=[4 if s > 0 else 5])
                for pane in (-2.7, 2.7):
                    brick.box((at + pane, ground + y, z + s * (deep + 0.15)), (4.7, 12, 0.4), only=[4 if s > 0 else 5])
        edges.box((x, eave - 2.2, z + s * (deep + 3.2)), (2 * half + 4, 1.2, 1.2), only=[2, 4 if s > 0 else 5])
    chimneys.box((x + half * 0.5, peak - 6, z), (6, 14, 6), unit=0.09)
near.done()
edges.done()
chimneys.done()
brick.done()
roofs.done()

hedge, trunks = Shape("Hedge_leaves", "leaves"), Shape("Trunks", "bark", smooth=True)


def leafy(shape, middle, size, count, big):
    """Cards with a sprig of leaves on each, over a lumpy ball. Lit as if the ball were solid."""
    lumps = [(Vector((random.gauss(0, 1), random.gauss(0, 0.8), random.gauss(0, 1))).normalized(), random.uniform(0.35, 0.55)) for _ in range(9)]
    for i in range(count):
        way = Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, 1))).normalized()
        reach = 0.62 + max(max(0, way.dot(l) - 0.55) * r for l, r in lumps) * 1.9
        at = Vector(middle) + Vector((way.x * size[0], way.y * size[1], way.z * size[2])) * reach * random.uniform(0.82, 1.0)
        out = (way + Vector((random.uniform(-0.6, 0.6), random.uniform(-0.3, 0.7), random.uniform(-0.6, 0.6)))).normalized()
        u = out.cross(Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, 1)))).normalized()
        w = out.cross(u)
        s = big * random.uniform(0.7, 1.15)
        light = (way + Vector((0, 0.35, 0))).normalized()
        card, uvs = [at - u * s - w * s, at + u * s - w * s, at + u * s + w * s, at - u * s + w * s], [(0, 0), (1, 0), (1, 1), (0, 1)]
        shape.face(card, uvs, light)
        shape.face(card[::-1], uvs[::-1], light)     # its back. A card without one is lit from the wrong side when seen from behind


for i, (x, z, r, top) in enumerate([(-78, 12, 25, 6), (-70, -52, 28, 14), (4, -84, 27, 4), (74, -44, 26, 9), (80, 30, 22, -4), (-58, 84, 20, -14), (62, 92, 19, -16), (-104, -110, 30, 10), (100, -120, 30, 12)]):
    tree = Shape("Tree%d_leaves" % i, "leaves")
    leafy(tree, (x, top - r * 0.85, z), (r, r * 0.9, r), 760, r * 0.17)
    tree.done()
    trunks.tube((x, EARTH, z), (x, top - r, z), 2.6, 1.6, 10, ends=False)
    for k in range(5):
        a = math.tau * k / 5 + i
        trunks.tube((x, top - r * 1.55, z), (x + math.cos(a) * r * 0.6, top - r * 0.7, z + math.sin(a) * r * 0.6), 1.1, 0.4, 6, ends=False)
trunks.done()
woods = Shape("Woods_leaves", "leaves")                                                             # on the hills
for i in range(110):
    a, r = random.uniform(0, math.tau), random.uniform(235, 520)
    x, z, size = r * math.cos(a), r * math.sin(a), random.uniform(16, 27)
    leafy(woods, (x, land(x, z) + size * 0.8, z), (size * 0.8, size * 0.8, size * 0.8), 34, size * 0.62)
woods.done()
for x0, z0, x1, z1 in ((-100, 96, 8, 96), (36, 96, 100, 96), (-100, 96, -100, -140), (100, 96, 100, -140), (-100, -140, 100, -140)):
    n = round(math.hypot(x1 - x0, z1 - z0) / 9)
    for i in range(n):
        t = (i + 0.5) / n
        leafy(hedge, (x0 + (x1 - x0) * t, EARTH + 8, z0 + (z1 - z0) * t), (7, 10, 7), 26, 3.4)
hedge.done()

os.makedirs(os.path.dirname(OUT), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_apply=True, export_materials="EXPORT", export_image_format="NONE")
print("exported", OUT)
for o in scene.objects:
    print("  %-16s %6d triangles" % (o.name, sum(len(p.vertices) - 2 for p in o.data.polygons)))
