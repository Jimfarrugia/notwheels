"""Models the Batmobile: the long black jet car from Batman Returns.
Run: blender -b --factory-startup -P blender/batmobile.py     (about a minute, on the processor)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from car_kit import *
from car_kit import _arc

REAR, FRONT, R = -0.222, 0.205, 0.053       # axles and wheels
TAIL = -0.345       # the flat end between the fins
JET = 0.073         # height of the nozzle


def hull(keys, mat, steps=40, around=48):
    """A loft along y that can be off centre and lean. Each key is y, the middle's x, half the width, bottom, top, how square
    it is above and below (1 is a straight-sided ridge), how far it leans outwards for its height, and how far its foot is ahead of its top."""
    ts = np.array(sorted(k[0] for k in keys))
    ts = np.unique(np.concatenate([ts, np.linspace(ts[0], ts[-1], steps)]))
    bm = bmesh.new()
    rings = []
    for t, (mid, half, lo, hi, above, below, lean, rake) in zip(ts, smooth(keys, ts)):
        ring = []
        for k in range(around):
            a = math.tau * (k + 0.5) / around
            c, s = math.cos(a), math.sin(a)
            power = 2 / (above if s > 0 else below)
            up = (hi - lo) / 2 * math.copysign(abs(s) ** power, s)
            ring.append(bm.verts.new((mid + half * math.copysign(abs(c) ** power, c) + lean * up, t - rake * up, (lo + hi) / 2 + up)))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for k in range(around):
            bm.faces.new([a[k], a[(k + 1) % around], b[(k + 1) % around], b[k]])
    bm.faces.new(rings[0])
    bm.faces.new(rings[-1])
    return add(bm, mat)


# --- paint ---
BAT = [(0, 0.28), (0.06, 0.28), (0.10, 0.44), (0.16, 0.25), (0.32, 0.25), (0.36, 0.52), (0.75, 0.40), (0.98, 0), (0.70, -0.12), (0.50, -0.10), (0.42, -0.34), (0.26, -0.24), (0.10, -0.36), (0, -0.62)]
BAT += [(-x, y) for x, y in reversed(BAT[1:-1])]
TIPS = [(-0.389, 0.194), (-0.374, 0.164), (-0.360, 0.137)]      # of each fin's ribs
ROOT = (-0.262, 0.128)


def gloss(s):
    """Black lacquer. It counts as a dark metal, which reflects three times as much as black paint would: its shape is all reflections."""
    color, rough, metal, height = s.coat((0.30, 0.30, 0.325), 0.07, 1)
    gap, silver = np.full(s.n, 1.0), np.zeros(s.n)
    x = np.abs(s.x)

    side = np.abs(s.facing[:, 0]) > 0.5
    spot = np.column_stack([s.y, s.z])[side]
    slots = np.min([distance(spot, [(y, 0.048), (y - 0.012, 0.082)])[0] for y in (0.286, 0.303, 0.320)], axis=0)      # in front of the wheel
    height[side] -= 0.0035 * step(0.0042, 0.0012, slots)
    door = np.minimum(distance(spot, [(0.112, 0.120), (0.112, 0.030)])[0], distance(spot, [(0.020, 0.125), (0.014, 0.030)])[0])
    hatch = distance(spot, rounded([(0.100, 0.082), (0.100, 0.060), (0.066, 0.060), (0.066, 0.082)], 0.003), True)[0]
    gap[side] = np.minimum(door, hatch) + (spot[:, 0] < -0.01)
    vent = np.maximum(np.abs(spot[:, 0] - 0.045) - 0.003, np.abs(spot[:, 1] - 0.080) - 0.010)
    silver[side] = step(0.0008, 0.0002, np.abs(vent))
    cap = np.hypot(spot[:, 0] + 0.165, spot[:, 1] - 0.126)      # fuel cap on the rear wing
    gap[side] = np.minimum(gap[side], np.abs(cap - 0.0075))

    fin = side & (s.y < -0.255) & (s.z > 0.118)      # skin stretched between ribs
    spot = np.column_stack([s.y, s.z])[fin]
    bones = np.min([distance(spot, [ROOT, tip])[0] for tip in TIPS], axis=0)
    height[fin] += 0.0030 * step(0.0065, 0.0005, bones) * step(-0.262, -0.300, s.y[fin])

    top = s.facing[:, 2] > 0.45
    spot = np.column_stack([x, s.y])[top]
    seam = distance(spot, [(0.060, 0.265), (0.074, 0.150), (0.088, 0.070), (0.092, 0.020), (0.130, 0.014)])[0]
    disc = np.hypot(spot[:, 0] - 0.102, spot[:, 1] - 0.086)       # hatches over the grapples
    gap[top] = np.minimum(np.minimum(seam, np.abs(disc - 0.0145)), np.abs(disc - 0.0050))
    low = s.z[top] < 0.128
    gap[top] = np.where(low, gap[top], 1)
    slat = np.maximum(np.abs(np.abs(spot[:, 1] - 0.258) - 0.0055) - 0.0018, np.abs(spot[:, 0] - 0.034) - 0.013)      # bright slats behind the intake
    silver[top] = np.maximum(silver[top], step(0.0004, -0.0002, slat))
    gill = np.maximum(np.abs((spot[:, 1] / 0.0085) % 1 - 0.5) * 0.0085 - 0.0020, np.maximum(np.abs(spot[:, 0] - 0.032) - 0.016, np.abs(spot[:, 1] - 0.170) - 0.0255))
    height[top] -= 0.0025 * step(0.0008, -0.0008, gill)
    far, along = distance(spot, RIVETS)
    dot = np.hypot(far, (np.abs((along * 44) % 1 - 0.5)) * 0.0062)
    silver[top] = np.maximum(silver[top], step(0.0014, 0.0007, dot) * low)

    roof = inside(np.column_stack([s.x, s.y])[top], rounded([(-0.040, -0.074), (-0.034, -0.044), (0.034, -0.044), (0.040, -0.074)], 0.008)) * (s.z[top] > 0.16)      # slot in the roof
    height[top] -= 0.0030 * step(0.0, 0.0025, roof)
    silver[top] = np.maximum(silver[top], step(0.0010, 0.0004, np.abs(roof)) * (roof != 0))

    line = step(0.0013, 0.0005, gap)
    color = mix(mix(color, (0.02, 0.02, 0.02), line), (0.80, 0.80, 0.82), silver)
    return color, rough + 0.5 * line, metal, height - 0.0014 * step(0.0020, 0.0002, gap) + 0.0010 * silver


RIVETS = [(0.050, 0.078), (0.076, 0.045), (0.090, 0.0), (0.094, -0.05), (0.092, -0.10), (0.084, -0.15)]


def satin(s):
    """The unpolished black of ducts, arches and the floor."""
    return s.coat((0.045, 0.045, 0.050), 0.5)


def pit(s):
    return s.coat((0.012, 0.012, 0.014), 0.7)


def chrome(s):
    return s.coat((0.84, 0.84, 0.86), 0.12, 0.85)


def gunmetal(s):
    return s.coat((0.42, 0.42, 0.45), 0.25, 1)


def glass(s):
    """Smoky, and paler than the paint, or the windows would vanish."""
    color, rough, metal, height = s.coat((0.60, 0.63, 0.63), 0.05, 1)
    return color * (0.75 + 0.5 * step(0.125, 0.165, s.z))[:, None], rough, metal, height


def headlamp(s):
    ripple = 0.5 + 0.5 * np.sin(s.x * 1900)
    return mix((1.0, 0.80, 0.04), (1.0, 0.92, 0.30), ripple), np.full(s.n, 0.18), np.zeros(s.n), 0.0006 * ripple


def tail_lamp(s):
    color, rough, metal, height = s.coat((0.90, 0.035, 0.02), 0.12)
    return color, rough, metal, 0.0006 * np.sin(s.x * 2200) * np.sin(s.z * 2200)


def nozzle(s):
    """Heat-stained inside the jet, hottest at the bottom of it."""
    inner = s.facing[:, 0] * s.x + s.facing[:, 2] * (s.z - JET) < 0.001
    heat = step(TAIL - 0.030, TAIL + 0.012, s.y) * inner
    grime = rough_noise(s.at, 60, 3)
    petals = step(0.10, 0.04, np.abs((np.arctan2(s.z - JET, s.x) * 18 / math.tau) % 1 - 0.5))
    color = ramp(heat, (0, (0.50, 0.50, 0.54)), (0.35, (0.34, 0.32, 0.50)), (0.6, (0.52, 0.30, 0.16)), (0.85, (0.95, 0.42, 0.06)), (1, (1.0, 0.70, 0.20)))
    return color * (0.8 + 0.4 * grime)[:, None] * (1 - 0.6 * petals)[:, None], np.full(s.n, 0.35), 1 - 0.8 * heat, -0.001 * petals


def tyre(s):
    r = np.hypot(s.y, s.z)
    turn = np.arctan2(s.z, s.y)
    color, rough, metal, height = s.coat((0.125, 0.120, 0.115), 0.75)
    tread = np.abs(s.facing[:, 0]) < 0.6
    groove = np.maximum(step(0.0016, 0.0008, np.abs((s.x / 0.0095) % 1 - 0.5) * 0.0095), step(0.12, 0.06, np.abs((turn * 36 / math.tau + np.abs(s.x) * 40) % 1 - 0.5))) * tread
    ring = step(0.0008, 0.0003, np.abs(r - R * 0.90)) * ~tread
    return color * (1 - 0.6 * groove)[:, None], rough, metal, height - 0.002 * groove + 0.001 * ring


def disc(s):
    """The black wheel, with a bright edge and a bat for a hub cap."""
    color, rough, metal, height = s.coat((0.24, 0.24, 0.26), 0.16, 1)
    spot = np.column_stack([s.y, s.z]) / (R * 0.36)
    bat = step(-0.02, 0.03, inside(spot, BAT)) * (s.facing[:, 0] > 0.5)
    return mix(color, (0.82, 0.82, 0.84), bat), rough, metal - 0.6 * bat, height + 0.001 * bat


# --- body ---
body = hull([(TAIL, 0, 0.104, 0.036, 0.102, 5, 4, 0, 0), (-0.325, 0, 0.108, 0.030, 0.107, 4, 4, 0, 0), (-0.24, 0, 0.112, 0.024, 0.116, 3.5, 4, 0, 0),
             (-0.10, 0, 0.116, 0.022, 0.121, 3.5, 4, 0, 0), (0.02, 0, 0.119, 0.022, 0.121, 3.4, 4, 0, 0), (0.10, 0, 0.108, 0.021, 0.122, 3.2, 4, 0, 0),
             (0.17, 0, 0.088, 0.020, 0.124, 2.8, 4, 0, 0.05), (0.24, 0, 0.070, 0.017, 0.126, 2.4, 3, 0, 0.20), (0.30, 0, 0.067, 0.012, 0.124, 2.2, 2.5, 0, 0.36),
             (0.322, 0, 0.0650, 0.0125, 0.1215, 2.1, 2.4, 0, 0.42), (0.334, 0, 0.0600, 0.0165, 0.1165, 2.1, 2.3, 0, 0.44), (0.3385, 0, 0.0540, 0.022, 0.1105, 2, 2.2, 0, 0.44),
             (0.3390, 0, 0.0480, 0.028, 0.1045, 2, 2.1, 0, 0.44)], gloss, 70, 72)
cut(body, hull([(0.255, 0, 0.036, 0.034, 0.099, 2, 2, 0, 0.44), (0.310, 0, 0.038, 0.032, 0.101, 2, 2, 0, 0.44), (0.345, 0, 0.055, 0.021, 0.1115, 2, 2.1, 0, 0.44)], gloss, 6, 48))
bevel(body, 0.0025, 3, 50)
panel = box((-0.098, TAIL - 0.002, 0.041), (0.098, TAIL + 0.004, 0.095), satin, 0.003)
sill = box((-0.108, TAIL - 0.012, 0.024), (0.108, TAIL + 0.03, 0.037), gloss, 0.004)
floor = box((-0.100, -0.30, 0.014), (0.100, 0.24, 0.030), satin, 0.004)
join("Body", body, floor)

# --- jet intake in the nose ---
fan = [lathe([(0.278, 0), (0.278, 0.040), (0.281, 0.040), (0.281, 0)], pit, 32, "Y")]
for k in range(16):
    fan.append(move(box((-0.0035, 0.283, 0.008), (0.0035, 0.2845, 0.036), gunmetal, 0), turn=(0, 22.5 * k, 0)))
bullet = lathe([(0.275, 0.0), (0.275, 0.0135), (0.310, 0.0150), (0.335, 0.0140), (0.352, 0.0110), (0.361, 0.0070), (0.3645, 0.0030), (0.3650, 0)], gloss, 32, "Y")
hoop = lathe([(0.308, 0.0272), (0.322, 0.0278), (0.3235, 0.0268), (0.322, 0.0256), (0.308, 0.0256)], chrome, 48, "Y", True)
struts = [move(box((-0.0013, 0.309, 0.012), (0.0013, 0.321, 0.031), chrome, 0.0005), turn=(0, a, 0)) for a in (45, 135, 225, 315)]
join("Turbine", *[move(ob, (0, 0, 0.0655)) for ob in fan + [bullet, hoop] + struts])

# --- wings ---
front = hull([(0.040, 0.082, 0.034, 0.030, 0.112, 2.6, 4, 0, 0), (0.10, 0.100, 0.040, 0.026, 0.121, 2.6, 4, 0, 0), (0.15, 0.115, 0.045, 0.022, 0.129, 2.5, 4, 0, 0), (0.21, 0.122, 0.047, 0.020, 0.132, 2.5, 4, 0, 0),
              (0.27, 0.122, 0.046, 0.018, 0.123, 2.6, 4, 0, 0), (0.32, 0.120, 0.044, 0.015, 0.104, 2.8, 4, 0, 0), (0.355, 0.117, 0.042, 0.014, 0.082, 3, 4, 0, 0), (0.371, 0.114, 0.038, 0.016, 0.067, 3, 4, 0, 0),
              (0.381, 0.111, 0.032, 0.019, 0.059, 3, 3.5, 0, 0), (0.385, 0.108, 0.022, 0.024, 0.053, 3, 3, 0, 0)], gloss, 54, 56)
slit = [(0.076, 0.366), (0.140, 0.352), (0.200, 0.325), (0.200, 0.42), (0.076, 0.42)]
cut(front, prism(slit, "z", 0.0285, 0.0450, pit), wheel_arch(0.104, FRONT, R, 0.0600, satin))
bevel(front, 0.0016, 2, 50)
lens = hull([(0.340, 0.117, 0.0405, 0.026, 0.050, 5, 5, 0, 0), (0.368, 0.115, 0.0385, 0.026, 0.050, 5, 5, 0, 0), (0.379, 0.110, 0.031, 0.026, 0.050, 5, 5, 0, 0)], headlamp, 10, 48)
cut(lens, box((0, 0.3, 0.0315), (0.2, 0.5, 0.0440), headlamp, 0), keep=True)
chin = prism([(0.074, 0.29), *_arc(0.119, 0.338, 0.047, 0.056, 180, 0, 25), (0.166, 0.29)], "z", 0.0125, 0.0215, gloss, 0.0025)
flap = prism(rounded([(0.146, 0.052), (0.150, 0.012), (0.118, 0.012), (0.134, 0.030)], [0.003, 0.002, 0.004, 0.01]), "x", 0.112, 0.164, gloss, 0.002)
join("WingR", front, lens, chin, flap)
copy(bpy.data.objects["WingR"], True).name = "WingL"

back = hull([(0.010, 0.082, 0.030, 0.040, 0.114, 2.6, 4, 0, 0), (-0.06, 0.106, 0.036, 0.030, 0.126, 2.5, 4, 0, 0), (-0.12, 0.124, 0.043, 0.022, 0.137, 2.1, 4, 0.02, 0), (-0.18, 0.129, 0.045, 0.019, 0.149, 1.7, 4, 0.08, 0),
             (-0.24, 0.130, 0.044, 0.019, 0.165, 1.05, 4, 0.18, 0), (-0.30, 0.129, 0.042, 0.021, 0.183, 0.68, 4, 0.27, 0), (-0.35, 0.128, 0.041, 0.023, 0.195, 0.52, 4, 0.32, 0), (-0.395, 0.127, 0.040, 0.024, 0.200, 0.48, 4, 0.33, 0)], gloss, 54, 80)
edge = [TIPS[0]]
for (y, z), (to_y, to_z) in zip(TIPS, [*TIPS[1:], (-0.350, 0.114)]):     # scallops between the tips
    edge += bezier((y, z), (y + 0.034, z - 0.004), (to_y + 0.030, to_z + 0.010), (to_y, to_z), 10)[1:]
edge += [(-0.5, 0.114), (-0.5, 0.25), (-0.385, 0.25)]
round_end = [(0.0, -0.300), *_arc(0.128, -0.300, 0.046, 0.057, 180, 360, 17), (0.3, -0.300), (0.3, -0.5), (0.0, -0.5)]
tuck = [(-0.5, 0.0), *bezier((-0.300, 0.0), (-0.325, 0.040), (-0.358, 0.050), (-0.360, 0.100), 16), (-0.5, 0.100)]
cut(back, prism(edge, "x", 0.0, 0.3, gloss), prism(round_end, "z", 0.0, 0.1145, gloss), prism(tuck, "x", 0.0, 0.3, gloss), wheel_arch(0.106, REAR, R, 0.0600, satin))
bevel(back, 0.0018, 2, 50)
ribs = [tube([(0.158, -0.108, z, 0.0030), (0.1735, -0.116, z, 0.0048), (0.1765, -0.136, z, 0.0050), (0.1735, -0.154, z, 0.0046), (0.160, -0.160, z, 0.0030)], gloss, 12, 14) for z in np.linspace(0.036, 0.092, 5)]
join("FinR", back, ribs)
copy(bpy.data.objects["FinR"], True).name = "FinL"

# --- side intakes, and the pipes in front of them ---
pod = lathe([(-0.150, 0), (-0.146, 0.018), (-0.115, 0.034), (-0.075, 0.0405), (-0.040, 0.0410), (-0.0385, 0.0400)], gloss, 48, "Y")
rim = lathe([(-0.0400, 0.0415), (-0.0375, 0.0415), (-0.0365, 0.0403), (-0.0375, 0.0388), (-0.0400, 0.0388)], chrome, 48, "Y", True)
mouth = lathe([(-0.0385, 0.0392), (-0.060, 0.0375), (-0.095, 0.020), (-0.095, 0)], pit, 48, "Y")
hub = lathe([(-0.095, 0.016), (-0.070, 0.014), (-0.055, 0.007), (-0.052, 0)], gunmetal, 24, "Y")
pod = [move(move(ob, (0, 0.04, 0), (0, 0, -14)), (0.134, -0.044, 0.066)) for ob in (pod, rim, mouth, hub)]
pipes = [tube([(0.104, 0.075 - 0.014 * k, 0.030, 0.0050), (0.124, 0.050 - 0.014 * k, 0.028 + 0.003 * k, 0.0056), (0.130, 0.010 - 0.010 * k, 0.034 + 0.006 * k, 0.0058), (0.128, -0.050, 0.044 + 0.008 * k, 0.0055)], chrome, 12, 16) for k in range(3)]
pipes += [tube([(0.128, 0.030 - 0.011 * k, 0.024, 0.0022), (0.1395, 0.028 - 0.011 * k, 0.038, 0.0022), (0.126, 0.026 - 0.011 * k, 0.054, 0.0022)], gunmetal, 8, 8) for k in range(4)]
join("PodR", pod, pipes)
copy(bpy.data.objects["PodR"], True).name = "PodL"

# --- cockpit ---
cab_keys = [(-0.270, 0, 0.012, 0.09, 0.119, 2, 3, 0, 0), (-0.235, 0, 0.036, 0.09, 0.133, 2, 3, 0, 0), (-0.180, 0, 0.061, 0.09, 0.158, 2, 3, 0, 0), (-0.125, 0, 0.076, 0.09, 0.178, 2.1, 3, 0, 0), (-0.080, 0, 0.083, 0.09, 0.185, 2.3, 3, 0, 0),
            (-0.045, 0, 0.084, 0.09, 0.181, 2.4, 3, 0, 0), (0.005, 0, 0.079, 0.09, 0.157, 2.6, 3, 0, 0), (0.050, 0, 0.066, 0.09, 0.133, 2.8, 3, 0, 0), (0.078, 0, 0.045, 0.09, 0.119, 3, 3, 0, 0)]
cab = hull(cab_keys, gloss, 40, 56)
inner = hull([(y * 0.985 - 0.0012, x, half - 0.0035, lo, hi - 0.0035, *rest) for y, x, half, lo, hi, *rest in cab_keys], glass, 16, 32)
side = prism(rounded([(0.022, 0.1275), (0.000, 0.1500), (-0.058, 0.1550), (-0.068, 0.1275)], [0.004, 0.008, 0.012, 0.006]), "x", -0.2, 0.2, gloss)
screen = prism(rounded([(-0.050, 0.063), (-0.052, -0.022), (0.052, -0.022), (0.050, 0.063)], [0.018, 0.012, 0.012, 0.018]), "z", 0.115, 0.3, gloss)
bevel(cut(cab, side, screen), 0.0012, 2, 50)
spine = hull([(-0.335, 0, 0.0035, 0.09, 0.114, 2, 3, 0, 0), (-0.27, 0, 0.008, 0.09, 0.132, 1.3, 3, 0, 0), (-0.18, 0, 0.012, 0.09, 0.167, 1.3, 3, 0, 0), (-0.115, 0, 0.012, 0.09, 0.187, 1.5, 3, 0, 0), (-0.092, 0, 0.004, 0.09, 0.186, 1.5, 3, 0, 0)], gloss, 30, 24)
gills = []
for k in range(3):
    gills += both(tube([(0.0775 - 0.0035 * k, -0.086, 0.133 + 0.0095 * k, 0.0012), (0.0755 - 0.005 * k, -0.105, 0.133 + 0.0095 * k, 0.0026), (0.0665 - 0.006 * k, -0.145, 0.130 + 0.0085 * k, 0.0012)], gloss, 8, 12))
join("Cab", cab, inner, spine, gills)

# --- jet ---
jet = [lathe([(TAIL + 0.02, 0.034), (TAIL - 0.010, 0.0385), (TAIL - 0.026, 0.0360), (TAIL - 0.038, 0.0315), (TAIL - 0.0385, 0.0300), (TAIL - 0.026, 0.0325), (TAIL - 0.004, 0.0300), (TAIL + 0.014, 0.018), (TAIL + 0.014, 0)], nozzle, 54, "Y"),
       lathe([(TAIL - 0.0095, 0.0385), (TAIL - 0.0095, 0.0405), (TAIL - 0.0145, 0.0405), (TAIL - 0.0145, 0.0375)], chrome, 48, "Y", True)]
lights = []
for x in (0.0540, 0.0775):
    lights += both(move(lathe([(TAIL - 0.001, 0.0113), (TAIL - 0.007, 0.0113), (TAIL - 0.007, 0.0098), (TAIL - 0.001, 0.0098)], chrome, 28, "Y", True), (x, 0, 0.070)))
    lights += both(move(lathe([(TAIL, 0.0102), (TAIL - 0.005, 0.0100), (TAIL - 0.0075, 0.0060), (TAIL - 0.008, 0)], tail_lamp, 28, "Y"), (x, 0, 0.070)))
join("Jet", *[move(ob, (0, 0, JET)) for ob in jet], lights, panel, sill)


# --- wheels ---
def wheel():
    h, rim = 0.0235, R * 0.68
    rubber = lathe([(-h * 0.8, rim), (-h, rim * 1.10), (-h, R * 0.92), (-h * 0.86, R * 0.985), (-h * 0.6, R), (0, R), (h * 0.6, R), (h * 0.86, R * 0.985), (h, R * 0.92),
                    (h, rim * 1.10), (h * 0.8, rim)], tyre, 56, closed=True)
    plate = lathe([(-h * 0.8, 0), (-h * 0.8, rim), (h * 0.80, rim * 1.01), (h * 0.80, rim * 0.93), (h * 0.35, rim * 0.86), (h * 0.35, rim * 0.62), (h * 0.62, rim * 0.56), (h * 0.62, 0)], disc, 48)
    edge = lathe([(h * 0.78, rim * 1.03), (h * 0.90, rim * 1.02), (h * 0.90, rim * 0.965), (h * 0.78, rim * 0.95)], chrome, 48, closed=True)
    return join("Wheel", rubber, plate, edge)


finish("batmobile", [(wheel(), (0.1405, REAR, R), (0.1405, FRONT, R))], {"Jet": 1.4, "Turbine": 1.2, "Cab": 1.1})
