"""Models 007: the white Lotus Esprit from The Spy Who Loved Me, turned into a submarine. It has fins for wheels, so it hovers.
Run: blender -b --factory-startup -P blender/double_o_seven.py     (about a minute, on the processor)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from car_kit import *
from car_kit import _arc

HOVER = 0.018                   # its lowest point above the track
REAR, FRONT = -0.222, 0.215     # where the axles would be
TAIL = -0.345
LETTERS.update({
    "P": [[(0, 0), (0, 1), (0.28, 1), *_arc(0.28, 0.74, 0.26, 0.26, 90, -90), (0, 0.48)]],
    "S": [[*_arc(0.28, 0.75, 0.26, 0.25, 30, 270), *_arc(0.28, 0.25, 0.27, 0.25, 90, -150)]],
    "W": [[(0, 1), (0.16, 0), (0.36, 0.7), (0.56, 0), (0.72, 1)]],
    "0": [_arc(0.28, 0.5, 0.27, 0.5, 90, 450, 18)],
    "3": [[*_arc(0.27, 0.75, 0.25, 0.25, 150, -90), *_arc(0.27, 0.25, 0.27, 0.25, 90, -150)]],
    "6": [[(0.48, 0.95), *_arc(0.28, 0.5, 0.28, 0.5, 90, 180), *_arc(0.28, 0.27, 0.28, 0.27, 180, -180, 14)]],
})


# --- paint ---
def coachline(y):
    """Height of the black line along its sides, which arches over where the wheels were."""
    z = np.interp(y, [TAIL, 0.0, 0.385], [0.1265, 0.1235, 0.1085])
    for axle in (REAR, FRONT):
        z = np.maximum(z, 0.094 + np.sqrt(np.maximum(0.050 ** 2 - (y - axle) ** 2, 0)))
    return z


DOOR = [[(0.118, 0.152), (0.128, 0.122), (0.118, 0.052)], [(-0.088, 0.152), (-0.094, 0.122), (-0.082, 0.052)], [(0.118, 0.054), (-0.082, 0.054)]]
COVERS = [[(axle + 0.050, 0.096), (axle + 0.052, 0.070), (axle + 0.074, 0.03)] for axle in (REAR, FRONT)] + \
         [[(axle - 0.050, 0.096), (axle - 0.050, 0.070), (axle - 0.040, 0.03)] for axle in (REAR, FRONT)]
LIDS = [[(0, 0.292), (0.146, 0.292)], [(0.074, 0.292), (0.080, 0.372), (0.142, 0.372)], [(0.106, 0.182), (0.074, 0.292)], [(0, 0.182), (0.106, 0.182)]]


def white(s):
    """Creamy white, with its panel gaps, coachline and badges."""
    color, rough, metal, height = s.coat((0.76, 0.75, 0.705), 0.13)
    gap, ink = np.full(s.n, 1.0), np.zeros(s.n)
    side = np.abs(s.facing[:, 0]) > 0.45
    spot = np.column_stack([s.y, s.z])[side]
    gap[side] = np.min([distance(spot, line)[0] for line in DOOR + COVERS], axis=0) + (spot[:, 1] > 0.153)
    y = s.y[side]
    slope = np.hypot(1, np.gradient(coachline(np.linspace(TAIL, 0.385, 800)), (0.385 - TAIL) / 799))
    off = np.abs(s.z[side] - coachline(y)) / np.interp(y, np.linspace(TAIL, 0.385, 800), slope)
    ink[side] = step(0.0021, 0.0014, off)
    badge = np.column_stack([(s.y[side] + 0.213) * np.sign(s.x[side]), s.z[side]])      # reads forwards on both sides
    ink[side] = np.maximum(ink[side], 0.85 * step(0.0008, 0.0003, lettering(badge, "ESPRIT", (0, 0.171), 0.0085, 0, 0.2)))
    cap = np.abs(np.hypot(spot[:, 0] + 0.170, spot[:, 1] - 0.181) - 0.0095)
    gap[side] = np.minimum(gap[side], cap)
    top = (s.facing[:, 2] > 0.5) & (s.y > 0.16)
    flat = np.column_stack([np.abs(s.x), s.y])[top]
    gap[top] = np.min([distance(flat, line)[0] for line in LIDS], axis=0)
    slot = (np.abs(s.y[top] - 0.190) < 0.0032) & (flat[:, 0] < 0.062) & (np.abs((flat[:, 0] / 0.022) % 1 - 0.5) < 0.34)      # air vents
    ink[top] = np.maximum(ink[top], slot)
    middle = (flat[:, 0] < np.interp(flat[:, 1], [0.196, 0.292], [0.072, 0.056])) & (flat[:, 1] > 0.198) & (flat[:, 1] < 0.290)
    color[top] *= np.where(middle, 0.93, 1)[:, None]
    line = step(0.0011, 0.0004, gap)
    color = mix(color, (0.05, 0.05, 0.05), 0.85 * line)
    return mix(color, (0.02, 0.02, 0.022), ink), rough + 0.3 * ink, metal, height - 0.0011 * step(0.0015, 0.0002, gap)


def black(s):
    return s.coat((0.035, 0.035, 0.038), 0.42)


def slat(s):
    return s.coat((0.075, 0.078, 0.085), 0.38)


def screen(s):
    """Windscreen with the blinds shut behind it."""
    slat = np.abs((s.z / 0.0098) % 1 - 0.5) * 2
    color, rough, metal, height = s.coat((0, 0, 0), 0.04)
    return mix((0.035, 0.045, 0.055), (0.30, 0.37, 0.41), step(0.30, 0.42, slat)), rough, metal, height


def glass(s):
    return s.coat((0.02, 0.025, 0.03), 0.04)


def steel(s):
    return s.coat((0.66, 0.67, 0.68), 0.28, 0.9)


def brass(s):
    return s.coat((0.72, 0.52, 0.22), 0.25, 0.95)


def fin(s):
    """White, with a pair of black stripes near the front."""
    color, rough, metal, height = white_plain(s)
    axle = np.where(s.y > 0, FRONT, REAR)
    ahead = s.y - axle - 0.004
    ink = np.maximum(step(0.0036, 0.0028, np.abs(ahead)), step(0.0014, 0.0008, np.abs(ahead - 0.0075)))
    return mix(color, (0.02, 0.02, 0.022), ink), rough, metal, height


def white_plain(s):
    return s.coat((0.76, 0.75, 0.705), 0.13)


def lamp(s):
    """Orange red at the front, and red with amber ends at the back."""
    ribs = np.sin(s.x * 1500)
    color = np.where((s.y > 0)[:, None], (0.62, 0.10, 0.05), np.where((np.abs(s.x) > 0.108)[:, None], (0.95, 0.42, 0.05), (0.72, 0.03, 0.025)))
    return color * (0.9 + 0.1 * ribs)[:, None], np.full(s.n, 0.14), np.zeros(s.n), 0.0005 * ribs


def plate(s):
    """PPW 306R, readable from the front and from behind."""
    z = np.where(s.y > 0, 0.0955, 0.1345)
    spot = np.column_stack([np.where(s.y > 0, -s.x, s.x), s.z - z])
    word = step(0.0013, 0.0007, lettering(spot, "PPW 306R", (0, 0), 0.0112, 0, 0.22))
    ground = np.where((s.y > 0)[:, None], (0.86, 0.87, 0.86), (0.93, 0.72, 0.10))
    return mix(ground, (0.02, 0.02, 0.02), word), np.full(s.n, 0.35), np.zeros(s.n), 0.0008 * word


# --- body ---
def ring(y, *right):
    return [(x, y, z) for x, z in right] + [(-x, y, z) for x, z in reversed(right)]


body = panels([ring(0.383, (0.116, 0.080), (0.134, 0.086), (0.1475, 0.108), (0.142, 0.1155)),
               ring(0.300, (0.112, 0.042), (0.144, 0.066), (0.1565, 0.1125), (0.147, 0.1315)),
               ring(0.225, (0.116, 0.024), (0.150, 0.052), (0.1605, 0.1170), (0.150, 0.1425)),
               ring(0.150, (0.118, HOVER), (0.152, 0.047), (0.1625, 0.1195), (0.151, 0.1505)),
               ring(-0.080, (0.118, HOVER), (0.152, 0.047), (0.1630, 0.1245), (0.151, 0.1560)),
               ring(-0.225, (0.112, 0.025), (0.149, 0.054), (0.1620, 0.1270), (0.150, 0.1580)),
               ring(-0.320, (0.104, 0.052), (0.138, 0.074), (0.1540, 0.1275), (0.144, 0.1550)),
               ring(TAIL, (0.100, 0.072), (0.132, 0.086), (0.1490, 0.1270), (0.138, 0.1490))], white, 0.0045, 3)
handle = both(box((0.1560, -0.074, 0.1365), (0.1605, -0.054, 0.1455), black, 0.001))
join("Body", body, handle)

# --- cabin: rings from the foot of the windscreen, over the roof, to the tail ---
LINES = [(0.140, 0.176, 0.1475, 0.146), (0.1075, 0.036, 0.2165, 0.149), (0.1050, -0.010, 0.2205, 0.150), (0.1050, -0.072, 0.2190, 0.150), (0.1230, -0.334, 0.1555, 0.143)]


def cabin(mat, inset, round):
    rows = [[(foot - inset, y, 0.140), (half - inset, y, z - inset), (-half + inset, y, z - inset), (-foot + inset, y, 0.140)] for half, y, z, foot in LINES]
    return panels(rows, mat, round, 3)


cab = cabin(white, 0, 0.004)
WINDOW = [(0.128, 0.1585), (0.034, 0.2085), (-0.074, 0.2110), (-0.118, 0.1610)]
sides = prism(rounded(WINDOW, 0.003), "x", -0.3, 0.3, black)
front = prism(rounded([(-0.133, 0.166), (-0.103, 0.043), (0.103, 0.043), (0.133, 0.166)], 0.006), "z", 0.13, 0.3, black)
hatch = prism(rounded([(-0.096, -0.090), (-0.106, -0.300), (0.106, -0.300), (0.096, -0.090)], 0.006), "z", 0.13, 0.3, black)
cut(cab, sides, front, hatch)
pane = cabin(glass, 0.0045, 0.003)
for f in pane.data.polygons:        # the windscreen has blinds behind it
    if f.normal.y > 0.2 and abs(f.normal.x) < 0.3:
        pane.data.attributes["mat"].data[f.index].value = slot(screen)
trim = []
for a, b in zip(WINDOW, WINDOW[1:] + WINDOW[:1]):       # a black frame round the side windows
    lean = [(0.1525 - (z - 0.140) * 0.548, y, z, 0.0024) for y, z in (a, b)]
    trim += both(tube(lean, black, 8, 2))
join("Cab", cab, pane, trim)


def slats(side):
    """The shutters over a side window, each lying on its slope."""
    out = []
    for k in range(6):
        z = 0.1632 + k * 0.0083
        t = (z - WINDOW[0][1]) / (WINDOW[1][1] - WINDOW[0][1])
        ahead, behind = 0.128 - 0.094 * t - 0.005, -0.118 + 0.044 * t + 0.002
        one = box((-0.0009, behind, -0.0032), (0.0009, ahead, 0.0032), slat, 0.0006, 1)
        out.append(move(one, (0.1525 - (z - 0.140) * 0.548 - 0.0005, 0, z), (0, -13, 0)))
    ob = join("SlatsR" if side > 0 else "SlatsL", out)
    if side < 0:
        ob.data.transform(Matrix.Scale(-1, 4, (1, 0, 0)))
        ob.data.flip_normals()


slats(1)
slats(-1)
rear = []
for k in range(7):
    t = (k + 0.5) / 7
    rear.append(move(box((-0.095 - 0.009 * t, -0.0145, -0.0011), (0.095 + 0.009 * t, 0.0125, 0.0011), slat, 0.0007, 1), (0, -0.092 - 0.206 * t, 0.2145 - 0.0505 * t), (5, 0, 0)))
join("Louvres", rear)

# --- nose ---
bumper = panels([ring(0.352, (0.135, 0.077), (0.1480, 0.082), (0.1525, 0.107), (0.146, 0.1130)), ring(0.384, (0.131, 0.0755), (0.1440, 0.081), (0.1485, 0.108), (0.142, 0.1135)),
                 ring(0.391, (0.126, 0.0785), (0.1385, 0.083), (0.1420, 0.106), (0.137, 0.1110))], black, 0.0025, 3)
lamps = both(box((0.080, 0.385, 0.0890), (0.110, 0.3925, 0.1030), lamp, 0.0012))
number = box((-0.037, 0.385, 0.0865), (0.037, 0.3930, 0.1045), plate, 0.0008)
join("Nose", bumper, lamps, number)

# --- tail ---
panel = box((-0.128, TAIL - 0.003, 0.1215), (0.128, TAIL + 0.012, 0.1475), black, 0.003)
lights = both(box((0.056, TAIL - 0.0055, 0.1255), (0.123, TAIL, 0.1435), lamp, 0.0015))
number = box((-0.037, TAIL - 0.0055, 0.1255), (0.037, TAIL, 0.1435), plate, 0.0008)
join("Tail", panel, lights, number)
SHROUDS = [(0.030, 0.094), (0.085, 0.099)]
for name, sign in (("PropsR", 1), ("PropsL", -1)):
    parts = [box((0.012 if sign > 0 else -0.104, TAIL - 0.001, 0.080), (0.104 if sign > 0 else -0.012, TAIL + 0.012, 0.117), black, 0.002)]
    for k, (x, z) in enumerate(SHROUDS):
        x *= sign
        duct = move(lathe([(-0.016, 0.0180), (-0.016, 0.0205), (0.012, 0.0215), (0.012, 0.0176)], white_plain, 32, "Y", closed=True), (x, TAIL - 0.010, z))
        back = move(lathe([(0.006, 0), (0.006, 0.0185)], black, 32, "Y"), (x, TAIL - 0.010, z))
        hub = move(lathe([(-0.014, 0), (-0.012, 0.003), (-0.004, 0.0048), (0.010, 0.0048)], brass, 16, "Y"), (x, TAIL - 0.010, z))
        parts += [duct, back]
        blades = []
        for quarter in range(4):
            blade = prism(rounded([(-0.0022, 0.003), (-0.0060, 0.0150), (0.0060, 0.0150), (0.0022, 0.003)], 0.0025, 3), "y", -0.0007, 0.0007, brass)
            blades.append(move(move(blade, turn=(0, 0, 28)), (x, TAIL - 0.014, z), (0, 90 * quarter + 20, 0)))
        join(f"Screw{name[-1]}{k + 1}", hub, blades)      # apart from the housing, so the game can spin it
    join(name, parts)

# --- fins ---
LENS = [(y, 0.0068 * (1 - (y / 0.047) ** 2) ** 0.9) for y in np.linspace(-0.047, 0.047, 17)]
for name, axle in (("FinBack", REAR), ("FinFront", FRONT)):
    lens = LENS + [(y, -z * 0.75) for y, z in LENS[-2:0:-1]]
    wing = prism([(axle + y - 0.004, 0.1215 + z) for y, z in lens], "x", 0.120, 0.190, fin, 0.0008, 1)
    for v in wing.data.vertices:        # swept back towards the tip
        out = (v.co.x - 0.120) / 0.07
        v.co.y = axle + (v.co.y - axle) * (1 - 0.14 * out) - 0.010 * out
        v.co.z -= 0.004 * out
    fairing = move(lathe([(0, 0.046), (0.006, 0.044), (0.010, 0.036), (0.0115, 0.018), (0.0118, 0)], white_plain, 40), (0.1515, axle, 0.094))
    cut(fairing, box((0.1, axle - 0.1, 0.0), (0.2, axle + 0.1, 0.1165), black, 0))
    for v in fairing.data.vertices:
        v.co.x -= max(0, v.co.z - 0.118) * 0.35
    right = join(name + "R", wing, fairing)
    copy(right, True).name = name + "L"
low = prism([(-0.250, 0.036), (-0.295, 0.043), (-0.350, 0.080), (-0.392, 0.1190), (-0.350, 0.1215), (-0.300, 0.1215)], "x", 0.1335, 0.1475, white_plain, 0.002)
for v in low.data.vertices:     # tucked in underneath like the body
    v.co.x -= 0.020 * max(0, (0.1215 - v.co.z) / 0.075) - 0.0035
up = prism([(-0.340, 0.115), (-0.378, 0.115), (-0.3725, 0.1845), (-0.342, 0.1865)], "x", 0.1385, 0.1425, white_plain, 0.0012)
right = join("RudderR", low, up)
copy(right, True).name = "RudderL"

# --- periscope ---
eye = loft("y", [(-0.034, 0.002, 0.2175, 0.2195, 2), (-0.020, 0.010, 0.2165, 0.2275, 2.2), (0.002, 0.013, 0.2145, 0.2325, 2.6), (0.018, 0.0125, 0.2150, 0.2320, 2.8)], white_plain, 20, 28)
lens = loft("y", [(0.016, 0.0120, 0.2155, 0.2315, 2.8), (0.024, 0.0105, 0.2175, 0.2305, 2.6), (0.029, 0.004, 0.2230, 0.2280, 2)], glass, 10, 28)
for ob in (eye, lens):
    move(ob, (0.078, 0.012, 0), (0, 0, -4))
mast = move(box((-0.0035, -0.0012, -0.004), (0.0035, 0.0012, 0.051), steel, 0.001, 2), (0.014, 0.014, 0.219), (33, 0, 0))
foot = move(lathe([(0, 0.008), (0.0022, 0.007), (0.0026, 0)], steel, 20, "Z"), (0.014, 0.014, 0.2195))
join("Periscope", eye, lens, mast, foot)

finish("double_o_seven", [], {"Body": 1.4, "Tail": 1.6, "Nose": 1.6, "Cab": 1.2})
