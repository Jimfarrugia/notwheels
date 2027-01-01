"""Models the Kind Man Van: a dirty white panel van with "Free Candy" crudely painted on both sides and a bloody handprint
on the back.
Run: blender -b --factory-startup -P blender/kind_man_van.py     (about a minute, on the processor)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from car_kit import *

REAR, FRONT, R = -0.225, 0.252, 0.058       # axles and wheels
TAIL = -0.374
THICK = 0.009                               # the rear doors

# --- paint ---
CAB_DOOR = rounded([(0.268, 0.150), (0.236, 0.206), (0.140, 0.206), (0.140, 0.048), (0.190, 0.048), (0.222, 0.118), (0.268, 0.126)], 0.006)
SLIDING = rounded([(0.128, 0.208), (-0.066, 0.208), (-0.066, 0.046), (0.128, 0.046)], 0.006)
PALM = [(-0.0125, 0.000), (-0.0145, 0.012), (-0.0115, 0.0235), (-0.001, 0.0265), (0.0105, 0.0245), (0.0135, 0.013), (0.0095, 0.000), (-0.002, -0.0035)]
FINGERS = [((-0.0125, 0.0225), (-0.0195, 0.0445), 0.0036), ((-0.0045, 0.0255), (-0.0065, 0.0530), 0.0039), ((0.0035, 0.0255), (0.0055, 0.0520), 0.0038),
           ((0.0105, 0.0225), (0.0170, 0.0420), 0.0033), ((-0.0105, 0.0080), (-0.0285, 0.0215), 0.0042)]


def handprint(spot):
    """How much blood there is: a pressed hand, dragged down as it let go."""
    p = np.column_stack([spot[:, 0], spot[:, 1], np.zeros(len(spot))])
    deep = inside(spot, PALM)
    for a, b, r in FINGERS:
        far, along = distance(spot, [a, b])
        deep = np.maximum(deep, r * (1 + 0.18 * np.sin(along * 9)) - far)
        joint = np.abs(along - 0.52) * math.dist(a, b)
        deep -= 0.0035 * step(0.0018, 0.0004, joint) * (far < r) * (along > 0.2)      # creases don't touch
    print_ = step(-0.0008, 0.0009, deep + 0.0016 * (rough_noise(p, 330, 3) - 0.45))
    print_ *= 0.70 + 0.30 * step(0.34, 0.50, rough_noise(p, 190, 3, 2))
    for x, start, long, r in ((-0.0095, 0.003, 0.046, 0.0014), (-0.002, 0.000, 0.030, 0.0011), (0.0065, 0.003, 0.058, 0.0016), (0.0110, 0.014, 0.024, 0.0010)):
        far, along = distance(spot, [(x, start), (x + 0.0006, start - long)])
        print_ = np.maximum(print_, step(0.0004, -0.0003, far - r * (0.75 + 0.6 * step(0.8, 1, along))))
    drag = np.exp(-(((spot[:, 0] - 0.001) / 0.011) ** 2)) * step(0.004, -0.004, spot[:, 1]) * step(-0.055, -0.004, spot[:, 1])
    return np.maximum(print_, drag * 0.75 * step(0.50, 0.66, rough_noise(p, (480, 26, 1), 2, 5)))


def paint(s):
    """White once. Now chalky, scraped, rusting at the edges and filthy lower down."""
    n = rough_noise(s.at, 11, 4)
    fine = rough_noise(s.at, 90, 4, 1)
    color, rough, metal, height = s.coat((0.83, 0.82, 0.77), 0.42)
    color = color * (0.90 + 0.14 * n)[:, None]
    height -= 0.010 * step(0.45, 0.95, rough_noise(s.at, 15, 1, 4))      # dents
    side = np.abs(s.facing[:, 0]) > 0.7
    back = s.facing[:, 1] < -0.7
    up = s.facing[:, 2] > 0.7
    spot = np.column_stack([s.y, s.z])

    gap = np.full(s.n, 1.0)
    gap[side] = np.minimum(distance(spot[side], CAB_DOOR, True)[0], distance(spot[side], SLIDING, True)[0])
    rear = np.column_stack([s.x, s.z])
    seam = back | (s.y < TAIL + 0.0025)      # a little way into the gap round the loose door too, or its edge shows as a bright line
    gap[seam] = np.minimum(distance(rear[seam], [(0, 0.05), (0, 0.22)])[0], distance(rear[seam], rounded([(-0.142, 0.060), (-0.142, 0.217), (0.142, 0.217), (0.142, 0.060)], 0.008), True)[0])
    rail = side & (s.y < -0.07) & (s.y > -0.33) & (np.abs(s.z - 0.128) < 0.0022)      # for the sliding door
    color = mix(color, (0.12, 0.11, 0.10), step(0.0013, 0.0004, gap))
    height -= 0.0014 * step(0.0018, 0.0002, gap) - 0.0010 * rail
    color[rail] *= 0.45

    # The sign, by someone with a tin of black paint and no plan
    word = np.zeros(s.n)
    for facing in (1, -1):
        here = side & (s.facing[:, 0] * facing > 0) & (s.y < 0.17)
        if not here.any():
            continue
        page = np.column_stack([s.y[here] * facing, s.z[here]])
        middle = -0.018 * facing
        wobble = 0.0022 * (rough_noise(s.at[here], 120, 3, 7) - 0.5)
        free = lettering(page, "FREE", (middle, 0.176), 0.046, 1.0, 0.34)
        candy = lettering(page, "CANDY", (middle + 0.004, 0.115), 0.054, 1.0, 0.30)
        ink = step(0.0007, -0.0007, np.minimum(free, candy) - 0.0043 + wobble)
        for k, (x, z, long) in enumerate(((-0.088, 0.158, 0.026), (-0.046, 0.152, 0.040), (0.052, 0.156, 0.022), (-0.108, 0.094, 0.034), (-0.026, 0.092, 0.024), (0.030, 0.090, 0.040), (0.092, 0.092, 0.020))):
            far, along = distance(page, [(middle + x, z), (middle + x + 0.0008, z - long)])
            ink = np.maximum(ink, step(0.0005, -0.0004, far - 0.0013 - 0.0010 * step(0.85, 1, along)))
        word[here] = ink * (0.80 + 0.20 * step(0.30, 0.48, rough_noise(s.at[here], (60, 60, 420), 3, 9)))
    color = mix(color, (0.055, 0.045, 0.050), word)
    rough += 0.15 * word
    height += 0.0006 * word

    # Rust starts at gaps and edges and runs down
    low = step(0.075, 0.040, s.z)
    arch = np.minimum(*(np.abs(np.hypot(s.y - y, s.z - R) - 0.066) for y in (REAR, FRONT)))
    source = np.maximum.reduce([low * 0.9, step(0.016, 0, arch) * side, step(0.006, 0, gap) * 0.55, step(0.70, 0.35, s.open) * 0.5])
    streak = rough_noise(s.at, (120, 120, 9), 3, 11)
    rust = step(0.60, 0.72, source * 0.55 + 0.52 * fine + 0.12 * streak - 0.06)
    color = mix(color, mix((0.33, 0.13, 0.05), (0.55, 0.27, 0.10), fine), rust)
    rough = rough + (0.92 - rough) * rust
    height += 0.0009 * rust * fine

    # Mud thrown up by the wheels, grime from the gutters, dust on top
    splash = np.maximum(*(step(0.115, 0.02, np.hypot((s.y - y + 0.035) * 0.75, s.z - 0.035)) for y in (REAR, FRONT)))
    mud = np.clip(step(0.135, 0.045, s.z) * 0.8 + splash * 0.5 + (0.30 * step(0.20, 0.08, s.z) + 0.16) * back, 0, 1)
    mud = step(0.42, 0.95, mud * 0.75 + 0.55 * rough_noise(s.at, 38, 5, 13) * (0.35 + mud))
    runs = step(0.54, 0.74, rough_noise(s.at, (150, 150, 6), 3, 15)) * step(0.10, 0.215, s.z) * (side | back) * 0.38
    dirt = np.clip(np.maximum.reduce([mud * 0.88, runs, up * 0.42 * step(0.35, 0.7, n)]), 0, 1)
    color = mix(color, mix((0.30, 0.23, 0.15), (0.42, 0.34, 0.24), fine), dirt)
    rough = rough + (0.93 - rough) * dirt

    # On top of all that dirt, because it's fresh
    blood = np.zeros(s.n)
    blood[back] = handprint((rear[back] - (0.076, 0.074)) / 1.5)
    color = mix(color, mix((0.40, 0.012, 0.012), (0.22, 0.004, 0.006), rough_noise(s.at, 140, 2, 17)), blood)
    return color, rough + (0.22 - rough) * blood * 0.85, metal, height + 0.0005 * blood


def trim(s):
    color, rough, metal, height = s.coat((0.075, 0.072, 0.070), 0.7)
    return mix(color, (0.30, 0.25, 0.18), 0.45 * step(0.4, 0.8, rough_noise(s.at, 50, 4))), rough, metal, height


def glass(s):
    """Dark, with dirt wiped away only where the driver has to look."""
    color, rough, metal, height = s.coat((0.03, 0.033, 0.035), 0.05)
    wiped = (s.facing[:, 1] > 0.3) * step(0.085, 0.078, np.minimum(np.hypot(s.x - 0.055, s.z - 0.135), np.hypot(s.x + 0.075, s.z - 0.135)))
    dust = step(0.35, 0.75, rough_noise(s.at, 30, 4)) * (1 - 0.92 * wiped) * (0.55 + 0.35 * (s.facing[:, 1] < -0.5))
    return mix(color, (0.36, 0.31, 0.24), dust), rough + 0.75 * dust, metal, height


def lining(s):
    """Bare boards in the back, lost in the dark further in."""
    n = rough_noise(s.at, (26, 26, 60), 4, 19)
    color, rough, metal, height = s.coat((0.19, 0.155, 0.12), 0.92)
    board = np.abs((s.y / 0.034) % 1 - 0.5) * 0.034 * (s.y > TAIL + 2 * THICK)
    color *= ((0.55 + 0.75 * n) * (1 - 0.88 * step(TAIL + 0.01, -0.08, s.y)))[:, None]
    seam = step(0.0158, 0.0166, board)
    return color * (1 - 0.7 * seam)[:, None], rough, metal, height - 0.001 * seam


def bumper_steel(s):
    """Chrome that has mostly given up."""
    n = rough_noise(s.at, 65, 4)
    rust = step(0.50, 0.62, n)
    return mix((0.62, 0.61, 0.59), (0.34, 0.15, 0.06), rust), 0.28 + 0.6 * rust, 1 - rust, 0.0008 * rust * n


def lamp(s):
    return s.coat((0.72, 0.70, 0.62), 0.12, 0.25)


def tail_lamp(s):
    color, rough, metal, height = s.coat((0.55, 0.03, 0.025), 0.2)
    color[s.z < 0.0925] = (0.80, 0.34, 0.04)
    ribs = np.sin(s.z * 2200)
    dirt = 0.35 * step(0.4, 0.7, rough_noise(s.at, 70, 3))
    return mix(color * (0.85 + 0.15 * ribs)[:, None], (0.30, 0.23, 0.15), dirt), rough + dirt, metal, 0.0004 * ribs


def plate(s):
    rust = step(0.62, 0.75, rough_noise(s.at, 90, 4))
    word = step(0.0015, 0.0007, lettering(np.column_stack([s.x, s.z]), "BYE", (0, 0.0545), 0.0125, 0.15, 0.6))
    return mix(mix((0.80, 0.78, 0.68), (0.08, 0.10, 0.20), word), (0.40, 0.22, 0.10), rust), 0.5 + 0.4 * rust, 0, 0.0006 * word


def tyre(s):
    r, turn = np.hypot(s.y, s.z), np.arctan2(s.z, s.y)
    color, rough, metal, height = s.coat((0.085, 0.082, 0.078), 0.9)
    tread = np.abs(s.facing[:, 0]) < 0.6
    groove = np.maximum(step(0.0016, 0.0008, np.abs((s.x / 0.0125) % 1 - 0.5) * 0.0125), step(0.13, 0.07, np.abs((turn * 26 / math.tau + np.abs(s.x) * 30) % 1 - 0.5))) * tread
    color *= (1 - 0.5 * groove)[:, None]
    mud = step(0.42, 0.7, rough_noise(s.at, 55, 4)) * step(0.55, 0.95, r / R)
    return mix(color, (0.34, 0.27, 0.18), 0.55 * mud), rough, metal, height - 0.0022 * groove


def steel_wheel(s):
    r, turn = np.hypot(s.y, s.z) / R, np.arctan2(s.z, s.y)
    rust = step(0.46, 0.62, rough_noise(s.at, 85, 4))
    hole = step(0.052, 0.040, np.hypot(((turn / math.tau * 8) % 1 - 0.5) * math.tau * 0.44 / 8, r - 0.44))
    color = mix(mix((0.60, 0.59, 0.55), (0.36, 0.17, 0.07), rust), (0.015, 0.013, 0.012), hole)
    return color, 0.55 + 0.35 * rust, 0.3 * (1 - rust) * (1 - hole), -0.003 * hole


# --- body ---
def ring(y, half, low, high, square=0.022, roof=0.016):
    right = [(half - 0.010, y, low), (half, y, low + 0.014), (half, y, (low + high) / 2), (half - roof * 0.35, y, high - square), (half - roof, y, high - square * 0.35), (half - roof * 2.6, y, high)]
    return right + [(-x, y, z) for x, _, z in reversed(right)]


body = panels([ring(TAIL, 0.166, 0.042, 0.226), ring(TAIL + 0.008, 0.172, 0.036, 0.2305), ring(0.170, 0.172, 0.034, 0.2305), ring(0.222, 0.170, 0.034, 0.225), ring(0.282, 0.168, 0.034, 0.142, 0.008, 0.008),
               ring(0.356, 0.163, 0.036, 0.130, 0.012, 0.012), ring(0.372, 0.156, 0.044, 0.118, 0.012, 0.012)], paint, 0.004, 3)
for y in (REAR, FRONT):
    cut(body, *both(wheel_arch(0.095, y, R, 0.0665, trim)))
inner = panels([[(x, y, z) for x, z in w] for y, w in ((0.1000, ((0.1650, 0.12), (0.1510, 0.2116), (-0.1510, 0.2116), (-0.1650, 0.12))),
                                                       (0.2170, ((0.1650, 0.12), (0.1490, 0.211), (-0.1490, 0.211), (-0.1650, 0.12))),
                                                       (0.2745, ((0.1610, 0.11), (0.1590, 0.139), (-0.1590, 0.139), (-0.1610, 0.11))))], glass, 0)
screen = move(prism(rounded([(-0.143, -0.040), (-0.128, 0.033), (0.128, 0.033), (0.143, -0.040)], 0.010), "y", -0.012, 0.05, trim), (0, 0.2520, 0.1845), (36, 0, 0))
window = prism(rounded([(0.246, 0.152), (0.221, 0.196), (0.148, 0.196), (0.148, 0.152)], 0.006), "x", 0.158, 0.2, trim)


def pane(x):
    """A rear window: what cuts its hole, and its glass."""
    hole = prism(rounded([(x - 0.047, 0.158), (x - 0.047, 0.204), (x + 0.047, 0.204), (x + 0.047, 0.158)], 0.008), "y", -0.5, TAIL + 0.012, trim)
    return hole, box((x - 0.050, TAIL + 0.0045, 0.155), (x + 0.050, TAIL + 0.0065, 0.207), glass, 0)


def doorway(gap, deep):
    """What the left rear door fills, along the painted line that it would otherwise only be."""
    return prism(rounded([(-0.142 - gap, 0.060 - gap), (-0.142 - gap, 0.217 + gap), (gap, 0.217 + gap), (gap, 0.060 - gap)], (0.008, 0.008, 0.0004, 0.0004)), "y", -0.5, TAIL + deep, paint)


# The left rear door is loose, so there's a back to see into, with boxes over the wheels
(left_hole, left_glass), (right_hole, right_glass) = pane(-0.072), pane(0.072)
door = cut(copy(body), doorway(-0.0001, THICK), keep=True)
cut(door, left_hole, prism(rounded([(-0.128, 0.074), (-0.128, 0.146), (-0.014, 0.146), (-0.014, 0.074)], 0.008), "y", TAIL + 0.0055, 0, lining))
room = prism([(-0.160, 0.067), (-0.160, 0.200), (-0.150, 0.214), (0.150, 0.214), (0.160, 0.200), (0.160, 0.067)], "y", TAIL + THICK, 0.085, lining)
cut(room, *both(box((0.088, REAR - 0.073, 0), (0.2, REAR + 0.073, 0.131), lining, 0)))
cut(body, doorway(0.0001, THICK + 0.003), room)
cut(body, copy(inner))         # hollow, so the windows have depth
cut(body, screen, *both(window), right_hole)
join("Body", body, inner, right_glass)

# --- front ---
grille = [box((-0.118, 0.366, 0.074), (0.118, 0.3765, 0.108), trim, 0.003)]
for k in range(5):
    grille.append(box((-0.070, 0.374, 0.0775 + 0.0062 * k), (0.070, 0.3795, 0.0800 + 0.0062 * k), bumper_steel, 0.0006, 1))
grille += both(move(lathe([(0, 0.0165), (0.006, 0.0165), (0.0065, 0.0145), (0.003, 0.0140)], bumper_steel, 28, "Y"), (0.096, 0.374, 0.091)))
grille += both(move(lathe([(0.002, 0.0142), (0.006, 0.0105), (0.008, 0)], lamp, 28, "Y"), (0.096, 0.374, 0.091)))
join("Grille", grille)
front_bumper = panels([[(-0.166, 0.345, 0.042), (-0.166, 0.345, 0.062), (-0.170, 0.352, 0.062), (-0.170, 0.352, 0.042)], [(-0.155, 0.374, 0.042), (-0.155, 0.374, 0.062), (-0.160, 0.387, 0.062), (-0.160, 0.387, 0.042)],
                       [(0.150, 0.376, 0.040), (0.150, 0.376, 0.060), (0.156, 0.389, 0.060), (0.156, 0.389, 0.040)], [(0.166, 0.345, 0.036), (0.166, 0.345, 0.056), (0.170, 0.352, 0.056), (0.170, 0.352, 0.036)]], bumper_steel, 0.003)
front_bumper.name = "BumperFront"       # hanging a little on one side
wipers = [tube([(x, 0.2830, 0.1455, 0.0014), (x + 0.028, 0.2640, 0.1700, 0.0012), (x + 0.040, 0.2545, 0.1830, 0.0010)], trim, 6, 6) for x in (-0.100, 0.020)]
mirrors = []
for ob in both(box((0.1720, 0.224, 0.150), (0.1850, 0.232, 0.178), trim, 0.003)) + both(tube([(0.166, 0.236, 0.150, 0.0018), (0.177, 0.230, 0.156, 0.0018)], trim, 6, 3)):
    mirrors.append(ob)
join("Mirrors", wipers, mirrors)

# --- back ---
lights = both(box((0.1475, TAIL - 0.005, 0.078), (0.1625, TAIL + 0.004, 0.122), tail_lamp, 0.002))
left_hinges, hinges = ([box((x - 0.004, TAIL - 0.004, z - 0.006), (x + 0.004, TAIL + 0.004, z + 0.006), trim, 0.0012) for z in (0.140, 0.205)] for x in (-0.140, 0.140))
handle = box((0.006, TAIL - 0.007, 0.130), (0.026, TAIL + 0.002, 0.1365), trim, 0.0015)
latch = box((-0.009, TAIL - 0.004, 0.124), (0.004, TAIL + 0.002, 0.142), trim, 0.0012)
join("Doors", lights, hinges, handle)
join("DoorLeft", door, left_glass, left_hinges, latch)      # turns on its hinges: LooseDoor in scripts/speed_effect.gd
step_ = box((-0.166, TAIL - 0.014, 0.036), (0.166, TAIL + 0.01, 0.051), bumper_steel, 0.003)
number = move(box((-0.028, TAIL - 0.0165, 0.0445), (0.028, TAIL - 0.0135, 0.0645), plate, 0.0008), (0, 0, 0))
pipe = tube([(-0.120, TAIL + 0.06, 0.030, 0.0065), (-0.120, TAIL - 0.012, 0.0285, 0.0070)], bumper_steel, 14, 6, trim)
join("BumperRear", step_, number, pipe)

# --- roof ---
vent = [move(lathe([(0, 0), (0, 0.030), (0.0030, 0.030), (0.0045, 0.024), (0.0055, 0)], trim, 28, "Z"), (0, -0.17, 0.2285))]
if max(v.co.z for v in vent[0].data.vertices) < 0.2295:
    vent[0].data.transform(Matrix.Translation((0, 0, 0.457)) @ Matrix.Scale(-1, 4, (0, 0, 1)))
    vent[0].data.flip_normals()
ribs = [box((-0.120, y - 0.004, 0.2290), (0.120, y + 0.004, 0.2322), paint, 0.0014) for y in (0.10, 0.02, -0.06, -0.26, -0.32)]
join("Roof", vent, ribs)
join("Under", box((-0.130, -0.34, 0.026), (0.130, 0.34, 0.040), trim, 0.003), *[tube([(-0.13, y, R, 0.008), (0, y, R, 0.008), (0.13, y, R, 0.008)], trim, 10, 3) for y in (REAR, FRONT)])


# --- wheels ---
def wheel(name, cap):
    h, rim = 0.0205, R * 0.62
    rubber = lathe([(-h * 0.8, rim), (-h, rim * 1.1), (-h, R * 0.92), (-h * 0.85, R * 0.985), (-h * 0.55, R), (0, R), (h * 0.55, R), (h * 0.85, R * 0.985), (h, R * 0.92), (h, rim * 1.1), (h * 0.8, rim)], tyre, 56, closed=True)
    dish = lathe([(-h * 0.8, 0), (-h * 0.8, rim), (h * 0.80, rim * 1.02), (h * 0.88, rim * 0.97), (h * 0.75, rim * 0.88), (h * 0.25, rim * 0.82), (h * 0.45, rim * 0.55), (h * 0.50, rim * 0.40), (h * 0.30, rim * 0.33), (h * 0.30, 0)], steel_wheel, 56)
    hub = lathe([(0, rim * 0.34), (h * 0.7, rim * 0.33), (h * 0.95, rim * 0.22), (h, 0)], bumper_steel, 28) if cap else lathe([(0, rim * 0.17), (h * 0.62, rim * 0.16), (h * 0.66, 0)], trim, 18)
    nuts = [] if cap else [move(lathe([(0, 0), (0, rim * 0.05), (h * 0.44, rim * 0.05), (h * 0.44, 0)], bumper_steel, 6), (0, rim * 0.255 * math.cos(math.tau * k / 5), rim * 0.255 * math.sin(math.tau * k / 5))) for k in range(5)]
    return join(name, rubber, dish, hub, nuts)


finish("kind_man_van", [(wheel("WheelBack", False), (0.1500, REAR, R)), (wheel("WheelFront", True), (0.1500, FRONT, R))], {"Body": 1.5, "DoorLeft": 1.5, "Under": 0.4}, ["DoorLeft"])
