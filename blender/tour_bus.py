"""Models the Tour Bus: a rock band's small 70s coach in burnt orange, with its amps and guitar cases strapped to the roof and a neon sign on the back.
Run: blender -b --factory-startup -P blender/tour_bus.py     (about a minute, on the processor)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from car_kit import *

AXLES, R = (0.222, -0.205, -0.314), 0.050        # the front one, and two at the back as on a real coach
HALF, END, LOW, ROOF = 0.150, 0.405, 0.048, 0.325
METAL = 0.128                                   # ribbed aluminium up to here
ORANGE, BROWN, CREAM = (0.70, 0.195, 0.035), (0.20, 0.085, 0.045), (0.78, 0.71, 0.56)     # rusty, or in the sun it turns as yellow as the track
MUSTARD, TEAL, PINK = (0.86, 0.50, 0.06), (0.05, 0.40, 0.40), (0.78, 0.12, 0.34)
BANDS = [BROWN, MUSTARD, CREAM, TEAL, BROWN]     # from the lowest up, then from the outside of the curl inwards
CURL, WIDE, STRIPE = (-0.200, 0.310), 0.174, 0.0096     # what the stripes turn up round at the back, how far out they start, and how wide each is
LOAD = 0.341                                    # what's on the roof stands on this
TAIL = -END

# --- outlines ---
BELT, TOP = 0.192, 0.283
SLANT = 0.012
PANES = [rounded([(y, BELT), (y + SLANT, TOP), (y + 0.096 + SLANT, TOP), (y + 0.096, BELT)], 0.010) for y in (-0.216, -0.110, -0.004, 0.102)]
CAB = rounded([(0.226, BELT), (0.238, TOP), (0.322, TOP), (0.332, BELT)], 0.010)
DOOR = rounded([(0.279, 0.072), (0.279, 0.292), (0.340, 0.292), (0.340, 0.072)], 0.008)
DOOR_PANES = [rounded([(0.286, low), (0.286, high), (0.333, high), (0.333, low)], 0.008) for low, high in ((0.100, 0.180), (BELT, TOP))]
SCREENS = [[(side * x, z) for x, z in rounded([(0.005, 0.200), (0.005, 0.291), (0.118, 0.288), (0.130, 0.200)], 0.012)] for side in (1, -1)]
BOARD = (0.117, 0.170, 0.313)                   # the neon sign's board: half its width, from and to


def rim(height, color, rough, deep, wide=0.0034):
    """A black rubber seal round a window."""
    seal = step(-wide - 0.0004, -wide + 0.0003, deep)
    return mix(color, (0.045, 0.040, 0.040), seal), rough + (0.6 - rough) * seal, height + 0.0011 * seal * step(0.0, -0.0012, deep)


def flower(color, height, points, at, size, petals, leaf, heart):
    """A big flat flower, as on a 70s kitchen tile."""
    away = points - np.array(at)
    r, turn = np.hypot(*away.T) / size, np.arctan2(away[:, 1], away[:, 0])
    edge = 0.72 + 0.28 * np.abs(np.cos(turn * petals / 2)) ** 0.6
    color = mix(color, leaf, step(0.02, -0.02, r - edge) )
    return mix(color, heart, step(0.34, 0.31, r)), height


def paint(s):
    """Burnt orange enamel over ribbed aluminium, with stripes that run back from the nose and curl up over the tail."""
    color, rough, metal, height = s.coat(ORANGE, 0.20)
    side, ahead, back = np.abs(s.facing[:, 0]) > 0.6, s.facing[:, 1] > 0.45, s.facing[:, 1] < -0.6
    page, flat = np.column_stack([s.y, s.z]), np.column_stack([s.x, s.z])

    nose = step(0.355, 0.385, s.y)
    dip = 0.042 * nose * np.clip(1 - np.abs(s.x) / 0.135, 0, 1)       # a V on the nose
    out = np.where(s.y > CURL[0], CURL[1] - s.z - dip, np.hypot(s.y - CURL[0], s.z - CURL[1]))
    for k, shade in enumerate(BANDS):
        color[(out <= WIDE - k * STRIPE) & (out > WIDE - (k + 1) * STRIPE) & ~back] = shade
    between = np.abs(out - WIDE + STRIPE * np.clip(np.rint((WIDE - out) / STRIPE), 0, len(BANDS)))
    height -= 0.0002 * step(0.0005, 0.0002, between)

    band = (s.z > BELT - 0.0085) & (s.y > -0.219 + (s.z - BELT) * SLANT / (TOP - BELT)) & ~back
    color[band] = BROWN
    for at, size, petals, leaf, heart in (((-0.262, 0.243), 0.036, 8, PINK, MUSTARD), ((-0.381, 0.158), 0.022, 7, CREAM, PINK)):
        color[side], height[side] = flower(color[side], height[side], page[side], at, size, petals, leaf, heart)
    color = mix(color, CREAM, step(0.2955, 0.2965, s.z))

    low = METAL - 0.030 * nose
    bare = step(0.0003, -0.0003, s.z - low)
    wave = np.cos((s.z - METAL) * math.tau / 0.0078)
    color = mix(color, np.array((0.66, 0.66, 0.67)) * (0.90 + 0.10 * wave)[:, None], bare)
    rough, metal, height = rough + 0.10 * bare, 1.0 * bare, height + 0.0011 * wave * bare
    height += 0.0012 * step(0.0022, 0.0014, np.abs(s.z - low - 0.001))      # a moulding along the top of it
    lockers = np.min([np.abs(s.y - y) for y in (-0.135, -0.050, 0.040, 0.130)], axis=0) + 1.0 * ((s.z > METAL - 0.004) | ~side)
    gap = lockers
    door = side & (s.x < 0)                     # by the kerb, where people drive on the left
    gap[door] = np.minimum(gap[door], distance(page[door], DOOR, True)[0])
    gap[door] = np.minimum(gap[door], np.abs(s.y[door] - 0.3095) + 1.0 * (inside(page[door], DOOR) < 0))
    gap[back] = np.minimum(gap[back], np.abs(inside(flat[back], rounded([(-0.080, 0.084), (-0.080, 0.160), (0.080, 0.160), (0.080, 0.084)], 0.006))))
    line = step(0.0013, 0.0006, gap)
    color, metal, rough = mix(color, (0.07, 0.045, 0.04), line), metal * (1 - line), rough + 0.4 * line
    height -= 0.0015 * step(0.0020, 0.0004, gap)

    for where, outlines in ((side, PANES), (side & (s.x > 0), [CAB]), (door, DOOR_PANES)):
        for outline in outlines:
            color[where], rough[where], height[where] = rim(height[where], color[where], rough[where], inside(page[where], outline))
    for outline in SCREENS:
        color[ahead], rough[ahead], height[ahead] = rim(height[ahead], color[ahead], rough[ahead], inside(flat[ahead], outline))
    metal[(np.abs(color - (0.045, 0.040, 0.040)).sum(axis=1) < 0.02)] = 0
    return color, rough, metal, height


def glass(s):
    """Smoked brown glass, lighter towards the top."""
    color, rough, metal, height = s.coat((0.1, 0.1, 0.1), 0.04)
    sky = step(BELT - 0.03, TOP + 0.01, s.z + 0.04 * (rough_noise(s.at, 9, 2, 3) - 0.5))
    return mix((0.060, 0.050, 0.050), (0.24, 0.21, 0.20), sky), rough, metal, height


def edge(s):
    """The sides of the recess a window sits in."""
    return s.coat((0.045, 0.040, 0.040), 0.6)


def dark(s):
    return s.coat((0.030, 0.027, 0.030), 0.7)


def chrome(s):
    return s.coat((0.80, 0.80, 0.82), 0.16, 1.0)


def brass(s):
    return s.coat((0.82, 0.60, 0.24), 0.25, 1.0)


def cream(s):
    return s.coat(CREAM, 0.25)


def orange(s):
    return s.coat(ORANGE, 0.20)


def wood(s):
    n = rough_noise(s.at, (160, 12, 160), 3, 4)
    color, rough, metal, height = s.coat((0.48, 0.29, 0.14), 0.6)
    return color * (0.75 + 0.45 * n)[:, None], rough, metal, 0.0006 * n


def webbing(s):
    """Orange straps with a pale line down each edge."""
    color, rough, metal, height = s.coat((0.95, 0.30, 0.02), 0.6)
    weave = np.sin((s.x + s.z) * 2600)
    return color * (0.93 + 0.07 * weave)[:, None], rough, metal, 0.0003 * weave


def lamp(s):
    """A clear headlamp with upright ribs."""
    wave = np.sin(s.x * 1700)
    color, rough, metal, height = s.coat((0.86, 0.85, 0.78), 0.08)
    return color * (0.92 + 0.08 * wave)[:, None], rough, metal, 0.0003 * wave


def amber(s):
    return s.coat((0.98, 0.50, 0.06), 0.12)


def red(s):
    r = np.sin(np.hypot(np.abs(s.x) % 0.026 - 0.013, s.z) * 2400)
    color, rough, metal, height = s.coat((0.78, 0.03, 0.03), 0.10)
    return color * (0.92 + 0.08 * r)[:, None], rough, metal, height


def grille(s):
    """Black louvres."""
    wave = np.sin(s.z * math.tau / 0.0075)
    color, rough, metal, height = s.coat((0.075, 0.070, 0.072), 0.5)
    return color * (1 + 0.6 * wave)[:, None], rough, metal, 0.0016 * wave


def plate(s):
    word = step(0.0014, 0.0008, lettering(np.column_stack([s.x, s.z]), "ENCORE", (0, 0.0995), 0.0110, 0, 0.42))
    return mix((0.86, 0.60, 0.10), (0.10, 0.06, 0.04), word), 0.3, 0, 0.0003 * word


def blind(s):
    """Where a bus says where it's going."""
    words = lettering(np.column_stack([-s.x, s.z]), "ON TOUR", (0, 0.3365), 0.0165, 0, 0.42)
    color, rough, metal, height = s.coat((0.035, 0.032, 0.032), 0.3)
    return mix(color, (0.96, 0.78, 0.35), step(0.0021, 0.0014, words) * (s.facing[:, 1] > 0.5)), rough, metal, height


def board(s):
    """The neon sign's back, painted black with a hint of wood grain."""
    n = rough_noise(s.at, (10, 90, 130), 3, 8)
    color, rough, metal, height = s.coat((0.050, 0.036, 0.045), 0.38)
    return color * (0.7 + 0.6 * n)[:, None], rough, metal, 0.0003 * n


def tubing(s):
    """Neon tubes that aren't lit: greyish pink glass. Any paler and the sun makes them look lit."""
    return s.coat((0.36, 0.25, 0.28), 0.10)


def tolex(shade, name):
    """The pebbled vinyl that amps and cases are covered with."""
    def skin(s):
        n = rough_noise(s.at, 420, 2, 3)
        color, rough, metal, height = s.coat(shade, 0.55)
        return color * (0.80 + 0.40 * n)[:, None], rough, metal, 0.0005 * n
    skin.__name__ = name
    return skin


def tweed(s):
    a, b = np.sin((s.x + s.y + s.z) * 1900), np.sin((s.x - s.y - s.z) * 1900)
    color, rough, metal, height = s.coat((0.74, 0.54, 0.26), 0.65)
    return color * (0.90 + 0.14 * np.maximum(a, b * 0.4))[:, None], rough, metal, height


def on(place, s):
    """Where texels are across and up the front of something put on the roof, however it's turned."""
    back = np.array(place.inverted())
    p = s.at @ back[:3, :3].T + back[:3, 3]
    return p[:, 0], p[:, 2]


def cloth(place, shade, speakers, size):
    """A grille cloth, with the speakers faintly showing through."""
    def weave(s):
        across, up = on(place, s)
        color, rough, metal, height = s.coat(shade, 0.8)
        color *= (0.80 + 0.40 * rough_noise(s.at, 520, 1, 9))[:, None]
        for x, z in speakers:
            r = np.hypot(across - x, up - z)
            color *= (1 - 0.45 * step(size, size - 0.002, r) + 0.20 * step(size * 0.36, size * 0.30, r))[:, None]
        return color, rough, metal, height
    return weave


def panel(place, wide, tall, count, shade):
    """An amp's control panel: a red light and a row of knobs."""
    def front(s):
        across, up = on(place, s)
        color, rough, metal, height = s.coat(shade, 0.3)
        for k, x in enumerate(np.linspace(-wide / 2 + 0.015, wide / 2 - 0.015, count)):
            spot = step(0.0040, 0.0033, np.hypot(across - x, up - tall / 2))
            color = mix(color, (0.85, 0.05, 0.03) if k == 0 else (0.04, 0.035, 0.035), spot)
            height += 0.0010 * spot
        return color, rough, metal, height
    return front


def tyre(s):
    """Black, with a thin white wall."""
    r = np.hypot(s.y, s.z)
    color, rough, metal, height = s.coat((0.040, 0.038, 0.040), 0.75)
    tread = np.abs(s.facing[:, 0]) < 0.6
    groove = step(0.0011, 0.0006, np.abs(np.abs(s.x) - 0.005)) * (tread & (r > R * 0.93))
    wall = step(0.0012, 0.0008, np.abs(r - R * 0.765)) * ~tread
    return mix(color, (0.72, 0.69, 0.62), wall), rough, metal, height - 0.0022 * groove


def hub(s):
    """Polished steel with ten round holes, as on a coach."""
    r, turn = np.hypot(s.y, s.z) / R, np.arctan2(s.z, s.y)
    hole = step(0.052, 0.042, np.hypot(((turn / math.tau * 10) % 1 - 0.5) * math.tau * 0.46 / 10, r - 0.46))
    color, rough, metal, height = s.coat((0.72, 0.72, 0.74), 0.22, 1.0)
    return mix(color, (0.05, 0.045, 0.045), hole), rough + 0.4 * hole, 1 - hole, -0.003 * hole


for mat in (tyre, dark, edge, grille, board):      # first, because the odd texel on the edge of a patch gets an earlier material than its own
    slot(mat)


# --- body ---
PLAN = rounded([(-HALF, -END), (-HALF, END - 0.006), (0, END), (HALF, END - 0.006), (HALF, -END)], [0.026, 0.052, 0.040, 0.052, 0.026], 8)


def hull(mat, less=0.0):
    """The whole coach as a solid, or the same a little smaller: where its side, its end and its plan overlap."""
    low = [(-0.330, LOW), (-END, 0.066), (-END, ROOF), (0.338, ROOF), (0.396, 0.192), (END, 0.160), (END, 0.066), (0.310, LOW)]
    ob = prism(rounded(low, [0.01, 0.006, 0.030, 0.034, 0.016, 0.014, 0.008, 0.01], 7), "x", -0.3, 0.3, mat)
    right = [(HALF, LOW), (HALF, 0.190), (0.141, 0.300), (0.085, ROOF - 0.003)]
    ends = rounded(right + [(-x, z) for x, z in reversed(right)], [0.005, 0.03, 0.022, 0.03, 0.03, 0.022, 0.03, 0.005], 6)
    cut(ob, prism(ends, "y", -1, 1, mat), prism(PLAN, "z", -1, 1, mat), keep=True)
    if less:
        k = [1 - less / size for size in (HALF, END, (ROOF - LOW) / 2)]
        middle = Vector((0, 0, (ROOF + LOW) / 2))
        ob.data.transform(Matrix.Translation(middle) @ Matrix.Diagonal((*k, 1)) @ Matrix.Translation(-middle))
    return ob


body = hull(paint)
for y in AXLES:
    cut(body, *both(wheel_arch(0.100, y, R, 0.0565, dark)))
holes = [prism(outline, "x", -0.3, 0.3, edge) for outline in PANES]
holes += [prism(CAB, "x", 0.05, 0.3, edge)] + [prism(outline, "x", -0.3, -0.05, edge) for outline in DOOR_PANES]
holes += [prism(outline, "y", 0.2, 0.6, edge) for outline in SCREENS]
for hole in holes:
    cut(body, cut(hole, hull(glass, 0.0055)))
join("Body", body)


# --- trim and nose ---
def mirror(side):
    stalk = tube([(side * (HALF - 0.004), 0.352, 0.205, 0.0020), (side * (HALF + 0.014), 0.366, 0.222, 0.0020), (side * (HALF + 0.016), 0.366, 0.262, 0.0020)], chrome, 8, 10)
    x = side * (HALF + 0.017)
    return [stalk, box((x - 0.0125, 0.360, 0.216), (x + 0.0125, 0.370, 0.262), chrome, 0.004, 3), box((x - 0.0105, 0.3590, 0.220), (x + 0.0105, 0.3605, 0.258), glass, 0)]


PEACE, WHERE = 0.0235, Vector((0, END + 0.001, 0.1585))
badge = [tube([(WHERE.x + PEACE * math.cos(a), WHERE.y, WHERE.z + PEACE * math.sin(a), 0.0026) for a in np.linspace(0, math.tau, 33)], chrome, 8, 40)]
badge += [tube([(*WHERE, 0.0024), (WHERE.x + PEACE * math.sin(a), WHERE.y, WHERE.z - PEACE * math.cos(a), 0.0024)], chrome, 8, 1) for a in (0, math.radians(45), math.radians(-45), math.pi)]
lamps = []
for x in (0.073, 0.109):
    y = END - 0.003 - 0.004 * (x > 0.1)
    lamps += both(move(lathe([(-0.008, 0.0165), (0.006, 0.0165), (0.0075, 0.0150), (0.0055, 0.0132), (0.0, 0.0128)], chrome, 28, "Y"), (x, y, 0.1180)))
    lamps += both(move(lathe([(0.000, 0.0135), (0.0045, 0.0125), (0.0080, 0.0080), (0.0090, 0)], lamp, 28, "Y"), (x, y, 0.1180)))
mouth = [prism(rounded([(-0.048, 0.101), (-0.048, 0.130), (0.048, 0.130), (0.048, 0.101)], 0.008), "y", END - 0.010, END + 0.0015, dark, 0.001, 1)]
mouth += [box((-0.045, END - 0.002, z), (0.045, END + 0.0040, z + 0.0032), chrome, 0.0011) for z in (0.1050, 0.1140, 0.1230)]
markers = [ball((x, 0.334 - abs(x) * 0.05, 0.3205 - abs(x) * 0.02), 0.0058, amber, (1, 1.2, 0.9), 12) for x in (-0.112, -0.096, 0.096, 0.112)]
sign = box((-0.076, 0.300, 0.318), (0.076, 0.338, 0.3520), blind, 0.005, 3)
wipers = [tube([(x, 0.4010, 0.1950, 0.0014), (x + 0.030, 0.3910, 0.2200, 0.0012), (x + 0.052, 0.3800, 0.2480, 0.0010)], dark, 6, 6) for x in (-0.090, 0.020)]
handle = tube([(-HALF + 0.002, 0.3130, 0.150, 0.0015), (-HALF - 0.005, 0.3130, 0.153, 0.0015), (-HALF - 0.005, 0.3130, 0.172, 0.0015), (-HALF + 0.002, 0.3130, 0.175, 0.0015)], chrome, 8, 8)
join("Front", badge, lamps, mouth, markers, sign, wipers, handle, mirror(1), mirror(-1))


def bumper(name, front, *more):
    """Chrome, wrapped round the corners. It stays high, so that the long ends clear the track where a loop begins."""
    ob = prism([(x * 1.035, y * 1.035) for x, y in PLAN], "z", 0.062, 0.090, chrome, 0.006, 3)
    near = 0.338 if front else -END - 0.1
    return join(name, cut(ob, box((-0.3, near, 0), (0.3, near + (0.2 if front else 0.131), 0.3), chrome, 0), keep=True), *more)


bumper("BumperFront", True)
bumper("BumperRear", False)

# --- back ---
lights = []
for x in (0.096, 0.1215):
    lights += both(move(lathe([(0.006, 0.0118), (-0.004, 0.0118), (-0.0055, 0.0105), (-0.0040, 0.0095), (0.0, 0.0092)], chrome, 24, "Y"), (x, TAIL, 0.1480)))
    lights += both(move(lathe([(0.0, 0.0098), (-0.0040, 0.0088), (-0.0065, 0.0050), (-0.0072, 0)], red if x < 0.1 else amber, 24, "Y"), (x, TAIL, 0.1480)))
louvres = prism(rounded([(-0.070, 0.112), (-0.070, 0.156), (0.070, 0.156), (0.070, 0.112)], 0.005), "y", TAIL - 0.0030, TAIL + 0.004, grille, 0.0010, 1)
number = box((-0.033, TAIL - 0.0050, 0.0915), (0.033, TAIL + 0.002, 0.1075), plate, 0.0010)
join("Back", lights, louvres, number)
pipes = [tube([(x, -0.33, 0.046, 0.0060), (x, TAIL - 0.008, 0.0545, 0.0064)], chrome, 14, 5, dark) for x in (-0.095, -0.078)]
join("Under", box((-0.120, -0.335, 0.028), (0.120, 0.300, 0.056), dark, 0.004), pipes, [tube([(-0.13, y, R, 0.007), (0.13, y, R, 0.007)], dark, 10, 1) for y in AXLES])

# --- the neon sign. Its tubes are one part, "Neon", for SpeedEffect to light ---
half, low, high = BOARD
frame = rounded([(-half, low), (-half, high), (half, high), (half, low)], 0.012)
back = [prism(frame, "y", TAIL - 0.0050, TAIL + 0.003, board)]
back += [tube([(x, TAIL - 0.0055, z, 0.0024) for x, z in frame + frame[:1]], chrome, 8, 56)]
join("NeonBoard", back)

# Strokes of joined-up writing: small letters 1 high and tall ones 2, each starting and ending at 0.15 over the line. Then how wide they are
SCRIPT = {
    "W": (2.00, [[(0, 1.50), (0.15, 1.85), (0.32, 1.50), (0.47, 0.35), (0.62, 0.02), (0.80, 0.40), (1.02, 1.35), (1.12, 0.35), (1.28, 0.02), (1.50, 0.50), (1.68, 1.45), (1.85, 1.90), (2.05, 1.75)]]),
    "h": (0.98, [[(0, 0.15), (0.28, 0.75), (0.45, 1.50), (0.38, 1.98), (0.24, 1.75), (0.18, 1.0), (0.17, 0)], [(0.17, 0), (0.27, 0.60), (0.46, 0.96), (0.64, 0.80), (0.64, 0.28), (0.76, 0.01), (0.98, 0.15)]]),
    "e": (0.75, [[(0, 0.15), (0.35, 0.42), (0.55, 0.78), (0.38, 1.0), (0.17, 0.72), (0.17, 0.30), (0.40, 0.0), (0.75, 0.15)]]),
    "n": (1.02, [[(0, 0.15), (0.12, 0.70), (0.22, 0.97), (0.26, 0.50), (0.24, 0)], [(0.24, 0), (0.33, 0.60), (0.52, 0.97), (0.70, 0.80), (0.70, 0.27), (0.82, 0.01), (1.02, 0.15)]]),
    "t": (0.66, [[(0, 0.15), (0.18, 0.70), (0.30, 1.60)], [(0.30, 1.60), (0.25, 0.80), (0.27, 0.20), (0.42, 0.01), (0.66, 0.15)], [(-0.02, 1.12), (0.55, 1.20)]]),
    "i": (0.58, [[(0, 0.15), (0.14, 0.55), (0.22, 0.97)], [(0.22, 0.97), (0.22, 0.25), (0.36, 0.01), (0.58, 0.15)], [(0.20, 1.36), (0.22, 1.50)]]),
    "s": (0.72, [[(0, 0.15), (0.22, 0.60), (0.32, 1.08), (0.47, 0.62), (0.48, 0.22), (0.30, 0.0), (0.10, 0.12)], [(0.30, 0.0), (0.50, 0.02), (0.72, 0.15)]]),
    "v": (0.92, [[(0, 0.55), (0.12, 0.90), (0.24, 0.92), (0.32, 0.55), (0.45, 0.02), (0.60, 0.40), (0.66, 0.97), (0.78, 0.80), (0.92, 0.82)]]),
    "a": (1.02, [[(0.66, 0.80), (0.45, 1.0), (0.18, 0.72), (0.16, 0.28), (0.36, 0.0), (0.58, 0.30), (0.69, 0.95)], [(0.69, 0.95), (0.68, 0.25), (0.82, 0.01), (1.02, 0.15)]]),
    "'": (0.22, [[(0.02, 1.55), (-0.06, 1.12)]]),
    "r": (0.82, [[(0, 0.15), (0.13, 0.75), (0.20, 1.12), (0.32, 0.90), (0.52, 0.88), (0.52, 0.28), (0.63, 0.01), (0.82, 0.15)]]),
    "o": (0.88, [[(0.52, 0.94), (0.30, 1.0), (0.12, 0.62), (0.20, 0.10), (0.44, 0.0), (0.66, 0.38), (0.60, 0.84), (0.44, 0.96)], [(0.52, 0.94), (0.68, 0.78), (0.88, 0.84)]]),
    "c": (0.74, [[(0.60, 0.80), (0.42, 1.0), (0.18, 0.74), (0.17, 0.28), (0.40, 0.0), (0.74, 0.15)]]),
    "k": (0.88, [[(0, 0.15), (0.30, 0.80), (0.45, 1.55), (0.37, 1.98), (0.23, 1.70), (0.18, 0.90), (0.17, 0)], [(0.17, 0.30), (0.40, 0.92), (0.60, 0.84), (0.48, 0.55), (0.22, 0.48)], [(0.34, 0.50), (0.50, 0.28), (0.64, 0.01), (0.88, 0.15)]]),
    " ": (0.50, []),
}


def curved(points, steps=5):
    """A round curve through every point of a stroke (Catmull-Rom)."""
    p = np.array([points[0], *points, points[-1]], float)
    out = []
    for a, b, c, d in zip(p, p[1:], p[2:], p[3:]):
        for t in np.linspace(0, 1, steps, endpoint=False):
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out + [p[-1]]


def written(text, middle, base, size, y):
    """A line of glass tubing, read from behind the car."""
    x = -sum(SCRIPT[c][0] for c in text) * size / 2
    out = []
    for c in text:
        wide, strokes = SCRIPT[c]
        for stroke in strokes:
            out.append(tube([(middle + x + (px + 0.22 * (pz - 1)) * size, y, base + pz * size, 0.0020) for px, pz in curved(stroke)], tubing, 10, 3 * (len(stroke) - 1)))
        x += wide * size
    return out


neon = []
for words, middle, base in (("When this", 0.000, 0.2620), ("van's a", -0.004, 0.2225), ("rockin'", 0.004, 0.1790)):
    neon += written(words, middle, base, 0.0220, TAIL - 0.0095)
join("Neon", neon)


# --- roof ---
def strap(points, axis, at, wide=0.011):
    """Webbing over the load, along (across, up) points."""
    p = np.array(points, float)
    along = np.gradient(p, axis=0)
    out = np.column_stack([-along[:, 1], along[:, 0]])
    outer = p + out / np.linalg.norm(out, axis=1, keepdims=True) * 0.0018
    return prism([tuple(q) for q in p] + [tuple(q) for q in outer[::-1]], axis, at - wide / 2, at + wide / 2, webbing)


def over(y, skew, *tops):
    """A strap from rail to rail, a little askew, over corners given from left to right."""
    return move(strap([(-0.1265, 0.352), (-0.1265, 0.366), *tops, (0.1265, 0.366), (0.1265, 0.352)], "y", 0), (0, y, 0), (0, 0, skew))


SIDE, FROM, TO = 0.126, -0.386, 0.196
ring = rounded([(-SIDE, FROM), (-SIDE, TO), (SIDE, TO), (SIDE, FROM)], 0.022, 6)
rack = [tube([(x, y, z, r) for x, y in ring + ring[:1]], chrome, 8, 64) for z, r in ((0.349, 0.0024), (0.367, 0.0030))]
for y in (-0.350, -0.215, -0.080, 0.055, 0.165):
    rack += both(tube([(0.1330, y, 0.303, 0.0024), (0.1340, y, 0.322, 0.0024), (SIDE, y, 0.349, 0.0024), (SIDE, y, 0.367, 0.0024)], chrome, 8, 8))
    rack += [tube([(-SIDE, y, 0.3330, 0.0026), (SIDE, y, 0.3330, 0.0026)], chrome, 8, 1)]
rack += [box((x - 0.0165, FROM + 0.008, 0.3355), (x + 0.0165, TO - 0.008, LOAD), wood, 0.0012, 1) for x in (-0.100, -0.060, -0.020, 0.020, 0.060, 0.100)]
vents = [box((-0.045, 0.222, 0.318), (0.045, 0.278, 0.3400), cream, 0.007, 3)]
join("Rack", rack, vents)

BLACK, OXBLOOD, CHOCOLATE, TAN = tolex((0.055, 0.052, 0.055), "black"), tolex((0.36, 0.045, 0.045), "oxblood"), tolex((0.25, 0.12, 0.06), "chocolate"), tweed


def put(x, y, z, turn, tilt=0.0):
    """Where something stands on the roof: turned, and then tilted with its rear end up."""
    return Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(-tilt), 4, "X") @ Matrix.Rotation(math.radians(turn), 4, "Z")


def set_down(parts, place):
    for part in parts:
        part.data.transform(place)
    return parts


def amp(place, wide, deep, tall, cover, mat, piping, border=0.0070):
    """A cabinet with its cloth or panel set into the front, which faces backwards until it's turned."""
    w, face = wide / 2, -deep / 2
    shell = box((-w, face, 0), (w, -face, tall), cover, 0.0040, 3)
    hole = box((-w + border, face - 0.0035, border), (w - border, face + 0.0035, tall - border), cover, 0)
    parts = [cut(shell, hole), box((-w + border, face + 0.0012, border), (w - border, face + 0.0028, tall - border), mat, 0)]
    b = border + 0.0012
    corners = [(-w + b, b), (-w + b, tall - b), (w - b, tall - b), (w - b, b)]
    for (ax, az), (bx, bz) in zip(corners, corners[1:] + corners[:1]):
        parts.append(box((min(ax, bx) - 0.0009, face - 0.0016, min(az, bz) - 0.0009), (max(ax, bx) + 0.0009, face + 0.0016, max(az, bz) + 0.0009), piping, 0))
    parts.append(tube([(-0.014, 0, tall - 0.001, 0.0018), (-0.011, 0, tall + 0.0035, 0.0018), (0.011, 0, tall + 0.0035, 0.0018), (0.014, 0, tall - 0.001, 0.0018)], dark, 7, 10))
    return set_down(parts, place)


def four(wide, tall):
    return [(x * (wide - 0.014) / 4, tall / 2 + z * (tall - 0.014) / 4) for x in (-1, 1) for z in (-1, 1)]


SHAPE = [(0.000, 0.020), (0.010, 0.036), (0.045, 0.046), (0.085, 0.038), (0.108, 0.035), (0.136, 0.038), (0.162, 0.027), (0.184, 0.018), (0.225, 0.0175), (0.256, 0.021), (0.272, 0.015)]


def case(mat, place):
    """A hard case shaped like the guitar inside it, lying flat with its neck forwards. It's placed by the middle of its underside."""
    deep, length = 0.027, SHAPE[-1][0]
    ts = np.linspace(0, length, 34)
    halves = smooth(SHAPE, ts)[:, 0]
    outline = [(w, t - length / 2) for t, w in zip(ts, halves)] + [(-w, t - length / 2) for t, w in zip(ts[::-1], halves[::-1])]
    parts = [prism(outline, "z", 0, deep, mat, 0.0045, 2)]
    parts += [prism([(x * 1.022, y * 1.006) for x, y in outline], "z", deep * 0.62 - 0.0010, deep * 0.62 + 0.0010, brass)]
    for t in (0.045, 0.136, 0.225):
        w = float(smooth(SHAPE, [t])[0, 0])
        parts += [box((side * w - 0.0022, t - length / 2 - 0.005, deep * 0.40), (side * w + 0.0022, t - length / 2 + 0.005, deep * 0.82), brass, 0.0008, 1) for side in (1, -1)]
    return set_down(parts, place)


# Packed in a hurry: amps and cases mixed, and nothing quite straight
at = put(-0.055, -0.335, LOAD, 6)
guitar = amp(at, 0.108, 0.059, 0.105, BLACK, cloth(at, (0.25, 0.235, 0.22), four(0.108, 0.105), 0.0205), cream)
at = put(-0.054, -0.338, LOAD + 0.105, -8)
guitar += amp(at, 0.108, 0.045, 0.036, BLACK, panel(at, 0.108, 0.036, 8, (0.80, 0.58, 0.22)), cream, 0.0090)
guitar += [over(-0.335, 3, (-0.1135, 0.479), (-0.110, 0.4823), (0.002, 0.4823), (0.109, 0.4220), (0.114, 0.418))]
join("GuitarAmp", guitar)

at = put(0.082, -0.205, LOAD, 95)       # on the right, facing out
bass = amp(at, 0.108, 0.059, 0.111, BLACK, cloth(at, (0.31, 0.36, 0.40), four(0.108, 0.111), 0.0210), chrome)
bass += [over(-0.212, -4, (-0.094, 0.393), (-0.090, 0.3957), (0.001, 0.3957), (0.049, 0.4525), (0.1125, 0.4525), (0.1165, 0.449))]
join("BassAmp", bass)

at = put(0.062, -0.325, LOAD, -14)
combo = amp(at, 0.098, 0.056, 0.080, TAN, cloth(at, (0.30, 0.12, 0.07), [(0, 0.040)], 0.027), brass, 0.0080)
at = put(0.087, -0.075, LOAD, 82)
combo += amp(at, 0.104, 0.053, 0.030, BLACK, panel(at, 0.104, 0.030, 7, (0.62, 0.65, 0.68)), chrome, 0.0070)
at = put(-0.050, 0.055, LOAD, 163)
combo += amp(at, 0.112, 0.060, 0.080, OXBLOOD, cloth(at, (0.42, 0.37, 0.28), [(-0.026, 0.040), (0.026, 0.040)], 0.0220), cream)
join("SmallAmps", combo)

cases = case(CHOCOLATE, put(-0.035, -0.155, LOAD, 14)) + case(OXBLOOD, put(-0.015, -0.120, LOAD + 0.0273, -20))
cases += case(BLACK, put(0.076, -0.043, 0.4007, 180, 26))       # its neck up on the bass cabinet
long = [box((-0.108, -0.033, 0), (0.108, 0.033, 0.029), TAN, 0.0045, 3), box((-0.1088, -0.0338, 0.0175), (0.1088, 0.0338, 0.0190), brass, 0.001, 1)]
cases += set_down(long, put(0.010, 0.148, LOAD, -5))
cases += [over(-0.060, 2, (-0.022, 0.3957), (0.034, 0.3957), (0.044, 0.4420), (0.108, 0.4420), (0.111, 0.438)),
          over(0.055, -3, (-0.1120, 0.418), (-0.1080, 0.4213), (0.009, 0.4213), (0.030, 0.3880), (0.119, 0.3870), (0.1222, 0.383)),
          over(0.150, 4, (-0.101, LOAD + 0.0270), (-0.096, LOAD + 0.0293), (0.010, LOAD + 0.0293), (0.116, LOAD + 0.0293), (0.120, LOAD + 0.0270))]
join("Cases", cases)


# --- wheels ---
def wheel():
    h, rim = 0.0185, R * 0.62
    rubber = lathe([(-h * 0.8, rim), (-h, rim * 1.1), (-h, R * 0.90), (-h * 0.75, R), (h * 0.75, R), (h, R * 0.90), (h, rim * 1.1), (h * 0.8, rim)], tyre, 48, closed=True)
    dish = lathe([(-h * 0.8, 0), (-h * 0.8, rim), (h * 0.82, rim * 1.02), (h * 0.95, rim * 0.97), (h * 0.75, rim * 0.90), (h * 0.35, rim * 0.84), (h * 0.55, rim * 0.50), (h * 0.55, 0)], hub, 40)
    cap = lathe([(h * 0.4, rim * 0.38), (h * 0.85, rim * 0.36), (h * 1.05, rim * 0.24), (h * 1.10, 0)], chrome, 24)
    return join("Wheel", rubber, dish, cap)


finish("tour_bus", [(wheel(), *((HALF - 0.0165, y, R) for y in AXLES))], {"Body": 1.5, "Under": 0.4, "Rack": 0.6, "Front": 1.1}, ["Neon"])
