"""Models the Not Rod: a black hot rod with flames on its sides and far too much exhaust.
Run: blender -b --factory-startup -P blender/not_rod.py     (about a minute, on the processor)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from car_kit import *

REAR, FRONT = -0.135, 0.318     # axles
BIG, SMALL = 0.088, 0.060       # wheels


# --- paint ---
def _flames():
    """Tongues licking back from the grille, as an outline in (y, z). Each gap between two is a teardrop."""
    tips = [(0.02, 0.1385), (-0.165, 0.121), (-0.045, 0.100), (-0.21, 0.083), (-0.02, 0.064), (0.13, 0.052)]
    gaps = [(0.205, 0.1235), (0.135, 0.107), (0.175, 0.0885), (0.115, 0.073), (0.21, 0.0585)]
    line = bezier((0.33, 0.150), (0.24, 0.150), (0.13, 0.131), tips[0])
    for gap, up, down in zip(gaps, tips, tips[1:]):
        tall = 0.0062
        line += bezier(up, (up[0] + 0.07, up[1] - 0.008), (gap[0] - 0.012, gap[1] + 1.9 * tall), (gap[0], gap[1]))[1:]
        line += bezier(gap, (gap[0] - 0.012, gap[1] - 1.9 * tall), (down[0] + 0.09, down[1] + 0.012), down)[1:]
    return line + bezier(tips[-1], (0.2, 0.044), (0.28, 0.03), (0.33, 0.03))[1:]


FLAMES = _flames()
DOOR = rounded([(0.085, 0.140), (0.080, 0.056), (-0.040, 0.056), (-0.052, 0.140)], 0.012)
HOOD = [(0.128, 0.03), (0.128, 0.16)]


def paint(s):
    color, rough, metal, height = s.coat((0.035, 0.035, 0.04), 0.09)
    side = np.abs(s.facing[:, 0]) > 0.45
    spot = np.column_stack([s.y, s.z])[side]
    deep = inside(spot, FLAMES)
    fire = ramp(-spot[:, 0] + 0.05 * (rough_noise(s.at[side], 22, 2) - 0.5), (-0.29, (1, 0.93, 0.42)), (-0.17, (1, 0.72, 0.08)),
                (-0.04, (0.97, 0.36, 0.03)), (0.09, (0.80, 0.09, 0.03)), (0.2, (0.52, 0.03, 0.03)))
    fire = mix(fire, (0.98, 0.30, 0.02), 0.55 * step(0.006, 0.0008, deep))   # airbrushed towards the edge
    c = mix(color[side], fire, step(-0.0002, 0.0003, deep))
    c = mix(c, (0.55, 0.80, 0.95), step(0.0011, 0.0006, np.abs(deep)))
    gap = np.minimum(distance(spot, DOOR, True)[0], distance(spot, HOOD)[0])
    color[side] = mix(c, (0.005, 0.005, 0.005), step(0.0012, 0.0005, gap))
    height[side] = -0.0012 * step(0.0016, 0.0002, gap)
    lid = (s.facing[:, 2] > 0.3) & (s.y < -0.1)     # boot lid
    gap = distance(np.column_stack([np.abs(s.x), s.y])[lid], [(0, -0.150), (0.066, -0.150), (0.058, -0.24)])[0]
    color[lid] = mix(color[lid], (0.005, 0.005, 0.005), step(0.0012, 0.0005, gap))
    height[lid] = -0.0012 * step(0.0016, 0.0002, gap)
    return color, rough, metal, height


def chrome(s):
    """Blued by the heat towards the end of a pipe."""
    grime = rough_noise(s.at, 40, 3)
    color, rough, metal, height = s.coat((0.86, 0.86, 0.88), 0.08, 1)
    heat = np.clip(s.along + 0.10 * (grime - 0.5), 0, 1) * (s.along > 0)
    burnt = ramp(heat, (0.45, (0.86, 0.86, 0.88)), (0.62, (0.88, 0.74, 0.46)), (0.74, (0.72, 0.42, 0.42)), (0.84, (0.42, 0.32, 0.72)),
                 (0.93, (0.26, 0.45, 0.85)), (0.985, (0.62, 0.72, 0.80)), (1.0, (0.45, 0.43, 0.42)))
    return burnt, rough + 0.10 * step(0.5, 1, heat) + 0.06 * grime, metal, height


def soot(s):
    color, rough, metal, height = s.coat((0.03, 0.026, 0.024), 0.95)
    lip = step(0.72, 1.0, s.along)       # bare metal just inside a pipe, blackening further in
    return mix(color, (0.34, 0.27, 0.24), lip), rough - 0.45 * lip, metal + 0.8 * lip, height


def iron(s):
    """Cast engine block and frame."""
    color, rough, metal, height = s.coat((0.16, 0.16, 0.17), 0.45, 0.6)
    return color, rough, metal, height + 0.0006 * rough_noise(s.at, 260, 2)


def red(s):
    return s.coat((0.62, 0.03, 0.025), 0.16)


def glass(s):
    return s.coat((0.03, 0.035, 0.04), 0.03)


def lamp(s):
    r = np.hypot(np.abs(s.x) - 0.071, s.z - 0.112)
    color, rough, metal, height = s.coat((0.88, 0.90, 0.92), 0.06, 0.35)
    return color * (0.8 + 0.2 * np.sin(s.x * 2600))[:, None] * step(0.026, 0.012, r)[:, None] ** 0.3, rough, metal, height


def grille(s):
    """Upright bars with dark gaps between."""
    bar = np.abs((s.x / 0.0075) % 1 - 0.5) * 2
    lit = step(0.35, 0.6, bar) * (np.abs(s.x) < 0.042)
    color, rough, metal, height = s.coat((0, 0, 0), 0.12, 1)
    return mix((0.02, 0.02, 0.02), (0.86, 0.86, 0.88), lit), rough, lit, 0.003 * lit


def tyre(s):
    r = np.hypot(s.y, s.z)
    top = r.max()
    turn = np.arctan2(s.z, s.y)
    color, rough, metal, height = s.coat((0.075, 0.073, 0.072), 0.85)
    tread = np.abs(s.facing[:, 0]) < 0.6
    across = s.x + 0.0035 * np.abs(((turn * 30 / math.tau) % 1) * 2 - 1)     # wavy grooves
    groove = step(0.0022, 0.0010, np.abs((across / 0.013) % 1 - 0.5) * 0.013) * tread
    height -= 0.003 * groove
    color *= (1 - 0.6 * groove)[:, None]
    color = mix(color, (0.30, 0.28, 0.26), 0.25 * tread * (1 - groove) * rough_noise(s.at, 60, 3))   # scuffed on the track
    band = (s.x > 0) * step(0.0008, 0.0002, np.abs(r - top * 0.80) - 0.0042)
    return mix(color, (0.86, 0.84, 0.78), band), rough - 0.2 * band, metal, height + 0.0006 * band


# --- body ---
shell = loft("y", [(-0.236, 0.050, 0.078, 0.108, 3), (-0.229, 0.072, 0.064, 0.120, 3.2), (-0.205, 0.090, 0.052, 0.134, 3.8), (-0.15, 0.099, 0.046, 0.146, 4.5),
                   (-0.04, 0.104, 0.044, 0.152, 5), (0.07, 0.099, 0.044, 0.152, 5), (0.13, 0.088, 0.044, 0.150, 5), (0.298, 0.052, 0.046, 0.142, 5)], paint, 60, 96)
cut(shell, box((-0.036, 0.145, 0.10), (0.036, 0.272, 0.2), iron, 0.006))     # for the engine to poke through
cab_keys = [(0.140, 0.095, -0.125, 0.096, 7), (0.165, 0.092, -0.120, 0.082, 7), (0.195, 0.084, -0.108, 0.060, 7), (0.204, 0.080, -0.102, 0.053, 6),
            (0.209, 0.070, -0.091, 0.041, 5), (0.2115, 0.050, -0.070, 0.018, 4), (0.2125, 0.02, -0.04, -0.005, 3)]
cab = loft("z", cab_keys, paint, 30, 96)
inner = loft("z", [(z - (0.006 if z > 0.18 else 0), h * 0.945, lo + 0.0055, hi - 0.0055, p) for z, h, lo, hi, p in cab_keys], glass, 30, 96)
side = prism(rounded([(0.066, 0.156), (0.046, 0.196), (-0.062, 0.196), (-0.074, 0.156)], [0.006, 0.008, 0.016, 0.010]), "x", -0.2, 0.2, paint)
screen = prism(rounded([(-0.074, 0.157), (-0.067, 0.196), (0.067, 0.196), (0.074, 0.157)], 0.007), "y", 0.03, 0.2, paint)
rear = prism(rounded([(-0.045, 0.166), (-0.042, 0.193), (0.042, 0.193), (0.045, 0.166)], 0.011), "y", -0.2, -0.06, paint)
bevel(cut(cab, side, screen, rear), 0.0012, 2, 50)
handle = both(tube([(0.1035, -0.022, 0.134, 0.0022), (0.108, -0.024, 0.134, 0.0024), (0.108, -0.042, 0.134, 0.0022)], chrome, 8, 6))
visor = box((-0.078, 0.058, 0.196), (0.078, 0.080, 0.2005), paint, 0.002)
join("Body", shell, handle)
join("Cab", cab, inner, visor)

# --- nose ---
face = prism(rounded([(-0.050, 0.050), (-0.055, 0.118), (-0.030, 0.150), (0.030, 0.150), (0.055, 0.118), (0.050, 0.050)], [0.010, 0.02, 0.02, 0.02, 0.02, 0.010]),
             "y", 0.292, 0.318, chrome, 0.004, 3)
cut(face, prism(rounded([(-0.042, 0.058), (-0.046, 0.115), (-0.026, 0.141), (0.026, 0.141), (0.046, 0.115), (0.042, 0.058)], [0.008, 0.016, 0.016, 0.016, 0.016, 0.008]),
                "y", 0.309, 0.4, chrome))
bars = prism(rounded([(-0.043, 0.057), (-0.047, 0.115), (-0.027, 0.142), (0.027, 0.142), (0.047, 0.115), (0.043, 0.057)], 0.008), "y", 0.300, 0.311, grille)
cap = ball((0, 0.305, 0.153), 0.006, chrome, (1, 1, 0.8), 14)
lights = []
for part in (move(lathe([(-0.022, 0), (-0.020, 0.008), (-0.008, 0.017), (0.004, 0.0205), (0.006, 0.0205), (0.007, 0.019), (0.004, 0.018)], chrome, 28, "Y"), (0.071, 0.305, 0.112)),
             move(lathe([(0.004, 0.0185), (0.007, 0.014), (0.0085, 0.007), (0.009, 0)], lamp, 28, "Y"), (0.071, 0.305, 0.112)),
             tube([(0.050, 0.296, 0.085, 0.003), (0.066, 0.299, 0.092, 0.003), (0.071, 0.301, 0.100, 0.003)], chrome, 8, 6)):
    lights += both(part)
axle = [tube([(-0.128, FRONT, SMALL, 0.006), (-0.09, FRONT, 0.050, 0.006), (0, FRONT, 0.040, 0.0065), (0.09, FRONT, 0.050, 0.006), (0.128, FRONT, SMALL, 0.006)], chrome, 10, 20),
        *both(tube([(0.055, 0.17, 0.052, 0.004), (0.092, FRONT, 0.050, 0.004)], chrome, 8, 4))]
join("Nose", face, bars, cap, lights, axle)

# --- frame ---
rails = both(box((0.050, -0.23, 0.036), (0.066, 0.312, 0.052), iron, 0.003))
floor = box((-0.086, -0.20, 0.040), (0.086, 0.13, 0.050), iron, 0.003)
back_axle = tube([(-0.115, REAR, BIG, 0.012), (0, REAR, BIG, 0.012), (0.115, REAR, BIG, 0.012)], iron, 12, 4)
join("Frame", rails, floor, back_axle)

# --- engine ---
block = [box((-0.030, 0.150, 0.09), (0.030, 0.268, 0.156), iron, 0.004)]
for k in range(5):      # ribbed supercharger
    block.append(box((-0.0275, 0.156 + k * 0.0195, 0.152), (0.0275, 0.171 + k * 0.0195, 0.187), chrome, 0.004))
block.append(box((-0.024, 0.156, 0.152), (0.024, 0.250, 0.184), iron, 0.003))
scoop = box((-0.034, 0.158, 0.190), (0.034, 0.252, 0.226), chrome, 0.010, 4)
cut(scoop, box((-0.029, 0.20, 0.1955), (0.029, 0.3, 0.2205), soot, 0.007, 3))
block += [scoop, box((-0.026, 0.165, 0.184), (0.026, 0.245, 0.192), iron, 0.002)]
block += [move(lathe([(-0.0008, 0), (-0.0008, 0.0098), (0.0008, 0.0098), (0.0008, 0)], red, 20, "Y"), (x, 0.236, 0.208), (12, 0, 0)) for x in (-0.018, 0, 0.018)]
for z, r in ((0.170, 0.015), (0.120, 0.014)):       # belt drive
    block.append(move(lathe([(0, 0), (0, r * 0.35), (0.002, r * 0.4), (0.002, r), (0.012, r), (0.012, r * 0.8), (0.009, r * 0.75), (0.009, 0)], chrome, 28, "Y"), (0, 0.268, z)))
block.append(prism(rounded([(-0.0165, 0.116), (-0.0172, 0.176), (0.0172, 0.176), (0.0165, 0.116)], 0.013, 8), "y", 0.271, 0.278, soot, 0.001))
join("Engine", block)

# --- exhaust, one path for each pipe on the right-hand side: x, y, z, radius ---
PIPES = [
    [(0.030, -0.12, 0.044, 0.022), (0.033, -0.25, 0.040, 0.025), (0.034, -0.330, 0.046, 0.026), (0.035, -0.375, 0.054, 0.030)],
    [(0.080, -0.12, 0.044, 0.022), (0.092, -0.25, 0.040, 0.024), (0.098, -0.330, 0.046, 0.026), (0.100, -0.368, 0.054, 0.030)],
    [(0.040, -0.17, 0.090, 0.020), (0.045, -0.24, 0.094, 0.021), (0.050, -0.300, 0.105, 0.028), (0.053, -0.376, 0.126, 0.047)],      # megaphones
    [(0.070, -0.18, 0.085, 0.015), (0.102, -0.24, 0.086, 0.016), (0.130, -0.300, 0.090, 0.019), (0.146, -0.372, 0.104, 0.030)],
    [(0.070, -0.18, 0.070, 0.013), (0.110, -0.24, 0.054, 0.014), (0.146, -0.300, 0.044, 0.016), (0.160, -0.360, 0.044, 0.024)],
    [(0.066, -0.17, 0.110, 0.013), (0.098, -0.23, 0.130, 0.014), (0.122, -0.285, 0.150, 0.016), (0.138, -0.350, 0.170, 0.026)],
    [(0.024, -0.15, 0.120, 0.014), (0.027, -0.20, 0.158, 0.015), (0.028, -0.260, 0.184, 0.017), (0.028, -0.345, 0.202, 0.026)],      # out of the boot
    [(0.056, -0.15, 0.120, 0.014), (0.068, -0.20, 0.153, 0.015), (0.076, -0.260, 0.178, 0.017), (0.084, -0.340, 0.202, 0.025)],
]
for name, group in (("ExhaustLow", PIPES[:2]), ("ExhaustMid", PIPES[2:4]), ("ExhaustOut", PIPES[4:6]), ("ExhaustTop", PIPES[6:])):
    right = join(name + "R", [tube(p, chrome, 36 if p[-1][3] > 0.04 else 26, 22, soot) for p in group])
    copy(right, True).name = name + "L"
headers = []
for k in range(4):      # out of the engine and down under the door
    y = 0.262 - k * 0.030
    headers.append(tube([(0.046 + k * 0.004, y, 0.076, 0.0075), (0.073 + k * 0.005, y - 0.004, 0.072, 0.0078), (0.090 + k * 0.003, y - 0.035, 0.050, 0.0078),
                         (0.100, 0.118 - k * 0.008, 0.038, 0.0078)], chrome, 12, 16))
headers.append(tube([(0.100, 0.125, 0.038, 0.012), (0.102, 0.08, 0.036, 0.0165), (0.102, -0.02, 0.036, 0.0165), (0.090, -0.06, 0.040, 0.014)], chrome, 20, 16))
join("HeadersR", headers)
copy(bpy.data.objects["HeadersR"], True).name = "HeadersL"


# --- wheels ---
def wheel(name, r, w, hole):
    """A fat tyre round a five-spoke wheel, dished on the outside."""
    h, rim = w / 2, r * hole
    rubber = lathe([(-h * 0.80, rim), (-h * 0.96, rim * 1.10), (-h, (rim + r) / 2), (-h * 0.97, r * 0.93), (-h * 0.84, r * 0.985), (-h * 0.6, r), (0, r), (h * 0.6, r),
                    (h * 0.84, r * 0.985), (h * 0.97, r * 0.93), (h, (rim + r) / 2), (h * 0.96, rim * 1.10), (h * 0.80, rim)], tyre, 64, closed=True)
    dish = lathe([(-h * 0.8, 0), (-h * 0.8, rim), (h * 0.80, rim * 1.02), (h * 0.90, rim * 1.02), (h * 0.90, rim * 0.95), (h * 0.80, rim * 0.90),
                  (h * 0.2, rim * 0.86), (h * 0.05, rim * 0.80), (h * 0.05, 0)], chrome, 48)
    plate = lathe([(h * 0.06, 0), (h * 0.06, rim * 0.79)], soot, 48)
    parts = [rubber, dish, plate, lathe([(0, rim * 0.34), (h * 0.62, rim * 0.30), (h * 0.70, rim * 0.24), (h * 0.72, rim * 0.16), (h * 0.95, rim * 0.13), (h * 1.0, rim * 0.08), (h * 1.0, 0)], chrome, 24)]
    for k in range(5):
        spoke = prism([(0.2 * rim, -0.15 * rim), (0.9 * rim, -0.105 * rim), (0.9 * rim, 0.105 * rim), (0.2 * rim, 0.15 * rim)], "x", h * 0.1, h * 0.55, red, rim * 0.035)
        parts.append(move(spoke, turn=(72 * k, 0, 0)))
    return join(name, parts)


finish("not_rod", [(wheel("WheelBack", BIG, 0.074, 0.60), (0.151, REAR, BIG)), (wheel("WheelFront", SMALL, 0.042, 0.62), (0.150, FRONT, SMALL))],
       {"Body": 1.5, "Cab": 1.2, "Frame": 0.5})
