"""Models the Match Box: a box of matches on toothpick axles, with buttons for wheels. The match heads are at the back.
Run: blender -b --factory-startup -P blender/match_box.py     (about a minute, on the processor)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from car_kit import *

REAR, FRONT, R = -0.165, 0.262, 0.082       # axles and buttons
HALF, LOW, HIGH = 0.132, 0.070, 0.206       # the box
MOUTH, END = -0.262, 0.378                  # its open end and its front
SKIN = 0.0045                               # thickness of the card
dice = np.random.default_rng(3)


# --- paint ---
def _flame(spot, size):
    """The trade mark: how deep inside a flame, and inside the smaller one within it."""
    outer = bezier((0, 1.0), (0.10, 0.62), (0.62, 0.42), (0.40, -0.10)) + bezier((0.40, -0.10), (0.30, -0.36), (-0.30, -0.36), (-0.40, -0.10))[1:]
    outer += bezier((-0.40, -0.10), (-0.52, 0.18), (-0.34, 0.34), (-0.27, 0.56))[1:] + bezier((-0.27, 0.56), (-0.20, 0.42), (-0.16, 0.36), (-0.12, 0.32))[1:] + bezier((-0.12, 0.32), (-0.10, 0.60), (-0.08, 0.80), (0, 1.0))[1:-1]
    p = spot / size
    return inside(p, outer) * size, inside((p - (0.02, -0.20)) / 0.52, outer) * size * 0.52


def _print(s, color, ink, where):
    """Ink that has worn thin where the box was handled."""
    return mix(color, ink, where * (0.90 + 0.10 * step(0.3, 0.5, rough_noise(s.at, 260, 3, 21))))


CARD, RED, CREAM, YELLOW, NAVY = (0.62, 0.52, 0.40), (0.74, 0.07, 0.045), (0.95, 0.90, 0.74), (0.98, 0.72, 0.10), (0.07, 0.09, 0.22)


def sleeve(s):
    """The printed outside, with a striking strip down each side."""
    fibre = rough_noise(s.at, (300, 60, 300), 3)
    color, rough, metal, height = s.coat(RED, 0.42)
    top = s.facing[:, 2] > 0.7
    spot = np.column_stack([s.x, s.y])
    middle = (MOUTH + END) / 2
    from_edge = np.minimum(HALF - np.abs(s.x), np.minimum(s.y - MOUTH, END - s.y))
    if top.any():
        p, e = spot[top], from_edge[top]
        c = np.broadcast_to(np.array(RED), (top.sum(), 3)).copy()
        c = mix(c, YELLOW, step(0.0006, -0.0006, np.abs(e - 0.0165) - 0.0032))
        c = mix(c, CREAM, step(0.0004, -0.0004, np.abs(e - 0.0110) - 0.0007))
        sun = p - (0, middle + 0.035)
        far = np.linalg.norm(sun, axis=1)
        rays = step(-0.05, 0.05, np.sin(np.arctan2(sun[:, 1], sun[:, 0]) * 16)) * step(0.0205, 0.0215, e)
        c = mix(c, (0.83, 0.15, 0.05), rays)
        c = mix(c, NAVY, step(0.0006, -0.0006, far - 0.0835))
        c = mix(c, CREAM, step(0.0006, -0.0006, far - 0.0780))
        outer, core = _flame(p - (0, middle + 0.022), 0.066)
        c = mix(c, NAVY, step(-0.0006, 0.0006, outer + 0.0035))
        c = mix(c, (0.93, 0.33, 0.04), step(-0.0006, 0.0006, outer))
        c = mix(c, YELLOW, step(-0.0006, 0.0006, core))
        for text, y, tall in (("MATCH", middle + 0.184, 0.047), ("BOX", middle - 0.150, 0.072)):
            far = lettering(p, text, (0, y), tall, 0, 0.30)
            c = mix(c, NAVY, step(0.0006, -0.0006, far - 0.0112))
            c = mix(c, CREAM, step(0.0006, -0.0006, far - 0.0070))
        color[top] = c
    side = np.abs(s.facing[:, 0]) > 0.7
    strip = side * step(0.0008, -0.0008, np.abs(s.z - (LOW + HIGH) / 2) - 0.046)
    grit = rough_noise(s.at, 420, 2, 5)
    struck = step(0.64, 0.76, rough_noise(s.at + np.column_stack([0 * s.x, 0 * s.y, s.y * 0.12]), (30, 7, 330), 3, 8))       # long scratches
    color = mix(color, mix((0.20, 0.105, 0.085), (0.42, 0.27, 0.22), 0.35 * grit + 0.65 * struck), strip)
    rough = rough + 0.5 * strip
    height += 0.0010 * strip * grit
    # Bare card at the corners and along the folds. Every spot is on one face, so the second nearest is how far the edge is
    near = np.sort([HALF - np.abs(s.x), np.minimum(np.abs(s.z - LOW), np.abs(s.z - HIGH)), np.minimum(np.abs(s.y - MOUTH), np.abs(s.y - END))], axis=0)[1]
    worn = step(0.50, 0.60, 0.80 * step(0.0085, 0.0, near) + 0.42 * rough_noise(s.at, 95, 4, 13) - 0.08)
    color = mix(color, np.multiply.outer(0.85 + 0.25 * fibre, (0.80, 0.72, 0.60)), worn)
    scuff = 0.10 * step(0.5, 0.8, rough_noise(s.at, (30, 150, 30), 4, 15))
    color = mix(color, (0.85, 0.80, 0.70), scuff)
    return color, rough + 0.4 * worn, metal, height + 0.0006 * fibre - 0.0008 * worn


def card(s):
    """Plain grey card: the tray, and the inside of the sleeve."""
    fibre = rough_noise(s.at, (420, 70, 420), 4)
    specks = step(0.66, 0.74, rough_noise(s.at, 300, 2, 4))
    color = np.multiply.outer(0.82 + 0.32 * fibre, CARD) * (1 - 0.25 * specks)[:, None]
    return color, 0.92, 0, 0.0008 * fibre


def wood(s):
    """Pale aspen, every match a little different."""
    lane = np.floor(s.x * 47) + 7 * np.floor(s.z * 47)
    grain = rough_noise(s.at + np.column_stack([0 * s.x, lane * 0.37, 0 * s.z]), (420, 11, 420), 3)
    tone = 0.92 + 0.10 * np.sin(lane * 2.4)
    color = mix((0.76, 0.56, 0.34), (0.94, 0.80, 0.56), step(0.25, 0.7, grain)) * tone[:, None]
    return color, 0.75, 0, 0.0010 * grain


def pick(s):
    """Toothpicks: birch, with the grain running across the car."""
    grain = rough_noise(s.at, (9, 480, 480), 3, 3)
    return mix((0.72, 0.52, 0.30), (0.93, 0.78, 0.53), step(0.25, 0.7, grain)), 0.7, 0, 0.0012 * grain


def sulphur(s):
    """Match heads: matt red paste with a pale tip."""
    lump = rough_noise(s.at, 260, 3)
    color = mix((0.50, 0.035, 0.030), (0.78, 0.085, 0.055), lump)
    return color, 0.72 + 0.15 * lump, 0, 0.0030 * lump


def _button(s, low, high, swirl):
    marble = rough_noise(s.at + 0.05 * np.column_stack([rough_noise(s.at, 25, 3, k) for k in (1, 2, 3)]), swirl, 4)
    r = np.hypot(s.y, s.z) / R
    color = mix(low, high, step(0.28, 0.72, marble))
    ring = step(0.022, 0.008, np.abs(r - 0.70))
    return color * (1 - 0.25 * ring)[:, None], 0.13 + 0.10 * marble, 0, -0.0016 * ring


def blue_button(s):
    return _button(s, (0.045, 0.16, 0.42), (0.16, 0.42, 0.74), 22)


def horn_button(s):
    return _button(s, (0.22, 0.085, 0.030), (0.80, 0.52, 0.22), 17)


def thread(s):
    twist = np.sin((s.y + s.z) * 900 + s.x * 700)
    return mix((0.70, 0.66, 0.56), (0.92, 0.89, 0.80), 0.5 + 0.5 * twist), 0.9, 0, 0.0008 * twist


# --- box ---
shell = box((-HALF, MOUTH, LOW), (HALF, END, HIGH), sleeve, 0.0035, 3)
cut(shell, box((-HALF + SKIN, MOUTH - 0.1, LOW + SKIN), (HALF - SKIN, END - 0.030, HIGH - SKIN), card, 0.002))
shell.name = "Sleeve"

wall, t = HALF - SKIN - 0.0015, 0.0042      # the tray, pulled out a little
OUT = MOUTH - 0.036
tray = box((-wall, OUT, LOW + SKIN + 0.0008), (wall, END - 0.034, HIGH - SKIN - 0.012), card, 0.0018)
cut(tray, box((-wall + t, OUT + t, LOW + SKIN + t), (wall - t, END - 0.040, 0.3), card, 0.0015))
notch = prism(rounded([(-0.108, 0.3), (-0.094, 0.120), (0.094, 0.120), (0.108, 0.3)], 0.012), "y", OUT - 0.02, OUT + 0.012, card)      # so the heads can be seen
cut(tray, notch)
tray.name = "Tray"


# --- matches ---
def match(x, z, y, tilt, turn):
    """One match, its head at the back at y."""
    side, r = 0.0064, 0.0120 + dice.uniform(-0.0008, 0.0010)
    stick = box((-side, 0.006, -side), (side, 0.150, side), wood, 0.0009, 1)
    head = ball((0, 0.004, 0), r, sulphur, (1, 1.45, 1), 14)
    return [move(ob, (x, y, z), (tilt, 0, turn)) for ob in (stick, head)]


ROWS, ACROSS = 4, 9
bundles = [[] for _ in range(6)]
for row in range(ROWS):
    for k in range(ACROSS):
        x = (k - (ACROSS - 1) / 2) * 0.0262 + dice.uniform(-0.003, 0.003) + (0.006 if row % 2 else -0.004)
        z = LOW + SKIN + 0.020 + row * 0.0262 + dice.uniform(-0.002, 0.002)
        y = -0.372 + dice.uniform(0.0, 0.034) + (0.014 if row == 0 else 0)
        bundles[(k * 3 // ACROSS) + 3 * (row // 2)] += match(x, z + (0.008 if row == 0 else 0), y, dice.uniform(-3, 1.5) - 1.2 * row, dice.uniform(-3.5, 3.5))
for i, b in enumerate(bundles):
    join(f"Matches{i}", b)

# --- toothpick axles, pushed right through ---
for name, y in (("AxleBack", REAR), ("AxleFront", FRONT)):
    pick_ = lathe([(-0.1895, 0), (-0.186, 0.0016), (-0.160, 0.0068), (-0.120, 0.0082), (0.120, 0.0082), (0.160, 0.0068), (0.186, 0.0016), (0.1895, 0)], pick, 14)
    move(pick_, (0, y, R))
    pick_.name = name


# --- buttons ---
def button(name, mat):
    """Four holes and a raised rim, with a cross of thread to hold it on."""
    h = 0.0105
    disc = lathe([(-h, 0), (-h, R * 0.80), (-h * 0.75, R * 0.93), (-h * 0.1, R * 0.995), (h * 0.35, R), (h * 0.85, R * 0.975), (h, R * 0.92), (h * 0.92, R * 0.84), (h * 0.45, R * 0.74),
                  (h * 0.20, R * 0.66), (h * 0.15, R * 0.4), (h * 0.18, 0)], mat, 72)
    holes = [move(lathe([(-0.05, 0), (-0.05, R * 0.125), (0.05, R * 0.125), (0.05, 0)], mat, 20), (0, R * 0.30 * a, R * 0.30 * b)) for a in (-1, 1) for b in (-1, 1)]
    bevel(cut(disc, *holes), 0.0012, 2, 50)
    parts = [disc]
    for a in (-1, 1):
        for k in (-0.05, 0.0, 0.05):
            lift = h * 0.42 + (0.003 if a > 0 else 0)
            p = lambda t, x: (x, R * (0.30 * t - k * a * 0.8), R * (0.30 * t * a + k * 0.8), 0.0022)
            parts.append(tube([p(-1, -h), p(-1, h * 0.2), p(-0.7, lift), p(0.7, lift), p(1, h * 0.2), p(1, -h)], thread, 7, 14))
    return join(name, parts)


finish("match_box", [(button("WheelBack", blue_button), (0.1555, REAR, R)), (button("WheelFront", horn_button), (0.1555, FRONT, R))], {"Sleeve": 1.5, "Tray": 0.7})
