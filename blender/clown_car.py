"""Models the Clown Car: a fat little car with a clown's face, giant shoes for front mudguards, and four clowns bursting out of it.
Run: blender -b --factory-startup -P blender/clown_car.py     (about a minute, on the processor)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from car_kit import *
from mathutils.bvhtree import BVHTree

REAR, FRONT, R = -0.190, 0.200, 0.058       # axles and wheels
OUT = 0.142                                 # how far out the wheels are
RED, YELLOW, TEAL, BLUE, CREAM = (0.80, 0.045, 0.05), (0.93, 0.62, 0.03), (0.02, 0.52, 0.50), (0.10, 0.16, 0.62), (0.74, 0.69, 0.61)
PURPLE, INK = (0.36, 0.09, 0.52), (0.05, 0.03, 0.05)
LAMP = (0.064, 0.150)                       # the car's eyes: across and up
ROOF_HATCH, BACK_HATCH = Vector((0, -0.030, 0.322)), Vector((0, -0.238, 0.214))


# --- paint ---
def upright(profile, mat, around, closed=False):
    """A lathe standing on its end. The kit's points down when it turns about z."""
    return lathe([(-z, r) for z, r in profile], mat, around, "Z", closed)


def line(far, wide):
    return step(wide + 0.0005, wide - 0.0005, far)


def grin(x, z, half, top, deep):
    """How deep points are inside an open, smiling mouth with its corners at z = 0. Negative outside. Also how far below its upper edge."""
    bow = np.sqrt(np.clip(1 - (x / half) ** 2, 0, 1))
    upper, lower = -top * bow ** 2, -deep * bow
    return np.where(np.abs(x) < half, np.minimum(upper - z, z - lower), -np.hypot(np.abs(x) - half, z)), upper - z


def paint(s):
    """A cream face at the front, and the harlequin's diamonds behind it."""
    color, rough, metal, height = s.coat(CREAM, 0.20)
    turn = np.arctan2(s.x, s.z - 0.125) / math.tau * 16
    u, v = turn + s.y / 0.062, turn - s.y / 0.062
    i, j = np.floor(u).astype(int), np.floor(v).astype(int)
    suit = np.array([RED, YELLOW, TEAL, BLUE])[(i + 2 * (j % 2)) % 4]
    seam = np.minimum(np.abs(u - np.rint(u)), np.abs(v - np.rint(v)))
    suit = mix(suit, CREAM, step(0.045, 0.030, seam))
    edge = 0.150 + 0.014 * np.abs(np.sin(turn * math.pi * 0.75))       # the face ends in scallops
    color = mix(suit, color, step(edge - 0.0004, edge + 0.0004, s.y))
    color = mix(color, RED, line(np.abs(s.y - edge), 0.0030))
    height -= 0.0006 * step(0.030, 0.015, seam) * (s.y < edge)

    ahead = (s.y > 0.19) & (s.facing[:, 1] > 0.05)
    dx, dz = np.abs(s.x) - LAMP[0], s.z - LAMP[1]
    star = np.abs(dx) / 0.024 + np.abs(dz) / np.where(dz > 0, 0.032, 0.062)
    color = np.where((ahead & (star < 1.22))[:, None], INK, color)
    color = np.where((ahead & (star < 1.08))[:, None], BLUE, color)
    cheek = np.hypot(np.abs(s.x) - 0.088, s.z - 0.102)
    color = mix(color, (0.86, 0.30, 0.30), 0.75 * step(0.016, 0.009, cheek) * ahead)
    mouth, down = grin(s.x, s.z - 0.112, 0.070, 0.022, 0.050)
    inside_mouth = ahead & (mouth > 0)
    gap = np.abs((s.x / 0.0125) % 1 - 0.5) > 0.44
    color[inside_mouth] = (0.20, 0.012, 0.02)
    teeth = inside_mouth & (down < 0.0125)
    color[teeth] = np.where(gap[teeth, None], (0.25, 0.14, 0.10), (0.80, 0.78, 0.72))
    return color, rough, metal, height + 0.0010 * teeth * ~gap


SCREEN = rounded([(-0.084, 0.216), (-0.064, 0.290), (0.064, 0.290), (0.084, 0.216)], 0.016)
BACK_PANE = rounded([(-0.060, 0.230), (-0.050, 0.285), (0.050, 0.285), (0.060, 0.230)], 0.014)
SIDE = {1: rounded([(-0.112, 0.222), (-0.100, 0.282), (0.018, 0.282), (0.030, 0.222)], 0.014),      # a window on each side, where its clown leans out
        -1: rounded([(-0.065, 0.222), (-0.060, 0.282), (0.045, 0.282), (0.078, 0.222)], 0.014)}


def big_top(s):
    """The cabin: striped like a circus tent from the hatch down, with windows in yellow frames."""
    color, rough, metal, height = s.coat(CREAM, 0.20)
    a = np.arctan2(s.x / 0.10, (s.y - ROOF_HATCH.y) / 0.13) / math.tau * 14
    color = mix(color, RED, step(0.235, 0.265, np.abs(a % 1 - 0.5)))
    color = mix(color, YELLOW, line(np.abs(s.z - 0.2145), 0.0030))
    deep = np.full(s.n, -1.0)
    front, back = s.facing[:, 1] > 0.45, s.facing[:, 1] < -0.45
    for here, outline in ((front, SCREEN), (back, BACK_PANE)):
        deep[here] = inside(np.column_stack([s.x, s.z])[here], outline)
    frame, pane = step(-0.0055, -0.0048, deep), step(-0.0002, 0.0004, deep)
    for way, outline in SIDE.items():
        here = (s.x * way > 0) & ~front & ~back
        frame[here] = step(-0.0055, -0.0048, inside(np.column_stack([s.y, s.z])[here], outline))
    sky = mix((0.05, 0.13, 0.19), (0.20, 0.44, 0.56), step(0.21, 0.30, s.z + 0.05 * (rough_noise(s.at, 9, 2, 3) - 0.5)))
    color = mix(mix(color, YELLOW, frame), sky, pane)
    return color, mix(rough, 0.04, pane), metal, height + 0.0012 * frame - 0.0012 * pane


def leather(s):
    """The shoes: red, with a cream toe cap and a thick yellow sole."""
    color, rough, metal, height = s.coat(RED, 0.16)
    toe = 0.302 + 0.9 * (np.abs(np.abs(s.x) - OUT)) ** 1.5
    color = mix(color, CREAM, step(toe - 0.0004, toe + 0.0004, s.y))
    stitch = np.minimum(np.abs(s.y - toe - 0.0050), np.abs(s.y - toe + 0.0050))
    height -= 0.0010 * line(np.abs(s.y - toe), 0.0009)
    color *= (1 - 0.45 * line(stitch, 0.0006) * (np.sin(s.x * 1700) > -0.2))[:, None]
    sole = 0.064 - 0.10 * step(0.24, 0.34, s.y) * 0.12
    color = mix(color, YELLOW, step(sole + 0.0004, sole - 0.0004, s.z))
    return color, rough, metal, height - 0.0016 * line(np.abs(s.z - sole), 0.0010) - 0.0008 * (s.z < sole) * (np.sin(s.y * 900) > 0.4)


def dotted(ground, spot, size, rough=0.20, back=None):
    """A material with polka dots, in rows that are staggered."""
    def cloth(s):
        color, r, metal, height = s.coat(ground, rough)
        a = np.abs(s.facing)
        flat = np.where((a[:, 0] > np.maximum(a[:, 1], a[:, 2]))[:, None], s.at[:, [1, 2]], np.where((a[:, 2] > a[:, 1])[:, None], s.at[:, [0, 1]], s.at[:, [0, 2]]))
        row = np.floor(flat[:, 1] / size)
        x = (flat[:, 0] / size + 0.5 * (row % 2)) % 1 - 0.5
        return mix(color, spot, step(0.32, 0.28, np.hypot(x, (flat[:, 1] / size) % 1 - 0.5))), r, metal, height
    return cloth


def plain(color, rough=0.20, metal=0.0):
    def shell(s):
        return s.coat(color, rough, metal)
    return shell


dark, chrome, brass = plain((0.030, 0.027, 0.032), 0.7), plain((0.80, 0.80, 0.82), 0.16, 1.0), plain((0.86, 0.60, 0.22), 0.20, 1.0)
red, yellow, purple, cream, nose_red = plain(RED), plain(YELLOW), plain(PURPLE), plain(CREAM, 0.3), plain((0.82, 0.02, 0.02), 0.07)
glove = plain((0.72, 0.71, 0.69), 0.5)
guard, bow = dotted(TEAL, YELLOW, 0.030), dotted(PURPLE, YELLOW, 0.017, 0.4)


def lens(s):
    """The car's eyes are its headlamps, looking a little inwards."""
    far = np.hypot(np.abs(s.x) - LAMP[0] + 0.003, s.z - LAMP[1] + 0.001)
    color, rough, metal, height = s.coat((0.82, 0.80, 0.70), 0.05)
    color *= (0.95 + 0.05 * np.sin(s.x * 1800))[:, None]
    color = mix(color, (0.10, 0.45, 0.70), step(0.0105, 0.0099, far))
    return mix(color, (0.012, 0.012, 0.016), step(0.0062, 0.0056, far)), rough, metal, height


def bell(s):
    """Inside the horns: brass, and black further in."""
    color, rough, metal, height = s.coat((0.52, 0.33, 0.10), 0.35, 1.0)
    deep = step(-0.352, -0.342, s.y)
    return mix(color, (0.012, 0.010, 0.010), deep), rough + 0.4 * deep, metal - deep, height


def tail_lamp(s):
    wave = np.sin(np.hypot(np.abs(s.x) - OUT, s.z - 0.125) * 2600)
    return np.array((0.80, 0.03, 0.03)) * (0.9 + 0.1 * wave)[:, None], 0.12, 0, 0.0003 * wave


def plate(s):
    word = step(0.0026, 0.0020, lettering(np.column_stack([s.x, s.z]), "HA HA", (0, 0.113), 0.0165, 0.5, 0.40))
    return mix(YELLOW, (0.30, 0.01, 0.06), word), 0.3, 0, 0.0004 * word


def tyre(s):
    """Dark purple rubber with a yellow line, and blocks round the tread."""
    r, turn = np.hypot(s.y, s.z), np.arctan2(s.z, s.y)
    color, rough, metal, height = s.coat((0.070, 0.040, 0.095), 0.75)
    wall = np.abs(s.facing[:, 0]) > 0.6
    groove = step(0.20, 0.12, np.abs((turn * 20 / math.tau + np.sign(s.x) * 0.25) % 1 - 0.5)) * (r > R * 0.90) * (np.abs(s.x) > 0.003)
    color = mix(color, YELLOW, line(np.abs(r - R * 0.78), 0.0024) * wall)
    return color * (1 - 0.5 * groove)[:, None], rough, metal, height - 0.0026 * groove


def lollipop(s):
    """Swirled like a lollipop."""
    r, turn = np.hypot(s.y, s.z) / R, np.arctan2(s.z, s.y)
    swirl = np.abs((turn / math.tau * 5 + r * 1.5) % 1 - 0.5)
    return mix(CREAM, RED, step(0.235, 0.265, swirl)), 0.12, 0, 0.0006 * step(0.22, 0.28, swirl)


for mat in (tyre, dark):      # first, because the odd texel on the edge of a patch gets an earlier material than its own
    slot(mat)

# --- body ---
body = loft("y", [(-0.322, 0.040, 0.098, 0.140, 2.2), (-0.312, 0.072, 0.075, 0.172, 2.3), (-0.280, 0.105, 0.055, 0.204, 2.5), (-0.200, 0.130, 0.046, 0.220, 2.7),
                  (0.050, 0.136, 0.044, 0.222, 2.8), (0.160, 0.130, 0.044, 0.216, 2.7), (0.260, 0.118, 0.046, 0.200, 2.5), (0.310, 0.096, 0.055, 0.181, 2.3),
                  (0.336, 0.062, 0.074, 0.158, 2.2), (0.346, 0.030, 0.096, 0.136, 2.0)], paint, 30, 52)
for y in (REAR, FRONT):
    cut(body, *both(wheel_arch(0.100, y, R, 0.066, dark)))
cut(body, move(upright([(0, 0), (0, 0.046), (0.2, 0.046), (0.2, 0)], dark, 40), BACK_HATCH - Vector((0, 0, 0.035))))
shape = bmesh.new()
shape.from_mesh(body.data)
surface = BVHTree.FromBMesh(shape)


def skin_at(x, z):
    """The front of the body at a spot seen from ahead."""
    return surface.ray_cast(Vector((x, 1, z)), Vector((0, -1, 0)))[0].y


join("Body", body)
cabin = loft("z", [(0.185, 0.104, -0.158, 0.128, 2.8), (0.215, 0.104, -0.155, 0.120, 2.8), (0.265, 0.098, -0.143, 0.092, 2.6), (0.298, 0.082, -0.120, 0.058, 2.4),
                   (0.316, 0.058, -0.088, 0.024, 2.2), (0.3235, 0.022, -0.050, -0.012, 2.0)], big_top, 14, 48)
for way, outline in SIDE.items():
    cut(cabin, prism(outline, "x", *sorted((0.050 * way, 0.2 * way)), dark))
join("Cabin", cabin)


def ring(at, radius, thick, mat, around=32):
    """A padded ring round a hatch."""
    return move(lathe([(thick * math.sin(a) * 0.8, radius + thick * math.cos(a)) for a in np.linspace(0, math.tau, 7, endpoint=False)], mat, around, "Z", closed=True), at)


join("Hatches", ring(ROOF_HATCH - Vector((0, 0, 0.003)), 0.046, 0.0085, yellow), ring(BACK_HATCH - Vector((0, 0, 0.001)), 0.049, 0.0085, yellow))

# --- shoes ---
shoe = move(loft("y", [(0.108, 0.018, 0.078, 0.128, 2.3), (0.122, 0.034, 0.054, 0.152, 2.6), (0.160, 0.040, 0.050, 0.166, 2.6), (0.215, 0.041, 0.048, 0.160, 2.5), (0.262, 0.041, 0.044, 0.136, 2.4),
                       (0.310, 0.044, 0.038, 0.126, 2.3), (0.350, 0.038, 0.040, 0.117, 2.2), (0.372, 0.021, 0.050, 0.096, 2.1), (0.379, 0.006, 0.064, 0.080, 2.0)], leather, 20, 26), (OUT, 0, 0))
cut(shoe, wheel_arch(0.112, FRONT, R, 0.065, dark))
laces = []
for y, z in ((0.222, 0.1595), (0.243, 0.1485), (0.264, 0.1375)):
    laces.append(tube([(OUT - 0.026, y, z - 0.011, 0.0026), (OUT, y + 0.002, z + 0.001, 0.0030), (OUT + 0.026, y, z - 0.011, 0.0026)], cream, 6, 6))
knot = Vector((OUT, 0.205, 0.1665))
for way in (1, -1):
    laces.append(tube([(*knot, 0.0026), (*(knot + Vector((0.015 * way, -0.006, 0.013))), 0.0030), (*(knot + Vector((0.030 * way, 0.002, 0.008))), 0.0032), (*(knot + Vector((0.016 * way, 0.008, 0.001))), 0.0028), (*knot, 0.0026)], cream, 6, 12))
laces.append(ball(knot, 0.0052, cream, around=10))
shoe = join("ShoeR", shoe, laces)
join("ShoeL", copy(shoe, True))

guards = move(loft("y", [(-0.288, 0.012, 0.085, 0.125, 2.2), (-0.278, 0.030, 0.064, 0.146, 2.5), (-0.235, 0.039, 0.054, 0.166, 2.6), (-0.175, 0.040, 0.054, 0.168, 2.6), (-0.115, 0.032, 0.056, 0.140, 2.5), (-0.098, 0.012, 0.070, 0.105, 2.2)], guard, 13, 26), (OUT, 0, 0))
cut(guards, wheel_arch(0.112, REAR, R, 0.065, dark))
lights = [move(lathe([(-0.290, 0), (-0.289, 0.0080), (-0.285, 0.0135), (-0.276, 0.0155), (-0.270, 0)], tail_lamp, 24, "Y"), (OUT, 0, 0.125)), move(lathe([(-0.283, 0.0150), (-0.286, 0.0175), (-0.281, 0.0195), (-0.270, 0.0185), (-0.270, 0.0150)], chrome, 24, "Y", closed=True), (OUT, 0, 0.125))]
guards = join("GuardR", guards, lights)
join("GuardL", copy(guards, True))

# --- its face ---
eyes = []
for way in (1, -1):
    y = skin_at(LAMP[0] * way, LAMP[1]) - 0.004
    eyes += [move(lathe([(-0.016, 0.0200), (0.006, 0.0215), (0.0095, 0.0200), (0.0070, 0.0172), (-0.016, 0.0172)], chrome, 32, "Y", closed=True), (LAMP[0] * way, y, LAMP[1])),
             move(lathe([(-0.010, 0.0176), (0.004, 0.0174), (0.0100, 0.0130), (0.0128, 0.0070), (0.0136, 0)], lens, 32, "Y"), (LAMP[0] * way, y, LAMP[1]))]
lips = []
bend = np.linspace(-1, 1, 15)
for up in (True, False):
    row = [(0.070 * t, 0.112 - (0.022 * (1 - t * t) if up else 0.050 * math.sqrt(max(0, 1 - t * t)))) for t in (np.sin(bend * math.pi / 2))]
    lips.append(tube([(x, skin_at(x, z) + 0.0005, z, 0.0036 + 0.0022 * (1 - abs(x) / 0.070)) for x, z in row], red, 8, 20))
lips += [ball((0.071 * way, skin_at(0.071 * way, 0.113) + 0.001, 0.113), 0.0058, red, around=12) for way in (1, -1)]
join("Face", eyes, lips)
join("Nose", ball((0, 0.350, 0.131), 0.0270, nose_red, around=28))

tie = []
for way in (1, -1):
    wing = prism(rounded([(0.004, -0.007), (0.004, 0.007), (0.050, 0.019), (0.057, 0.0), (0.050, -0.019)], 0.006), "y", -0.010, 0.010, bow, 0.006, 1)
    tie.append(move(wing, (0, 0.338, 0.046), (0, 0 if way > 0 else 180, 0)))
tie.append(ball((0, 0.340, 0.046), 0.0115, yellow, (1, 1.1, 1.05), 16))
join("BowTie", tie, box((-0.012, 0.28, 0.046), (0.012, 0.335, 0.056), dark, 0.002))

# --- the back: confetti comes out of the horns ---
horns = []
for way in (1, -1):
    horns.append(tube([(0.052 * way, -0.250, 0.060, 0.0085), (0.054 * way, -0.305, 0.060, 0.0088), (0.056 * way, -0.330, 0.063, 0.0110), (0.058 * way, -0.348, 0.066, 0.0165), (0.060 * way, -0.360, 0.069, 0.0270)], brass, 22, 12, bell, 0.10))
join("Horns", horns)
join("Back", box((-0.040, -0.331, 0.0985), (0.040, -0.318, 0.1275), plate, 0.002), *[ball((x, -0.3312, 0.113), 0.0020, chrome, around=8) for x in (-0.0365, 0.0365)])
join("Under", box((-0.098, -0.290, 0.028), (0.098, 0.290, 0.058), dark, 0.004), both(box((0.112, -0.122, 0.046), (0.160, 0.108, 0.060), yellow, 0.006)),
     *[tube([(-0.13, y, R, 0.008), (0, y, R, 0.008), (0.13, y, R, 0.008)], dark, 10, 3) for y in (REAR, FRONT)])

# --- clowns ---
# Each is modelled with the middle of its head at 0 and its face towards +Y, in heads: 1 is half a head wide. Its head is a part
# of its own, to wobble about its neck, and its shoulders and arms stay with the others' in "Clowns"
HEAD = 0.0400
NECK = Vector((0, 0, -1.05))
dice = np.random.default_rng(5)
still = []


def clown(name, at, yaw, lean, wig, makeup, suit, mouth="grin", bald=False, wink=False):
    """Returns the head's own objects, still to be joined, and the matrix they're in."""
    place = Matrix.Translation(at) @ Matrix.Rotation(math.radians(yaw), 4, "Z") @ Matrix.Rotation(math.radians(lean[0]), 4, "X") @ Matrix.Rotation(math.radians(lean[1]), 4, "Y") @ Matrix.Scale(HEAD, 4)
    back = np.array(place.inverted())

    def mine(s):
        return (s.at @ back[:3, :3].T + back[:3, 3]).T

    def face(s):
        x, y, z = mine(s)
        color, rough, metal, height = s.coat((0.75, 0.685, 0.63), 0.42)
        ahead = y > 0
        color = mix(color, (0.86, 0.36, 0.34), 0.8 * step(0.23, 0.12, np.hypot(np.abs(x) - 0.60, z + 0.16)) * ahead)
        star = np.abs(np.abs(x) - 0.35) / 0.27 + np.abs(z - 0.24) / 0.58
        color = mix(color, makeup, step(1.03, 0.97, star) * ahead)
        brow = np.hypot(np.abs(x) - 0.36, z - 0.50)
        color = mix(color, INK, step(0.045, 0.030, np.abs(brow - 0.26)) * (z > 0.66) * ahead)
        if wink:
            shut = np.hypot(x - 0.35, z - 0.14)
            color = mix(color, INK, step(0.050, 0.035, np.abs(shut - 0.19)) * (z > 0.17) * ahead)
        if mouth == "grin":
            deep, down = grin(x, z + 0.24, 0.62, 0.16, 0.56)
        else:
            deep = 0.25 * (1 - np.hypot(x / 0.27, (z + 0.56) / 0.25))
            down = np.full(s.n, 1.0)
        deep = np.where(ahead, deep, -1)
        color = mix(color, (0.74, 0.03, 0.04), step(-0.125, -0.105, deep))
        hole = step(-0.01, 0.01, deep)
        gullet = mix((0.13, 0.008, 0.012), (0.80, 0.22, 0.24), step(0.19, 0.14, np.hypot(x / 1.5, z + 0.80)))
        gullet = mix(gullet, (0.80, 0.78, 0.73), step(0.135, 0.115, down) * (np.abs((x / 0.17) % 1 - 0.5) < 0.455))
        return mix(color, gullet, hole), rough - 0.15 * hole, metal, height + 0.0010 * step(-0.125, -0.06, deep) - 0.0016 * hole

    def eye(s):
        x, y, z = mine(s)
        far = np.hypot(np.abs(x) - 0.335, z - 0.215)
        color, rough, metal, height = s.coat((0.82, 0.81, 0.79), 0.06)
        color = mix(color, (0.08, 0.36, 0.66), step(0.120, 0.108, far))
        return mix(color, (0.01, 0.01, 0.014), step(0.070, 0.060, far)), rough, metal, height

    def curls(s):
        x, y, z = mine(s)
        p = np.column_stack([x, y, z])
        n = rough_noise(p, 2.4, 2, 7)
        strand = np.sin(28 * n + 9 * rough_noise(p, 5.0, 2, 3))
        color = mix(np.array(wig) * 0.42, wig, step(0.2, 0.85, s.open)) * (0.90 + 0.12 * strand)[:, None]
        return color, 0.62, 0, 0.0009 * strand

    def put(*obs):
        for ob in obs:
            ob.data.transform(place)
        return list(obs)

    parts = put(ball((0, 0, 0), 1, face, (0.90, 0.88, 1.06), 28), ball((0, 0.93, -0.03), 0.235, nose_red, around=14),
                *[ball((0.335 * way, 0.70, 0.22), 0.205, eye, (1, 1, 1.15), 14) for way in ((-1,) if wink else (1, -1))])
    # The wig is one skin over a crowd of balls, as seen from the middle of the head
    lumps = []
    for _ in range(6000):
        d = Vector(dice.normal(0, 1, 3)).normalized()
        covered = d.z > -0.55 and not (d.y > 0.18 and d.z < 0.78) and d.y < 0.55
        if covered and (not bald or (abs(d.x) > 0.62 and d.z < 0.45)) and all((d - o).length > (0.26 if bald else 0.33) for o, _ in lumps):
            lumps.append((d, dice.uniform(0.27, 0.36)))
    balls = np.array([d * (1.13 if bald else 1.02) for d, _ in lumps])
    sizes = np.array([r for _, r in lumps])
    hair = ball((0, 0, 0), 1, curls, around=44)
    way = np.array([v.co for v in hair.data.vertices])
    along = way @ balls.T
    hit = along ** 2 - (balls ** 2).sum(1) + sizes ** 2
    far = np.where((hit > 0) & (along > 0), along + np.sqrt(np.maximum(hit, 0)), 0.78).max(axis=1)
    behind = (way[:, 2] > -0.45) & (way[:, 1] < 0) & (not bald)
    far = np.where(behind, np.maximum(far, 1.10), far)      # no bald spots between the curls
    hair.data.vertices.foreach_set("co", (way * far[:, None]).ravel())
    bm = bmesh.new()
    bm.from_mesh(hair.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if all(far[v.index] < 0.9 for v in f.verts)], context="FACES")
    bm.to_mesh(hair.data)
    bm.free()
    parts += put(hair)

    # A pleated ruff that hides the neck, and the shoulders under it
    ruff = upright([(-0.16, 0.60), (-0.08, 1.04), (0.02, 1.02), (0.07, 0.75)], cream, 48, True)
    for v in ruff.data.vertices:
        a, r = math.atan2(v.co.y, v.co.x), math.hypot(v.co.x, v.co.y)
        v.co.z += 0.15 * math.sin(a * 12) * max(0, r - 0.3)
    stood = Matrix.Translation(Vector(at) - Vector((0, 0, 1.06 * HEAD))) @ Matrix.Rotation(math.radians(yaw), 4, "Z") @ Matrix.Scale(HEAD, 4)
    ruff.data.transform(stood)
    if at[0]:       # leaning out of a window
        x, y, z = at
        side = math.copysign(1, x)
        chest = tube([(0.050 * side, y, 0.240, 0.026), (0.088 * side, y, 0.246, 0.030), (x - 0.010 * side, y, z - 1.35 * HEAD, 0.024), (x - 0.002 * side, y, z - 1.05 * HEAD, 0.016)], suit, 18, 9)
    else:
        chest = ball((0, 0, -0.72), 1, suit, (1.02, 0.72, 0.85), 18)
        chest.data.transform(stood)
    still.extend([ruff, chest])
    print(name, "wobbles about", tuple(round(c, 4) for c in place @ NECK))
    return parts, place


def arm(path, suit, palm_up, size=1.0):
    """A sleeve to a white glove with its fingers spread. palm_up is which way the fingers point."""
    path = [Vector(p) for p in path]
    still.append(tube([(*p, 0.0125 - 0.0015 * i) for i, p in enumerate(path)], suit, 10, 7))
    up = Vector(palm_up).normalized()
    across = up.orthogonal().normalized() if abs(up.z) < 0.5 else Vector((1, 0, 0)).cross(up).cross(up).normalized()
    m = Matrix.Translation(path[-1]) @ Matrix((across, up.cross(across), up)).transposed().to_4x4() @ Matrix.Scale(size, 4)
    hand = [lathe([(-0.004, 0), (-0.003, 0.0125), (0.000, 0.0145), (0.003, 0.0125), (0.004, 0)], yellow, 12, "Z"), ball((0, 0, 0.0135), 0.0130, glove, (1, 0.62, 1), 10)]
    for angle, far in ((-32, 0.0285), (-4, 0.0320), (26, 0.0295), (72, 0.0190)):
        hand.append(move(ball((0, 0, 0), 0.0058, glove, (1, 1, 1.9), 8), (math.sin(math.radians(angle)) * far, 0, 0.008 + math.cos(math.radians(angle)) * far), (0, angle, 0)))
    for ob in hand:
        ob.data.transform(m)
        still.append(ob)


spots, stripes, squares, checks = dotted(YELLOW, RED, 0.017, 0.6), dotted(BLUE, CREAM, 0.014, 0.6), dotted(RED, CREAM, 0.016, 0.6), dotted(TEAL, YELLOW, 0.015, 0.6)


def cone_hat(s):
    x, y, z = s.at.T
    return mix(PURPLE, YELLOW, step(0.22, 0.28, np.abs((s.along * 5 + 0) % 1 - 0.5))), 0.35, 0, 0


# Through the roof, arms in the air
top, place = clown("ClownTop", (0, -0.030, 0.3930), 0, (4, -5), (0.90, 0.27, 0.02), TEAL, spots)
hat = tube([(0, 0, 0.98, 0.50), (0, 0, 1.40, 0.325), (0, 0, 2.05, 0.055)], cone_hat, 24, 6)
far = np.array([(v.co.z - 0.98) / 1.07 for v in hat.data.vertices])
hat.data.attributes["along"].data.foreach_set("value", far)
hat = [hat, ball((0, 0, 2.10), 0.17, nose_red, around=14)]
for ob in hat:
    ob.data.transform(place @ Matrix.Rotation(math.radians(-8), 4, "X"))
join("ClownTop", top, hat)
arm([(0.030, -0.030, 0.336), (0.066, -0.028, 0.348), (0.090, -0.030, 0.388)], spots, (0.35, 0, 1))
arm([(-0.030, -0.030, 0.336), (-0.066, -0.026, 0.352), (-0.084, -0.016, 0.394)], spots, (-0.25, 0.1, 1))

# In the boot, looking back at whoever is behind
back, place = clown("ClownBack", (0, -0.240, 0.2860), 180, (3, 6), (0.13, 0.42, 0.90), YELLOW, squares, bald=True)
bowler = [upright([(0.90, 0), (0.90, 0.62), (0.94, 0.68), (0.99, 0.62), (1.00, 0.42), (1.22, 0.40), (1.38, 0.28), (1.44, 0)], plain((0.05, 0.36, 0.12), 0.5), 32),
          upright([(1.00, 0.40), (1.00, 0.435), (1.10, 0.430), (1.10, 0.39)], red, 32, True)]
bowler += [ball((0.22 + 0.10 * math.cos(a), 0.42, 1.14 + 0.10 * math.sin(a)), 0.075, yellow, (1, 0.6, 1), 10) for a in np.linspace(0, math.tau, 5, endpoint=False)] + [ball((0.22, 0.47, 1.14), 0.065, nose_red, around=10)]
for ob in bowler:
    ob.data.transform(place @ Matrix.Rotation(math.radians(10), 4, "Y"))
join("ClownBack", back, bowler)
arm([(0.034, -0.240, 0.228), (0.070, -0.246, 0.236), (0.096, -0.252, 0.272)], squares, (0.45, -0.05, 1))
arm([(-0.034, -0.240, 0.228), (-0.070, -0.246, 0.236), (-0.096, -0.252, 0.272)], squares, (-0.45, -0.05, 1))

# Out of the windows: one looks ahead, the other back
join("ClownLeft", clown("ClownLeft", (-0.126, 0.012, 0.2960), 22, (-4, -8), (0.20, 0.62, 0.10), RED, stripes, mouth="o")[0])
join("ClownRight", clown("ClownRight", (0.126, -0.044, 0.2960), -152, (-2, -8), (0.52, 0.13, 0.72), TEAL, checks, wink=True)[0])
arm([(-0.110, 0.030, 0.244), (-0.140, 0.060, 0.236), (-0.150, 0.092, 0.252)], stripes, (-0.05, 0.55, 1), 0.95)
arm([(0.110, -0.062, 0.244), (0.140, -0.096, 0.236), (0.150, -0.128, 0.252)], checks, (0.05, -0.55, 1), 0.95)
join("Clowns", still)


# --- wheels ---
def wheel():
    h, rim = 0.0225, R * 0.66
    rubber = lathe([(-h * 0.8, rim), (-h, rim * 1.08), (-h, R * 0.88), (-h * 0.82, R * 0.97), (-h * 0.5, R), (h * 0.5, R), (h * 0.82, R * 0.97), (h, R * 0.88), (h, rim * 1.08), (h * 0.8, rim)], tyre, 48, closed=True)
    dish = lathe([(-h * 0.8, 0), (-h * 0.8, rim), (h * 0.80, rim), (h * 0.92, rim * 0.90), (h * 1.02, rim * 0.60), (h * 1.08, 0)], lollipop, 40)
    return join("Wheel", rubber, dish, ball((h * 1.05, 0, 0), 0.0085, yellow, (0.8, 1, 1), 12))


LOOSE = ["ClownTop", "ClownBack", "ClownLeft", "ClownRight"]
finish("clown_car", [(wheel(), (OUT, REAR, R), (OUT, FRONT, R))], {**{name: 1.7 for name in LOOSE}, "Under": 0.4, "Body": 1.1}, LOOSE)
