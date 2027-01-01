"""Models KITT: the black Pontiac Trans Am from Knight Rider.
Run: blender -b --factory-startup -P blender/kitt.py     (about a minute, on the processor)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from car_kit import *

REAR, FRONT, R = -0.205, 0.212, 0.0560      # axles and wheels
WHEEL_X = 0.1385
SWEEP = 0.036       # how far the corners of the nose are behind its middle
ACROSS = 12         # how finely the ends of a shell are divided
SCAN = 0.322        # the back wall of the scanner's slot

LETTERS["G"] = [[*reversed(LETTERS["C"][0][3:]), LETTERS["C"][0][2]][::-1] + [(0.62, 0.48), (0.38, 0.48)]]
LETTERS["K"] = [[(0, 0), (0, 1)], [(0.54, 1), (0, 0.42)], [(0.20, 0.62), (0.58, 0)]]


def bow(x):
    """The nose and the windscreen curve back towards the sides."""
    return (np.abs(x) / 0.15) ** 1.5


def shell(keys, radii, mat, steps, fill=2, soft=3):
    """A smooth body with creases along it. Each key is where along y, how far the sides are swept back, then the corners (x, z) of the
    right-hand side from the bottom up, and the height in the middle. Every corner has its own radius."""
    ts = np.array(sorted(k[0] for k in keys))
    ts = np.unique(np.concatenate([ts, np.linspace(ts[0], ts[-1], steps)]))
    bm = bmesh.new()
    rows = []
    for t, (sweep, *flat, mid) in zip(ts, smooth(keys, ts)):
        right = list(zip(flat[::2], flat[1::2]))
        outline = [*right, (0, mid), *((-x, z) for x, z in reversed(right))]
        both_ways = [*radii, *reversed(radii[:-1])]
        reach = [min(math.dist(p, outline[i - 1]), math.dist(p, outline[(i + 1) % len(outline)])) * 0.48 for i, p in enumerate(outline)]
        arcs = rounded(outline, [min(r, far) for r, far in zip(both_ways, reach)], soft)
        ring = []
        for i, p in enumerate(arcs):
            ring.append(p)
            if i % (soft + 1) == soft:      # the long way to the next corner
                q = arcs[(i + 1) % len(arcs)]
                n = ACROSS if i == len(arcs) - 1 else fill
                ring += [(p[0] + (q[0] - p[0]) * k / (n + 1), p[1] + (q[1] - p[1]) * k / (n + 1)) for k in range(1, n + 1)]
        rows.append([bm.verts.new((x, t - sweep * bow(x), z)) for x, z in ring])
    for a, b in zip(rows, rows[1:]):
        for k in range(len(a)):
            bm.faces.new([a[k], a[(k + 1) % len(a)], b[(k + 1) % len(a)], b[k]])
    for row, t in ((rows[0], ts[0]), (rows[-1], ts[-1])):      # the ends bulge, so each is strips from side to side, or cuts go wrong
        sweep = smooth(keys, [t])[0][0]
        last = len(row) - ACROSS - 1
        under = [row[0], *reversed(row[last + 1:]), row[last]]
        for k in range(1, last // 2 + 1):
            a, b = row[k], row[last - k]
            xs = [a.co.x + (b.co.x - a.co.x) * i / (ACROSS + 1) for i in range(1, ACROSS + 1)] if a != b else []
            over = [a, *(bm.verts.new((x, t - sweep * bow(x), a.co.z)) for x in xs), b] if xs else [a] * (ACROSS + 2)
            for i in range(ACROSS + 1):
                bm.faces.new(list(dict.fromkeys([under[i], under[i + 1], over[i + 1], over[i]])))
            under = over
    return add(bm, mat)


# --- paint ---
DOOR = [(0.088, 0.160), (0.088, 0.060), (0.078, 0.047), (-0.100, 0.047), (-0.112, 0.066), (-0.118, 0.110), (-0.108, 0.160)]
HOOD = [(0.045, SCAN + 0.002), (0.123, 0.304), (0.123, 0.20), (0.120, 0.092)]
POPUP = [(0.064, 0.317), (0.064, 0.262), (0.117, 0.254), (0.118, 0.300)]
DOOR_GLASS = rounded([(0.064, 0.1530), (0.002, 0.1870), (-0.078, 0.1940), (-0.098, 0.1535)], 0.004)
QUARTER_GLASS = rounded([(-0.121, 0.1560), (-0.106, 0.1920), (-0.140, 0.1860), (-0.222, 0.1625), (-0.222, 0.1585)], 0.003)
SCREEN = rounded([(0.0, 0.103), (0.116, 0.103), (0.090, 0.010), (0.0, 0.010)], [0, 0.010, 0.008, 0])
SCREEN = SCREEN + [(-x, y) for x, y in reversed(SCREEN)]
HATCH = rounded([(-0.086, -0.120), (-0.100, -0.322), (0.100, -0.322), (0.086, -0.120)], 0.012)


def well(s):
    return s.coat((0.022, 0.022, 0.024), 0.9)


def trim(s):
    """Satin black plastic."""
    return s.coat((0.050, 0.050, 0.055), 0.5)


def lacquer(s):
    """Black, but a dark metal to the game, which reflects three times as much as black paint would: its shape is all reflections."""
    return s.coat((0.30, 0.30, 0.325), 0.07, 1)


def _mark(coat, where, color, rough, metal=0.0, height=0.0):
    c, r, m, h = coat
    return mix(c, color, where), mix(r, rough, where), mix(m, metal, where), h + height * where


def _seam(coat, gap):
    return _mark(coat, step(0.0013, 0.0005, gap), (0.012, 0.012, 0.013), 0.6, 0, -0.0012)


def paint(s):
    """The body, with its doors, lids, side lights and the gills behind the front wheels."""
    side = np.abs(s.facing[:, 0]) > 0.55
    top = ~side & (s.facing[:, 2] > 0.5)
    flank, above = np.column_stack([s.y, s.z]), np.column_stack([np.abs(s.x), s.y + SWEEP * bow(s.x) * step(0.2, 0.33, s.y)])
    gap = np.full(s.n, 1.0)
    gap[side] = np.minimum(distance(flank[side], DOOR)[0], np.abs(np.hypot(s.y[side] + 0.283, s.z[side] - 0.128) - 0.0110))
    gap[top] = np.minimum(distance(above[top], HOOD)[0], distance(above[top], POPUP, True)[0])
    coat = _seam(lacquer(s), gap)

    def patch(middle, size, fuzz=0.0005):
        return side * step(fuzz, -fuzz, np.maximum(np.abs(s.y - middle[0]) - size[0], np.abs(s.z - middle[1]) - size[1]))
    strip = side * step(0.0006, 0.0, np.abs(s.z - 0.0975) - 0.0022) * (np.abs(s.y - FRONT) > 0.066) * (np.abs(s.y - REAR) > 0.066) * (s.y < 0.13) * (s.y > -0.30)
    coat = _mark(coat, strip, (0.10, 0.10, 0.11), 0.35, 0, 0.0010)
    gill = np.abs(((s.z - 0.060) / 0.0095) % 1 - 0.5) * 2
    coat = _mark(coat, patch((0.1210, 0.0740), (0.0105, 0.0165)), (0.014, 0.014, 0.015), 0.7, 0, -0.002)
    coat = _mark(coat, patch((0.1210, 0.0740), (0.0085, 0.0145)) * step(0.45, 0.7, gill), (0.30, 0.30, 0.325), 0.15, 1, 0.002)
    coat = _mark(coat, patch((0.3060, 0.0760), (0.0105, 0.0034)), (0.96, 0.42, 0.03), 0.15)
    coat = _mark(coat, patch((-0.3420, 0.0880), (0.0105, 0.0040)), (0.62, 0.02, 0.02), 0.15)
    coat = _mark(coat, patch((-0.0880, 0.1230), (0.0115, 0.0036)), (0.014, 0.014, 0.015), 0.4, 0, -0.001)
    return _mark(coat, patch((-0.0880, 0.1240), (0.0095, 0.0014)), (0.50, 0.50, 0.53), 0.2, 1, 0.001)


def roof(s):
    """The cabin: smoked glass all round and the seams of the roof panels."""
    side = np.abs(s.facing[:, 0]) > 0.5
    flank, above = np.column_stack([s.y, s.z]), np.column_stack([s.x, s.y + 0.020 * bow(s.x) * (s.y > 0)])
    pane = np.full(s.n, -1.0)
    pane[side] = np.maximum(inside(flank[side], DOOR_GLASS), inside(flank[side], QUARTER_GLASS))
    pane[~side] = inside(above[~side], SCREEN)
    lids = distance(np.column_stack([np.abs(s.x), s.y]), rounded([(0.012, -0.018), (0.012, -0.092), (0.2, -0.092), (0.2, -0.018)], 0.005), True)[0]
    coat = _seam(lacquer(s), np.where(s.z > 0.185, lids, 1))
    coat = _mark(coat, step(-0.0030, -0.0022, pane), (0.035, 0.035, 0.038), 0.45)       # rubber round the glass
    return _mark(coat, step(-0.0003, 0.0005, pane), (0.055, 0.062, 0.070), 0.03, 0, -0.0010)


def glass(s):
    """The rear window, in a frame that tells it from the body when seen from behind."""
    frame = step(0.0032, 0.0026, inside(np.column_stack([s.x, s.y]), HATCH))
    return _mark(s.coat((0.055, 0.062, 0.070), 0.03), frame, (0.125, 0.125, 0.135), 0.40)


def scanner(s):
    """Eight red lights, brightest in the middle as they are when the light passes there."""
    cell = (s.x / 0.0130) % 1
    lens = step(0.06, 0.16, np.minimum(cell, 1 - cell)) * step(0.0060, 0.0046, np.abs(s.z - 0.1005))
    far = np.abs(np.floor(s.x / 0.0130) + 0.5)
    return mix((0.05, 0.004, 0.004), ramp(far, (0.5, (1.0, 0.16, 0.09)), (1.5, (0.92, 0.04, 0.03)), (3.5, (0.52, 0.015, 0.012))), lens), 0.2 + 0.3 * (1 - lens), 0, 0.001 * lens


def lamp(s):
    """Fog lamps, and the indicators on the outside."""
    ribs = 0.88 + 0.12 * np.sin(s.x * 2600)
    color = np.where((np.abs(s.x) > 0.0975)[:, None], (0.66, 0.24, 0.04), (0.60, 0.62, 0.65))
    return color * ribs[:, None], 0.12, 0, 0.0004 * ribs


def tail_lamp(s):
    """Smoked red lamps the whole way across behind black ribs, as the car had in 1982."""
    rib = np.abs(((s.z - 0.1040) / 0.0072) % 1 - 0.5) * 2
    lit = step(0.72, 0.52, rib) * step(0.0320, 0.0330, np.abs(s.x)) * step(0.1275, 0.1265, np.abs(s.x))
    return mix((0.022, 0.022, 0.024), (0.80, 0.030, 0.026), lit), 0.35 - 0.2 * lit, 0, 0.0012 * (1 - lit)


def plate(s):
    spot = np.column_stack([s.x, s.z])
    word = step(0.0014, 0.0007, lettering(spot, "KNIGHT", (0, 0.0765), 0.0120, 0, 0.26))
    edge = step(0.0010, 0.0004, np.abs(np.maximum(np.abs(s.x) - 0.0325, np.abs(s.z - 0.0765) - 0.0115) + 0.0012))
    return mix((0.03, 0.07, 0.30), (0.98, 0.74, 0.10), np.maximum(word, edge)), 0.35, 0, 0.0008 * word


def alloy(s):
    return s.coat((0.62, 0.63, 0.65), 0.25, 0.9)


def cover(s):
    """Black wheel covers like bowling balls, in a bright ring with slots."""
    r, turn = np.hypot(s.y, s.z) / R, np.arctan2(s.z, s.y) / math.tau
    slot = step(0.20, 0.12, np.abs((turn * 24) % 1 - 0.5)) * step(0.520, 0.535, r) * step(0.635, 0.620, r)
    hole = np.hypot(r - 0.255, (np.abs((turn * 5) % 1 - 0.5)) * math.tau / 5 * 0.255)
    ring = step(0.485, 0.495, r)
    color = mix((0.085, 0.085, 0.092), (0.74, 0.75, 0.77), ring)
    dark = np.maximum(slot, step(0.058, 0.048, hole))
    return mix(color, (0.012, 0.012, 0.013), dark), 0.30 + 0.4 * dark, 0.9 * ring * (1 - dark), -0.002 * dark


def tyre(s):
    r, turn = np.hypot(s.y, s.z), np.arctan2(s.z, s.y)
    color, rough, metal, height = s.coat((0.072, 0.071, 0.072), 0.85)
    tread = np.abs(s.facing[:, 0]) < 0.6
    groove = np.maximum(step(0.0015, 0.0007, np.abs((s.x / 0.0098) % 1 - 0.5) * 0.0098), step(0.12, 0.06, np.abs((turn * 36 / math.tau + s.x * 40) % 1 - 0.5))) * tread
    ring = step(0.0008, 0.0003, np.abs(r - R * 0.86)) * ~tread
    return color * (1 - 0.6 * groove)[:, None], rough, metal, height - 0.0020 * groove + 0.0010 * ring


for dark in (well, trim, glass):      # first, for the stray texels at the edges of patches
    slot(dark)

# --- body: sill, lower side, crease, shoulder, inside of the wing, foot and edge of the bulge in the bonnet, middle ---
body = shell([
    (0.388, SWEEP, 0.132, 0.041, 0.141, 0.049, 0.141, 0.066, 0.136, 0.0775, 0.090, 0.0795, 0.045, 0.0800, 0.036, 0.0800, 0.0805),
    (0.384, SWEEP, 0.138, 0.038, 0.148, 0.047, 0.148, 0.069, 0.142, 0.0825, 0.092, 0.0850, 0.046, 0.0855, 0.037, 0.0855, 0.0860),
    (0.326, 0.032, 0.146, 0.035, 0.155, 0.048, 0.157, 0.080, 0.145, 0.1020, 0.105, 0.1030, 0.055, 0.1035, 0.047, 0.1060, 0.1070),
    (0.212, 0.008, 0.149, 0.033, 0.158, 0.050, 0.161, 0.092, 0.145, 0.1330, 0.112, 0.1285, 0.066, 0.1290, 0.057, 0.1345, 0.1365),
    (0.110, 0.000, 0.149, 0.032, 0.157, 0.050, 0.159, 0.097, 0.146, 0.1430, 0.118, 0.1420, 0.082, 0.1420, 0.071, 0.1475, 0.1490),
    (-0.050, 0.00, 0.149, 0.032, 0.157, 0.050, 0.159, 0.098, 0.147, 0.1480, 0.118, 0.1490, 0.082, 0.1490, 0.071, 0.1490, 0.1490),
    (-0.205, 0.00, 0.149, 0.034, 0.160, 0.050, 0.164, 0.099, 0.149, 0.1530, 0.118, 0.1550, 0.082, 0.1555, 0.071, 0.1555, 0.1555),
    (-0.320, -0.004, 0.146, 0.044, 0.157, 0.056, 0.162, 0.101, 0.149, 0.1540, 0.118, 0.1570, 0.082, 0.1575, 0.071, 0.1575, 0.1575),
    (-0.378, -0.012, 0.140, 0.052, 0.151, 0.062, 0.156, 0.101, 0.145, 0.1490, 0.118, 0.1520, 0.082, 0.1525, 0.071, 0.1525, 0.1530),
    (-0.386, -0.012, 0.134, 0.056, 0.145, 0.065, 0.150, 0.101, 0.139, 0.1440, 0.114, 0.1470, 0.080, 0.1475, 0.069, 0.1475, 0.1480),
], [0.006, 0.016, 0.006, 0.014, 0.012, 0.004, 0.004, 0.03], paint, 50, soft=4)
for v in body.data.vertices:        # lips round the wheels
    for y in (REAR, FRONT):
        far = math.hypot(v.co.y - y, v.co.z - R)
        if abs(v.co.x) > 0.13:
            v.co.x += math.copysign(0.0045 * math.exp(-((far - 0.066) / 0.011) ** 2), v.co.x)
for y in (REAR, FRONT):
    cut(body, *both(wheel_arch(0.110, y, R + 0.001, 0.0635, well)))


def ahead(x, by):
    """Along the front of the nose, or behind it."""
    return (x, 0.388 - SWEEP * bow(x) + by)


def across(lo, hi, back, front, steps=8):
    """An outline seen from above that follows the nose from one x to another."""
    xs = np.linspace(lo, hi, steps)
    return [ahead(x, back) for x in xs] + [ahead(x, front) for x in reversed(xs)]


cut(body, *both(prism(across(0.030, 0.1290, -0.016, 0.02), "z", 0.0530, 0.0687, trim)))
cut(body, prism([(-0.0545, SCAN), (0.0545, SCAN), (0.0455, 0.360), (-0.0455, 0.360)], "z", 0.0935, 0.13, trim))
assert len(body.data.polygons) > 3000, "a cut has emptied the body: move the cutter a little"
body.name = "Body"
join("Scanner", box((-0.052, SCAN - 0.001, 0.0945), (0.052, SCAN + 0.004, 0.1065), scanner, 0.0008))

lights = [both(prism(across(x, x + 0.0270, -0.018, -0.0065, 4), "z", 0.0542, 0.0678, lamp, 0.0008)) for x in (0.0360, 0.0670, 0.0980)]
lip = prism(across(-0.1440, 0.1440, -0.05, 0.0050, 25), "z", 0.0385, 0.0485, paint, 0.0022)
beak = panels([[(-a, y, lo), (a, y, lo), (b, y, hi), (-b, y, hi)] for y, a, b, lo, hi in ((0.346, 0.058, 0.0565, 0.080, 0.1012), (0.386, 0.030, 0.026, 0.046, 0.0895), (0.3930, 0.027, 0.023, 0.047, 0.0810))], paint, 0.0015)
join("Nose", *lights, lip, beak)

# --- cabin: foot, edge of the roof, middle ---
cab = shell([
    (0.118, 0.020, 0.137, 0.136, 0.127, 0.1440, 0.1470), (0.108, 0.020, 0.138, 0.136, 0.126, 0.1490, 0.1525),
    (0.002, 0.014, 0.142, 0.138, 0.106, 0.1945, 0.2005), (-0.050, 0.006, 0.143, 0.140, 0.103, 0.2030, 0.2100),
    (-0.112, 0.000, 0.143, 0.142, 0.102, 0.2005, 0.2075), (-0.220, 0.000, 0.140, 0.146, 0.107, 0.1805, 0.1870),
    (-0.330, 0.000, 0.133, 0.150, 0.116, 0.1585, 0.1625), (-0.340, 0.000, 0.131, 0.150, 0.114, 0.1555, 0.1580),
], [0.002, 0.009, 0.05], roof, 40, 4, 4)
bm = bmesh.new()        # the rear window, laid over the cabin
grid = [[bm.verts.new((x, y, cab.ray_cast((x, y, 1), (0, 0, -1))[1].z + 0.0006)) for x in np.linspace(-0.104, 0.104, 17)] for y in np.linspace(-0.115, -0.326, 23)]
for a, b in zip(grid, grid[1:]):
    for k in range(16):
        bm.faces.new([a[k], a[k + 1], b[k + 1], b[k]])
pane = modify(add(bm, glass), "SOLIDIFY", thickness=0.0030, offset=0)
join("RearWindow", cut(pane, prism(HATCH, "z", 0.1, 0.3, glass), keep=True))
cab.name = "Cab"

for name, mirrored in (("MirrorR", False), ("MirrorL", True)):
    case = loft("y", [(0.0820, 0.0040, 0.1545, 0.1600, 2.4), (0.0760, 0.0110, 0.1515, 0.1645, 2.8), (0.0600, 0.0140, 0.1495, 0.1675, 3.2), (0.0560, 0.0135, 0.1500, 0.1670, 3.2)], lacquer, 10, 24)
    mirror = join(name, move(case, (0.1605, 0, 0)), box((0.1490, 0.0550, 0.1525), (0.1720, 0.0556, 0.1645), alloy, 0), box((0.138, 0.060, 0.1480), (0.158, 0.076, 0.1540), trim, 0.002))
    if mirrored:
        mirror.data.transform(Matrix.Scale(-1, 4, (1, 0, 0)))
        mirror.data.flip_normals()

# --- tail ---
def behind(x, by):
    """Along the curve of the tail, or behind it."""
    return (x, 0.012 * bow(x) - 0.386 - by)


def round_back(half, lo, hi, out, mat, round):
    xs = np.linspace(-half, half, 13)
    return prism([behind(x, out) for x in xs] + [behind(x, -0.02) for x in reversed(xs)], "z", lo, hi, mat, round)


wing = panels([[(x, back + 0.006, lo), (x, front, lo + 0.001), (x, front + 0.001, hi - 0.004), (x, back, hi), (x, back - 0.001, hi - 0.003)]
               for x, front, back, lo, hi in ((-0.1490, -0.338, -0.374, 0.140, 0.1560), (-0.143, -0.342, -0.383, 0.150, 0.1650), (-0.124, -0.346, -0.388, 0.1580, 0.1685), (0, -0.349, -0.391, 0.1600, 0.1700),
                                              (0.124, -0.346, -0.388, 0.1580, 0.1685), (0.143, -0.342, -0.383, 0.150, 0.1650), (0.1490, -0.338, -0.374, 0.140, 0.1560))], lacquer, 0.0018)
post = both(box((0.060, -0.374, 0.148), (0.068, -0.352, 0.162), trim, 0.001))
join("Spoiler", wing, post)
lamps = round_back(0.1330, 0.1010, 0.1365, 0.0030, tail_lamp, 0.0012)
number = box((-0.0325, -0.3905, 0.0650), (0.0325, -0.37, 0.0880), plate, 0.0006)
bumper = round_back(0.1420, 0.0885, 0.0990, 0.0060, paint, 0.0018)
pipes = both(tube([(0.090, -0.34, 0.050, 0.0075), (0.090, -0.391, 0.050, 0.0080)], alloy, 16, 6, well))
join("Tail", lamps, number, bumper, pipes)


# --- wheels ---
def wheel():
    h, rim = 0.0215, R * 0.68
    rubber = lathe([(-h * 0.8, rim), (-h, rim * 1.08), (-h, R * 0.93), (-h * 0.88, R * 0.985), (-h * 0.6, R), (0, R), (h * 0.6, R), (h * 0.88, R * 0.985), (h, R * 0.93),
                    (h, rim * 1.08), (h * 0.8, rim)], tyre, 56, closed=True)
    dish = lathe([(-h * 0.8, 0), (-h * 0.8, rim), (h * 0.84, rim * 1.01), (h * 0.90, rim * 0.97), (h * 0.66, rim * 0.90), (h * 0.60, rim * 0.74), (h * 0.74, rim * 0.70), (h * 0.90, rim * 0.50),
                  (h * 0.98, rim * 0.22), (h * 0.98, 0)], cover, 48)
    return join("Wheel", rubber, dish)


finish("kitt", [(wheel(), (WHEEL_X, REAR, R), (WHEEL_X, FRONT, R))], {"Body": 1.3, "Tail": 1.6, "Scanner": 2, "RearWindow": 0.6}, ("Scanner", "RearWindow"))
