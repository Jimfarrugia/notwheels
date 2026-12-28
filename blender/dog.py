"""Turns the downloaded German Shepherd into assets/models/dog/dog.glb: no hair particles, fewer faces, smaller textures, facing +X.
Neither file is in git: the licence allows using the dog in a game, but not sharing the model. tools/fetch_assets.py gets it.
Run: blender -b --disable-autoexec --factory-startup .dog/german_shepherd_4k.blend -P blender/dog.py
Real-world metres, Z up, standing on the ground. scripts/dog.gd moves the bones. Add "-- picture.png" to look at it."""
import bpy, math, os, sys
from mathutils import Matrix, Vector

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "models", "dog", "dog.glb")
rig, dog = bpy.data.objects["rig"], bpy.data.objects["dogfix"]
LOOKS = {"Material": "coat", "Material.001": "tongue", "Material.002": "nose", "TEETH": "teeth", "TEETH.001": "gums", "iris": "iris", "iris.001": "iris",
         "Material.003": "cornea", "Material.005": "cornea", "Material.004": "eye", "Material.006": "eye"}

rig.data.pose_position = "REST"
for bone in rig.pose.bones:
    for c in list(bone.constraints):
        bone.constraints.remove(c)
bpy.context.view_layer.update()
parts = [o for o in bpy.data.objects if o.type == "MESH"]
for ob in [rig] + parts:
    ob.hide_set(False)
    ob.hide_viewport = False
    for m in list(ob.modifiers):   # the bones, only once, are put back below
        if m.type in ("PARTICLE_SYSTEM", "ARMATURE", "NODES"):
            ob.modifiers.remove(m)
    world = ob.matrix_world.copy()
    ob.parent = None
    ob.matrix_world = Matrix.Rotation(math.pi, 4, "Z") @ world


def only(*obs):
    bpy.ops.object.select_all(action="DESELECT")
    for ob in obs:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]


only(rig, *parts)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
fewer = dog.modifiers.new("Fewer", "DECIMATE")
fewer.ratio = 0.3            # its coat is a picture, so this can't be seen, and every layer of fur draws them all again
for ob in parts:
    only(ob)
    for m in list(ob.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)

# How long the fur is, for effects/fur.gdshader: long on the body, short on legs and face, none on nose, paws and ears
low = min(v.co.z for v in dog.data.vertices)
fur = dog.data.color_attributes.new("Fur", "FLOAT_COLOR", "POINT")
for v in dog.data.vertices:
    x, z = v.co.x, v.co.z - low
    share = min(1, max(0, (z - 0.05) / 0.30)) ** 1.3                      # up from the paws
    share *= 1 - 0.75 * min(1, max(0, (x - 0.33) / 0.10))                  # shorter over the face, to nothing at the nose
    share *= 1 - min(1, max(0, (x - 0.46) / 0.05))
    if x > 0.2:
        share *= 1 - min(1, max(0, (z - 0.74) / 0.05))                     # ears
    fur.data[v.index].color = (share, share, share, 1)
for ob in parts:
    if ob is not dog:
        ob.data.color_attributes.new("Fur", "FLOAT_COLOR", "POINT")
        for c in ob.data.color_attributes["Fur"].data:
            c.color = (0, 0, 0, 1)
    ob.data.color_attributes.active_color = ob.data.color_attributes["Fur"]
    for slot in ob.material_slots:
        old = slot.material.name
        new = bpy.data.materials.get(LOOKS[old]) or bpy.data.materials.new(LOOKS[old])
        if LOOKS[old] == "coat" and not new.node_tree.nodes.get("picture"):
            nodes, links = new.node_tree.nodes, new.node_tree.links
            for picture, socket in (("dog2_C.jpg", "Base Color"), ("dog_N2.jpg", "Normal")):
                node = nodes.new("ShaderNodeTexImage")
                node.name = "picture"
                node.image = bpy.data.images[picture]
                node.image.scale(2048, 2048)
                if socket == "Normal":
                    bumps = nodes.new("ShaderNodeNormalMap")
                    links.new(node.outputs["Color"], bumps.inputs["Color"])
                    node = bumps
                links.new(node.outputs[0], nodes["Principled BSDF"].inputs[socket])
        slot.material = new
only(dog, *[p for p in parts if p is not dog])
bpy.ops.object.join()
for group in list(dog.vertex_groups):
    if group.name not in rig.data.bones:
        dog.vertex_groups.remove(group)
bare = [v.index for v in dog.data.vertices if not any(g.weight > 0 for g in v.groups)]
dog.vertex_groups["ORG-spine.011"].add(bare, 1, "REPLACE")                # parts of the head that no bone carried
dog.modifiers.new("Armature", "ARMATURE").object = rig
dog.parent = rig

os.makedirs(os.path.dirname(OUT), exist_ok=True)
only(rig, dog)
bpy.ops.export_scene.gltf(filepath=OUT, use_selection=True, export_animations=False, export_def_bones=False, export_yup=True, export_apply=False,
                          export_vertex_color="ACTIVE", export_tangents=True, export_image_format="JPEG", export_jpeg_quality=92)
lo, hi = ([f(v.co[i] for v in dog.data.vertices) for i in range(3)] for f in (min, max))
print("DOG", len(dog.data.polygons), "faces, from", [round(x, 3) for x in lo], "to", [round(x, 3) for x in hi], len(bare), "loose", os.path.getsize(OUT) // 1000, "kB")

if "--" in sys.argv:
    scene = bpy.context.scene
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.location = (1.7, -1.9, 0.8)
    cam.rotation_euler = (Vector((0.05, 0, 0.42)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = 62
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy, sun.rotation_euler = 4, (0.8, 0.5, 0)
    scene.collection.objects.link(sun)
    scene.render.engine, scene.cycles.device, scene.cycles.samples = "CYCLES", "CPU", 6
    scene.render.resolution_x, scene.render.resolution_y, scene.render.filepath = 700, 520, sys.argv[-1]
    bpy.ops.render.render(write_still=True)
