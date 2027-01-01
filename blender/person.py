"""Makes the person of the baggage claim from a scan: fewer faces, other colours, no logos, and bones to move.
Run: blender -b --disable-autoexec --factory-startup .person/male_hoodie_standing_2k.blend -P blender/person.py
"Male Hoodie Standing" by OverseerThuror, https://www.blenderkit.com, CC0. tools/fetch_assets.py downloads it.
Saves assets/models/person/person.glb and person.jpg. He faces +X in the game, 18.9 units tall with his cap. Places here are
the scan's own: metres, with -Y in front of him and +X to his left."""
import bpy, math, os
import numpy as np
from mathutils import Matrix, Vector

FACES = 11000
SIZE = 1024   # of his picture
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "models", "person")
os.makedirs(OUT, exist_ok=True)
# bone: (its parent, where it begins, where it ends). Those of the limbs come in pairs, here on his left
BONES = {
    "hips": (None, (0, 0.05, 0.96), (0, 0.05, 1.08)),
    "spine": ("hips", (0, 0.05, 1.08), (0, 0.05, 1.28)),
    "chest": ("spine", (0, 0.05, 1.28), (0, 0.04, 1.54)),
    "head": ("chest", (0, 0.03, 1.56), (0, 0.0, 1.85)),
    "upper_arm": ("chest", (0.20, 0.04, 1.47), (0.32, 0.065, 1.18)),
    "forearm": ("upper_arm", (0.32, 0.065, 1.18), (0.355, 0.015, 0.93)),
    "hand": ("forearm", (0.355, 0.015, 0.93), (0.375, -0.03, 0.76)),
    "thigh": ("hips", (0.10, 0.05, 0.94), (0.10, 0.08, 0.50)),
    "shin": ("thigh", (0.10, 0.08, 0.50), (0.11, 0.085, 0.10)),
    "foot": ("shin", (0.11, 0.085, 0.10), (0.13, -0.11, 0.03)),
}
PAIRED = ("upper_arm", "forearm", "hand", "thigh", "shin", "foot")
# What is painted out, as (left, top, right, bottom) in a picture 1100 wide: prints, badges and trademarks
LOGOS = ((88, 200, 250, 294), (584, 212, 610, 236), (970, 400, 1016, 446), (902, 458, 934, 496), (1042, 460, 1088, 494), (890, 14, 938, 52),
         (794, 68, 824, 122), (1004, 80, 1034, 122), (834, 664, 882, 756), (944, 696, 980, 758), (846, 780, 872, 814), (824, 906, 866, 992),
         (938, 936, 976, 1006), (938, 1036, 972, 1080), (1034, 730, 1054, 750), (1036, 968, 1056, 988), (72, 636, 148, 684), (458, 626, 532, 666))


def repaint(image):
    w, h = image.size
    px = np.empty(w * h * 4, np.float32)
    image.pixels.foreach_get(px)
    px = px.reshape(h, w, 4)[::-1, :, :3].copy()
    rng = np.random.default_rng(3)
    for box in LOGOS:   # blended from what's round it
        x0, y0, x1, y1 = (round(v * w / 1100) for v in box)
        x1, y1 = min(x1, w - 1), min(y1, h - 1)
        edge = lambda a: sum(np.roll(a, k, 0) for k in range(-4, 5)) / 9
        left, right, top, foot = edge(px[y0:y1, x0]), edge(px[y0:y1, x1]), edge(px[y0, x0:x1]), edge(px[y1, x0:x1])
        u = np.linspace(0, 1, x1 - x0)[None, :, None]
        v = np.linspace(0, 1, y1 - y0)[:, None, None]
        corners = (1 - u) * (1 - v) * top[0] + u * (1 - v) * top[-1] + (1 - u) * v * foot[0] + u * v * foot[-1]
        px[y0:y1, x0:x1] = (1 - u) * left[:, None] + u * right[:, None] + (1 - v) * top[None] + v * foot[None] - corners + rng.normal(0, 0.006, (y1 - y0, x1 - x0, 1))
    light = px @ np.array([0.3, 0.59, 0.11], np.float32)
    y, x = np.mgrid[0:h, 0:w] * (1100 / w)
    top = (x < 735) & (y < 655) & ~((y > 455) & (x < 290))
    purple = top & (px[..., 2] > px[..., 1] * 1.25) & (px[..., 2] > px[..., 0] * 1.05)
    px[purple] = light[purple][:, None] * np.array([2.3, 0.50, 0.42], np.float32)      # a red hoodie...
    lining = top & (x < 210) & (y < 160) & ~purple
    px[lining] = light[lining][:, None] * np.array([0.9, 0.3, 0.28], np.float32)
    teal = (x > 690) & (y > 325) & (y < 600) & (px[..., 1] > px[..., 0] * 1.3) & (light > 0.2)
    px[teal] = light[teal][:, None] * np.array([0.12, 0.19, 0.36], np.float32)          # ...and a blue cap
    shoes = (x > 790) & (y > 585)
    px[shoes] *= 0.55
    full = np.ones((h, w, 4), np.float32)
    full[..., :3] = np.clip(px, 0, 1)
    new = bpy.data.images.new("person", w, h)
    new.pixels.foreach_set(full[::-1].ravel())
    new.scale(SIZE, SIZE)
    new.filepath_raw = os.path.join(OUT, "person.jpg")
    new.file_format = "JPEG"
    new.save(quality=90)


repaint(bpy.data.images["Model_Diffuse_8K.jpeg"])
body = bpy.data.objects["Male Hoodie Standing"]
body.name = body.data.name = "person"
bpy.context.view_layer.objects.active = body
body.select_set(True)
fewer = body.modifiers.new("fewer", "DECIMATE")
fewer.ratio = FACES / sum(len(p.vertices) - 2 for p in body.data.polygons)
fewer.use_collapse_triangulate = True
bpy.ops.object.modifier_apply(modifier="fewer")

rig = bpy.data.objects.new("rig", bpy.data.armatures.new("rig"))
bpy.context.scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
parts = []
for name, (parent, a, b) in BONES.items():
    for side in (("L", 1), ("R", -1)) if name in PAIRED else (("", 1),):
        bone = rig.data.edit_bones.new(name + side[0])
        bone.head, bone.tail = Vector(a) * Vector((side[1], 1, 1)), Vector(b) * Vector((side[1], 1, 1))
        bone.parent = rig.data.edit_bones.get((parent or "") + side[0]) or rig.data.edit_bones.get(parent or "")
        parts.append((bone.name, bone.head.copy(), bone.tail.copy()))
bpy.ops.object.mode_set(mode="OBJECT")

# Each corner follows the nearest bones, blended at the joints. His arms hang clear of his body, and mustn't take it along
WIDE = {"hips": 0.16, "spine": 0.17, "chest": 0.18, "head": 0.12, "upper_arm": 0.075, "forearm": 0.06, "hand": 0.06, "thigh": 0.085, "shin": 0.07, "foot": 0.07}
groups = {name: body.vertex_groups.new(name=name) for name, _, _ in parts}
for v in body.data.vertices:
    p, far = v.co, []
    for name, a, b in parts:
        side = name[-1] if name[-1] in "LR" else ""
        kind = name[:-1] if side else name
        if side and p.x * (1 if side == "L" else -1) < 0:
            continue
        if kind in ("forearm", "hand") and abs(p.x) < 0.245 or kind == "upper_arm" and abs(p.x) < 0.15 or kind in ("thigh", "shin", "foot") and abs(p.x) > 0.25:
            continue
        if kind in ("hips", "spine") and abs(p.x) > 0.245 or kind == "head" and p.z < 1.5 or kind == "chest" and p.z > 1.66:
            continue
        along = b - a
        t = max(0, min(1, (p - a).dot(along) / along.length_squared))
        far.append(((p - a - along * t).length / WIDE[kind], name))
    far.sort()
    near = [(math.exp(-(d - far[0][0]) * 7), name) for d, name in far[:4]]
    total = sum(w for w, _ in near)
    for w, name in near:
        if w / total > 0.02:
            groups[name].add([v.index], w / total, "REPLACE")
body.parent = rig
body.modifiers.new("rig", "ARMATURE").object = rig
body.data.materials.clear()
body.data.materials.append(bpy.data.materials.new("person"))
body.data.shade_smooth()
for ob in (body, rig):   # he faces +X in the game
    ob.data.transform(Matrix.Rotation(math.pi / 2, 4, "Z"))
for ob in list(bpy.data.objects):
    if ob not in (body, rig):
        bpy.data.objects.remove(ob)
out = os.path.join(OUT, "person.glb")
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_image_format="NONE", export_animations=False, export_apply=False)
print("exported", out, len(body.data.polygons), "faces")
