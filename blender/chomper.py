"""Models Chomper: a blue shark on monster truck wheels, all teeth.
Run: blender -b --factory-startup -P blender/chomper.py     (about a minute, on the processor)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from car_kit import *

REAR, FRONT, R = -0.175, 0.170, 0.104       # axles and wheels
WIDE = 0.076                                # tyres
HINGE = (0.028, 0.291)                      # of the jaws, back and up
LETTERS["P"] = [LETTERS["R"][0]]


# --- paint ---
EYE = [(0.110, 0.3215), (0.074, 0.3130), (0.076, 0.3035), (0.094, 0.3000), (0.108, 0.3080)]
GILLS = [[(y, 0.330), (y - 0.017, 0.300), (y - 0.002, 0.252)] for y in (-0.030, -0.049, -0.068)]
STICKER = [(-0.098, 0.334), (-0.285, 0.330), (-0.276, 0.281), (-0.092, 0.285)]


def shell(s):
    """Shiny blue plastic, with gills, a sticker and moulded lines."""
    color, rough, metal, height = s.coat((0.075, 0.345, 0.82), 0.20)
    side = np.abs(s.facing[:, 0]) > 0.5
    spot = np.column_stack([s.y, s.z])[side]
    c, rise = color[side], np.zeros(side.sum())
    gill = np.max([step(0.0042, 0.0032, distance(spot, g)[0] / np.interp(distance(spot, g)[1], [0, 0.15, 0.8, 1], [0.35, 1, 1, 0.3])) for g in GILLS], axis=0)
    c = mix(c, (0.015, 0.015, 0.02), gill)
    rise -= 0.003 * gill
    deep = inside(spot, STICKER)
    lower = step(-0.002, 0.002, 0.309 + 0.05 * (spot[:, 0] + 0.19) + 0.004 * np.sin(spot[:, 0] * 160) - spot[:, 1])
    scales = np.abs(np.sin(spot[:, 0] * 260) * np.sin((spot[:, 1] + 0.004 * np.sin(spot[:, 0] * 130)) * 330))
    art = mix(mix((0.05, 0.045, 0.14), (0.20, 0.20, 0.42), scales), np.array((0.66, 0.67, 0.70)) - 0.10 * rough_noise(s.at[side], 70, 3)[:, None], lower)
    word = np.column_stack([(spot[:, 0] + 0.188) * np.sign(s.x[side]), spot[:, 1]])
    ink = lettering(word, "CHOMPER", (0, 0.3075), 0.029, 0.55, 0.26)
    art = mix(art, (0.97, 0.97, 0.98), step(0.0062, 0.0054, ink))
    art = mix(art, (0.80, 0.03, 0.04), step(0.0040, 0.0032, ink))
    on = step(-0.0002, 0.0004, deep)
    c = mix(c, art, on)
    seam = np.abs(spot[:, 0] - (-0.004 + 0.15 * (spot[:, 1] - 0.30))) + (spot[:, 1] < 0.31)        # head from body
    c = mix(c, (0.01, 0.06, 0.20), step(0.0014, 0.0006, seam))
    back = s.facing[:, 1] < -0.7        # slots across the tail, like the gills
    slot = np.max([step(0.0036, 0.0028, distance(np.column_stack([np.abs(s.x), s.z])[back], [(0.030 - 0.004 * k, 0.324 - 0.0125 * k), (0.092 - 0.004 * k, 0.320 - 0.0125 * k)])[0]) for k in range(3)], axis=0)
    color[back] = mix(color[back], (0.015, 0.015, 0.02), slot)
    height[back] = -0.003 * slot
    color[side] = c
    height[side] = rise + 0.0002 * on - 0.001 * step(0.0016, 0.0004, seam)
    return color, rough, metal, height


def head(s):
    """The same blue, with scowling eyes and nostrils."""
    color, rough, metal, height = s.coat((0.075, 0.345, 0.82), 0.20)
    side = (np.abs(s.facing[:, 0]) > 0.35) & (s.z > 0.27)
    spot = np.column_stack([s.y, s.z])[side]
    deep = inside(spot, rounded(EYE, 0.003))
    c = mix(color[side], (0.010, 0.05, 0.16), step(-0.0004, 0.0006, deep))
    ball = np.hypot(spot[:, 0] - 0.0905, spot[:, 1] - 0.3085)
    c = mix(c, (0.30, 0.66, 1.0), step(0.0072, 0.0064, ball) * (deep > 0.0008))
    c = mix(c, (0.01, 0.01, 0.012), step(0.0034, 0.0028, ball) * (deep > 0.0008))
    c = mix(c, (1, 1, 1), step(0.0016, 0.0010, np.hypot(spot[:, 0] - 0.0928, spot[:, 1] - 0.3110)))
    brow = distance(spot, [(0.122, 0.3185), (0.098, 0.3270), (0.062, 0.3180), (0.052, 0.3300)])[0]
    rise = -0.003 * step(-0.001, 0.001, deep) + 0.0035 * step(0.0060, 0.0015, brow)
    wrinkle = distance(spot, [(0.150, 0.2960), (0.110, 0.2890), (0.070, 0.2930)])[0]
    rise -= 0.0022 * step(0.0024, 0.0004, wrinkle)
    c = mix(c, (0.02, 0.16, 0.50), 0.6 * step(0.0020, 0.0004, wrinkle))
    color[side], height[side] = c, rise
    nostril = np.min([np.hypot((np.abs(s.x) - 0.045) * 0.55, s.z - 0.2985 - 0.12 * (np.abs(s.x) - 0.045))], axis=0) + (s.y < 0.24)
    color = mix(color, (0.01, 0.05, 0.16), step(0.0040, 0.0026, nostril))
    height -= 0.002 * step(0.0044, 0.0020, nostril)
    return color, rough, metal, height


def blue(s):
    return s.coat((0.075, 0.345, 0.82), 0.20)


def grey(s):
    return s.coat((0.42, 0.43, 0.455), 0.26)


def belly(s):
    """Grey armour along the bottom, riveted on."""
    color, rough, metal, height = s.coat((0.42, 0.43, 0.455), 0.28)
    far = np.min([np.hypot(s.y - y, s.z - z) for y, z in ((-0.012, 0.2170), (-0.042, 0.2240), (-0.072, 0.2310), (-0.262, 0.2560))], axis=0)
    dome = np.sqrt(np.maximum(0, 1 - (far / 0.0060) ** 2))
    return color * (1 - 0.35 * step(0.0022, 0.0004, np.abs(far - 0.0066)))[:, None], rough, metal, height + 0.0035 * dome


def lamp(s):
    return s.coat((0.74, 0.03, 0.025), 0.10)


def ribs(s):
    """The raw red edge of a fin."""
    wave = np.abs(((s.z + 0.35 * s.y) / 0.0082) % 1 - 0.5) * 2
    color, rough, metal, height = s.coat((0.58, 0.05, 0.05), 0.35)
    return color * (0.55 + 0.5 * wave)[:, None], rough, metal, 0.003 * wave


def gum(s):
    color, rough, metal, height = s.coat((0.66, 0.015, 0.02), 0.12)
    return color * (0.75 + 0.35 * rough_noise(s.at, 45, 3))[:, None], rough, metal, 0.002 * rough_noise(s.at, 60, 2)


def tooth(s):
    return s.coat((0.94, 0.93, 0.89), 0.16)


def glass(s):
    return s.coat((0.020, 0.020, 0.024), 0.05)


def frame(s):
    return s.coat((0.045, 0.045, 0.050), 0.45)


def silver(s):
    return s.coat((0.76, 0.77, 0.79), 0.24, 0.85)


def dark(s):
    return s.coat((0.012, 0.012, 0.014), 0.7)


def tyre(s):
    r = np.hypot(s.y, s.z)
    color, rough, metal, height = s.coat((0.058, 0.058, 0.064), 0.72)
    bands = step(0.0010, 0.0004, np.abs(r - 0.090)) + step(0.0010, 0.0004, np.abs(r - 0.0665))
    worn = step(R * 0.985, R * 0.995, r) * rough_noise(s.at, 60, 3)
    return mix(color, (0.24, 0.22, 0.21), 0.5 * worn), rough, metal, height + 0.0012 * bands * (np.abs(s.facing[:, 0]) > 0.6)


for mat in (tyre, dark, frame):     # first, because the odd texel on the edge of a patch gets an earlier material than its own
    slot(mat)


# --- body ---
def ring(y, *right):
    return [(x, y, z) for x, z in right] + [(-x, y, z) for x, z in reversed(right)]


hull = panels([ring(0.030, (0.108, 0.206), (0.124, 0.222), (0.130, 0.290), (0.122, 0.334), (0.100, 0.343)),
               ring(-0.080, (0.112, 0.216), (0.130, 0.232), (0.138, 0.292), (0.128, 0.337), (0.104, 0.346)),
               ring(-0.200, (0.112, 0.226), (0.132, 0.242), (0.142, 0.294), (0.132, 0.337), (0.106, 0.345)),
               ring(-0.296, (0.106, 0.236), (0.126, 0.250), (0.136, 0.294), (0.127, 0.333), (0.102, 0.340)),
               ring(-0.304, (0.098, 0.244), (0.118, 0.256), (0.128, 0.294), (0.120, 0.327), (0.096, 0.334))], shell, 0.004, 3)
join("Body", hull)
armour = []
for sign in (1, -1):
    armour.append(panels([[(sign * x, y, z) for x, z in corners] for y, corners in (
        (0.050, ((0.100, 0.204), (0.1270, 0.206), (0.1290, 0.212), (0.100, 0.212))), (-0.010, ((0.100, 0.202), (0.1300, 0.207), (0.1345, 0.226), (0.100, 0.226))),
        (-0.150, ((0.100, 0.215), (0.1385, 0.222), (0.1430, 0.258), (0.100, 0.258))), (-0.215, ((0.100, 0.222), (0.1385, 0.228), (0.1445, 0.282), (0.100, 0.282))),
        (-0.309, ((0.090, 0.236), (0.1320, 0.240), (0.1385, 0.284), (0.090, 0.284))))], belly, 0.0025, 2))
armour.append(box((-0.115, -0.312, 0.238), (0.115, -0.297, 0.284), belly, 0.004))
for x in (0.088, 0.058):
    armour += both(move(lathe([(-0.0050, 0), (-0.0040, 0.0060), (-0.0015, 0.0098), (0.003, 0.0098)], lamp, 24, "Y"), (x, -0.3125, 0.2610)))
    armour += both(move(lathe([(-0.0030, 0.0100), (-0.0030, 0.0122), (0.003, 0.0122), (0.003, 0.0100)], frame, 24, "Y", closed=True), (x, -0.3125, 0.2610)))
join("Armour", armour)

# --- head ---
upper = loft("y", [(0.314, 0.056, 0.290, 0.310, 2.8), (0.308, 0.078, 0.283, 0.318, 3.4), (0.287, 0.098, 0.2785, 0.326, 4.0), (0.235, 0.114, 0.2770, 0.334, 4.4),
                   (0.170, 0.124, 0.2770, 0.341, 4.6), (0.100, 0.131, 0.2765, 0.346, 4.8), (0.040, 0.133, 0.2755, 0.347, 4.8), (-0.004, 0.130, 0.280, 0.345, 5)], head, 46, 96)
lower = loft("y", [(0.294, 0.052, 0.213, 0.227, 2.6), (0.286, 0.076, 0.203, 0.2300, 3.2), (0.255, 0.096, 0.1965, 0.2315, 3.8), (0.200, 0.111, 0.194, 0.2325, 4.2),
                   (0.120, 0.121, 0.194, 0.2350, 4.4), (0.060, 0.127, 0.197, 0.2500, 4.4), (0.022, 0.127, 0.203, 0.2800, 4.4)], blue, 40, 96)
for jaw, lo, hi in ((upper, 0.2, 0.291), (lower, 0.2230, 0.30)):      # hollow, so the teeth stand round the edge of a mouth
    cut(jaw, prism(rounded([(-0.040, 0.276), (-0.082, 0.240), (-0.106, 0.120), (-0.112, 0.046), (0.112, 0.046), (0.106, 0.120), (0.082, 0.240), (0.040, 0.276)], 0.012), "z", lo, hi, gum))
mouth = [box((-0.108, 0.018, 0.222), (0.108, 0.050, 0.292), gum, 0.004)]
tongue = loft("y", [(0.225, 0.018, 0.2250, 0.2360, 2), (0.210, 0.048, 0.2220, 0.2460, 2.2), (0.140, 0.064, 0.2220, 0.2570, 2.4), (0.040, 0.070, 0.2220, 0.2640, 2.6)], gum, 20, 32)
cheeks = [loft("y", [(0.120, 0.010, 0.246, 0.262, 2), (0.090, 0.018, 0.236, 0.278, 2.2), (0.030, 0.024, 0.232, 0.288, 2.4)], gum, 14, 24)]
move(cheeks[0], (0.092, 0, 0))
cheeks += [copy(cheeks[0], True)]


def teeth(line, count, base, tip, name):
    """Curved fangs all the way round a jaw, on a line of (x, y) from one corner of the mouth to the other."""
    out = []
    far = np.concatenate([[0], np.cumsum([math.dist(a, b) for a, b in zip(line, line[1:])])])
    for k in range(count):
        t = far[-1] * (k + 0.5) / count
        x, y = (np.interp(t, far, [p[i] for p in line]) for i in (0, 1))
        dx, dy = (np.interp(t + 0.002, far, [p[i] for p in line]) - np.interp(t - 0.002, far, [p[i] for p in line]) for i in (0, 1))
        n = Vector((dy, -dx, 0)).normalized()
        big = 0.92 + 0.16 * (k % 2)
        length = (tip - base) * big
        fang = lathe([(-0.10 * abs(length), 0), (-0.10 * abs(length), 0.0112), (0.15 * abs(length), 0.0116), (0.45 * abs(length), 0.0092), (0.75 * abs(length), 0.0054), (0.94 * abs(length), 0.0020), (abs(length), 0)], tooth, 14, "Z")
        up = 1 if max(v.co.z for v in fang.data.vertices) > abs(min(v.co.z for v in fang.data.vertices)) else -1      # the lathe may turn it over
        for v in fang.data.vertices:
            d = v.co.z * up
            lean = 0.22 * max(0, d) ** 2 / abs(length)
            v.co = Vector((x, y, base)) + Vector((-n.y, n.x, 0)) * v.co.x * 1.05 + n * (v.co.y * 0.72 + lean) + Vector((0, 0, math.copysign(d, length)))
        bm = bmesh.new()
        bm.from_mesh(fang.data)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(fang.data)
        bm.free()
        out.append(fang)
    return join(name, out)


EDGE = [(0.1195, 0.070), (0.1165, 0.130), (0.1070, 0.200), (0.0900, 0.255), (0.066, 0.284), (0.034, 0.2945)]
UPPER = EDGE + [(-x, y) for x, y in reversed(EDGE)]
LOWER = [(x * 0.965, 0.070 + (y - 0.070) * 0.925) for x, y in UPPER]
teeth(UPPER, 18, 0.2825, 0.2470, "TeethTop")
teeth(LOWER, 17, 0.2285, 0.2600, "TeethBottom")

hinges = both(move(lathe([(0, 0), (0, 0.0300), (0.0060, 0.0300), (0.0085, 0.0275), (0.0085, 0.0180), (0.0060, 0.0165), (0.0060, 0)], blue, 40), (0.1265, *HINGE)))
bolts = both(move(lathe([(0, 0.0095), (0.0095, 0.0090), (0.0105, 0.0075), (0.0100, 0)], silver, 24), (0.1265, *HINGE)))
plate = prism(rounded([(-0.032, 0.232), (-0.047, 0.118), (0.047, 0.118), (0.032, 0.232)], 0.005), "z", 0.325, 0.3445, grey)
slots = [box((side * 0.034 - 0.020, 0.137 + 0.024 * k, 0.30), (side * 0.034 + 0.020, 0.1435 + 0.024 * k, 0.40), grey, 0.0022) for k in range(4) for side in (-1, 1)]
bevel(cut(plate, *slots), 0.0016, 2, 50)
for v in plate.data.vertices:
    v.co.z += 0.0085 - 0.085 * (v.co.y - 0.118) - 0.8 * max(0, v.co.y - 0.19) - 1.2 * v.co.x ** 2
join("Head", upper, hinges, bolts, plate)
join("Jaw", lower, mouth, tongue, cheeks)

# --- cabin ---
CAB = [(0.112, 0.118, 0.3405, 0.106), (0.084, 0.050, 0.3890, 0.112), (0.082, -0.090, 0.3900, 0.114), (0.090, -0.168, 0.3440, 0.110)]


def cabin(mat, inset, round):
    return panels([[(foot - inset, y, 0.330), (half - inset, y, z - inset), (-half + inset, y, z - inset), (-foot + inset, y, 0.330)] for half, y, z, foot in CAB], mat, round, 3)


cab = cabin(blue, 0, 0.004)
cut(cab, prism(rounded([(-0.112, 0.340), (-0.077, 0.3805), (0.077, 0.3805), (0.112, 0.340)], 0.003), "y", 0.054, 0.3, glass),
    prism(rounded([(0.100, 0.3465), (0.050, 0.3805), (0.026, 0.3805), (0.026, 0.3465)], 0.003), "x", -0.3, 0.3, glass),
    prism(rounded([(0.012, 0.3495), (0.012, 0.3790), (-0.072, 0.3790), (-0.090, 0.3495)], 0.003), "x", -0.3, 0.3, glass),
    prism(rounded([(-0.070, 0.352), (-0.066, 0.380), (0.066, 0.380), (0.070, 0.352)], 0.004), "y", -0.3, -0.112, glass))
join("Cab", cab, cabin(glass, 0.0045, 0.003))

blocks = []         # buttons on the roof
for x in (-0.046, 0, 0.046):
    one = box((x - 0.0165, -0.006, 0.386), (x + 0.0165, 0.026, 0.4015), grey, 0.002)
    cut(one, box((x - 0.0070, 0.010, 0.38), (x + 0.0070, 0.05, 0.42), grey, 0.001))
    blocks.append(one)
sail = prism(rounded([(0.002, 0.386), (-0.004, 0.399), (-0.050, 0.4600), (-0.068, 0.4715), (-0.094, 0.4735), (-0.092, 0.4600), (-0.086, 0.4570), (-0.086, 0.4040), (-0.093, 0.4000), (-0.092, 0.386)], 0.0025, 3),
             "x", -0.011, 0.011, grey, 0.003)
for v in sail.data.vertices:
    v.co.x *= 1 - 0.45 * min(1, max(0, (v.co.z - 0.386) / 0.088))
raw = prism([(-0.050, 0.4040), (-0.062, 0.4560), (-0.0900, 0.4570), (-0.0905, 0.4040)], "x", -0.0068, 0.0068, ribs, 0.001)
studs = both(move(lathe([(0, 0.0042), (0.0014, 0.0036), (0.0020, 0)], grey, 14), (0.0088, -0.030, 0.4060))) + both(move(lathe([(0, 0.0032), (0.0012, 0.0026), (0.0016, 0)], grey, 14), (0.0068, -0.058, 0.4540)))
join("Sail", blocks, sail, raw, studs)

# --- fins ---
fin = prism(rounded([(0.130, -0.052), (0.160, -0.064), (0.1840, -0.128), (0.1840, -0.186), (0.160, -0.166), (0.130, -0.160)], [0.004, 0.010, 0.016, 0.004, 0.012, 0.004]), "z", 0.264, 0.278, blue, 0.0045, 3)
for v in fin.data.vertices:
    v.co.z += -0.22 * (v.co.x - 0.130) + 0.004
join("FinR", fin)
copy(fin, True).name = "FinL"

deck = panels([[(x, y, z) for x, z in ((-0.106, lo + 0.012), (-0.050, lo), (0.050, lo), (0.106, lo + 0.012), (0.106, lo + 0.020), (0.050, lo + 0.008), (-0.050, lo + 0.008), (-0.106, lo + 0.020))]
               for y, lo in ((-0.196, 0.366), (-0.215, 0.364), (-0.268, 0.372))], blue, 0.002)
legs = both(prism(rounded([(-0.205, 0.330), (-0.215, 0.372), (-0.250, 0.374), (-0.262, 0.330)], 0.004), "x", 0.048, 0.062, blue, 0.003))
join("Wing", deck, legs)
TAILFIN = bezier((-0.180, 0.374), (-0.196, 0.404), (-0.250, 0.432), (-0.302, 0.4430), 10) + bezier((-0.306, 0.4400), (-0.286, 0.418), (-0.280, 0.402), (-0.284, 0.384), 8) + \
    bezier((-0.284, 0.380), (-0.284, 0.366), (-0.292, 0.352), (-0.300, 0.344), 7) + bezier((-0.296, 0.340), (-0.262, 0.342), (-0.205, 0.350), (-0.180, 0.372), 9)
right = prism(TAILFIN, "x", 0.1010, 0.1230, blue)
for v in right.data.vertices:       # thin at the tips
    v.co.x = 0.112 + (v.co.x - 0.112) * (1 - 0.62 * min(1, abs(v.co.z - 0.380) / 0.062))
bevel(right, 0.0030, 3, 50)
raw = prism([(-0.268, 0.412), (-0.2875, 0.4180), (-0.2850, 0.384), (-0.2905, 0.356), (-0.268, 0.360)], "x", 0.1085, 0.1155, ribs, 0.001)
right = join("TailR", right, raw)
copy(right, True).name = "TailL"

# --- chassis ---
under = [box((-0.066, -0.265, 0.120), (0.066, -0.060, 0.246), frame, 0.006), box((-0.052, -0.070, 0.128), (0.052, 0.120, 0.206), frame, 0.005), box((-0.046, 0.110, 0.135), (0.046, 0.215, 0.180), frame, 0.004)]
for y in (REAR, FRONT):
    under += [tube([(-0.150, y, R, 0.0135), (0, y, R, 0.0135), (0.150, y, R, 0.0135)], frame, 14, 4), ball((0, y, R), 0.027, frame, (1.2, 1, 1), 18)]
    low = y == FRONT        # the jaw drops onto these when it opens, so they mustn't stick up into the mouth
    for lean in (-1, 1):
        under += both(tube([(0.074, y + lean * 0.006, R, 0.0062), (0.090, y + lean * (0.030 if low else 0.052), 0.186 if low else 0.212, 0.0062)], frame, 8, 3))
    under += both(tube([(0.066, y, R + 0.010, 0.0105), (0.076, y, 0.165, 0.0105)], frame, 14, 3)) + both(tube([(0.074, y, 0.160, 0.0060), (0.082, y, 0.191 if low else 0.222, 0.0060)], silver, 10, 3))
under += both(tube([(0.060, -0.255, 0.150, 0.0080), (0.076, -0.300, 0.154, 0.0085), (0.078, -0.322, 0.158, 0.0095)], silver, 16, 8, dark))
join("Chassis", under)


# --- wheels ---
def wheel():
    """A fat tyre with two staggered rows of lugs, on a deep silver rim with six holes."""
    h, rim, core = WIDE / 2, 0.0600, R * 0.925
    rubber = lathe([(-h * 0.80, rim), (-h * 0.98, rim * 1.12), (-h, R * 0.78), (-h * 0.90, core * 0.97), (-h * 0.6, core), (0, core * 1.005), (h * 0.6, core), (h * 0.90, core * 0.97),
                    (h, R * 0.78), (h * 0.98, rim * 1.12), (h * 0.80, rim)], tyre, 60, closed=True)
    parts = [rubber]
    for k in range(18):
        for row in (-1, 1):
            a = 20 * (k + (0.5 if row > 0 else 0))
            half = 0.0112
            lug = prism([(row * 0.0020, -half * 0.55), (row * 0.0180, -half * 0.55), (row * 0.0205, -half), (row * h * 1.0, -half), (row * h * 1.0, half * 0.62), (row * 0.0020, half * 0.62)],
                        "z", core * 0.96, R * 0.9995, tyre)
            for v in lug.data.vertices:     # rounded over the shoulder, and following the tread
                if abs(v.co.x) > h * 0.9:
                    v.co.z -= 0.0085 if v.co.z > core else 0.012
                v.co.z -= v.co.y ** 2 / (2 * R)
            bevel(lug, 0.0013, 1, 40)
            wear(lug, tyre)     # the bevel leaves some faces without
            parts.append(move(lug, turn=(a, 0, 0)))
    dish = lathe([(-h * 0.80, rim * 0.96), (-h * 0.80, rim * 1.02), (h * 0.86, rim * 1.02), (h * 0.98, rim * 1.00), (h * 0.98, rim * 0.93), (h * 0.84, rim * 0.90), (h * 0.42, rim * 0.84), (h * 0.30, rim * 0.80),
                  (h * 0.34, rim * 0.46), (h * 0.56, rim * 0.42), (h * 0.60, rim * 0.36), (h * 0.60, rim * 0.10), (h * 0.66, rim * 0.08), (h * 0.66, 0), (h * 0.1, 0), (h * 0.1, rim * 0.86)], silver, 60)
    holes = [move(lathe([(-0.02, 0), (-0.02, rim * 0.115), (0.04, rim * 0.115), (0.04, 0)], dark, 20), (h * 0.3, rim * 0.62 * math.cos(a), rim * 0.62 * math.sin(a))) for a in (math.tau * k / 6 for k in range(6))]
    cut(dish, *holes)
    parts += [dish, lathe([(h * 0.02, 0), (h * 0.02, rim * 0.95)], dark, 40)]
    for k in range(8):
        a = math.tau * k / 8
        parts.append(move(lathe([(0, 0.0036), (0.0032, 0.0032), (0.0038, 0)], silver, 8), (h * 0.58, rim * 0.27 * math.cos(a), rim * 0.27 * math.sin(a))))
    return join("Wheel", parts)


finish("chomper", [(wheel(), (0.190 - WIDE / 2, REAR, R), (0.190 - WIDE / 2, FRONT, R))], {"Body": 1.4, "Head": 1.4, "Chassis": 0.6, "TeethTop": 0.8, "TeethBottom": 0.8})
