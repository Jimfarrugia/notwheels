"""Models the spider of the attic, and draws its web. Exports assets/models/spider/spider.glb, spider.png and web.png.
Run: blender -b --factory-startup -P blender/spider.py
Sizes are the game's: 1 unit = 10 cm. It faces +x and y is up. scripts/spider.gd moves its bones: a body, a belly, and for
each leg a thigh, a shin and a foot. Every part hangs on one bone."""
import bmesh, bpy, math, os, random
import numpy as np
from mathutils import Matrix, Vector

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "models", "spider")
os.makedirs(OUT, exist_ok=True)
random.seed(8)
rng = np.random.default_rng(8)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

HIGH = 0.42                                       # how high it carries its body
LEGS = [(48, 0.17, 1.20), (17, 0.06, 1.02), (-20, -0.05, 0.95), (-52, -0.16, 1.18)]   # front to back: which way it points, where it joins the body, and its reach


def place(p):
    return Vector((p[0], -p[2], p[1])) / 10


def noise(w, h, cell):
    small = rng.random((h // cell + 2, w // cell + 2))
    y, x = np.mgrid[0:h, 0:w] / cell
    i, j = y.astype(int), x.astype(int)
    f, g = y - i, x - j
    return (small[i, j] * (1 - f) + small[i + 1, j] * f) * (1 - g) + (small[i, j + 1] * (1 - f) + small[i + 1, j + 1] * f) * g


def save(name, rgba):
    h, w = rgba.shape[:2]
    image = bpy.data.images.new(name, w, h, alpha=bool(rgba[..., 3].min() < 1))
    image.pixels = np.clip(rgba[::-1], 0, 1).astype(np.float32).ravel()
    image.filepath_raw = os.path.join(OUT, name + ".png")
    image.file_format = "PNG"
    image.save()


# --- its skin: a third each for belly, body and legs. Along a part goes across the picture, and round it goes up ---
S = 384
coat = np.ones((S, S, 4))
third = S // 3
y, x = np.mgrid[0:third, 0:S]
along, round_ = x / S, np.abs((y / third + 0.75) % 1 - 0.5) * 2        # round_ is 0 along the back, 1 underneath
fine = noise(S, third, 3) * 0.5 + noise(S, third, 9) * 0.5
dark, brown, pale = np.array([0.075, 0.048, 0.03]), np.array([0.20, 0.125, 0.07]), np.array([0.46, 0.33, 0.19])


def mix(a, b, t):
    return a + (b - a) * np.clip(t, 0, 1)[..., None]


chevrons = np.clip(1.6 - np.abs((along * 6 + round_ * 1.6) % 1 - 0.5) * 6, 0, 1) * (round_ < 0.42) * (along > 0.12)
stripe = np.clip(1 - round_ * 9, 0, 1) * (along < 0.5)
belly = mix(mix(np.broadcast_to(dark, (third, S, 3)), brown, fine * 1.3 - 0.2), pale, np.maximum(chevrons, stripe) * (0.4 + fine * 0.6))
body = mix(mix(np.broadcast_to(brown, (third, S, 3)), pale, np.clip(1 - np.abs(round_ - 0.32) * 7, 0, 1) * 0.7 * (0.5 + fine)), dark, np.clip(1 - round_ * 10, 0, 1) * 0.7)
bands = np.clip(np.sin(along * math.tau * 2.5 + 0.6) * 2 - 0.4, 0, 1)
legs = mix(mix(np.broadcast_to(brown, (third, S, 3)), pale, 0.25 + 0.4 * fine), dark, bands * (0.55 + 0.4 * fine))
coat[..., :3] = np.concatenate([belly, body, legs]) * 1.0
save("spider", coat ** np.array([1 / 2.2, 1 / 2.2, 1 / 2.2, 1]))

# --- its web, as laid across a track: threads across it, a tangle of others between, and nothing else ---
W, H = 1024, 512
alpha = np.zeros((H, W))


def thread(a, b, thick, strength, sag=0.0):
    """From one place to another, in shares of the picture."""
    n = int(math.hypot((b[0] - a[0]) * W, (b[1] - a[1]) * H) * 1.5) + 2
    t = np.linspace(0, 1, n)
    px = (a[0] + (b[0] - a[0]) * t) * (W - 1)
    py = (a[1] + (b[1] - a[1]) * t + sag * 4 * t * (1 - t)) * (H - 1)
    glint = strength * (0.75 + 0.25 * np.sin(t * 60 + a[0] * 50))
    r = int(thick) + 2
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            ix, iy = np.round(px).astype(int) + dx, np.round(py).astype(int) + dy
            ok = (ix >= 0) & (ix < W) & (iy >= 0) & (iy < H)
            near = np.clip(thick + 0.5 - np.hypot(ix - px, iy - py), 0, 1) * glint
            np.maximum.at(alpha, (iy[ok], ix[ok]), near[ok])


R = np.random.default_rng(5)
long = []
for i in range(17):                                    # across the track, from side to side
    v = 0.06 + 0.88 * i / 16 + R.uniform(-0.02, 0.02)
    long.append((v, v * 0.7 + 0.15 + R.uniform(-0.1, 0.1)))
    thread((0, long[-1][0]), (1, long[-1][1]), 1.5, 0.9, R.uniform(-0.03, 0.03))
for i in range(150):                                   # from one of those to another
    u = R.uniform(0.02, 0.98)
    k = R.integers(0, 15)
    j = min(16, k + R.integers(1, 4))
    w = np.clip(u + R.uniform(-0.07, 0.07), 0, 1)
    at = lambda q, u: long[q][0] + (long[q][1] - long[q][0]) * u
    thread((u, at(k, u)), (w, at(j, w)), 0.9, R.uniform(0.45, 0.8), R.uniform(-0.02, 0.02))
for i in range(9):
    a, b = R.uniform(0, 1, 2)
    thread((a, 0.03), (b, 0.97), 1.1, 0.7, R.uniform(-0.05, 0.05))
edge = np.clip(np.minimum(np.arange(H), np.arange(H)[::-1]) / 30, 0, 1)[:, None]
web = np.ones((H, W, 4))
web[..., 3] = alpha * edge
save("web", web)

# --- its shape ---
bm = bmesh.new()
uv = bm.loops.layers.uv.new("UVMap")
deform = bm.verts.layers.deform.new()
bones = []


def bone(name, a, b):
    bones.append((name, place(a), place(b)))
    return len(bones) - 1


def tube(on, points, part, sides=10, wide=1.0):
    """Round, through (place, radius), with rounded ends. `part` is which third of the picture. `wide` stretches it sideways."""
    points = [(Vector(p), r) for p, r in points]
    total = sum((b[0] - a[0]).length for a, b in zip(points, points[1:]))
    rings, run = [], 0.0
    for i, (p, r) in enumerate(points):
        a, b = points[max(0, i - 1)][0], points[min(len(points) - 1, i + 1)][0]
        way = (b - a).normalized()
        side = way.cross(Vector((0, 1, 0)))
        side = side.normalized() if side.length > 0.05 else Vector((0, 0, 1))
        top = side.cross(way)
        if i:
            run += (p - points[i - 1][0]).length
        ring = []
        for k in range(sides):
            t = math.tau * k / sides
            v = bm.verts.new(place(p + side * math.cos(t) * r * wide + top * math.sin(t) * r))
            v[deform][on] = 1.0
            ring.append(v)
        rings.append((ring, run / total))
    for (a, u0), (b, u1) in zip(rings, rings[1:]):
        for k in range(sides):
            f = bm.faces.new([a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]])
            f.smooth = True
            for corner, (u, v) in zip(f.loops, ((u0, k), (u0, k + 1), (u1, k + 1), (u1, k))):
                corner[uv].uv = 0.01 + 0.98 * u, (2 - part + 0.02 + 0.96 * v / sides) / 3
    for ring, u in (rings[0], rings[-1]):
        f = bm.faces.new(ring if u == 0 else ring[::-1])
        f.smooth = True
        for corner in f.loops:
            corner[uv].uv = 0.01 + 0.98 * u, (2 - part + 0.5) / 3


def egg(a, b, r, n=9, bulge=0.5):
    """Rings of an egg from one end to the other, thickest at `bulge`."""
    a, b = Vector(a), Vector(b)
    out = []
    for i in range(n + 1):
        t = 0.5 - 0.5 * math.cos(math.pi * (0.06 + 0.88 * i / n))
        s = t / bulge * 0.5 if t < bulge else 0.5 + (t - bulge) / (1 - bulge) * 0.5
        out.append((a.lerp(b, t), r * math.sqrt(max(0, 1 - (2 * s - 1) ** 2))))
    return out


def hairs(on, a, b, r, part, n, long):
    """Bristles, each a thin spike of three sides, leaning towards the far end."""
    a, b = Vector(a), Vector(b)
    way = (b - a).normalized()
    side = way.cross(Vector((0, 1, 0)))
    side = side.normalized() if side.length > 0.05 else Vector((0, 0, 1))
    top = side.cross(way)
    for i in range(n):
        t, turn = random.uniform(0.04, 0.96), random.uniform(0, math.tau)
        out = side * math.cos(turn) + top * math.sin(turn)
        across = way.cross(out)
        root = a.lerp(b, t) + out * r * 0.8
        tip = root + (out + way * 0.8).normalized() * long * random.uniform(0.6, 1.2)
        corners = [bm.verts.new(place(q)) for q in (root + across * 0.0045, root - across * 0.0045, root + way * 0.008, tip)]
        for v in corners:
            v[deform][on] = 1.0
        for q in ((0, 1, 3), (1, 2, 3), (2, 0, 3)):
            for corner in bm.faces.new([corners[k] for k in q]).loops:
                corner[uv].uv = 0.45, (2 - part + 0.3) / 3


chest = bone("body", (-0.14, HIGH, 0), (0.2, HIGH, 0))
tube(chest, egg((-0.17, HIGH + 0.01, 0), (0.22, HIGH + 0.02, 0), 0.115, bulge=0.45), 1, 16, 1.25)
tube(chest, egg((0.10, HIGH + 0.03, 0), (0.25, HIGH + 0.035, 0), 0.075), 1, 12, 1.1)               # its head
for s in (-1, 1):
    tube(chest, [((0.2, HIGH, s * 0.035), 0.034), ((0.25, HIGH - 0.03, s * 0.036), 0.036), ((0.265, HIGH - 0.10, s * 0.03), 0.022), ((0.255, HIGH - 0.13, s * 0.024), 0.006)], 0, 8)   # jaws
    tube(chest, [((0.18, HIGH - 0.02, s * 0.07), 0.022), ((0.30, HIGH + 0.05, s * 0.11), 0.022), ((0.41, HIGH - 0.02, s * 0.12), 0.018), ((0.45, HIGH - 0.13, s * 0.10), 0.024), ((0.455, HIGH - 0.17, s * 0.10), 0.008)], 2, 7)   # feelers
    hairs(chest, (0.2, HIGH, s * 0.07), (0.43, HIGH, s * 0.12), 0.02, 2, 14, 0.05)
hairs(chest, (-0.14, HIGH + 0.02, 0), (0.2, HIGH + 0.03, 0), 0.12, 1, 60, 0.04)
rear = bone("belly", (-0.16, HIGH + 0.01, 0), (-0.62, HIGH + 0.06, 0))
tube(rear, egg((-0.15, HIGH + 0.02, 0), (-0.68, HIGH + 0.05, 0), 0.19, 12, 0.55), 0, 20, 1.08)
hairs(rear, (-0.2, HIGH + 0.02, 0), (-0.64, HIGH + 0.05, 0), 0.185, 0, 260, 0.05)
for s in (-1, 1):
    tube(rear, [((-0.64, HIGH + 0.03, s * 0.025), 0.02), ((-0.71, HIGH + 0.02, s * 0.035), 0.006)], 0, 6)
for i, (turn, joint, reach) in enumerate(LEGS):
    for s, name in ((1, "R"), (-1, "L")):
        way = Vector((math.cos(math.radians(90 - turn)), 0, s * math.sin(math.radians(90 - turn))))
        hip = Vector((joint, HIGH - 0.03, s * 0.11))
        knee = hip + way * reach * 0.36 + Vector((0, 0.30, 0))
        ankle = hip + way * reach * 0.80 + Vector((0, HIGH * -0.42, 0))
        toe = hip + way * reach * 1.0
        toe.y = 0.0
        a, b, c = bone(f"thigh{i}{name}", hip, knee), bone(f"shin{i}{name}", knee, ankle), bone(f"foot{i}{name}", ankle, toe)
        tube(a, [(hip - way * 0.03, 0.03), (hip + way * 0.02, 0.042), (hip.lerp(knee, 0.45), 0.044), (hip.lerp(knee, 0.9), 0.034), (knee, 0.030), (knee.lerp(ankle, 0.04), 0.018)], 2, 9)
        tube(b, [(knee.lerp(hip, 0.03), 0.02), (knee, 0.032), (knee.lerp(ankle, 0.15), 0.030), (knee.lerp(ankle, 0.6), 0.025), (ankle, 0.021), (ankle.lerp(toe, 0.05), 0.012)], 2, 9)
        tube(c, [(ankle.lerp(knee, 0.03), 0.012), (ankle, 0.019), (ankle.lerp(toe, 0.5), 0.013), (toe, 0.006)], 2, 7)
        hairs(a, hip, knee, 0.04, 2, 30, 0.055)
        hairs(b, knee, ankle, 0.026, 2, 44, 0.065)
        hairs(c, ankle, toe, 0.013, 2, 18, 0.04)

# Eyes: four in front and four above them, all black
eyes = bmesh.new()
eyes.loops.layers.uv.new("UVMap")
layer = eyes.verts.layers.deform.new()
for z, y, r in ((0.018, 0.075, 0.016), (0.05, 0.07, 0.012), (0.024, 0.105, 0.012), (0.055, 0.095, 0.011)):
    for s in (-1, 1):
        for v in bmesh.ops.create_icosphere(eyes, subdivisions=2, radius=r / 10, matrix=Matrix.Translation(place((0.232 - abs(z) * 0.5 - (y - 0.07) * 0.6, HIGH + y - 0.035, s * z))))["verts"]:
            v[layer][chest] = 1.0
for f in eyes.faces:
    f.smooth = True

arm = bpy.data.objects.new("Spider", bpy.data.armatures.new("Spider"))
scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
for name, a, b in bones:
    e = arm.data.edit_bones.new(name)
    e.head, e.tail = a, b
bpy.ops.object.mode_set(mode="OBJECT")
for name, shape in (("coat", bm), ("eyes", eyes)):
    me = bpy.data.meshes.new(name)
    shape.to_mesh(me)
    shape.free()
    me.materials.append(bpy.data.materials.new(name))
    o = bpy.data.objects.new(name, me)
    scene.collection.objects.link(o)
    o.parent = arm
    for n, _, _ in bones:
        o.vertex_groups.new(name=n)
    o.modifiers.new("Bones", "ARMATURE").object = arm
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "spider.glb"), export_format="GLB", export_materials="EXPORT", export_image_format="NONE", export_animations=False)
print("exported", sum(len(o.data.polygons) for o in scene.objects if o.type == "MESH"), "faces,", len(bones), "bones")
