"""Turns the downloaded ginger cat into assets/models/cat/cat.glb: no hair particles, smoother, smaller textures, and whiskers.
Neither file is in git: the licence allows using the cat in a game, but not sharing the model. tools/fetch_assets.py gets it.
Run: blender -b --disable-autoexec --factory-startup .cat/ginger_cat_4k.blend -P blender/cat.py
Real-world metres, Z up, facing +X, standing on the ground. scripts/cat.gd moves the bones."""
import bpy, math, os, random
from mathutils import Vector

random.seed(3)
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "models", "cat", "cat.glb")
rig, cat = bpy.data.objects["Armature"], bpy.data.objects["cat.001"]

rig.data.pose_position = "REST"
for bone in rig.pose.bones:
    for c in list(bone.constraints):
        bone.constraints.remove(c)
for m in list(cat.modifiers):
    if m.type == "PARTICLE_SYSTEM":
        cat.modifiers.remove(m)
bpy.ops.object.select_all(action="DESELECT")
for ob in (rig, cat):
    ob.hide_set(False)
    ob.select_set(True)
bpy.context.view_layer.objects.active = rig
world = rig.matrix_world.copy()
rig.parent = None
rig.matrix_world = world
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bpy.context.view_layer.objects.active = cat
bpy.ops.object.modifier_apply(modifier="Subdivision")

# How long the fur is, for effects/fur.gdshader: long on the body, short on legs and head. None on the nose and eyes, nor
# on paws and ears, where the texture is too stretched for it
LONG = {cat.vertex_groups[name].index: share for name, share in {"hair_body": 1.0, "hair_legs": 0.45, "hair_head": 0.4}.items()}
fur = cat.data.color_attributes.new("Fur", "FLOAT_COLOR", "POINT")
for v in cat.data.vertices:
    share = min(1.0, sum(LONG.get(g.group, 0) * g.weight for g in v.groups)) * min(1.0, max(0.0, (v.co.z - 0.03) / 0.04))
    share *= 1 - min(1.0, 2 * sum(g.weight for g in v.groups if g.group == cat.vertex_groups["ears"].index))
    fur.data[v.index].color = (share, share, share, 1)
cat.data.color_attributes.active_color = fur

# Whiskers: thin tapered strips, two crossed so they never vanish edge-on. Rooted at the points the hair grew from
group = cat.vertex_groups["whiskers"].index
roots = [v.co.copy() for v in cat.data.vertices if any(g.group == group and g.weight > 0.6 for g in v.groups)]
nose = max(v.co.x for v in cat.data.vertices)
verts, faces = [], []
for root in random.sample(roots, min(26, len(roots))):
    side = 1 if root.y > 0 else -1
    out = Vector((random.uniform(-0.25, 0.25), side, random.uniform(-0.25, 0.3))).normalized()
    long = random.uniform(0.03, 0.055)
    for across in (Vector((1, 0, 0)), Vector((0, 0, 1))):
        first = len(verts)
        for k in range(6):
            t = k / 5
            at = root + out * long * t + Vector((-0.008, 0, -0.012)) * t * t
            wide = across * 0.00035 * (1 - t * 0.85)
            verts += [at - wide, at + wide]
        faces += [(first + 2 * k, first + 2 * k + 1, first + 2 * k + 3, first + 2 * k + 2) for k in range(5)]
mesh = bpy.data.meshes.new("Whiskers")
mesh.from_pydata(verts, [], faces)
mesh.materials.append(bpy.data.materials.new("whiskers"))
whiskers = bpy.data.objects.new("Whiskers", mesh)
bpy.context.scene.collection.objects.link(whiskers)
whiskers.vertex_groups.new(name="Bone.004").add(range(len(verts)), 1, "REPLACE")
whiskers.modifiers.new("Armature", "ARMATURE").object = rig
whiskers.parent = rig

for image in bpy.data.images:
    if image.size[0] > 2048:
        image.scale(2048, 2048)
os.makedirs(os.path.dirname(OUT), exist_ok=True)
bpy.ops.object.select_all(action="DESELECT")
for ob in (rig, cat, whiskers):
    ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT, use_selection=True, export_animations=False, export_def_bones=False, export_yup=True,
                          export_apply=False, export_vertex_color="ACTIVE", export_tangents=True, export_image_format="JPEG", export_jpeg_quality=92)
lo = [min((cat.matrix_world @ v.co)[i] for v in cat.data.vertices) for i in range(3)]
hi = [max((cat.matrix_world @ v.co)[i] for v in cat.data.vertices) for i in range(3)]
print("CAT", len(cat.data.polygons), "faces, from", [round(x, 3) for x in lo], "to", [round(x, 3) for x in hi], len(roots), "whisker roots", os.path.getsize(OUT) // 1000, "kB")
