"""Models the Firebird: General Motors' jet car from the 1950s, the Firebird I, in pearl white.
Run: blender -b --factory-startup -P blender/firebird.py     (about a minute, on the processor)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from car_kit import *

# The real car's sizes: 1 inch is 0.0035 units
REAR, FRONT, R = -0.164, 0.186, 0.0455      # axles and wheels
REAR_X, FRONT_X = 0.0950, 0.0880
PIPE_Z = 0.061
HULL = [(0.152, 0.0575, 0.0185, 0.1160, 2.3), (0.149, 0.0595, 0.0170, 0.1170, 2.3), (0.08, 0.0630, 0.0160, 0.1190, 2.3), (-0.05, 0.0630, 0.0160, 0.1190, 2.3),
        (-0.16, 0.0570, 0.0175, 0.1160, 2.2), (-0.26, 0.0460, 0.0215, 0.1050, 2.1), (-0.345, 0.0365, 0.0245, 0.0975, 2)]
WING = [(0.040, 0.150), (0.0585, 0.146), (0.140, -0.236), (0.140, -0.296), (0.128, -0.312), (0.030, -0.342)]


def hull_top(x, y):
    """How high the hull is at a place on its upper half."""
    half, lo, hi, square = smooth(HULL, [y])[0]
    return (lo + hi) / 2 + (hi - lo) / 2 * (1 - min(abs(x) / half, 1) ** square) ** (1 / square)


# --- paint ---
DOOR = [(0.100, 0.130), (0.100, 0.0895), (0.086, 0.0885), (0.082, 0.0800), (0.055, 0.0795), (0.051, 0.0875), (-0.022, 0.0860), (-0.026, 0.0780),
        (-0.054, 0.0775), (-0.058, 0.0850), (-0.085, 0.0850), (-0.104, 0.101), (-0.128, 0.130)]
HATCH = rounded([(-0.186, 0.0700), (-0.186, 0.0845), (-0.214, 0.0835), (-0.214, 0.0695)], 0.002)
LATCHES = [(0.0685, 0.0845), (-0.040, 0.0825), (-0.193, 0.0775), (0.045, 0.0360)]


def pearl(s):
    """Darker and warmer underneath, as pearl paint is when seen from the side, or its shape would wash out in the sun."""
    low = step(0.80, -0.70, s.facing[:, 2])
    color, rough, metal, height = s.coat((0.705, 0.682, 0.620), 0.20, 0.15)
    color *= (0.985 + 0.03 * rough_noise(s.at, 30, 3))[:, None]
    return mix(color, (0.50, 0.47, 0.395), low), rough, metal, height


def _seam(coat, gap, wide=0.0009):
    color, rough, metal, height = coat
    line = step(wide, wide * 0.4, gap)
    return mix(color, (0.10, 0.09, 0.075), line), rough + 0.3 * line, metal * (1 - line), height - 0.0010 * line


def hull(s):
    coat = pearl(s)
    side = np.abs(s.facing[:, 0]) > 0.15
    spot = np.column_stack([s.y, s.z])
    gap = np.full(s.n, 1.0)
    gap[side] = np.minimum(distance(spot[side], DOOR)[0], distance(spot[side], HATCH, True)[0])
    color, rough, metal, height = _seam(coat, gap)
    for y, z in LATCHES:
        latch = side & (np.abs(s.y - y) < 0.0052) & (np.abs(s.z - z) < 0.0014)
        color[latch], metal[latch], rough[latch] = (0.16, 0.15, 0.14), 0.8, 0.25
    # The name reads from the nose on the left and towards it on the right, leaning forwards along the line
    along = np.where(s.x < 0, -s.y, s.y) - np.where(s.x < 0, -1, 1) * 0.012
    word = np.column_stack([along - 0.35 * (s.z - 0.0985), s.z])
    red = np.zeros(s.n)
    red[side] = step(0.0010, 0.0006, lettering(word[side], "FIREBIRD I", (0, 0.0985), 0.0062, 0, 0.42))
    color = mix(color, (0.58, 0.05, 0.04), red)
    strip = side * step(0.0007, 0.0002, np.abs(s.z - 0.0585) - 0.0013) * (s.y < -0.30)       # from the wing to the pipe
    color = mix(color, (0.42, 0.41, 0.40), strip)
    duct = step(0.70, 0.85, s.facing[:, 1]) * (s.y > 0.145)     # the air intakes either side of the nose
    return mix(color, (0.012, 0.011, 0.010), duct), rough + 0.5 * duct, metal * (1 - duct) * (1 - strip) + 0.9 * strip, height


def nose(s):
    color, rough, metal, height = pearl(s)
    tip = step(0.3710, 0.3716, s.y)
    color = mix(color, (0.30, 0.29, 0.28), tip)
    vent = step(1.05, 0.92, np.hypot((s.y - 0.300) / 0.012, (s.z - 0.0455) / 0.0052)) * (np.abs(s.x) > 0.01)
    color, rough, metal, height = _seam((color, rough, metal, height), np.abs(s.y - 0.3705), 0.0008)
    return mix(color, (0.36, 0.335, 0.28), vent), rough - 0.05 * tip + 0.3 * vent, np.maximum(metal, 0.95 * tip) * (1 - vent), height - 0.002 * vent


def wing(s):
    """Bright metal along the edges, and the line of a flap at the back."""
    flat = np.abs(s.facing[:, 2]) > 0.5
    spot = np.column_stack([np.abs(s.x), s.y])
    gap = np.where(flat, distance(spot, [(0.050, -0.288), (0.128, -0.262), (0.128, -0.33)])[0], 1)
    color, rough, metal, height = _seam(pearl(s), gap)
    edge = 1 - step(0.25, 0.45, np.abs(s.facing[:, 2]))
    edge *= step(0.0030, 0.0020, np.abs(distance(spot, WING[1:])[0]))
    return mix(color, (0.80, 0.80, 0.80), edge), rough - 0.1 * edge, np.maximum(metal, edge), height


BADGE, BADGE_R = (-0.3235, 0.1435), 0.0172
JET = [(-1.02, 0.02), (0.05, 0.15), (0.24, 1.04), (0.40, 1.04), (0.30, 0.13), (0.52, 0.11)]
JET = JET + [(u, -v) for u, v in reversed(JET)]


def fin(s):
    """With the badge: a white jet on blue in front and red behind."""
    color, rough, metal, height = pearl(s)
    spot = np.column_stack([BADGE[0] - s.y, s.z - BADGE[1]]) / BADGE_R
    disc = step(1.03, 0.98, np.hypot(*spot.T)) * (np.abs(s.facing[:, 0]) > 0.5)
    behind = step(-0.04, 0.04, spot[:, 0] - 0.18 - 0.12 * np.abs(spot[:, 1]))
    paint = mix(np.broadcast_to((0.03, 0.12, 0.42), (s.n, 3)), (0.70, 0.04, 0.05), behind)
    paint = mix(paint, (0.86, 0.84, 0.79), step(-0.03, 0.03, inside(spot, JET)))
    return mix(color, paint, disc), rough, metal * (1 - disc), height


def chrome(s):
    return s.coat((0.84, 0.84, 0.85), 0.07, 1)


def steel(s):
    return s.coat((0.80, 0.79, 0.76), 0.32, 0.35)


def glass(s):
    return s.coat((0.040, 0.043, 0.036), 0.03)


def soot(s):
    """Bare hot metal just inside the jet pipe, black further in."""
    color, rough, metal, height = s.coat((0.012, 0.011, 0.010), 0.95)
    lip = step(-0.366, -0.379, s.y)
    return mix(color, (0.46, 0.30, 0.19), lip), rough - 0.6 * lip, 0.9 * lip, height


def well(s):
    return s.coat((0.03, 0.03, 0.03), 0.9)


def tyre(s):
    r = np.hypot(s.y, s.z)
    turn = np.arctan2(s.z, s.y)
    color, rough, metal, height = s.coat((0.060, 0.058, 0.056), 0.8)
    tread = np.abs(s.facing[:, 0]) < 0.6
    groove = step(0.0011, 0.0005, np.abs((s.x / 0.0046) % 1 - 0.5) * 0.0046) * tread
    rib = (~tread) * step(0.86, 0.88, r / R) * step(0.25, 0.10, np.abs((turn * 60 / math.tau) % 1 - 0.5))   # notches round the shoulder
    ring = (~tread) * step(0.0008, 0.0003, np.abs(r / R - 0.72) * R)
    color = mix(color, (0.28, 0.26, 0.24), 0.2 * tread * (1 - groove) * rough_noise(s.at, 60, 3))
    return color * (1 - 0.6 * np.maximum(groove, rib))[:, None], rough, metal, height - 0.0018 * groove - 0.0012 * rib + 0.0006 * ring


# --- hull ---
body = loft("y", HULL, hull, 70, 96)
cut(body, move(lathe([(-0.26, 0), (-0.26, 0.0325), (-0.5, 0.0325), (-0.5, 0)], soot, 48, "Y"), (0, 0, PIPE_Z)))
join("Body", body)
front = loft("y", [(0.389, 0.0012, 0.0655, 0.0680, 2), (0.384, 0.0040, 0.0625, 0.0705, 2), (0.371, 0.0088, 0.0570, 0.0755, 2), (0.340, 0.0200, 0.0440, 0.0860, 2),
                   (0.290, 0.0345, 0.0310, 0.0980, 2), (0.240, 0.0440, 0.0230, 0.1065, 2.1), (0.186, 0.0480, 0.0185, 0.1130, 2.2), (0.150, 0.0465, 0.0175, 0.1160, 2.6),
                   (0.110, 0.0440, 0.0200, 0.1140, 2.6)], nose, 50, 72)
join("Nose", front)
pipe = move(lathe([(-0.336, 0.030), (-0.336, 0.0372), (-0.342, 0.0380), (-0.374, 0.0366), (-0.3795, 0.0356), (-0.3815, 0.0344), (-0.3805, 0.0330), (-0.377, 0.0322)], chrome, 64, "Y"), (0, 0, PIPE_Z))
throat = move(lathe([(-0.3785, 0.0326), (-0.370, 0.0318), (-0.300, 0.0310), (-0.300, 0)], soot, 64, "Y"), (0, 0, PIPE_Z))
join("JetPipe", pipe, throat)

# --- canopy ---
bubble = loft("y", [(0.106, 0.004, 0.108, 0.1175, 2), (0.098, 0.0150, 0.10, 0.1225, 2), (0.080, 0.0255, 0.10, 0.1310, 2), (0.050, 0.0330, 0.10, 0.1400, 2), (0.018, 0.0355, 0.10, 0.1440, 2),
                    (-0.018, 0.0335, 0.10, 0.1410, 2), (-0.055, 0.0250, 0.10, 0.1305, 2), (-0.080, 0.0135, 0.10, 0.1215, 2), (-0.090, 0.003, 0.108, 0.1170, 2)], glass, 40, 64)
rim = []
for x, y in ((0, 0.1075), (0.0150, 0.0995), (0.0255, 0.081), (0.0325, 0.051), (0.0350, 0.018), (0.0330, -0.018), (0.0250, -0.055), (0.0135, -0.080), (0, -0.0915)):
    rim.append((x, y, hull_top(x, y) + 0.0008, 0.0019))
join("Canopy", bubble, both(tube(rim, pearl, 8, 40)))

# --- fin ---
blade = loft("z", [(0.090, 0.0150, -0.343, -0.165, 2), (0.103, 0.0088, -0.347, -0.187, 2), (0.112, 0.0072, -0.352, -0.210, 2), (0.121, 0.0064, -0.356, -0.236, 2),
                   (0.149, 0.0056, -0.3685, -0.276, 2), (0.174, 0.0048, -0.3800, -0.306, 2), (0.187, 0.0043, -0.3860, -0.321, 2), (0.1925, 0.0034, -0.3885, -0.334, 2)], fin, 44, 48)
probe = tube([(0, -0.206, 0.170, 0.0010), (0, -0.226, 0.170, 0.0016), (0, -0.228, 0.170, 0.0023), (0, -0.315, 0.170, 0.0030)], chrome, 10, 20)
join("Fin", blade, probe)

# --- wings, with the bulges over the rear wheels ---
plank = prism(WING, "z", 0.0540, 0.0605, wing, 0.0016)
half = [(k, math.sqrt(1 - (k / 0.057) ** 2)) for k in (-0.0568, -0.054, -0.047, -0.036, -0.018, 0, 0.018, 0.036, 0.047, 0.054, 0.0568)]
dome = move(loft("y", [(y, 0.0255 * h ** 0.5, 0.0555, 0.057 + 0.043 * h, 2.3) for y, h in half], pearl, 30, 40), (REAR_X, REAR, 0))
hole = lambda: move(lathe([(-0.0130, 0), (-0.0130, 0.0475), (0.0130, 0.0475), (0.0130, 0)], well, 40), (REAR_X, REAR, R))
cut(plank, hole())
cut(dome, hole())
pod = move(lathe([(-0.045, 0), (-0.0145, 0.0095), (-0.0140, 0.0112), (-0.0160, 0.0122), (-0.030, 0.0130), (-0.052, 0.0122), (-0.080, 0.0070), (-0.104, 0.0008), (-0.104, 0)], pearl, 32, "Y"), (0.0715, 0, 0.0440))
mouth = move(lathe([(-0.0165, 0.0100), (-0.0165, 0)], well, 32, "Y"), (0.0715, 0, 0.0440))
join("WingR", plank, dome, pod, mouth)
copy(bpy.data.objects["WingR"], True).name = "WingL"

# --- axles ---
arms = [ball((0.058, FRONT - 0.006, R), 1, pearl, (0.030, 0.056, 0.0075), 28), tube([(0, FRONT, R, 0.006), (FRONT_X - 0.006, FRONT, R, 0.006)], steel, 12, 4)]
join("SuspensionR", arms)
copy(bpy.data.objects["SuspensionR"], True).name = "SuspensionL"
join("Axle", tube([(-REAR_X + 0.006, REAR, R, 0.005), (REAR_X - 0.006, REAR, R, 0.005)], steel, 12, 4))


# --- wheels ---
def wheel(name):
    """A slim tyre round a wheel like a turbine, with a pointed hub."""
    h, rim = 0.0112, R * 0.63
    rubber = lathe([(-h * 0.7, rim), (-h * 0.92, rim * 1.08), (-h, (rim + R) / 2), (-h * 0.95, R * 0.92), (-h * 0.76, R * 0.98), (-h * 0.4, R), (h * 0.4, R),
                    (h * 0.76, R * 0.98), (h * 0.95, R * 0.92), (h, (rim + R) / 2), (h * 0.92, rim * 1.08), (h * 0.7, rim)], tyre, 56, closed=True)
    dish = lathe([(-h * 0.7, 0), (-h * 0.7, rim), (h * 0.78, rim * 1.03), (h * 0.92, rim * 1.02), (h * 0.92, rim * 0.93), (h * 0.55, rim * 0.88), (h * 0.1, rim * 0.86)], steel, 48)
    parts = [rubber, dish, lathe([(h * 0.1, 0), (h * 0.1, rim * 0.87)], well, 48),
             lathe([(0, rim * 0.27), (h * 0.80, rim * 0.25), (h * 1.05, rim * 0.18), (h * 1.25, rim * 0.09), (h * 1.32, 0)], steel, 24)]
    for k in range(24):
        blade = prism([(0.2 * rim, -0.028 * rim), (0.9 * rim, -0.065 * rim), (0.9 * rim, 0.065 * rim), (0.2 * rim, 0.028 * rim)], "x", h * 0.1, h * 0.68, steel)
        parts.append(move(blade, turn=(15 * k, 0, 0)))
    return join(name, parts)


finish("firebird", [(wheel("WheelBack"), (REAR_X, REAR, R)), (wheel("WheelFront"), (FRONT_X, FRONT, R))], {"Body": 1.4, "Fin": 1.3, "Axle": 0.4})
