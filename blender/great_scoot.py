"""Models the Great Scoot: the Delorean from Back to the Future, time machine and all.
Run: blender -b --factory-startup -P blender/great_scoot.py     (about a minute, on the processor)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from car_kit import *

REAR, FRONT, R = -0.232, 0.243, 0.061       # axles and wheels
TAIL = -0.375


# --- paint ---
DOOR = [(0.128, 0.150), (0.112, 0.052), (-0.088, 0.052), (-0.106, 0.150)]
HOOD = [(-0.142, 0.135), (-0.134, 0.352), (0.134, 0.352), (0.142, 0.135)]


def steel(s):
    """Bare stainless steel, brushed up and down."""
    grain = rough_noise(s.at, (420, 420, 14), 2) + 0.5 * rough_noise(s.at, (900, 900, 30), 1, 3)
    color, rough, metal, height = s.coat((0.62, 0.63, 0.65), 0.36, 0.9)     # not all metal, or it turns gold over a wooden floor
    color *= (0.94 + 0.08 * grain)[:, None]
    rough += 0.10 * (grain - 0.7) + 0.08 * (rough_noise(s.at, 14, 3) - 0.5)
    side = np.abs(s.facing[:, 0]) > 0.6
    gap = np.full(s.n, 1.0)
    spot = np.column_stack([s.y, s.z])
    gap[side] = np.minimum(distance(spot[side], DOOR)[0], distance(spot[side], [(0.13, 0.04), (0.13, 0.2)])[0] + (s.z[side] < 0.10))
    top = (s.facing[:, 2] > 0.6) & (s.y > 0.12)
    gap[top] = distance(np.column_stack([s.x, s.y])[top], HOOD, True)[0]
    crease = top & (np.abs(np.abs(s.x) - 0.075 - 0.10 * (0.35 - s.y)) < 0.0016)
    line = step(0.0014, 0.0005, gap)
    color = mix(color, (0.03, 0.03, 0.03), line)
    height -= 0.0014 * step(0.0018, 0.0002, gap) + 0.0008 * crease
    strip = side * step(0.0008, 0.0002, np.abs(s.z - 0.0905) - 0.0062)      # rubbing strip along the doors
    return mix(color, (0.05, 0.05, 0.055), strip), rough + 0.4 * strip, metal * (1 - np.maximum(strip, line)), height + 0.0008 * strip


def black(s):
    """Rubber and plastic trim."""
    color, rough, metal, height = s.coat((0.060, 0.060, 0.065), 0.55)
    return color, rough + 0.2 * (rough_noise(s.at, 60, 2) - 0.5), metal, height


def glass(s):
    return s.coat((0.03, 0.035, 0.045), 0.03)


def alloy(s):
    return s.coat((0.50, 0.51, 0.53), 0.32, 0.9)


def gear(s):
    """Machinery bolted on by a scientist in a hurry."""
    worn = rough_noise(s.at, 70, 3)
    color, rough, metal, height = s.coat((0.40, 0.41, 0.43), 0.38, 0.85)
    return color * (0.75 + 0.5 * worn)[:, None], rough + 0.25 * (worn - 0.5), metal, height


def vents(s):
    """Slats across the mouths of the big rear vents."""
    slat = np.abs((s.z / 0.0095) % 1 - 0.5) * 2
    lit = step(0.35, 0.6, slat)
    color, rough, metal, height = s.coat((0, 0, 0), 0.4, 0.8)
    return mix((0.012, 0.012, 0.014), (0.34, 0.35, 0.37), lit), rough, metal * lit, 0.004 * lit


def cable(s):
    """Bundles of wire, wound with tape."""
    band = ((s.y * 42) % 1 < 0.16)
    tone = np.floor(np.arctan2(s.facing[:, 2], s.facing[:, 0]) * 3) % 3
    color = np.where((tone == 0)[:, None], (0.10, 0.10, 0.11), np.where((tone == 1)[:, None], (0.34, 0.05, 0.04), (0.16, 0.18, 0.24)))
    return np.where(band[:, None], (0.55, 0.55, 0.56), color), np.where(band, 0.35, 0.55), band * 0.8, 0.001 * band


def coil(s):
    """The bands that glow as it gets up to speed."""
    turn = np.abs((s.y / 0.0075) % 1 - 0.5) * 2
    color, rough, metal, height = s.coat((0.35, 0.70, 1.0), 0.25)
    return mix((0.10, 0.22, 0.42), (0.62, 0.90, 1.0), step(0.2, 0.8, turn)), rough, metal, 0.002 * turn


def white(s):
    """Mr Fusion."""
    ring = step(0.0012, 0.0005, np.abs(((s.z - 0.180) / 0.016) % 1 - 0.5) * 0.016)
    color, rough, metal, height = s.coat((0.82, 0.82, 0.80), 0.35)
    return mix(color, (0.25, 0.25, 0.27), ring), rough, metal, -0.0015 * ring


def tail_lamp(s):
    """Red, amber and white squares in a black frame."""
    x = np.abs(s.x)
    across, up = (x - 0.066) / 0.0165, (s.z - 0.099) / 0.0148
    gap = np.minimum(np.abs(across - np.rint(across)) * 0.0165, np.abs(up - np.rint(up)) * 0.0148)
    col = np.floor(across)
    color = np.where((col <= 0)[:, None], (0.88, 0.86, 0.82), np.where((col >= 4)[:, None], (0.95, 0.42, 0.04), (0.72, 0.03, 0.025)))
    lens = step(0.0010, 0.0018, gap)
    ripple = np.sin(s.x * 2400) * np.sin(s.z * 2400)
    return mix((0.03, 0.03, 0.03), color * (0.92 + 0.12 * ripple)[:, None], lens), 0.5 - 0.38 * lens, 0, 0.0014 * lens


def lamp(s):
    """Four square headlamps."""
    x = (np.abs(s.x) - 0.066) / 0.036
    gap = np.minimum(np.abs(x - np.rint(x)) * 0.036, np.minimum(np.abs(s.z - 0.069), np.abs(s.z - 0.0935)))
    lens = step(0.0012, 0.0024, gap)
    return mix((0.03, 0.03, 0.03), (0.90, 0.92, 0.94), lens * (0.86 + 0.14 * np.sin(s.x * 2600))), 0.45 - 0.38 * lens, 0.3 * lens, 0


def plate(s):
    spot = np.column_stack([s.x, s.z])
    word = step(0.0014, 0.0007, lettering(spot, "OUTATIME", (0, 0.0735), 0.0118, 0, 0.23))
    edge = step(0.0010, 0.0004, np.abs(np.maximum(np.abs(s.x) / 0.040, np.abs(s.z - 0.0735) / 0.0140) - 0.94) * 0.02)
    color = mix((0.93, 0.62, 0.10), (0.06, 0.07, 0.30), np.maximum(word, edge))
    return color, np.full(s.n, 0.35), np.zeros(s.n), 0.0012 * word


def tyre(s):
    r = np.hypot(s.y, s.z)
    turn = np.arctan2(s.z, s.y)
    color, rough, metal, height = s.coat((0.070, 0.069, 0.070), 0.85)
    tread = np.abs(s.facing[:, 0]) < 0.6
    groove = np.maximum(step(0.0016, 0.0008, np.abs((s.x / 0.0105) % 1 - 0.5) * 0.0105), step(0.12, 0.06, np.abs((turn * 34 / math.tau + s.x * 45) % 1 - 0.5))) * tread
    color *= (1 - 0.6 * groove)[:, None]
    ring = step(0.0008, 0.0003, np.abs(r - R * 0.84)) * ~tread
    return color, rough, metal, height - 0.0022 * groove + 0.0010 * ring


# --- body ---
def ring(y, sill, low, waist, belt, top, high):
    right = [(sill, y, low), (waist, y, belt), (top, y, high)]
    return right + [(-x, y, z) for x, _, z in reversed(right)]


body = panels([ring(0.384, 0.150, 0.056, 0.160, 0.080, 0.150, 0.099), ring(0.368, 0.160, 0.045, 0.171, 0.084, 0.157, 0.110),
               ring(0.300, 0.169, 0.038, 0.180, 0.088, 0.162, 0.130), ring(0.128, 0.176, 0.036, 0.187, 0.092, 0.165, 0.143),
               ring(-0.10, 0.178, 0.036, 0.188, 0.094, 0.166, 0.147), ring(-0.33, 0.174, 0.044, 0.184, 0.097, 0.160, 0.151), ring(TAIL, 0.168, 0.058, 0.177, 0.098, 0.153, 0.147)], steel, 0.0035, 3)
for y in (REAR, FRONT):
    cut(body, *both(wheel_arch(0.105, y, R, 0.0685, black)))
body.name = "Body"

bumper = panels([[(-0.158, 0.384, 0.052), (0.158, 0.384, 0.052), (0.162, 0.384, 0.066), (-0.162, 0.384, 0.066)], [(-0.145, 0.391, 0.054), (0.145, 0.391, 0.054), (0.148, 0.391, 0.064), (-0.148, 0.391, 0.064)]], black, 0.002)
face = box((-0.142, 0.372, 0.068), (0.142, 0.3872, 0.095), lamp, 0.0015)
chin = box((-0.150, 0.33, 0.036), (0.150, 0.378, 0.052), black, 0.004)
join("Nose", bumper, face, chin)

back = box((-0.150, TAIL - 0.004, 0.094), (0.150, TAIL + 0.01, 0.134), black, 0.002)
lamps = both(box((0.063, TAIL - 0.0065, 0.0965), (0.1490, TAIL, 0.1310), tail_lamp, 0.001))
rear_bumper = box((-0.170, TAIL - 0.010, 0.050), (0.170, TAIL + 0.02, 0.088), black, 0.005)
number = box((-0.040, TAIL - 0.0125, 0.0595), (0.040, TAIL - 0.008, 0.0875), plate, 0.0008)
pipes = both(tube([(0.115, TAIL + 0.05, 0.044, 0.007), (0.115, TAIL - 0.012, 0.044, 0.0075)], alloy, 14, 6, black))
join("Tail", back, lamps, rear_bumper, number, pipes)

roof_line = [(0.140, 0.128, 0.138), (0.110, 0.012, 0.2085), (0.110, -0.105, 0.2085), (0.128, -0.330, 0.150)]


def cabin(mat, inset, round):
    """The angular top half. Every ring runs up one side and down the other."""
    rows = []
    for (half, y, z), foot in zip(roof_line, (0.160, 0.163, 0.164, 0.158)):
        z -= inset
        rows.append([(foot - inset, y, 0.128), (half - inset, y, max(z, 0.129)), (-half + inset, y, max(z, 0.129)), (-foot + inset, y, 0.128)])
    return panels(rows, mat, round, 3)


cab = cabin(steel, 0, 0.004)
sides = prism(rounded([(0.088, 0.1515), (0.014, 0.1975), (-0.092, 0.1975), (-0.110, 0.1515)], 0.005), "x", -0.3, 0.3, black)
corners = prism(rounded([(-0.122, 0.1535), (-0.106, 0.1925), (-0.196, 0.1735), (-0.215, 0.1575)], 0.004), "x", -0.3, 0.3, black)
screen = prism(rounded([(-0.139, 0.114), (-0.104, 0.020), (0.104, 0.020), (0.139, 0.114)], 0.006), "z", 0.1, 0.3, black)
hatch = prism(rounded([(-0.088, -0.122), (-0.094, -0.312), (0.094, -0.312), (0.088, -0.122)], 0.006), "z", 0.1, 0.3, black)
cut(cab, sides, corners, screen, hatch)
join("Cab", cab, cabin(glass, 0.0045, 0.003))

slats = []      # louvres over the engine
for k in range(5):
    t = (k + 0.5) / 5
    slats.append(move(box((-0.086 - 0.005 * t, -0.022, -0.002), (0.086 + 0.005 * t, 0.018, 0.002), black, 0.0012), (0, -0.128 - 0.150 * t, 0.2045 - 0.047 * t), (-3, 0, 0)))
join("Louvres", slats)

# --- time machine ---
for name, side in (("VentR", 1), ("VentL", -1)):
    shell = panels([[(x, y, z) for x, z in ((0.028, lo), (0.112, lo), (0.106, hi), (0.034, hi))] for y, lo, hi in ((-0.250, 0.160, 0.176), (-0.300, 0.148, 0.205), (-0.386, 0.150, 0.230))], gear, 0.003)
    cut(shell, box((0.040, -0.45, 0.1585), (0.100, -0.374, 0.2215), black, 0.002))
    mouth = box((0.039, -0.3765, 0.157), (0.101, -0.373, 0.223), vents, 0)
    rib = [box((0.029 + 0.0012 * k, -0.300 - 0.022 * k, 0.150), (0.111 - 0.0012 * k, -0.294 - 0.022 * k, 0.2095 + 0.0055 * k), alloy, 0.0015) for k in range(3)]
    ob = join(name, shell, mouth, rib)
    if side < 0:
        ob.data.transform(Matrix.Scale(-1, 4, (1, 0, 0)))
        ob.data.flip_normals()
fusion = [move(lathe([(0, 0), (0, 0.021), (0.026, 0.021), (0.030, 0.017), (0.034, 0.017), (0.036, 0.0235), (0.046, 0.0225), (0.052, 0.015), (0.054, 0)], white, 28, "Z"), (0, -0.318, 0.178)),
          box((-0.024, -0.342, 0.146), (0.024, -0.292, 0.180), gear, 0.003), box((-0.0045, -0.300, 0.214), (0.0045, -0.291, 0.229), gear, 0.001)]
for ob in fusion[:1]:
    if max(v.co.z for v in ob.data.vertices) < 0.18:      # the lathe turned it upside down
        ob.data.transform(Matrix.Translation((0, 0, 0.356)) @ Matrix.Scale(-1, 4, (0, 0, 1)))
        ob.data.flip_normals()
join("Fusion", fusion)

for name, mirrored in (("WiresR", False), ("WiresL", True)):
    parts = []
    for x, z, r in ((0.1735, 0.1435, 0.0042), (0.1665, 0.1490, 0.0036)):        # along the shoulder, front wing to tail
        parts.append(tube([(x - 0.040, 0.292, z - 0.010, r), (x - 0.008, 0.262, z - 0.0055, r), (x, 0.200, z - 0.002, r), (x, 0.10, z + 0.001, r), (x, -0.08, z + 0.004, r), (x - 0.002, -0.22, z + 0.009, r), (x - 0.030, -0.300, z + 0.018, r), (0.100, -0.325, z + 0.030, r)], cable, 10, 44))
    for y, z in ((0.215, 0.1435), (0.06, 0.1455), (-0.06, 0.149), (-0.175, 0.153)):
        parts.append(box((0.160, y - 0.011, z - 0.013), (0.1800, y + 0.011, z + 0.0085), gear, 0.002))
    for a, b, z in ((0.045, -0.045, 0.1505), (-0.078, -0.160, 0.1545)):
        parts.append(tube([(0.1755, a, z - 0.001, 0.0044), (0.1755, b, z + 0.001, 0.0044)], coil, 12, 8))
    parts.append(tube([(0.1055, 0.020, 0.205, 0.0034), (0.107, -0.04, 0.2095, 0.0034), (0.107, -0.110, 0.2075, 0.0034), (0.112, -0.200, 0.186, 0.0034), (0.095, -0.262, 0.176, 0.0034)], cable, 10, 24))
    ob = join(name, parts)
    if mirrored:
        ob.data.transform(Matrix.Scale(-1, 4, (1, 0, 0)))
        ob.data.flip_normals()
join("Coils", [tube([(-0.118, y, z, 0.0045), (0, y, z + 0.0012, 0.0045), (0.118, y, z, 0.0045)], coil if k else gear, 12, 14) for k, (y, z) in enumerate(((0.318, 0.1290), (0.292, 0.1355)))],
     both(box((0.112, 0.282, 0.124), (0.130, 0.326, 0.1375), gear, 0.002)))


# --- wheels ---
def wheel():
    """A low tyre on the ribbed alloy it had in 1981."""
    h, rim = 0.024, R * 0.70
    rubber = lathe([(-h * 0.8, rim), (-h, rim * 1.08), (-h, R * 0.93), (-h * 0.88, R * 0.985), (-h * 0.6, R), (0, R), (h * 0.6, R), (h * 0.88, R * 0.985), (h, R * 0.93),
                    (h, rim * 1.08), (h * 0.8, rim)], tyre, 56, closed=True)
    dish = lathe([(-h * 0.8, 0), (-h * 0.8, rim), (h * 0.86, rim * 1.01), (h * 0.92, rim * 0.98), (h * 0.86, rim * 0.90), (h * 0.3, rim * 0.86), (h * 0.3, 0)], alloy, 48)
    parts = [rubber, dish, lathe([(h * 0.31, 0), (h * 0.31, rim * 0.86)], black, 48),
             lathe([(0, rim * 0.36), (h * 0.80, rim * 0.33), (h * 0.92, rim * 0.26), (h * 0.92, 0)], alloy, 28)]
    for k in range(14):
        spoke = prism([(rim * 0.28, -rim * 0.042), (rim * 0.93, -rim * 0.075), (rim * 0.93, rim * 0.075), (rim * 0.28, rim * 0.042)], "x", h * 0.2, h * 0.74, alloy, rim * 0.018, 1)
        parts.append(move(spoke, turn=(360 / 14 * k, 0, 0)))
    return join("Wheel", parts)


finish("great_scoot", [(wheel(), (0.1525, REAR, R), (0.1525, FRONT, R))], {"Body": 1.4, "Tail": 1.8, "Cab": 1.1})
