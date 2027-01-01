"""Models the theme park: paving and lawn, merry-go-round, big wheel, the drop tower and its ring of seats, carnival games, tents, strings
of bulbs, a popcorn cart, a ticket booth and trees. The torn ends of the track follow it, so tools/build_theme_park.gd makes them.
Exports assets/theme_park/theme_park.glb. Leaves are cut from the Back Yard's picture. The horses start from Poly Haven's horse_statue_01 (CC0).
Run: blender -b --factory-startup -P blender/theme_park.py
Places and sizes are the game's: 1 unit = 10 cm, x to the right, y up, z towards the front. Materials are named here and defined in Godot.
Nearly everything shares one of a few materials, and has its colour in its corners."""
import bmesh, bpy, math, os, random
from mathutils import Matrix, Vector

random.seed(5)
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "theme_park")
os.makedirs(OUT, exist_ok=True)
# As in scripts/theme_park_layout.gd
MERRY = (15, -0.6)
TOWER, TOWER_TOP = (-20, 5.6), 27
WHEEL, WHEEL_R = (-58, 25, -60), 20
SEATS = 14                                           # of the big wheel
RED, CREAM, GOLD, TEAL, VIOLET, BLUE = (.60, .022, .022), (.80, .72, .55), (.78, .42, .05), (.02, .27, .30), (.20, .055, .34), (.02, .09, .36)
WHITE, PINK, LIME, BROWN, WOOD, DARK, STEEL = (.78, .77, .74), (.75, .10, .25), (.26, .52, .05), (.30, .14, .05), (.42, .24, .11), (.03, .03, .035), (.45, .46, .48)
WARM = (1, .62, .24)                                 # the bulbs

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
TAU = math.tau


def place(x, y, z):
    return Vector((x, -z, y)) / 10


def shade(c, k):
    return tuple(min(1, v * k) for v in c)


class Part:
    """One mesh with one material, put together from simple shapes. `pivot` is the point it turns round in the game."""

    def __init__(self, name, mat, pivot=(0, 0, 0), sharp=35):
        self.name, self.mat, self.pivot, self.sharp = name, mat, pivot, sharp
        self.verts, self.faces, self.uvs, self.tints = [], [], [], []

    def sheet(self, rows, color, closed=False, uv=0.1, out=None):
        """A grid of points: rows of equal length. `color` is a colour, or gives one for each (row, column). `closed` joins the ends of each row.
        It faces away from `out`, if that's given: a point inside it."""
        base, n = len(self.verts), len(rows[0])
        for row in rows:
            self.verts += [place(*p) for p in row]
        last = [0.0]
        for a, b in zip(rows, rows[1:]):
            last.append(last[-1] + math.dist(a[0], b[0]))
        across = [0.0]
        wide = rows[len(rows) // 2]
        for k in range(n):
            across.append(across[-1] + math.dist(wide[k], wide[(k + 1) % n]))
        flip = False
        if out:
            i, k = len(rows) // 2 - 1 if len(rows) > 2 else 0, n // 2 if n > 2 else 0
            a, b, c = (Vector(rows[i][k]), Vector(rows[i][(k + 1) % n]), Vector(rows[i + 1][k]))
            flip = (b - a).cross(c - a).dot((a + b + c) / 3 - Vector(out)) < 0
        for i in range(len(rows) - 1):
            for k in range(n if closed else n - 1):
                l = (k + 1) % n
                f = [(i, k, k), (i, l, k + 1), (i + 1, l, k + 1), (i + 1, k, k)]
                if flip:
                    f.reverse()
                self.faces.append([base + r * n + c for r, c, _ in f])
                self.uvs.append([(across[u] * uv, last[r] * uv) for r, _, u in f])
                self.tints.append(color(i, k) if callable(color) else color)
        return self

    def poly(self, points, color, facing, uv=0.1):
        """A flat shape that faces that way."""
        a, b, c = (Vector(p) for p in points[:3])
        if (b - a).cross(c - a).dot(Vector(facing)) < 0:
            points = points[::-1]
        base = len(self.verts)
        self.verts += [place(*p) for p in points]
        flat = [i for i in range(3) if i != max(range(3), key=lambda i: abs(facing[i]))]
        self.faces.append(list(range(base, base + len(points))))
        self.uvs.append([(p[flat[0]] * uv, p[flat[1]] * uv) for p in points])
        self.tints.append(color)
        return self

    def box(self, at, size, color, x=(1, 0, 0), y=(0, 1, 0)):
        """By its middle, its size, and the way its x and y point."""
        x, y = Vector(x).normalized(), Vector(y).normalized()
        z = x.cross(y)
        h = [v * s / 2 for v, s in zip((x, y, z), size)]
        at = Vector(at)
        for i in range(3):
            a, b, c = h[i], h[(i + 1) % 3], h[(i + 2) % 3]
            for s in (-1, 1):
                self.poly([tuple(at + a * s + b * p + c * q) for p, q in ((-1, -1), (1, -1), (1, 1), (-1, 1))], color, tuple(a * s))
        return self

    def tube(self, points, radius, color, sides=8, closed=False, caps=True):
        """A round bar through a list of points. `radius` may be a list too."""
        points = [Vector(p) for p in points]
        n = len(points)
        rows = []
        side = None
        for i, p in enumerate(points):
            way = (points[(i + 1) % n] - points[i - 1] if closed else points[min(i + 1, n - 1)] - points[max(i - 1, 0)]).normalized()
            if side is None:
                side = way.cross(Vector((0, 1, 0)) if abs(way.y) < 0.9 else Vector((1, 0, 0)))
            side = (side - way * side.dot(way)).normalized()
            up = side.cross(way)
            r = radius[i] if isinstance(radius, (list, tuple)) else radius
            rows.append([tuple(p + (side * math.cos(a) + up * math.sin(a)) * r) for a in (TAU * k / sides for k in range(sides))])
        if closed:
            rows.append(rows[0])
        self.sheet(rows, color, closed=True, out=tuple((points[0] + points[1]) / 2))
        if caps and not closed:
            self.poly(rows[0], color, tuple(points[0] - points[1]))
            self.poly(rows[-1], color, tuple(points[-1] - points[-2]))
        return self

    def turned(self, x, z, outline, color, sides=32, turn=0.0, inside=False):
        """Round and upright: an outline of (radius, height). `color` as in sheet(). `inside` shows the inside of a bowl instead."""
        rows = [[(x + max(r, .001) * math.cos(a), y, z + max(r, .001) * math.sin(a)) for a in (turn + TAU * k / sides for k in range(sides))] for r, y in outline]
        base = len(self.faces)
        self.sheet(rows, color, closed=True)
        middle = place(x, (min(y for _, y in outline) + max(y for _, y in outline)) / 2, z)
        volume = 0
        for f in self.faces[base:]:
            a, b, c, d = (self.verts[i] - middle for i in f)
            volume += a.cross(b).dot(c) + a.cross(c).dot(d)
        if (volume < 0) != inside:
            for f, uv in zip(self.faces[base:], self.uvs[base:]):
                f.reverse()
                uv.reverse()
        return self

    def ball(self, at, radii, color, sides=12, rings=7):
        x, y, z = at
        rx, ry, rz = radii if isinstance(radii, tuple) else (radii,) * 3
        rows = []
        for i in range(rings + 1):
            a = math.pi * i / rings
            rows.append([(x + rx * max(math.sin(a), .001) * math.cos(t), y + ry * math.cos(a), z + rz * max(math.sin(a), .001) * math.sin(t)) for t in (TAU * k / sides for k in range(sides))])
        return self.sheet(rows, color, closed=True, out=at)

    def bulb(self, at, radius, color=WARM, chase=0.0, along=0.0):
        """effects/bulbs.gdshader reads how much it blinks, and how far along the row it is."""
        t = (1 + 5 ** .5) / 2
        k = radius * 1.35 / math.hypot(1, t)
        ico = [(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)]
        base = len(self.verts)
        self.verts += [place(at[0] + a * k, at[1] + b * k, at[2] + c * k) for a, b, c in ico]
        for f in ((0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)):
            self.faces.append([base + i for i in f])
            self.uvs.append([(along, chase)] * 3)
            self.tints.append(color)
        return self

    def words(self, text, at, size, color):
        """Flat letters that face the front, centred on a point."""
        line = bpy.data.curves.new("words", "FONT")
        line.font = bpy.data.fonts.load(os.path.join(ROOT, "assets", "fonts", FONT), check_existing=True)
        line.body, line.size, line.align_x, line.align_y, line.resolution_u = text, size, "CENTER", "CENTER", 2
        ob = bpy.data.objects.new("words", line)
        scene.collection.objects.link(ob)
        me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        for p in me.polygons:
            self.poly([(at[0] + me.vertices[i].co.x, at[1] + me.vertices[i].co.y, at[2]) for i in p.vertices], color, (0, 0, 1))
        bpy.data.objects.remove(ob)
        return self

    def done(self):
        me = bpy.data.meshes.new(self.name)
        pivot = place(*self.pivot)
        me.from_pydata([v - pivot for v in self.verts], [], self.faces)
        uv = me.uv_layers.new(name="UVMap")
        tint = me.color_attributes.new("Tint", "FLOAT_COLOR", "CORNER")
        i = 0
        for uvs, c in zip(self.uvs, self.tints):
            for one in uvs:
                uv.data[i].uv = one
                tint.data[i].color = (*c, 1)
                i += 1
        me.validate()
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        bm.to_mesh(me)
        bm.free()
        me.materials.append(bpy.data.materials.get(self.mat) or bpy.data.materials.new(self.mat))
        me.shade_smooth()
        if self.sharp:
            me.set_sharp_from_angle(angle=math.radians(self.sharp))
        ob = bpy.data.objects.new(self.name, me)
        ob.location = pivot
        scene.collection.objects.link(ob)
        return ob


def ring(x, y, z, r, count, turn=0.0):
    return [(x + r * math.cos(a), y, z + r * math.sin(a)) for a in (turn + TAU * k / count for k in range(count))]


FONT = next(f for f in sorted(os.listdir(os.path.join(ROOT, "assets", "fonts"))) if f.endswith(".ttf"))

# --- the ground ---
X0, X1, Z0, Z1 = -135, 140, -112, 92                 # the lawn that gets light of its own
BEYOND = 300
lawn = Part("Lawn", "lawn")
lawn.poly([(X0, -.06, Z0), (X1, -.06, Z0), (X1, -.06, Z1), (X0, -.06, Z1)], WHITE, (0, 1, 0))
beyond = Part("Beyond", "lawn")
xs, zs = (X0 - BEYOND, X0, X1, X1 + BEYOND), (Z0 - BEYOND, Z0, Z1, Z1 + BEYOND)
for i in range(3):
    for j in range(3):
        if (i, j) != (1, 1):
            beyond.poly([(xs[i], -.06, zs[j]), (xs[i + 1], -.06, zs[j]), (xs[i + 1], -.06, zs[j + 1]), (xs[i], -.06, zs[j + 1])], WHITE, (0, 1, 0))


def paving_edge(a):
    """How far the paving reaches from (4, -10) that way: a big oval, and a yard behind it for the carnival games."""
    c, s = math.cos(a), math.sin(a)
    # the oval, 98 by 56 round (4, 0)
    p, q, r = (c / 98) ** 2 + (s / 56) ** 2, -10 * s / 56 ** 2, 100 / 56 ** 2 - 1
    far = (-q + math.sqrt(q * q - p * r)) / p
    wide, deep = 97, 49                              # the yard, round (4, -10) up to z = -59
    if s < 0:
        box = min(wide / max(abs(c), 1e-6), deep / max(-s, 1e-6))
        if -10 + box * s <= -37:
            far = max(far, box)
    return far


outline = [(4 + paving_edge(a) * math.cos(a), 0, -10 + paving_edge(a) * math.sin(a)) for a in (TAU * k / 160 for k in range(160))]
floor = Part("Floor", "paving")
for p, q in zip(outline, outline[1:] + outline[:1]):
    floor.poly([(4, 0, -10), p, q], WHITE, (0, 1, 0))
floor.done()
lawn.done()
beyond.done()
Part("Edging", "paint", sharp=50).tube([(x, -.05, z) for x, _, z in outline], .42, (.30, .28, .25), sides=6, closed=True).done()

bulbs = Part("Bulbs", "bulb", sharp=0)
lit = Part("Glows", "warm")                          # doorways, lit from inside
fixed = Part("Painted", "paint")                     # whatever stands still


def awning_edge(part, points, out, deep, colors, scallops=1):
    """A row of half-round flaps hanging from a line of points, one for each step, in turns of the colours."""
    for k, (p, q) in enumerate(zip(points, points[1:])):
        p, q = Vector(p), Vector(q)
        for j in range(scallops):
            a, b = p.lerp(q, j / scallops), p.lerp(q, (j + 1) / scallops)
            edge = [a, b] + [a.lerp(b, .5 + .5 * math.cos(t)) + Vector((0, -deep * (.45 + .55 * math.sin(t)), 0)) for t in (math.pi * i / 6 for i in range(7))]
            part.poly([tuple(e) for e in edge], colors[k % len(colors)], tuple(out(a.lerp(b, .5))))


# --- tents ---
def tent(name, x, z, r, h, colors, peak, panels=20):
    cloth = Part(name, "canvas", sharp=40)
    door = math.atan2(0 - z, 5 - x)                  # towards the middle of the park
    wide = .30 if r < 12 else .22
    # the roof hangs in a curve from its pole, and a little between its ropes
    steps = 7
    rows = []
    for i in range(steps + 1):
        t = i / steps
        y, out = h + peak * (.62 * t + .38 * t ** 3), r * 1.08 * (1 - t) + .3 * t
        rows.append([(x + (out - dip) * math.cos(a), y - dip * .5, z + (out - dip) * math.sin(a))
                     for k in range(panels * 2) for a, dip in [(door + TAU * k / (panels * 2), (k % 2) * r * .028 * math.sin(math.pi * min(1, t + .25)))]])
    cloth.sheet(rows, lambda i, k: shade(colors[(k // 2) % 2], .92 + .08 * ((k % 2) ^ (i % 2))), closed=True, out=(x, h, z))
    eave = [(x + r * 1.085 * math.cos(a), h + .02, z + r * 1.085 * math.sin(a)) for a in (door + TAU * k / panels for k in range(panels + 1))]
    awning_edge(cloth, eave, lambda p: (p.x - x, 0, p.z - z), r * .15, colors[::-1], 2)
    # the walls, in folds, with a way in
    count = panels * 4
    wall = [door + wide + (TAU - 2 * wide) * k / count for k in range(count + 1)]
    fold = lambda k, low: r * (1 + .012 * math.cos(k * math.pi / 2) * (1 + low))
    cloth.sheet([[(x + fold(k, low) * math.cos(a), y, z + fold(k, low) * math.sin(a)) for k, a in enumerate(wall)] for y, low in ((h, 0), (h * .5, .6), (h * .12, 1), (0, 1))],
                lambda i, k: colors[0] if i == 2 else (shade(colors[0], .9) if (k // 4) % 2 and len(colors) < 3 else CREAM), out=(x, h / 2, z))
    # drapes tied back on either side, and the light behind them
    for s in (-1, 1):
        rows = []
        for i in range(7):
            t = i / 6
            reach = wide * (1 - .72 * math.sin(math.pi * min(1, t * 1.25)) ** .8) if t < .8 else wide * (.28 + .2 * (t - .8) / .2)
            rows.append([(x + (r * 1.01 + .12 * math.cos(j * 2.2)) * math.cos(door + s * (wide - reach * (1 - j / 8) * .98)), h * (1 - t), z + (r * 1.01 + .12 * math.cos(j * 2.2)) * math.sin(door + s * (wide - reach * (1 - j / 8) * .98))) for j in range(9)])
        cloth.sheet(rows, shade(VIOLET if colors[0] != VIOLET else RED, 1.0), out=(x, h / 2, z))
    for i in range(6):
        a, b = door - wide + 2 * wide * i / 6, door - wide + 2 * wide * (i + 1) / 6
        for j, glow in enumerate((.35, .75, 1.0, .8)):
            lit.poly([(x + r * .96 * math.cos(c), h * (j + e) / 4, z + r * .96 * math.sin(c)) for c, e in ((a, 0), (b, 0), (b, 1), (a, 1))], shade((1, .55, .20), glow * (.7 if i in (0, 5) else 1)), (math.cos(door), 0, math.sin(door)))
    cloth.done()
    top = h + peak
    fixed.tube([(x, top - .5, z), (x, top + r * .34, z)], .13, GOLD)
    fixed.ball((x, top + r * .34, z), .26, GOLD, 10, 6)
    long, high = r * .34, r * .17
    fixed_flag = [[(x + .1 + long * i / 6, top + r * .32 - (high * j + i * .03) * (1 - .12 * i / 6), z + math.sin(i * 1.1) * .12 * i / 3) for i in range(7)] for j in (0, 1)]
    flags.sheet(fixed_flag, colors[0], out=(x, top, z - 9))
    for k in range(panels // 2):                     # its ropes, to pegs in the ground
        a = door + TAU * (k + .5) / (panels // 2)
        fixed.tube([(x + r * 1.08 * math.cos(a), h - .05, z + r * 1.08 * math.sin(a)), (x + r * 1.28 * math.cos(a), .15, z + r * 1.28 * math.sin(a))], .045, (.42, .38, .30), sides=5, caps=False)
        fixed.tube([(x + r * 1.27 * math.cos(a), .4, z + r * 1.27 * math.sin(a)), (x + r * 1.30 * math.cos(a), -.1, z + r * 1.30 * math.sin(a))], .09, WOOD, sides=6)
    n = int(r * 4)
    for k, p in enumerate(ring(x, h + .12, z, r * 1.12, n)):
        bulbs.bulb(p, .17, along=k / 4)


flags = Part("Flags", "flag", sharp=0)
R, T, G, B, V = (RED, CREAM), (TEAL, CREAM), (GOLD, RED), (BLUE, CREAM), (VIOLET, GOLD)
TENTS = ((-34, -66, 9, 7, T, 8), (-9, -70, 11, 8, V, 10), (17, -66, 8.5, 6.5, B, 8), (84, -44, 9, 7, G, 8), (80, -18, 8, 6, B, 7.5), (86, 6, 9, 7, R, 8), (77, 27, 6, 5, T, 6),
         (-64, -28, 7.5, 6, G, 7), (-72, -7, 8.5, 6.5, B, 8), (-66, 15, 7, 5.5, R, 6.5), (-70, 36, 6, 5, V, 6))
for i, (x, z, r, h, colors, peak) in enumerate(TENTS):
    tent("Tent%d" % i, x, z, r, h, colors, peak)
tent("BigTop", 58, -64, 17, 9, R, 13, panels=28)

# --- the merry-go-round. All of it turns but its foot: see tools/build_theme_park.gd ---
CX, CZ = MERRY
fixed.turned(CX, CZ, [(0, .32), (6.9, .32), (7.0, .25), (7.0, 0)], (.20, .19, .18), 64)
pivot = (CX, 0, CZ)
body = Part("MerryBody", "paint", pivot)
body.turned(CX, CZ, [(0, 1.02), (6.55, 1.02), (6.7, .98), (6.75, .9), (6.62, .86), (6.62, .5), (6.75, .45), (6.7, .36), (0, .36)], lambda i, k: GOLD if i in (1, 2, 3, 5, 6) else (RED if (k // 2) % 2 else shade(CREAM, .95)) if i == 4 else WOOD, 64)
for k in range(32):                                  # its boards
    a = TAU * k / 32
    body.poly([(CX + q * math.cos(b), 1.035, CZ + q * math.sin(b)) for q, b in ((2.0, a + .008), (6.5, a + .004), (6.5, a + TAU / 32 - .004), (2.0, a + TAU / 32 - .008))], shade(WOOD, random.uniform(.75, 1.15)), (0, 1, 0))
body.turned(CX, CZ, [(1.75, 10.4), (1.75, 9.5), (2.05, 9.3), (2.05, 8.9), (1.75, 8.7), (1.75, 2.1), (2.1, 1.9), (2.1, 1.03)], lambda i, k: GOLD if i in (1, 2, 3, 5) else (RED if k % 2 else TEAL) if i == 6 else CREAM, 12, TAU / 24)
glass = Part("MerryMirrors", "mirror", pivot)
for k in range(12):
    a = TAU * k / 12
    c, s = math.cos(a), math.sin(a)
    at, side = Vector((CX + 1.72 * c, 0, CZ + 1.72 * s)), Vector((-s, 0, c))
    oval = lambda r, high, out: [tuple(at + Vector((c, 0, s)) * out + side * (r * math.cos(t)) + Vector((0, 5.6 + high * math.sin(t), 0))) for t in (TAU * j / 20 for j in range(20))]
    body.poly(oval(.40, 2.5, .0), GOLD, (c, 0, s))
    glass.poly(oval(.32, 2.36, .03), (.75, .78, .82), (c, 0, s))
glass.done()
canopy = Part("MerryCanopy", "canvas", pivot, sharp=40)
n = 20
rows = []
for i in range(6):
    t = i / 5
    rows.append([(CX + (7.9 * (1 - t) + .5 * t - (k % 2) * .16 * (1 - t)) * math.cos(TAU * k / (2 * n)), 11.3 + 3.0 * (.6 * t + .4 * t ** 2.5) - (k % 2) * .1, CZ + (7.9 * (1 - t) + .5 * t - (k % 2) * .16 * (1 - t)) * math.sin(TAU * k / (2 * n))) for k in range(2 * n)])
canopy.sheet(rows, lambda i, k: (RED, CREAM)[(k // 2) % 2], closed=True, out=(CX, 10, CZ))
canopy.sheet([ring(CX, 11.2, CZ, 7.75, 2 * n), ring(CX, 10.6, CZ, 1.8, 2 * n)], shade(CREAM, .8), closed=True, out=(CX, 13, CZ))   # its ceiling
canopy.done()
for k in range(n):                                   # the painted boards round its edge
    a, b = TAU * k / n, TAU * (k + 1) / n
    p, q = Vector((CX + 7.95 * math.cos(a), 0, CZ + 7.95 * math.sin(a))), Vector((CX + 7.95 * math.cos(b), 0, CZ + 7.95 * math.sin(b)))
    way = ((p + q) / 2 - Vector((CX, 0, CZ))).normalized()
    high = lambda f: 1.55 + .38 * math.sin(math.pi * f)
    for grow, out, color in ((0, 0, GOLD), (.14, .05, (RED, TEAL, CREAM, BLUE)[k % 4])):
        top = [p.lerp(q, grow / 2.5 + (1 - grow / 1.25) * f / 8) + Vector((0, 10.05 + high(f / 8) - grow, 0)) + way * out for f in range(9)]
        bottom = [p.lerp(q, 1 - grow / 2.5) + Vector((0, 10.05 + grow, 0)) + way * out, p.lerp(q, grow / 2.5) + Vector((0, 10.05 + grow, 0)) + way * out]
        body.poly([tuple(v) for v in top + bottom], color, tuple(way))
    body.poly([tuple(v) for v in [p.lerp(q, f / 8) + Vector((0, 10.05 + high(f / 8), 0)) for f in range(9)] + [q + Vector((0, 10.05, 0)), p + Vector((0, 10.05, 0))]], shade(CREAM, .6), tuple(-way))
    mid = (p + q) / 2 + Vector((0, 10.95, 0)) + way * .08
    star = [mid + way.cross(Vector((0, 1, 0))) * (.42 if j % 2 else .18) * math.cos(TAU * j / 10) + Vector((0, (.42 if j % 2 else .18) * math.sin(TAU * j / 10), 0)) for j in range(10)]
    for j in range(10):
        body.poly([tuple(mid), tuple(star[j]), tuple(star[(j + 1) % 10])], GOLD, tuple(way))
    body.ball(tuple(p + Vector((0, 11.75, 0))), .17, GOLD, 8, 5)
body.turned(CX, CZ, [(.02, 16.1), (.1, 15.7), (.32, 15.45), (.32, 15.2), (.1, 14.95), (.55, 14.4), (.62, 14.1)], GOLD, 16)
merry_bulbs = Part("MerryBulbs", "bulb", pivot, sharp=0)
for k, p in enumerate(ring(CX, 10.12, CZ, 8.08, 60)):
    merry_bulbs.bulb(p, .14, chase=1, along=k / 3)
for k, p in enumerate(ring(CX, .68, CZ, 6.78, 48)):
    merry_bulbs.bulb(p, .12, chase=1, along=-k / 3)
for k in range(12):
    a = TAU * (k + .5) / 12
    for j in range(8):
        merry_bulbs.bulb((CX + 1.86 * math.cos(a), 2.5 + j * .85, CZ + 1.86 * math.sin(a)), .09, along=j / 3)
for k, p in enumerate(ring(CX, 11.0, CZ, 5.2, 20)):
    merry_bulbs.bulb((p[0], 10.88, p[2]), .13)
merry_bulbs.done()

# The horses: the statue, turned to gallop and made much simpler
bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "assets", "models", "horse_statue_01", "horse_statue_01.gltf"))
statue = next(o for o in scene.objects if o.type == "MESH" and o.name.startswith("horse_statue"))
source = bmesh.new()
source.from_mesh(statue.data)
bpy.data.objects.remove(statue)
bmesh.ops.remove_doubles(source, verts=source.verts, dist=1e-5)
bmesh.ops.bisect_plane(source, geom=source.verts[:] + source.edges[:] + source.faces[:], plane_co=(0, 0, .0215), plane_no=(0, 0, -1), clear_outer=True)
spine, over = Vector((.065, 0, -.060)).normalized(), Vector((.060, 0, .065)).normalized()   # along its back, and out of it
saddle_at = Vector((.006, 0, .128))


def simpler(bm, faces):
    me = bpy.data.meshes.new("horse")
    bm.to_mesh(me)
    ob = bpy.data.objects.new("horse", me)
    scene.collection.objects.link(ob)
    less = ob.modifiers.new("less", "DECIMATE")
    less.ratio = min(1, faces / max(1, sum(len(p.vertices) - 2 for p in me.polygons)))
    out = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(ob)
    return [v.co.copy() for v in out.vertices], [tuple(p.vertices) for p in out.polygons]


def dressed(deep, half, puff):
    """What lies over its back: the horse's own skin there, a little further out."""
    bm = source.copy()
    for v in bm.verts:
        v.normal_update()
    off = [f for f in bm.faces if abs((f.calc_center_median() - saddle_at).dot(spine)) > half or (f.calc_center_median() - saddle_at).dot(over) < -deep or (f.calc_center_median() - saddle_at).dot(over) > .03]
    out = {v: v.co + v.normal * puff for v in bm.verts}
    for v, p in out.items():
        v.co = p
    bmesh.ops.delete(bm, geom=off, context="FACES")
    return bm


skins = [(simpler(source, 1700), None), (simpler(dressed(.040, .019, .0022), 420), 0), (simpler(dressed(.019, .012, .0048), 200), 1)]
SIZE = 10 * 1.62                                     # from its own metres to the game's units
turn = Matrix.Rotation(math.radians(-33), 4, "Y")    # its nose comes down
middle = Vector((.006, 0, .112))
for k in range(10):
    a = TAU * k / 10
    x, z, y = CX + 5.0 * math.cos(a), CZ + 5.0 * math.sin(a), 3.15 + .95 * (k % 2)
    horse = Part("MerryHorse%d" % k, "gloss", pivot, sharp=50)
    coat = ((.80, .77, .72), (.80, .77, .72), (.36, .17, .075), (.80, .77, .72), (.13, .12, .12))[k % 5]
    cloths = ((RED, GOLD), (TEAL, GOLD), (VIOLET, GOLD), (GOLD, RED), (BLUE, GOLD))[k % 5]
    for (verts, faces), which in skins:
        base = len(horse.verts)
        for v in verts:
            p = turn @ (v - middle) * SIZE           # facing -x, its left and right along y
            ahead, side = -p.x, p.y
            horse.verts.append(place(x + ahead * -math.sin(a) + side * math.cos(a), y + p.z, z + ahead * math.cos(a) + side * math.sin(a)))
        for f in faces:
            horse.faces.append([base + i for i in f])
            horse.uvs.append([(0, 0)] * len(f))
            m = sum((verts[i] for i in f), Vector()) / len(f)
            mane = m.z > .172 and m.x > -.012 or m.x > .060 and m.z < .10
            horse.tints.append(cloths[which] if which is not None else shade(coat, .5) if mane and k % 5 != 1 else GOLD if mane else coat)
    horse.done()
    body.tube([(x, 1.0, z), (x, 11.05, z)], .085, GOLD, caps=False)
source.free()
body.done()

# --- the drop tower ---
TX, TZ = TOWER
steel = Part("TowerFrame", "paint")
steel.turned(TX, TZ, [(0, .5), (1.55, .5), (1.7, .42), (1.8, .1), (1.8, 0)], lambda i, k: GOLD if i == 1 else VIOLET, 32)
posts = [(a, b) for a in (-.7, .7) for b in (-.7, .7)]
for a, b in posts:
    steel.tube([(TX + a, .4, TZ + b), (TX + a, TOWER_TOP, TZ + b)], .17, WHITE, sides=10)
for k in range(18):
    y = .5 + k * 1.472
    for s, axis in ((-1, 0), (1, 0), (-1, 1), (1, 1)):
        zig = 1 if (k % 2) ^ (s > 0) else -1
        ends = [(TX - .7 * zig, y, TZ + .7 * s), (TX + .7 * zig, y + 1.472, TZ + .7 * s)] if axis == 0 else [(TX + .7 * s, y, TZ - .7 * zig), (TX + .7 * s, y + 1.472, TZ + .7 * zig)]
        steel.tube(ends, .07, RED, sides=6, caps=False)
        flat = [(TX - .7, y, TZ + .7 * s), (TX + .7, y, TZ + .7 * s)] if axis == 0 else [(TX + .7 * s, y, TZ - .7), (TX + .7 * s, y, TZ + .7)]
        steel.tube(flat, .06, RED, sides=6, caps=False)
T0 = TOWER_TOP
steel.turned(TX, TZ, [(0, T0 + 2.5), (.5, T0 + 2.35), (1.5, T0 + 1.75), (1.95, T0 + 1.6), (1.95, T0 + 1.4), (1.7, T0 + 1.35), (1.7, T0 + .25), (1.95, T0 + .2), (1.95, T0), (0, T0)],
             lambda i, k: GOLD if i in (2, 3, 4, 6, 7) else (RED, CREAM)[k % 2] if i == 5 else RED, 16)
steel.tube([(TX, T0 + 2.4, TZ), (TX, T0 + 3.2, TZ)], .09, GOLD)
steel.done()
for k, p in enumerate(ring(TX, T0 + .8, TZ, 1.82, 16)):
    bulbs.bulb(p, .15, chase=1, along=k / 2)
for a, b in posts:
    for y in range(18):
        bulbs.bulb((TX + a * 1.3, 1.9 + y * 1.4, TZ + b * 1.3), .15, chase=1, along=-y / 4)
bulbs.bulb((TX, T0 + 3.35, TZ), .34, (1, .05, .03), chase=2)

# --- its ring of seats. scripts/drop_ring.gd moves it, so its underside is at height 0 here. Only the tube it ends in comes down to the cars ---
RING, TUBE = 6.1, .3                                 # as in scripts/drop_ring.gd
seats = Part("RingSeats", "gloss", (TX, 0, TZ))
seats.tube(ring(TX, TUBE, TZ, RING, 72), TUBE, VIOLET, sides=10, closed=True)
seats.tube(ring(TX, 1.9, TZ, 1.9, 32), .18, STEEL, sides=8, closed=True)
glint = Part("RingBulbs", "bulb", (TX, 0, TZ))
for k in range(12):
    a = TAU * k / 12
    out, side = Vector((math.cos(a), 0, math.sin(a))), Vector((-math.sin(a), 0, math.cos(a)))
    at = lambda r, y, s=0.0: tuple(Vector((TX, y, TZ)) + out * r + side * s)
    seats.box(at(RING + .15, .78), (1.3, .18, .9), (RED, GOLD, TEAL)[k % 3], x=side)
    seats.box(at(RING - .35, 1.45), (1.3, 1.5, .2), (RED, GOLD, TEAL)[k % 3], x=side)
    for s in (-.4, .4):
        seats.tube([at(RING - .25, 2.0, s), at(RING + .3, 1.85, s), at(RING + .42, 1.05, s)], .08, DARK, sides=6)
    seats.tube([at(RING, TUBE, 0), at(RING - .25, .75, 0)], .1, STEEL, sides=6)
    seats.tube([at(RING - .45, 1.9), at(1.9, 1.9)], .09, STEEL, sides=6, caps=False)
    glint.bulb(at(RING - .35, 2.38), .15, chase=1, along=k / 2)
for k, p in enumerate(ring(TX, TUBE, TZ, RING + TUBE, 48)):
    glint.bulb(p, .1, chase=1, along=k / 3)
seats.done()
glint.done()

# --- carnival games along the back ---
fixed.done()
fixed = Part("PaintedGames", "paint")              # apart, so that whatever is out of sight needn't be drawn


def bear(x, y, z, color, k=1.0):
    face = shade(color, 1.5)
    fixed.ball((x, y + .75 * k, z), (.62 * k, .72 * k, .55 * k), color, 8, 5).ball((x, y + 1.8 * k, z + .05), (.52 * k, .48 * k, .46 * k), color, 8, 5).ball((x, y + 1.7 * k, z + .46 * k), (.22 * k, .18 * k, .16 * k), face, 7, 4)
    fixed.ball((x, y + .72 * k, z + .32 * k), (.38 * k, .46 * k, .3 * k), face, 7, 4).ball((x, y + 1.78 * k, z + .62 * k), .07 * k, DARK, 5, 3)
    for s in (-1, 1):
        fixed.ball((x + s * .4 * k, y + 2.2 * k, z), (.19 * k, .19 * k, .1 * k), color, 6, 4).ball((x + s * .19 * k, y + 1.95 * k, z + .44 * k), .06 * k, DARK, 5, 3)
        fixed.ball((x + s * .62 * k, y + .95 * k, z + .2 * k), (.2 * k, .42 * k, .2 * k), color, 6, 4).ball((x + s * .38 * k, y + .2 * k, z + .45 * k), (.24 * k, .22 * k, .42 * k), color, 6, 4)


def stall(name, x, z, colors, sign):
    cloth = Part(name, "canvas", sharp=40)
    for k in range(12):                              # the front, in planks, with a counter on it
        fixed.box((x - 5.5 + k, 1.5, z + 2.4), (.97, 3, .22), shade(colors[0], random.uniform(.85, 1.05)))
        if k % 2 == 0:
            a, b = x - 5 + k, z + 2.53
            fixed.poly([(a, .6, b), (a + .75, 1.5, b), (a, 2.4, b), (a - .75, 1.5, b)], CREAM if colors[1] != CREAM or colors[0] != CREAM else GOLD, (0, 0, 1))
    fixed.box((x, 3.12, z + 2.1), (12.5, .24, 1.9), WOOD)
    for k in range(-1, 2, 2):
        fixed.box((x + k * 5.95, 5.1, z + 2.45), (.34, 10.2, .34), CREAM).box((x + k * 5.95, 5.1, z - 2.45), (.34, 10.2, .34), CREAM)
        fixed.box((x + k * 5.95, 5.1, z), (.12, 10.2, 4.7), shade(colors[0], .8))
    for k in range(12):
        fixed.box((x - 5.5 + k, 5.2, z - 2.5), (.99, 10.4, .12), shade(VIOLET, .75 if k % 2 else 1.0))
    for y in (3.3, 6.3):
        fixed.box((x, y, z - 1.7), (11.6, .16, 1.4), WOOD)
    slope = [[(x - 6.5 + 13 * k / 20, 11.9 - 3.1 * t - .22 * math.sin(math.pi * t), z - 2.6 + 7 * t) for k in range(21)] for t in (i / 5 for i in range(6))]
    cloth.sheet(slope, lambda i, k: colors[(k // 2) % 2], out=(x, 0, z))
    awning_edge(cloth, [slope[-1][k] for k in range(0, 21, 2)], lambda p: (0, 0, 1), 1.15, colors, 1)
    cloth.done()
    for k in (-1, 1):
        fixed.tube([(x + k * 6.2, 8.7, z + 4.3), (x + k * 5.95, 6.6, z + 2.6)], .09, STEEL, sides=6)
    wide = 9.4
    fixed.box((x, 12.3, z + .3), (wide, 2.3, .22), GOLD).box((x, 12.3, z + .38), (wide - .35, 1.95, .22), shade(VIOLET, .8))
    fixed.words(sign, (x, 12.3, z + .51), 1.45, CREAM)
    for k in range(14):
        for y in (11.1, 13.5):
            bulbs.bulb((x - wide / 2 + wide * k / 13, y, z + .45), .12, chase=1, along=k / 3 * (1 if y > 12 else -1))
    for k in range(13):
        bulbs.bulb((x - 6 + k, 8.85, z + 4.55), .16)


BACK = -46
stall("StallCans", -26, BACK, (RED, CREAM), "Tin Can Alley")
for c in (-3.6, 0, 3.6):
    for row in range(3):
        for k in range(3 - row):
            x, y = -26 + c + (k - (2 - row) / 2) * .95, 3.38 + row * 1.02
            fixed.turned(x, BACK - 1.6, [(0, y + .98), (.38, y + .98), (.42, y + .93), (.42, y + .05), (.38, y)], lambda i, j, odd=(k + row) % 2: (RED if odd else BLUE) if i == 2 else STEEL, 14)
for k in range(6):
    bear(-26 - 4.6 + k * 1.84, 6.4, BACK - 1.6, (BROWN, TEAL, PINK)[k % 3], .9)
stall("StallBears", -9, BACK, (TEAL, CREAM), "Win a Bear")
for k in range(10):
    bear(-9 - 4.7 + (k % 5) * 2.35, (3.4, 6.4)[k // 5], BACK - 1.5, (BROWN, PINK, BLUE, (.62, .48, .30), LIME)[(k * 2) % 5], 1.05)
stall("StallHoops", 8, BACK, (GOLD, RED), "Hoopla")
for k in range(12):
    x, z = 8 - 4.4 + (k % 6) * 1.75, BACK + 2.2 - (k // 6) * .8
    fixed.turned(x, z, [(0, 4.9), (.1, 4.9), (.11, 4.4), (.27, 4.0), (.28, 3.3), (0, 3.25)], ((.02, .25, .08), BLUE, BROWN)[k % 3], 12)
    if k % 4 == 1:
        fixed.tube(ring(x, 3.75, z, .42, 16), .05, (RED, GOLD, LIME)[k // 4], sides=6, closed=True)
for k in range(6):
    bear(8 - 4.6 + k * 1.84, 6.4, BACK - 1.6, (LIME, VIOLET, BROWN)[k % 3], .9)
stall("StallDucks", 25, BACK, (BLUE, CREAM), "Hook a Duck")
fixed.box((25, 3.5, BACK + 1.6), (11, .55, 2.4), (.10, .35, .62))
for k in range(10):
    x, z = 25 - 4.9 + k * 1.08, BACK + 1.6 + (.55 if k % 2 else -.5)
    yellow = (.85, .55, .02)
    fixed.ball((x, 4.05, z), (.5, .33, .34), yellow, 10, 6).ball((x + .3, 4.5, z), .25, yellow, 10, 6).ball((x + .56, 4.46, z), (.14, .06, .1), (.85, .22, .01), 8, 4).ball((x - .45, 4.2, z), (.18, .16, .14), yellow, 8, 4)
for k in range(6):
    bear(25 - 4.6 + k * 1.84, 6.4, BACK - 1.6, (PINK, BLUE, (.62, .48, .30))[k % 3], .9)

# --- the big wheel. Its rims turn, and its seats hang from them: see tools/build_theme_park.gd ---
WX, WY, WZ = WHEEL
legs = Part("WheelLegs", "paint")
for s in (-1, 1):
    for k in (-10, 10):
        legs.tube([(WX + k, 0, WZ + s * 4.2), (WX, WY, WZ + s * 2.3)], [.55, .4], RED, sides=10)
        legs.box((WX + k, .25, WZ + s * 4.2), (2, .5, 2), (.30, .29, .28))
    for t in (.3, .58, .8):
        legs.tube([(WX - 10 * (1 - t), WY * t, WZ + s * (4.2 - 1.9 * t)), (WX + 10 * (1 - t), WY * t, WZ + s * (4.2 - 1.9 * t))], .2, RED, sides=8)
legs.tube([(WX, WY, WZ - 2.7), (WX, WY, WZ + 2.7)], .62, GOLD, sides=16)
legs.done()
wheel = Part("WheelRims", "paint", WHEEL)
wheel_bulbs = Part("WheelBulbs", "bulb", WHEEL, sharp=0)
spoke = lambda k, r, s: (WX + r * math.cos(TAU * k / SEATS), WY + r * math.sin(TAU * k / SEATS), WZ + s * 1.5)
circle = lambda r, s, n: [(WX + r * math.cos(TAU * k / n), WY + r * math.sin(TAU * k / n), WZ + s * 1.5) for k in range(n)]
for s in (-1, 1):
    wheel.tube(circle(WHEEL_R, s, 84), .24, WHITE, sides=8, closed=True).tube(circle(WHEEL_R * .88, s, 70), .15, WHITE, sides=6, closed=True).tube(circle(3.2, s, 28), .16, GOLD, sides=6, closed=True)
    for k in range(SEATS):
        wheel.tube([spoke(k, .6, s), spoke(k, WHEEL_R, s)], .13, WHITE, sides=6, caps=False)
        wheel.tube([spoke(k, WHEEL_R * .88, s), spoke(k + .5, WHEEL_R, s), spoke(k + 1, WHEEL_R * .88, s)], .08, WHITE, sides=5, caps=False)
    for k in range(84):
        a = TAU * k / 84
        wheel_bulbs.bulb((WX + WHEEL_R * math.cos(a), WY + WHEEL_R * math.sin(a), WZ + s * 1.82), .22, chase=1, along=k / 6)
    for k in range(SEATS):
        for j in range(1, 7):
            wheel_bulbs.bulb((WX + j * 2.7 * math.cos(TAU * k / SEATS), WY + j * 2.7 * math.sin(TAU * k / SEATS), WZ + s * 1.72), .17, (RED, WARM, (.15, .55, 1))[k % 3] if k % 3 == 1 else ((1, .12, .06) if k % 3 == 0 else (.15, .5, 1)), chase=1, along=-j / 2)
for k in range(SEATS):
    wheel.tube([spoke(k, WHEEL_R, -1), spoke(k, WHEEL_R, 1)], .14, GOLD, sides=8, caps=False)
    wheel.tube([spoke(k, WHEEL_R * .88, -1), spoke(k, WHEEL_R * .88, 1)], .1, WHITE, sides=6, caps=False)
wheel.done()
wheel_bulbs.done()
for k in range(SEATS):
    x, y, z = spoke(k, WHEEL_R, 0)[0], spoke(k, WHEEL_R, 0)[1], WZ
    color = (RED, TEAL, GOLD, VIOLET)[k % 4]
    seat = Part("WheelSeat%d" % k, "paint", (x, y, z))
    seat.turned(x, z, [(1.28, y - 2.45), (1.36, y - 2.5), (1.36, y - 2.62), (1.28, y - 2.7), (1.15, y - 3.7), (.75, y - 3.95), (0, y - 4.0)], lambda i, j, c=color: GOLD if i < 3 else c if (j // 2) % 2 else shade(c, .75), 20)
    seat.turned(x, z, [(1.28, y - 2.45), (1.1, y - 3.4), (0, y - 3.45)], shade(color, .5), 20, inside=True)
    seat.turned(x, z, [(.05, y - .15), (.6, y - .5), (1.45, y - .8), (1.45, y - .92), (0, y - .85)], lambda i, j, c=color: (c, CREAM)[(j // 2) % 2] if i < 2 else GOLD, 20)
    for p in ring(x, 0, z, 1.2, 4, .78):
        seat.tube([(p[0], y - .85, p[2]), (p[0], y - 2.5, p[2])], .06, GOLD, sides=6, caps=False)
    seat.tube([(x, y - .2, z - .9), (x, y, z - .9), (x, y, z + .9), (x, y - .2, z + .9)], .07, STEEL, sides=6)
    seat.tube([(x, y, z), (x, y - .3, z)], .1, STEEL, sides=6)
    seat.done()

# --- strings of bulbs between posts ---
POLES = ((-50, 13, -42), (-16, 14, -39.5), (18, 14, -39.5), (50, 13, -42))
wires = Part("Wires", "paint")
for a, b in zip(POLES, POLES[1:]):
    line = [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t - 12 * t * (1 - t), a[2] + (b[2] - a[2]) * t) for t in (k / 22 for k in range(23))]
    wires.tube(line, .04, DARK, sides=4, caps=False)
    for k, p in enumerate(line[1:-1]):
        bulbs.bulb((p[0], p[1] - .2, p[2]), .2, ((1, .62, .24), (1, .16, .08), (.25, .9, .2), (.2, .5, 1))[k % 4])
wires.done()
for x, y, z in POLES:
    fixed.tube([(x, 0, z), (x, y + .3, z)], [.2, .13], (.05, .06, .07), sides=10).ball((x, y + .4, z), .24, GOLD, 10, 6)
    fixed.turned(x, z, [(0, .6), (.3, .6), (.5, .2), (.5, 0)], (.05, .06, .07), 12)

# --- a popcorn cart with balloons, and a ticket booth, between the front and the start straight ---
PX, PZ = -7, 19
fixed.done()
fixed = Part("PaintedFront", "paint")
for s in (-1, 1):
    fixed.box((PX, 1.55, PZ + s * .78), (3.2, 1.3, .1), RED).box((PX + s * 1.55, 1.55, PZ), (.1, 1.3, 1.56), RED)
    fixed.tube([(PX + .7 + .75 * math.cos(t), .78 + .75 * math.sin(t), PZ + s * .98) for t in (TAU * k / 24 for k in range(24))], .07, GOLD, sides=6, closed=True)
    for k in range(4):
        c, d = .72 * math.cos(TAU * k / 8), .72 * math.sin(TAU * k / 8)
        fixed.tube([(PX + .7 - c, .78 - d, PZ + s * .98), (PX + .7 + c, .78 + d, PZ + s * .98)], .035, GOLD, sides=5, caps=False)
    for q in (-1, 1):
        fixed.box((PX + q * 1.5, 3.1, PZ + s * .72), (.12, 1.9, .12), GOLD)
    fixed.tube([(PX - 1.5, 1.9, PZ + s * .6), (PX - 2.5, 2.1, PZ + s * .6)], .07, WOOD, sides=6)
fixed.tube([(PX - 1.2, .9, PZ), (PX - 1.2, 0, PZ)], .08, GOLD, sides=6).tube([(PX + .7, .78, PZ - 1), (PX + .7, .78, PZ + 1)], .07, STEEL, sides=6)
fixed.box((PX, 2.24, PZ), (3.3, .1, 1.7), GOLD)
for k in range(120):                                 # the popcorn
    x, z = PX + random.uniform(-1.3, 1.3), PZ + random.uniform(-.6, .6)
    fixed.ball((x, 2.35 + random.random() ** 1.5 * (1.1 - .45 * abs(x - PX)) * .9, z), random.uniform(.08, .13), random.choice(((.85, .72, .42), (.9, .84, .66), (.82, .62, .25))), 5, 3)
cart = Part("CartRoof", "canvas")
rows = [[(PX + sx * (2.0 * (1 - t) + .1 * t), 4.1 + 1.0 * t ** 1.2, PZ + sz * (1.25 * (1 - t) + .1 * t)) for sx, sz in [(math.cos(a), math.sin(a)) for a in (TAU * k / 16 for k in range(16))]] for t in (0, .35, .7, 1)]
cart.sheet(rows, lambda i, k: (RED, CREAM)[k % 2], closed=True, out=(PX, 4, PZ))
awning_edge(cart, rows[0] + rows[0][:1], lambda p: (p.x - PX, 0, p.z - PZ), .35, (CREAM, RED))
cart.done()
for k in range(16):
    bulbs.bulb(tuple(Vector(rows[0][k]) + Vector((0, .05, 0))), .07)
glass = Part("CartGlass", "glass")
for s in (-1, 1):
    glass.poly([(PX - 1.45, 2.3, PZ + s * .74), (PX + 1.45, 2.3, PZ + s * .74), (PX + 1.45, 4.0, PZ + s * .74), (PX - 1.45, 4.0, PZ + s * .74)], WHITE, (0, 0, s))
glass.done()
balloons = Part("Balloons", "gloss", sharp=0)
for k in range(13):
    a, r = k * 2.4, .5 + .32 * math.sqrt(k)
    p = Vector((PX - 2.3 + r * math.cos(a), 6.6 + .5 * math.sin(k * 1.9) - .16 * r, PZ + r * math.sin(a)))
    color = (RED, BLUE, GOLD, LIME, PINK, VIOLET, TEAL)[k % 7]
    balloons.turned(p.x, p.z, [(.01, p.y + .62), (.25, p.y + .57), (.44, p.y + .36), (.5, p.y + .08), (.44, p.y - .22), (.27, p.y - .5), (.08, p.y - .68), (.1, p.y - .76), (0, p.y - .76)], color, 14)
    fixed.tube([tuple(p - Vector((0, .75, 0))), tuple(p.lerp(Vector((PX - 2.3, 2.1, PZ)), .5)), (PX - 2.3, 2.1, PZ)], .012, WHITE, sides=3, caps=False)
balloons.done()

BX, BZ = 22, 19.5
for k in range(8):
    a = TAU * (k + .5) / 8
    c, s = math.cos(a), math.sin(a)
    p, q = TAU * k / 8, TAU * (k + 1) / 8
    wall = lambda r, y: [(BX + r * math.cos(t), y, BZ + r * math.sin(t)) for t in (p, q)]
    window = k in (1, 2)                             # towards the front
    for y0, y1, color in ((0, .5, VIOLET), (.5, 2.3, (RED, CREAM)[k % 2]), (2.3, 4.3, None if window else (RED, CREAM)[k % 2]), (4.3, 5.2, VIOLET)):
        if color:
            a0, a1 = wall(1.7, y0), wall(1.7, y1)
            fixed.poly([a0[0], a0[1], a1[1], a1[0]], color, (c, 0, s))
        else:
            a0, a1 = wall(1.45, y0), wall(1.45, y1)
            lit.poly([a0[0], a0[1], a1[1], a1[0]], (1, .58, .22), (c, 0, s))
    fixed.tube([(BX + 1.7 * math.cos(p), 0, BZ + 1.7 * math.sin(p)), (BX + 1.7 * math.cos(p), 5.2, BZ + 1.7 * math.sin(p))], .09, GOLD, sides=6)
    bulbs.bulb((BX + 2.05 * math.cos(p), 5.35, BZ + 2.05 * math.sin(p)), .11, chase=1, along=k / 2)
    bulbs.bulb((BX + 1.95 * c, 5.35, BZ + 1.95 * s), .11, chase=1, along=(k + .5) / 2)
fixed.turned(BX, BZ, [(0, 7.9), (.1, 7.7), (.25, 7.5), (.12, 7.3), (.5, 6.7), (1.3, 5.9), (2.1, 5.45), (2.1, 5.2), (0, 5.2)], lambda i, k: GOLD if i < 3 or i > 5 else (RED, CREAM)[k % 2], 16)
fixed.box((BX, 4.75, BZ + 1.72), (2.3, .75, .12), CREAM).words("Tickets", (BX, 4.75, BZ + 1.80), .62, RED)
fixed.box((BX, 2.3, BZ + 1.75), (2.0, .1, .6), GOLD)

fixed.done()
bulbs.done()
lit.done()
flags.done()


# --- trees ---
def foliage(name, clumps):
    """Cards of leaves over the outside of some balls, as in blender/park.py: each is (x, y, z), its three radii, how many cards, and their size."""
    bm = bmesh.new()
    uv, tint = bm.loops.layers.uv.new("UVMap"), bm.loops.layers.float_color.new("Tint")
    normals = []
    for at, radii, count, size in clumps:
        for i in range(count):
            y = 1 - 2 * (i + .5) / count
            a = i * 2.39996 + random.uniform(-.2, .2)
            out = Vector((math.cos(a) * math.sqrt(1 - y * y), y, math.sin(a) * math.sqrt(1 - y * y)))
            depth = random.uniform(.72, 1)
            p = Vector([at[k] + out[k] * radii[k] * depth for k in range(3)])
            face = (out + Vector([random.uniform(-.55, .55) for _ in range(3)])).normalized()
            side = face.cross(Vector([random.uniform(-1, 1) for _ in range(3)])).normalized()
            up = face.cross(side)
            s = size * random.uniform(.75, 1.2) / 2
            f = bm.faces.new([bm.verts.new(place(*(p + side * s * u + up * s * v))) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
            dark = (.55 + .45 * (depth - .72) / .28) * (.8 + .2 * (out.y + 1) / 2) * random.uniform(.85, 1)
            for corner, (u, v) in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))):
                corner[uv].uv = (.01 + .98 * u) / 2, .01 + .98 * v
                corner[tint] = (dark, dark, dark, 1)
            normals += [place(*(out + Vector((0, .35, 0)))).normalized()] * 4
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(bpy.data.materials.get("leaves") or bpy.data.materials.new("leaves"))
    me.shade_smooth()
    me.normals_split_custom_set(normals)
    scene.collection.objects.link(bpy.data.objects.new(name, me))


bark = Part("Trunks", "bark")
rows = [[], [], [], []]
spots = [(-122 + k * 9.8 + random.uniform(-2, 2), -94 + random.uniform(-6, 4)) for k in range(26)]
spots += [(s * (116 + random.uniform(-5, 8)) + 3, -78 + k * 15 + random.uniform(-4, 4)) for s in (-1, 1) for k in range(11)]
for i, (x, z) in enumerate(spots):
    h = random.uniform(17, 27)
    clumps = rows[0 if z < -86 and x < 0 else 1 if z < -86 else 2 if x < 0 else 3]
    bark.tube([(x, -.5, z), (x + random.uniform(-.6, .6), h * .35, z), (x, h * .75, z)], [.95, .7, .3], BROWN, sides=8, caps=False)
    clumps.append(((x, h * .72, z), (h * .27, h * .27, h * .27), 42, 7.5))
    for k in range(3):
        a = TAU * k / 3 + i
        clumps.append(((x + math.cos(a) * h * .18, h * random.uniform(.42, .58), z + math.sin(a) * h * .18), (h * .2, h * .17, h * .2), 24, 7))
bark.done()
for i, clumps in enumerate(rows):
    foliage("LeavesTrees%d" % i, clumps)
far = []
for k in range(54):                                  # woods all round, which hide where the ground ends
    a = TAU * k / 54
    r = random.uniform(.94, 1.06)
    far.append(((3 + 262 * r * math.cos(a), 13, -10 + 238 * r * math.sin(a)), (21, random.uniform(17, 26), 21), 40, 17))
foliage("LeavesBeyond", far)
# and a dark middle, so nobody sees through them
Part("WoodsBeyond", "bark", sharp=0).sheet([[(3 + 268 * math.cos(a), y, -10 + 244 * math.sin(a)) for a in (TAU * k / 54 for k in range(54))] for y in (20, -1)], (.012, .02, .012), closed=True, out=(900, 10, 0)).done()

for o in scene.objects:
    o.data.color_attributes.active_color = o.data.color_attributes["Tint"]
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "theme_park.glb"), export_format="GLB", export_apply=True, export_materials="EXPORT", export_image_format="NONE",
                          export_vertex_color="ACTIVE", export_all_vertex_colors=False)
count = lambda o: sum(len(p.vertices) - 2 for p in o.data.polygons)
for o in sorted(scene.objects, key=lambda o: -count(o)):
    print("%-16s %6d triangles" % (o.name, count(o)))
print("exported", sum(count(o) for o in scene.objects), "triangles")
