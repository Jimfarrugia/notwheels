"""Models the Ice Cream Van: white over pink, with a striped awning and a giant cone lying along its roof.
Run: blender -b --factory-startup -P blender/ice_cream_van.py     (about a minute, on the processor)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from car_kit import *
from mathutils.bvhtree import BVHTree

REAR, FRONT, R = -0.182, 0.226, 0.056       # axles and wheels
HALF, TAIL, ROOF = 0.145, -0.333, 0.295
BAND = 0.160                                # pink up to here
PINK, WHITE = (0.87, 0.36, 0.58), (0.80, 0.79, 0.77)    # in the sun anything lighter glares, and the lettering is lost
# The cone lies with its tip to the rear, raised so that its underside is level. Both turn in the game: see SpinningCone in scripts/speed_effect.gd
TIP, TILT = Vector((0, -0.302, 0.330)), 17
LONG, WIDE = 0.258, 0.066                   # the cone alone
HORN = Vector((0, 0.158, 0.344))            # the loudspeaker, over its post
LAID = Matrix.Translation(TIP) @ Matrix.Rotation(math.radians(TILT), 4, "X")


# --- paint ---
DOOR = rounded([(0.000, 0.060), (0.000, 0.272), (0.138, 0.272), (0.138, 0.060)], 0.010)
PANES = [rounded([(y, low), (y, high), (y + 0.050, high), (y + 0.050, low)], 0.009) for y in (0.011, 0.077) for low, high in ((0.076, 0.168), (0.184, 0.260))]
HATCH = rounded([(-0.290, 0.180), (-0.290, 0.246), (-0.030, 0.246), (-0.030, 0.180)], 0.010)
QUARTER = rounded([(0.152, 0.180), (0.152, 0.256), (0.181, 0.256), (0.207, 0.180)], 0.008)
SCREEN = rounded([(-0.124, -0.046), (-0.116, 0.046), (0.116, 0.046), (0.124, -0.046)], 0.012)
BACK_DOOR = rounded([(-0.085, 0.100), (-0.085, 0.276), (0.085, 0.276), (0.085, 0.100)], 0.010)
BACK_PANE = rounded([(-0.066, 0.196), (-0.066, 0.262), (0.066, 0.262), (0.066, 0.196)], 0.010)
WINDSCREEN = Matrix.Translation((0, 0.2085, 0.233)) @ Matrix.Rotation(math.radians(19), 4, "X")


def rim(height, color, rough, deep, wide=0.0036):
    """A black rubber seal round a window, standing a little proud."""
    seal = step(-wide - 0.0004, -wide + 0.0003, deep)
    return mix(color, (0.045, 0.042, 0.048), seal), rough + (0.6 - rough) * seal, height + 0.0012 * seal * step(0.0, -0.0012, deep)


def paint(s):
    """Shiny toy enamel: white above, pink below, with the lettering printed on."""
    color, rough, metal, height = s.coat(WHITE, 0.20)
    side, back, ahead = np.abs(s.facing[:, 0]) > 0.7, s.facing[:, 1] < -0.7, s.facing[:, 1] > 0.3
    edge = BAND - 0.006 * step(0.23, 0.30, s.y)     # under the edge of the bonnet
    color = mix(color, PINK, step(0.0004, -0.0004, s.z - edge))
    line = np.abs(s.z - edge - 0.0055) < 0.0011      # a thin stripe over it
    color[line & (side | back)] = PINK
    page = np.column_stack([s.y, s.z])
    rear = np.column_stack([s.x, s.z])

    gap = np.full(s.n, 1.0)
    fold = np.abs(s.y - 0.069) + (s.z < 0.060) + (s.z > 0.272)
    gap[side] = np.minimum(distance(page[side], DOOR, True)[0], fold[side])
    gap[back] = distance(rear[back], BACK_DOOR, True)[0]
    color = mix(color, (0.10, 0.055, 0.075), step(0.0014, 0.0006, gap))
    height -= 0.0016 * step(0.0022, 0.0004, gap)

    words = np.full(s.n, 1.0)
    for facing in (1, -1):
        here = side & (s.facing[:, 0] * facing > 0) & (s.y < 0) & (s.z < 0.17)
        if here.any():
            words[here] = lettering(np.column_stack([s.y[here] * facing, s.z[here]]), "ICE CREAM", (-0.160 * facing, 0.1365), 0.0255, 0, 0.38)
    words[back] = 0.0006 + lettering(rear[back], "ICE CREAM", (0, 0.131), 0.0190, 0, 0.36)
    ink = step(0.0035, 0.0029, words)
    color = mix(color, (0.66, 0.13, 0.36), step(0.0053, 0.0047, words))     # an outline, or the sun drowns the letters on Low
    color = mix(color, (0.90, 0.89, 0.88), ink)
    height += 0.0003 * ink

    for outline in PANES + [HATCH, QUARTER]:
        color[side], rough[side], height[side] = rim(height[side], color[side], rough[side], inside(page[side], outline))
    color[back], rough[back], height[back] = rim(height[back], color[back], rough[back], inside(rear[back], BACK_PANE))
    if ahead.any():
        turned = np.array(WINDSCREEN.inverted())
        flat = s.at[ahead] @ turned[:3, :3].T + turned[:3, 3]
        color[ahead], rough[ahead], height[ahead] = rim(height[ahead], color[ahead], rough[ahead], inside(flat[:, [0, 2]], SCREEN))
    return color, rough, metal, height


def glass(s):
    """Blue tinted plastic, darker lower down as if there were an inside to it, in a black seal."""
    lean = np.abs(s.facing[:, 2])
    flat = (np.abs(s.facing[:, 0]) > 0.8) | (np.abs(s.facing[:, 1]) > 0.8)
    wall = ~flat | (lean > 0.6)
    color, rough, metal, height = s.coat((0.16, 0.36, 0.44), 0.04)
    sky = step(0.05, 0.25, s.z + 0.05 * (rough_noise(s.at, 9, 2, 3) - 0.5))
    color = mix((0.07, 0.19, 0.25), (0.24, 0.50, 0.60), sky)
    color[wall] = (0.045, 0.042, 0.048)
    rough[wall] = 0.6
    return color, rough, metal, height


def white(s):
    return s.coat(WHITE, 0.20)


def pink(s):
    return s.coat(PINK, 0.20)


def grey(s):
    """Bumpers of rough moulded plastic, with ribs."""
    color, rough, metal, height = s.coat((0.20, 0.205, 0.23), 0.55)
    rib = step(0.0011, 0.0004, np.minimum(np.abs(s.z - 0.060), np.abs(s.z - 0.074)))
    return color * (1 - 0.45 * rib)[:, None], rough, metal, height - 0.0012 * rib


def dark(s):
    return s.coat((0.030, 0.027, 0.032), 0.7)


def chrome(s):
    return s.coat((0.80, 0.80, 0.82), 0.16, 1.0)


def amber(s):
    """A ribbed lamp."""
    wave = np.sin(s.x * 1500)
    color, rough, metal, height = s.coat((0.98, 0.50, 0.06), 0.10)
    return color * (0.93 + 0.07 * wave)[:, None], rough, metal, 0.0003 * wave


def tail_lamp(s):
    color, rough, metal, height = s.coat((0.80, 0.03, 0.03), 0.12)
    color[s.z > 0.1225] = (0.98, 0.45, 0.05)
    wave = np.sin(s.z * 2400)
    return color * (0.9 + 0.1 * wave)[:, None], rough, metal, 0.0003 * wave


def plate(s):
    word = step(0.0016, 0.0010, lettering(np.column_stack([s.x, s.z]), "MMM", (0, 0.0665), 0.0125, 0, 0.45))
    return mix((0.72, 0.71, 0.68), (0.62, 0.06, 0.28), word), 0.3, 0, 0.0004 * word


def tyre(s):
    """Chocolate brown, as in Jim's picture."""
    r, turn = np.hypot(s.y, s.z), np.arctan2(s.z, s.y)
    color, rough, metal, height = s.coat((0.195, 0.105, 0.075), 0.75)
    tread = np.abs(s.facing[:, 0]) < 0.6
    lug = step(0.20, 0.12, np.abs((turn * 22 / math.tau + np.sign(s.x) * 0.25) % 1 - 0.5)) * (r > R * 0.90)
    groove = np.maximum(lug * (np.abs(s.x) > 0.0035), step(0.0035, 0.0028, np.abs(s.x))) * (tread | (r > R * 0.93))
    line = step(0.0009, 0.0003, np.abs(r - R * 0.79)) * ~tread
    return color * (1 - 0.5 * groove - 0.3 * line)[:, None], rough, metal, height - 0.0026 * groove - 0.0008 * line


def hub(s):
    """Pink steel with five round holes."""
    r, turn = np.hypot(s.y, s.z) / R, np.arctan2(s.z, s.y)
    hole = step(0.060, 0.048, np.hypot(((turn / math.tau * 5) % 1 - 0.5) * math.tau * 0.42 / 5, r - 0.42))
    color, rough, metal, height = s.coat(PINK, 0.20)
    return mix(color, (0.10, 0.04, 0.06), hole), rough + 0.4 * hole, metal, -0.003 * hole


def on_cone(s):
    """Where texels are as the cone sees them: how far from its tip, how far from its middle line, and the angle round that."""
    back = np.array(LAID.inverted())
    p = s.at @ back[:3, :3].T + back[:3, 3]
    return p[:, 1], np.hypot(p[:, 0], p[:, 2]), np.arctan2(p[:, 2], p[:, 0])


def wafer(s):
    """Pale wafer with a raised pink lattice, as in Jim's picture."""
    far, r, turn = on_cone(s)
    color, rough, metal, height = s.coat((0.86, 0.76, 0.68), 0.45)
    climb = 5.2 * np.log(np.maximum(far, 0) + 0.035)
    lines = np.minimum(*(np.abs((8 * turn / math.tau + way * climb) % 1 - 0.5) for way in (1, -1)))
    bar = step(0.155, 0.085, lines) * (far < LONG - 0.014)
    color *= (0.93 + 0.10 * rough_noise(s.at, 70, 3))[:, None]
    color = mix(color, np.array(PINK) * (0.90, 0.86, 0.90), np.maximum(bar, step(LONG - 0.0135, LONG - 0.0125, far)))
    return color, rough - 0.1 * bar, metal, height + 0.0024 * bar


def soft_serve(s):
    n = rough_noise(s.at, 55, 4, 5)
    color, rough, metal, height = s.coat((0.90, 0.38, 0.57), 0.32)
    color = mix((0.74, 0.20, 0.38), color, step(0.15, 0.75, s.open))      # deeper in the folds
    return color * (0.95 + 0.08 * n)[:, None], rough + 0.12 * n, metal, 0.0011 * n


def chocolate(s):
    """A crumbly flake, folded lengthways."""
    n = rough_noise(s.at, (420, 420, 420), 2, 3)
    color, rough, metal, height = s.coat((0.22, 0.095, 0.045), 0.55)
    return color * (0.65 + 0.7 * n)[:, None], rough, metal, 0.0016 * n


def cherry(s):
    return s.coat((0.72, 0.012, 0.035), 0.07)


def stalk(s):
    return s.coat((0.25, 0.36, 0.08), 0.5)


def candy(color):
    """A material for sprinkles of one colour."""
    def shell(s):
        return s.coat(color, 0.18)
    return shell


CANDY = [candy(c) for c in ((0.05, 0.36, 0.92), (1.0, 0.80, 0.04), (0.10, 0.70, 0.25), (0.98, 0.97, 0.95), (0.95, 0.10, 0.08))]
for mat in (tyre, dark, grey):      # first, because the odd texel on the edge of a patch gets an earlier material than its own
    slot(mat)

# --- body ---
body = prism(rounded([(TAIL, 0.050), (TAIL, ROOF), (0.184, ROOF), (0.229, 0.168), (0.312, 0.155), (0.329, 0.130), (0.329, 0.050)], [0.008, 0.024, 0.020, 0.014, 0.016, 0.014, 0.008]),
             "x", -HALF, HALF, paint, 0.014, 4)
for y in (REAR, FRONT):
    cut(body, *both(wheel_arch(0.098, y, R, 0.0635, dark)))
for outline in PANES + [HATCH, QUARTER]:
    cut(body, *both(prism(outline, "x", HALF - 0.0065, 0.3, glass)))
cut(body, prism(BACK_PANE, "y", -0.5, TAIL + 0.0065, glass))
windscreen = prism(SCREEN, "y", -0.0065, 0.08, glass)
windscreen.data.transform(WINDSCREEN)
cut(body, windscreen)
join("Body", body)

gutter = both(box((HALF - 0.003, TAIL + 0.022, 0.2765), (HALF + 0.0035, 0.176, 0.2815), white, 0.0016))
ledge = both(box((HALF - 0.002, -0.292, 0.1700), (HALF + 0.0110, -0.028, 0.1755), chrome, 0.0018))
handles = both(tube([(HALF - 0.002, 0.0635, 0.166, 0.0017), (HALF + 0.007, 0.0635, 0.170, 0.0017), (HALF + 0.007, 0.0635, 0.190, 0.0017), (HALF - 0.002, 0.0635, 0.194, 0.0017)], chrome, 8, 10))
mirrors = both(box((HALF + 0.012, 0.200, 0.186), (HALF + 0.032, 0.209, 0.232), white, 0.004, 3)) + both(box((HALF + 0.0145, 0.1990, 0.190), (HALF + 0.0295, 0.2005, 0.228), chrome, 0))
mirrors += both(tube([(HALF - 0.004, 0.214, 0.182, 0.0020), (HALF + 0.018, 0.206, 0.196, 0.0020)], dark, 8, 3))
wipers = [tube([(x, 0.2400, 0.1735, 0.0014), (x + 0.030, 0.2290, 0.1960, 0.0012), (x + 0.050, 0.2200, 0.2230, 0.0010)], dark, 6, 6) for x in (-0.092, 0.012)]
join("Trim", gutter, ledge, handles, mirrors, wipers)

# --- awnings ---
STRIPES, LEFT, RIGHT = 7, -0.302, -0.016


def awning(name, mirrored):
    """Striped canvas over a serving window, each stripe ending in a round flap."""
    parts = []
    w = (RIGHT - LEFT) / STRIPES
    for k in range(STRIPES):
        mat, y = (white if k % 2 else pink), LEFT + w * k
        top = bezier((HALF - 0.004, 0.2725), (HALF + 0.014, 0.2715), (HALF + 0.027, 0.262), (HALF + 0.031, 0.247), 7)
        under = [(x - 0.0035, z - 0.0035) for x, z in reversed(top)]
        parts.append(prism(top + under, "y", y + 0.0003, y + w - 0.0003, mat, 0.0008, 1))
        flap = [(y + 0.0003, 0.250)] + [(y + w / 2 - math.cos(a) * (w / 2 - 0.0003), 0.236 - math.sin(a) * 0.015) for a in np.linspace(0, math.pi, 11)] + [(y + w - 0.0003, 0.250)]
        parts.append(prism(flap, "x", HALF + 0.0275, HALF + 0.0318, mat, 0.0012, 2))
    ob = join("Awning", parts)
    return join(name, copy(ob, True) if mirrored else ob)


left = awning("AwningR", False)
join("AwningL", copy(left, True))

# --- ends ---
lamps = both(move(lathe([(-0.004, 0.0215), (0.004, 0.0215), (0.0062, 0.0195), (0.0040, 0.0175), (0.0, 0.0170)], chrome, 36, "Y"), (0.104, 0.329, 0.1120)))
lamps += both(move(lathe([(0.000, 0.0175), (0.0055, 0.0165), (0.0100, 0.0115), (0.0120, 0.0055), (0.0125, 0)], amber, 36, "Y"), (0.104, 0.329, 0.1120)))
grille = [prism(rounded([(-0.066, 0.100), (-0.066, 0.128), (0.066, 0.128), (0.066, 0.100)], 0.012), "y", 0.322, 0.3315, dark, 0.001, 1)]
grille += [box((-0.060, 0.327, z), (0.060, 0.3345, z + 0.0035), chrome, 0.0012) for z in (0.1045, 0.1120, 0.1195)]
join("Front", lamps, grille)


def bumper(near, far, name, *more):
    one = box((-HALF - 0.008, near, 0.044), (HALF + 0.008, far, 0.088), grey, 0.007, 3)
    return join(name, cut(one, *both(wheel_arch(0.09, REAR if near < 0 else FRONT, R, 0.0635, dark))), *more)


bumper(0.270, 0.342, "BumperFront")
number = box((-0.030, TAIL - 0.0155, 0.0560), (0.030, TAIL - 0.0115, 0.0770), plate, 0.0010)
bumper(TAIL - 0.013, -0.225, "BumperRear", number)
lights = both(prism(rounded([(0.108, 0.098), (0.108, 0.134), (0.130, 0.134), (0.130, 0.098)], 0.006), "y", TAIL - 0.005, TAIL + 0.004, tail_lamp, 0.0018))
hinges = [box((-0.0885, TAIL - 0.0035, z - 0.008), (-0.0815, TAIL + 0.003, z + 0.008), chrome, 0.0014) for z in (0.120, 0.235)]
knob = tube([(0.074, TAIL + 0.002, 0.179, 0.0019), (0.074, TAIL - 0.007, 0.179, 0.0019), (0.048, TAIL - 0.007, 0.179, 0.0019), (0.048, TAIL + 0.002, 0.179, 0.0019)], chrome, 8, 12)
join("Back", lights, hinges, knob)
pipe = tube([(-0.100, -0.28, 0.040, 0.0065), (-0.100, TAIL - 0.016, 0.0385, 0.0070)], chrome, 14, 6, dark)
join("Under", box((-0.118, -0.300, 0.026), (0.118, 0.300, 0.056), dark, 0.004), pipe,
     *[tube([(-0.13, y, R, 0.008), (0, y, R, 0.008), (0.13, y, R, 0.008)], dark, 10, 3) for y in (REAR, FRONT)])


# --- cone ---
def wide(far):
    """How far the wafer is from its middle line."""
    return 0.005 + (WIDE - 0.005) * far / LONG


cone = [lathe([(-0.004, 0), (-0.003, 0.003), (0.002, 0.0055)] + [(far, wide(far)) for far in np.linspace(0.014, LONG - 0.014, 8)] +
              [(LONG - 0.0135, WIDE + 0.0012), (LONG - 0.0115, WIDE + 0.0032), (LONG - 0.002, WIDE + 0.0040), (LONG, WIDE + 0.0022), (LONG, WIDE - 0.004), (LONG - 0.004, WIDE - 0.006), (LONG - 0.004, 0)], wafer, 72, "Y")]

DRIPS = [(0.20, 0.014, 0.24), (1.15, 0.034, 0.20), (1.75, 0.012, 0.22), (2.75, 0.022, 0.24), (3.45, 0.009, 0.22), (4.25, 0.040, 0.21), (5.30, 0.020, 0.26)]     # the angle, how far and how wide
collar = lathe([(0, WIDE), (0, WIDE + 0.006), (0.003, WIDE + 0.0100), (0.0075, WIDE + 0.0125), (0.014, WIDE + 0.0165), (0.022, WIDE + 0.0165), (0.030, WIDE + 0.010), (0.036, 0.050), (0.036, 0)], soft_serve, 144, "Y")
for v in collar.data.vertices:
    d, r, a = v.co.y, math.hypot(v.co.x, v.co.z), math.atan2(v.co.z, v.co.x) % math.tau
    run = sum(far * math.exp(-(((a - at + math.pi) % math.tau - math.pi) / spread) ** 4) for at, far, spread in DRIPS)
    if d < 0.010 and r > 0.06:      # the lower edge runs down the wafer
        low = LONG - 0.004 - run
        thick = (0.0015, 0.0062, 0.0088, 0.0105)[min(3, int(d / 0.0025 + 0.5))]
        new = wide(low) + thick + (0.003 if low > LONG - 0.014 else 0)
        d = low + d * (1 + run * 60)
        r = new
    else:
        d += LONG - 0.004
        r *= 1 + 0.018 * math.sin(3 * a + 1)
    v.co = (r * math.cos(a), d, r * math.sin(a))

swirl = [(-0.45, 0.268, 0.026, 0.024), (0, 0.284, 0.046, 0.036), (0.5, 0.296, 0.044, 0.035), (1, 0.322, 0.036, 0.0325), (1.5, 0.342, 0.031, 0.030), (2, 0.366, 0.0225, 0.026),
         (2.5, 0.387, 0.016, 0.0225), (3, 0.409, 0.008, 0.018), (3.4, 0.428, 0.003, 0.0125)]      # turns, how far along, how far out and how thick
turns = np.linspace(-0.45, 3.4, 68)
path = [(out * math.cos(math.tau * t), far, out * math.sin(math.tau * t), thick) for t, (far, out, thick) in zip(turns, smooth(swirl, turns))]
path += [(-0.004, 0.4400, 0.004, 0.0112), (-0.011, 0.4490, 0.010, 0.0092), (-0.0205, 0.4510, 0.017, 0.0070), (-0.0275, 0.4450, 0.021, 0.0045), (-0.0280, 0.4370, 0.021, 0.0022)]
AROUND, STEPS = 20, 150
coil = tube(path, soft_serve, AROUND, STEPS)
spots = np.array([v.co for v in coil.data.vertices]).reshape(-1, AROUND, 3)
middles = spots.mean(axis=1, keepdims=True)
spots = middles + (spots - middles) * (1 + 0.055 * np.cos(5 * math.tau * np.arange(AROUND) / AROUND))[None, :, None]       # the star shape of the nozzle
coil.data.vertices.foreach_set("co", spots.ravel())
for edge in coil.data.edges:        # unwrapped in short lengths, or the turns would land on top of each other in the texture
    a, b = (v // AROUND for v in edge.vertices)
    edge.use_seam = a == b and a % 15 == 0
ice = join("Ice", collar, coil)
shape = bmesh.new()
shape.from_mesh(ice.data)
surface = BVHTree.FromBMesh(shape)


def perch(angle, far):
    """A spot on the ice cream, and which way is out of it."""
    out = Vector((math.cos(angle), 0, math.sin(angle)))
    at, facing, _, _ = surface.ray_cast(out * 0.2 + Vector((0, far, 0)), -out)
    return at, facing if facing.dot(out) > 0 else -facing


def stand(ob, at, up, turn=0.0):
    """Set something modelled upright along z down on a spot."""
    ob.data.transform(Matrix.Translation(at) @ up.to_track_quat("Z", "Y").to_matrix().to_4x4() @ Matrix.Rotation(turn, 4, "Z"))
    return ob


def sprinkle(k, angle, far, turn, size=1.0):
    at, up = perch(angle, far)
    r, half = 0.0054 * size, 0.0095 * size
    dome = [(r * math.sin(a), r * math.cos(a)) for a in np.linspace(0, math.pi / 2, 4)]
    return stand(lathe([(-half - d, w) for d, w in reversed(dome)] + [(half + d, w) for d, w in dome], CANDY[k], 12), at + up * r * 0.45, up, turn)


dice = np.random.default_rng(12)
toppings = []
# Crowded in some places and bare in others, so that the turning shows. Those by the rim stick out past it, as the player sees the cone from behind
for k, (angle, far) in enumerate(((0.05, 0.270), (0.38, 0.272), (1.10, 0.268), (0.30, 0.300), (1.05, 0.296), (1.45, 0.276), (1.75, 0.268), (1.62, 0.300), (2.60, 0.272), (2.95, 0.268), (3.0, 0.298),
                                  (3.3, 0.276), (4.45, 0.272), (4.80, 0.290), (5.55, 0.270), (0.15, 0.332), (1.4, 0.325), (2.6, 0.335), (4.0, 0.330), (5.0, 0.345), (0.9, 0.362), (3.3, 0.372), (5.9, 0.312), (2.0, 0.395), (5.2, 0.392))):
    toppings.append(sprinkle(k * 2 % 5 if k % 3 else k % 5, angle, far, dice.uniform(0, math.pi), 1.35 if far < 0.28 else 1.1))
at, up = perch(2.15, 0.290)
middle = at + up * 0.0095
toppings += [ball(middle, 0.0192, cherry, (1, 1, 0.95), 24)]
toppings += [tube([(*(middle + up * 0.0165), 0.0013), (*(middle + up * 0.0215 + Vector((0.003, 0.005, 0))), 0.0011), (*(middle + up * 0.0235 + Vector((0.006, 0.013, 0))), 0.0014)], stalk, 7, 8)]
at, up = perch(0.72, 0.284)
lean = (Vector((math.cos(0.72), 0, math.sin(0.72))) + Vector((0, 0.18, 0))).normalized()
flake = prism([((0.0122 + 0.0021 * math.cos(7 * a) + 0.0008 * math.cos(3 * a + 1)) * math.cos(a), (0.0112 + 0.0021 * math.cos(7 * a + 1)) * math.sin(a)) for a in np.linspace(0, math.tau, 42, endpoint=False)], "z", -0.030, 0.029, chocolate, 0.0010, 1)
toppings.append(stand(flake, at, lean))
whole = join("Cone", cone, ice, toppings)
whole.data.transform(LAID)

# --- what the cone lies on ---
cradles = []
for far in (0.085, 0.200):
    r = wide(far) + 0.0075
    arc = [(r * math.cos(a), far, r * math.sin(a), 0.0042) for a in np.linspace(math.radians(-165), math.radians(-15), 13)]
    ring = tube(arc, chrome, 10, 22)
    ring.data.transform(LAID)
    foot = LAID @ Vector((0, far, -r))
    cradles += [ring, *(ball(LAID @ Vector(p[:3]), 0.0058, pink, around=12) for p in (arc[0], arc[-1])),
                tube([(0, foot.y, ROOF - 0.004, 0.0078), (0, foot.y, foot.z, 0.0078)], white, 18, 2),
                move(lathe([(-0.0045, 0), (-0.0045, 0.0120), (-0.0025, 0.0150), (0.004, 0.0150), (0.004, 0)], pink, 28, "Z"), (0, foot.y, ROOF))]
post = [tube([(0, HORN.y, ROOF - 0.004, 0.0060), (0, HORN.y, HORN.z - 0.020, 0.0060)], chrome, 16, 2), move(lathe([(-0.0045, 0), (-0.0045, 0.0110), (-0.0025, 0.0135), (0.004, 0.0135), (0.004, 0)], pink, 28, "Z"), (0, HORN.y, ROOF))]
join("Posts", cradles, post)

# --- loudspeaker ---
horn = [lathe([(-0.034, 0), (-0.0335, 0.0110), (-0.031, 0.0135), (-0.020, 0.0135), (-0.0185, 0.0120), (-0.0185, 0)], white, 32, "Y"),
        lathe([(-0.0195, 0), (-0.0195, 0.0095), (-0.004, 0.0110), (0.010, 0.0150), (0.021, 0.0210), (0.029, 0.0285), (0.0300, 0.0275), (0.021, 0.0190), (0.010, 0.0130), (0.002, 0.0100), (0.002, 0)], pink, 40, "Y"),
        lathe([(0.0260, 0.0285), (0.0280, 0.0305), (0.0315, 0.0300), (0.0320, 0.0275), (0.0300, 0.0260)], white, 40, "Y", closed=True),
        lathe([(0, 0), (0, 0.0062), (0.024, 0.0068), (0.0300, 0.0050), (0.0325, 0)], white, 32, "Y"),
        box((-0.007, -0.011, -0.0215), (0.007, 0.007, -0.0085), white, 0.0025)]
speaker = join("Speaker", horn)
move(speaker, HORN)


# --- wheels ---
def wheel():
    h, rim = 0.0215, R * 0.60
    rubber = lathe([(-h * 0.8, rim), (-h, rim * 1.1), (-h, R * 0.88), (-h * 0.82, R * 0.97), (-h * 0.5, R), (0, R), (h * 0.5, R), (h * 0.82, R * 0.97), (h, R * 0.88), (h, rim * 1.1), (h * 0.8, rim)], tyre, 64, closed=True)
    dish = lathe([(-h * 0.8, 0), (-h * 0.8, rim), (h * 0.82, rim * 1.02), (h * 0.95, rim * 0.98), (h * 0.80, rim * 0.90), (h * 0.35, rim * 0.84), (h * 0.55, rim * 0.52), (h * 0.55, 0)], hub, 56)
    cap = lathe([(h * 0.4, rim * 0.36), (h * 0.80, rim * 0.35), (h * 1.02, rim * 0.25), (h * 1.08, 0)], white, 32)
    return join("Wheel", rubber, dish, cap)


print("spins about", tuple(round(c, 4) for c in TIP), "along", tuple(round(c, 4) for c in (LAID.to_3x3() @ Vector((0, 1, 0)))), "horn", tuple(HORN))
finish("ice_cream_van", [(wheel(), (HALF - 0.0190, REAR, R), (HALF - 0.0190, FRONT, R))], {"Body": 1.5, "Cone": 1.3, "Under": 0.4}, ["Cone", "Speaker"])
