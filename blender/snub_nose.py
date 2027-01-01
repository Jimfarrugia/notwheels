"""Models the Snub Nose: a yellow Lotus Elise with most of its length cut out, on one huge wheel a side.
Run: blender -b --factory-startup -P blender/snub_nose.py     (about a minute, on the processor)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from car_kit import *

R = 0.084           # of its wheels, whose axle is in the middle
ARCH = 0.0925
NOSE, TAIL = 0.167, -0.143


# --- paint ---
LAMP = [(0.098, 0.106), (0.111, 0.098), (0.131, 0.108), (0.146, 0.139), (0.140, 0.157), (0.126, 0.160), (0.119, 0.146), (0.111, 0.126)]     # across and up, from in front


def lamps(s, color, rough, metal, height):
    """Headlamps: slanted pods of dark glass, each with two bright lenses."""
    front = (s.y > 0.06) & (s.facing[:, 1] + s.facing[:, 2] > 0.2)
    spot = np.column_stack([np.abs(s.x), s.z])[front]
    deep = inside(spot, rounded(LAMP, 0.005))
    c = mix(color[front], (0.02, 0.02, 0.024), step(-0.0012, -0.0004, deep))
    c = mix(c, (0.055, 0.060, 0.070), step(0.0010, 0.0018, deep))
    shine = np.zeros(len(spot))
    for x, z, r in ((0.1285, 0.1445, 0.0100), (0.1155, 0.1130, 0.0076)):
        far = np.hypot(spot[:, 0] - x, spot[:, 1] - z) / r
        bright = 0.55 + 0.45 * np.cos(far * 7)
        c = mix(c, mix((0.40, 0.42, 0.45), (0.96, 0.97, 1.0), bright), step(1.0, 0.86, far))
        shine = np.maximum(shine, step(1.0, 0.86, far))
    color[front] = c
    rough[front] = mix(rough[front], 0.05, step(-0.001, 0, deep))
    metal[front] = 0.4 * shine
    height[front] -= 0.0016 * step(-0.0012, 0.0002, deep) * step(0.0022, 0.0006, deep)


def paint(s):
    """Yellow. The sun brings it up to about #FFBF00, and painted that it turned to lemon. It stands out from the orange track, with its panel gaps."""
    color, rough, metal, height = s.coat((0.84, 0.53, 0.0), 0.10)
    gap, ink = np.full(s.n, 1.0), np.zeros(s.n)
    x = np.abs(s.x)
    side = (np.abs(s.facing[:, 0]) > 0.5) & (s.z < 0.2)
    spot = np.column_stack([s.y, s.z])
    gap[side] = np.minimum(distance(spot[side], [(0.050, 0.19), (0.060, 0.178), (0.070, 0.150)])[0], distance(spot[side], [(-0.052, 0.20), (-0.052, 0.186), (-0.066, 0.160)])[0])
    top = (s.facing[:, 2] > 0.4) & (s.y > 0.05)
    flat = np.column_stack([x, s.y])
    gap[top] = np.minimum(gap[top], distance(flat[top], [(0, 0.134), (0.052, 0.130), (0.082, 0.084)])[0])
    vent = top & (np.abs(x - 0.052 - 0.25 * (0.106 - s.y)) < 0.018) & (np.abs(s.y - 0.101) < 0.0105)      # radiator outlets
    slot = np.abs(((s.y - 0.101) / 0.007) % 1 - 0.5) * 2
    ink[vent] = step(0.25, 0.45, slot[vent])
    behind = (s.y < -0.03) & (s.facing[:, 2] > 0.4) & (s.z < 0.2)      # engine cover
    gap[behind] = distance(flat[behind], [(0.112, -0.03), (0.106, -0.130), (0, -0.134)])[0]
    grille = behind & (x < 0.088) & (s.y > -0.130)
    ink[grille] = np.maximum(ink[grille], step(0.35, 0.55, np.abs((s.y[grille] / 0.0078) % 1 - 0.5) * 2))
    line = step(0.0010, 0.0004, gap)
    color = mix(mix(color, (0.10, 0.075, 0.004), line), (0.015, 0.015, 0.017), ink)
    height -= 0.0010 * step(0.0014, 0.0002, gap) + 0.0014 * ink
    rough += 0.4 * ink
    lamps(s, color, rough, metal, height)
    return color, rough, metal, height


def black(s):
    return s.coat((0.032, 0.032, 0.036), 0.5)


def gloss(s):
    return s.coat((0.030, 0.030, 0.035), 0.14)


def mesh(s):
    """Woven wire behind the air intakes."""
    a, b = (s.x + s.z) / 0.0062, (s.x - s.z) / 0.0062
    wire = np.maximum(step(0.70, 0.86, np.abs(a % 1 - 0.5) * 2), step(0.70, 0.86, np.abs(b % 1 - 0.5) * 2))
    color, rough, metal, height = s.coat((0, 0, 0), 0.5)
    return mix((0.008, 0.008, 0.009), (0.10, 0.10, 0.11), wire), rough, metal, 0.0010 * wire


def glass(s):
    return s.coat((0.025, 0.032, 0.040), 0.03)


def silver(s):
    return s.coat((0.74, 0.75, 0.77), 0.20, 0.9)


def disc(s):
    """Brake disc, drilled and polished by the pads."""
    r, a = np.hypot(s.y, s.z - R), np.arctan2(s.z - R, s.y)
    hole = np.zeros(s.n)
    for k in range(3):
        far = np.hypot((r - 0.030 - 0.007 * k), r * (((a * 18 / math.tau + k / 3) % 1) - 0.5) * math.tau / 18)
        hole = np.maximum(hole, step(0.0014, 0.0009, far))
    color, rough, metal, height = s.coat((0.58, 0.58, 0.60), 0.26, 0.95)
    return mix(color * (0.94 + 0.06 * np.sin(r * 5200))[:, None], (0.04, 0.04, 0.04), hole), rough, metal * (1 - hole), -0.001 * hole


def tail_lamp(s):
    """Two round lamps a side: red outside, amber and white inside."""
    x = np.abs(s.x)
    outer = x > 0.0975
    r = np.hypot(x - np.where(outer, 0.117, 0.078), s.z - 0.139)
    red = mix((0.95, 0.16, 0.10), (0.70, 0.02, 0.02), step(0.004, 0.009, r))
    inner = mix((0.90, 0.88, 0.85), (0.95, 0.40, 0.04), step(0.0055, 0.0065, r))
    color = np.where(outer[:, None], red, inner)
    return color * (0.93 + 0.07 * np.sin(r * 3600))[:, None], np.full(s.n, 0.08), np.zeros(s.n), 0.0004 * np.sin(r * 3600)


def badge(s):
    """Yellow and green, on a hub or on the nose."""
    wheel = np.abs(s.y) < 0.1
    r = np.where(wheel, np.hypot(s.y, s.z), np.hypot(s.x, (s.z - 0.1235) * 1.3)) / 0.0088
    turn = np.arctan2(np.where(wheel, s.y, s.x), np.where(wheel, s.z, s.z - 0.1235))
    leaf = step(0.70, 0.62, r + 0.09 * np.cos(3 * turn))
    color = mix(mix((0.95, 0.78, 0.05), (0.02, 0.24, 0.09), leaf), (0.80, 0.80, 0.80), step(0.88, 0.94, r))
    return color, np.full(s.n, 0.18), np.zeros(s.n), 0.0004 * leaf


def tyre(s):
    r, turn = np.hypot(s.y, s.z), np.arctan2(s.z, s.y)
    color, rough, metal, height = s.coat((0.062, 0.062, 0.066), 0.80)
    tread = np.abs(s.facing[:, 0]) < 0.6
    vee = step(0.10, 0.05, np.abs((turn * 30 / math.tau + np.abs(s.x) * 32) % 1 - 0.5)) * (np.abs(s.x) > 0.006)
    groove = np.maximum(step(0.0017, 0.0010, np.abs(np.abs(s.x) - 0.0085)), vee) * tread
    ring = (step(0.0006, 0.0002, np.abs(r - R * 0.93)) + step(0.0006, 0.0002, np.abs(r - R * 0.83))) * ~tread
    color = mix(color * (1 - 0.6 * groove)[:, None], (0.26, 0.24, 0.23), 0.22 * tread * (1 - groove) * rough_noise(s.at, 60, 3))
    return color, rough, metal, height - 0.0022 * groove + 0.0009 * ring


# --- body ---
def hull(rows, mat, along=44, across=60):
    """A flowing body, symmetrical. Each row is (y, then the (x, z) corners of its right half from the top's middle to the underside's), and the
    skin curves smoothly through them both ways."""
    n = len(rows[0]) - 1
    keys = [[row[0], *(v for p in row[1:] for v in p)] for row in rows]
    ys = np.unique(np.concatenate([[k[0] for k in keys], np.linspace(min(k[0] for k in keys), max(k[0] for k in keys), along)]))
    bm = bmesh.new()
    rings = []
    for y, flat in zip(ys, smooth(keys, ys)):
        half = smooth(np.column_stack([np.arange(n), flat.reshape(n, 2)]), np.linspace(0, n - 1, across))
        half[0, 0] = half[-1, 0] = 0
        rings.append([bm.verts.new((x, y, z)) for x, z in half] + [bm.verts.new((-x, y, z)) for x, z in half[-2:0:-1]])
    for a, b in zip(rings, rings[1:]):
        for k in range(len(a)):
            bm.faces.new([a[k], a[(k + 1) % len(a)], b[(k + 1) % len(a)], b[k]])
    bm.faces.new(rings[0])
    bm.faces.new(rings[-1])
    return add(bm, mat)


body = hull([
    (NOSE, (0, .092), (.032, .092), (.062, .091), (.088, .089), (.104, .085), (.110, .078), (.106, .069), (.088, .062), (0, .060)),
    (0.161, (0, .104), (.040, .104), (.074, .104), (.104, .103), (.124, .097), (.132, .082), (.129, .065), (.108, .052), (0, .049)),
    (0.148, (0, .116), (.043, .116), (.080, .119), (.114, .123), (.140, .114), (.152, .091), (.150, .064), (.128, .044), (0, .042)),
    (0.124, (0, .131), (.046, .131), (.086, .137), (.124, .146), (.154, .137), (.169, .106), (.168, .063), (.142, .040), (0, .038)),
    (0.096, (0, .146), (.050, .146), (.092, .152), (.132, .165), (.164, .157), (.180, .122), (.179, .064), (.152, .038), (0, .036)),
    (0.070, (0, .163), (.054, .163), (.098, .170), (.138, .183), (.171, .175), (.186, .132), (.186, .066), (.158, .037), (0, .035)),
    (0.000, (0, .178), (.060, .179), (.106, .184), (.144, .193), (.176, .186), (.189, .140), (.189, .070), (.162, .037), (0, .035)),
    (-0.070, (0, .184), (.060, .184), (.106, .190), (.143, .199), (.175, .191), (.189, .146), (.188, .070), (.160, .037), (0, .035)),
    (-0.108, (0, .183), (.060, .183), (.106, .188), (.140, .196), (.168, .187), (.182, .146), (.180, .076), (.152, .050), (0, .046)),
    (-0.132, (0, .174), (.058, .174), (.104, .177), (.134, .181), (.157, .172), (.170, .141), (.167, .084), (.140, .062), (0, .058)),
    (TAIL, (0, .162), (.055, .162), (.098, .164), (.124, .166), (.143, .159), (.153, .138), (.150, .092), (.126, .074), (0, .070)),
], paint)
arches = both(wheel_arch(0.116, 0, R, ARCH, black))
cut(body, *arches)
cut(body, prism(rounded([(-0.052, 0.066), (-0.058, 0.094), (0.058, 0.094), (0.052, 0.066)], [0.010, 0.012, 0.012, 0.010]), "y", 0.142, 0.3, black),
    *both(prism(rounded([(0.076, 0.060), (0.074, 0.086), (0.116, 0.092), (0.124, 0.064)], 0.008), "y", 0.138, 0.3, black)))
bevel(body, 0.0014, 2, 55)
back = box((-0.120, 0.112, 0.055), (0.120, 0.143, 0.095), mesh, 0.002)
splitter = prism(rounded([(-0.138, 0.080), (-0.122, 0.142), (-0.075, 0.174), (0.075, 0.174), (0.122, 0.142), (0.138, 0.080)], [0.004, 0.03, 0.03, 0.03, 0.03, 0.004]), "z", 0.038, 0.0435, black, 0.0015)
emblem = move(lathe([(0, 0), (0, 0.0088), (0.0014, 0.0080), (0.0018, 0)], badge, 24, "Y"), (0, 0, 0))
emblem.data.transform(Matrix.Translation((0, 0.1360, 0.1245)) @ Matrix.Rotation(math.radians(58), 4, "X") @ (Matrix.Identity(4) if max(v.co.y for v in emblem.data.vertices) > 0.001 else Matrix.Scale(-1, 4, (0, 1, 0))))
join("Body", body)
join("Nose", back, splitter, emblem)

# --- cabin ---
KEYS = [(0.150, 0.136, -0.120, 0.088, 4.2), (0.184, 0.130, -0.112, 0.067, 4.4), (0.212, 0.117, -0.096, 0.048, 4.4), (0.240, 0.101, -0.077, 0.026, 4.2),
        (0.2545, 0.088, -0.065, 0.010, 3.8), (0.2620, 0.066, -0.052, -0.004, 3.2), (0.2650, 0.024, -0.036, -0.020, 2.6)]
cab = loft("z", KEYS, paint, 34, 96)
inner = loft("z", [(z - (0.005 if z > 0.24 else 0), h - 0.0045, lo + 0.0045, hi - 0.0045, p) for z, h, lo, hi, p in KEYS], glass, 34, 96)
window = prism(rounded([(0.075, 0.1880), (0.040, 0.2435), (-0.030, 0.2435), (-0.038, 0.2010)], [0.002, 0.002, 0.007, 0.006]), "x", -0.3, 0.3, black)
screen = prism(rounded([(-0.140, 0.166), (-0.108, 0.2435), (0.108, 0.2435), (0.140, 0.166)], 0.002), "y", 0.014, 0.3, black)
rear = prism(rounded([(-0.076, 0.200), (-0.066, 0.2390), (0.066, 0.2390), (0.076, 0.200)], 0.010), "y", -0.3, -0.045, black)
cut(cab, window, screen, rear)
for ob in (cab, inner):     # or its foot would hang down into the arches
    cut(ob, *both(wheel_arch(0.113, 0, R, ARCH + 0.003, black)))
bevel(cab, 0.0010, 2, 50)
cap = both(move(lathe([(0, 0.0085), (0.0022, 0.0080), (0.0030, 0.0060), (0.0026, 0)], silver, 24), (0.1160, -0.060, 0.2110), (0, -24, 14)))
wiper = tube([(0.012, 0.0760, 0.1725, 0.0013), (0.036, 0.0615, 0.1880, 0.0012), (0.062, 0.0420, 0.2060, 0.0010)], black, 6, 8)
pillar = both(tube([(0.1215, 0.050, 0.186, 0.0040), (0.1085, 0.034, 0.212, 0.0036), (0.0930, 0.014, 0.241, 0.0034)], gloss, 10, 10))
join("Cab", cab, inner, cap, wiper, pillar)

for name, mirrored in (("MirrorR", False), ("MirrorL", True)):
    pod = loft("y", [(0.036, 0.0100, 0.1955, 0.2140, 2.6), (0.044, 0.0125, 0.1935, 0.2160, 2.6), (0.053, 0.0100, 0.1960, 0.2140, 2.4), (0.058, 0.003, 0.2020, 0.2080, 2)], paint, 12, 24)
    face = loft("y", [(0.0352, 0.0082, 0.1972, 0.2122, 2.6), (0.0365, 0.0085, 0.1970, 0.2124, 2.6)], silver, 2, 24)
    for ob in (pod, face):
        move(ob, (0.146, 0.006, 0.002), (0, 0, 0))
    stalk = tube([(0.116, 0.048, 0.188, 0.0050), (0.130, 0.051, 0.196, 0.0044), (0.142, 0.052, 0.203, 0.0050)], black, 10, 6)
    ob = join(name, pod, face, stalk)
    if mirrored:
        ob.data.transform(Matrix.Scale(-1, 4, (1, 0, 0)))
        ob.data.flip_normals()

# --- tail ---
fascia = prism(rounded([(-0.136, 0.120), (-0.132, 0.158), (0.132, 0.158), (0.136, 0.120)], 0.012), "y", TAIL - 0.0015, TAIL + 0.010, gloss, 0.001)
lights = []
for x, r in ((0.117, 0.0165), (0.078, 0.0150)):
    lights += both(move(lathe([(-0.0045, 0), (-0.0040, r * 0.6), (-0.0015, r), (0.004, r)], tail_lamp, 32, "Y"), (x, TAIL - 0.001, 0.139)))
    lights += both(move(lathe([(-0.003, r + 0.0002), (-0.003, r + 0.0022), (0.004, r + 0.0022), (0.004, r + 0.0002)], silver, 32, "Y", closed=True), (x, TAIL - 0.001, 0.139)))
diffuser = [prism(rounded([(-0.126, 0.050), (-0.132, 0.092), (0.132, 0.092), (0.126, 0.050)], 0.008), "y", TAIL - 0.002, TAIL + 0.030, black, 0.0015)]
diffuser += [box((x - 0.0012, TAIL - 0.006, 0.050), (x + 0.0012, TAIL + 0.02, 0.074), black, 0.0006) for x in (-0.09, -0.06, 0.06, 0.09)]
pipes = both(tube([(0.0165, TAIL + 0.03, 0.077, 0.0125), (0.0165, TAIL - 0.012, 0.077, 0.0130)], silver, 24, 8, black))
join("Tail", fascia, lights, diffuser, pipes)

blade = [(TAIL - 0.016, 0.2125), (TAIL - 0.010, 0.2165), (TAIL + 0.014, 0.2170), (TAIL + 0.030, 0.2125), (TAIL + 0.014, 0.2115)]
wing = prism(blade, "x", -0.118, 0.118, paint)
wing = modify(wing, "SUBSURF", levels=1, subdivision_type="SIMPLE")
ends = both(prism(rounded([(TAIL - 0.014, 0.215), (TAIL + 0.026, 0.215), (TAIL + 0.036, 0.172), (TAIL + 0.008, 0.170)], 0.004), "x", 0.110, 0.1185, paint, 0.002))
join("Wing", wing, ends)

# --- under the arches ---
brakes = both(move(lathe([(-0.004, 0), (-0.004, 0.052), (0.0, 0.052), (0.0, 0.020), (0.006, 0.016), (0.006, 0)], disc, 48), (0.143, 0, R)))
pads = prism([(0.058 * math.cos(math.radians(a)), R + 0.058 * math.sin(math.radians(a))) for a in range(20, 81, 10)] +
             [(0.031 * math.cos(math.radians(a)), R + 0.031 * math.sin(math.radians(a))) for a in range(80, 19, -10)], "x", 0.137, 0.1515, silver, 0.002)
axle = tube([(-0.145, 0, R, 0.010), (0, 0, R, 0.010), (0.145, 0, R, 0.010)], black, 12, 4)
floor = box((-0.115, -0.110, 0.034), (0.115, 0.125, 0.044), black, 0.002)
join("Chassis", brakes, both(pads), axle, floor)


# --- wheels ---
def wheel():
    """A low tyre on a black rim with seven split spokes, open enough to see the brake behind."""
    h, rim = 0.027, R * 0.80
    rubber = lathe([(-h * 0.8, rim), (-h * 0.96, rim * 1.04), (-h, R * 0.92), (-h * 0.88, R * 0.985), (-h * 0.6, R), (0, R), (h * 0.6, R), (h * 0.88, R * 0.985),
                    (h, R * 0.92), (h * 0.96, rim * 1.04), (h * 0.8, rim)], tyre, 72, closed=True)
    barrel = lathe([(-h * 0.8, rim * 0.90), (-h * 0.8, rim * 1.01), (h * 0.84, rim * 1.01), (h * 0.90, rim * 0.985), (h * 0.84, rim * 0.95), (h * 0.5, rim * 0.92), (-h * 0.7, rim * 0.89)], gloss, 72, closed=True)
    hub = lathe([(h * 0.05, 0), (h * 0.05, rim * 0.24), (h * 0.60, rim * 0.23), (h * 0.70, rim * 0.18), (h * 0.70, 0)], gloss, 32)
    parts = [rubber, barrel, hub, move(lathe([(0, 0.0092), (0.0016, 0.0088), (0.0024, 0)], badge, 28), (h * 0.70, 0, 0))]
    for k in range(7):
        for lean in (-1, 1):
            spoke = prism([(rim * 0.16, lean * rim * 0.035), (rim * 0.94, lean * rim * 0.055), (rim * 0.94, lean * rim * 0.135), (rim * 0.16, lean * rim * 0.105)], "x", h * 0.30, h * 0.68, gloss, rim * 0.014, 1)
            parts.append(move(spoke, turn=(360 / 7 * k, 0, 0)))
        a = math.tau * (k + 0.5) / 7
        parts.append(move(lathe([(0, 0.0026), (0.0035, 0.0022), (0.0035, 0)], silver, 6), (h * 0.62, rim * 0.205 * math.cos(a), rim * 0.205 * math.sin(a))))
    return join("Wheel", parts)


finish("snub_nose", [(wheel(), (0.1615, 0, R))], {"Body": 1.3, "Cab": 1.2, "Tail": 1.4})
