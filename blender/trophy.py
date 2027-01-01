"""Models the trophies and the turntable of the Collection. Exports assets/models/trophy/trophy.glb.
Run: blender -b --factory-startup -P blender/trophy.py
Sizes are the game's: 1 unit = 10 cm. Every part stands on the floor in the middle, and the trophy's front is towards -Y, +Z in the game.
Parts: Plinth, Cup (which stands on the plinth) and Turntable. Two materials, Metal and Dark: scripts/showcase.gd says how they look."""
import bmesh, bpy, math, os
from mathutils import Matrix, Vector

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "models", "trophy")
os.makedirs(OUT, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
METAL, DARK = 0, 1
LOOKS = [bpy.data.materials.new("Metal"), bpy.data.materials.new("Dark")]
STAND = 0.13           # how high the plinth is
CHECKS = 32            # round the cup. The table has twice as many


def turned(bm, outline, around, looks={}):
    """Turn an outline of (radius, height) on a lathe, from the bottom up. `looks` gives a material to the ring that starts at a point.
    Gives back its corners: bmesh doesn't keep them in the order they were made."""
    rings = [[bm.verts.new((r * math.cos(a * math.tau / around), r * math.sin(a * math.tau / around), z)) for a in range(around)] if r > 0
             else [bm.verts.new((0, 0, z))] * around for r, z in outline]
    for i, (low, high) in enumerate(zip(rings, rings[1:])):
        for a in range(around):
            b = (a + 1) % around
            face = bm.faces.new(list(dict.fromkeys([low[a], low[b], high[b], high[a]])))
            look = looks.get(i, METAL)
            face.material_index = look(a) if callable(look) else look
    return list({v for ring in rings for v in ring})


def tube(bm, path, wide):
    """A round bar along a path, a little flattened."""
    rings = []
    for i, p in enumerate(path):
        along = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        side = Vector((0, 1, 0))
        out = along.cross(side)
        r = wide * (0.8 + 0.5 * math.sin(math.pi * i / (len(path) - 1)))
        rings.append([bm.verts.new(p + side * r * 1.25 * math.cos(a * math.tau / 12) + out * r * math.sin(a * math.tau / 12)) for a in range(12)])
    for low, high in zip(rings, rings[1:]):
        for a in range(12):
            bm.faces.new([low[a], low[(a + 1) % 12], high[(a + 1) % 12], high[a]])


def curve(points, steps):
    """Through every point."""
    p = [Vector((x, 0, z)) for x, z in points]
    p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
    out = []
    for i in range(1, len(p) - 2):
        for k in range(steps):
            t = k / steps
            out.append(0.5 * (2 * p[i] + (p[i + 1] - p[i - 1]) * t + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * t * t + (3 * p[i] - p[i - 1] - 3 * p[i + 1] + p[i + 2]) * t ** 3))
    return out + [p[-2]]


def racer(bm, at, long):
    """A little old racing car for the lid, a cigar with open wheels. Its nose is to the left, and a little to the front."""
    body = turned(bm, [(0, -0.50), (0.075, -0.50), (0.088, -0.485), (0.088, -0.47), (0.105, -0.40), (0.128, -0.25), (0.138, -0.05), (0.135, 0.10), (0.115, 0.25), (0.075, 0.38), (0.035, 0.46), (0, 0.49)], 20)
    for v in body:
        v.co = Vector((v.co.z, v.co.y, v.co.x * 0.92 + 0.19))
    for size, by in [((0.13, 0.12, 0.13), (0.06, 0, 0.325)), ((0.34, 0.13, 0.14), (0.24, 0, 0.275)), ((0.03, 0.17, 0.12), (-0.04, 0, 0.305))]:   # helmet, headrest, windscreen
        ball = bmesh.ops.create_uvsphere(bm, u_segments=16, v_segments=10, radius=0.5)["verts"]
        for v in ball:
            v.co = Vector([v.co[i] * size[i] + by[i] for i in range(3)])
        body += ball
    for x, r in ((-0.32, 0.135), (0.27, 0.15)):
        for side in (-1, 1):
            turn = Matrix.Translation((x, side * 0.235, r)) @ Matrix.Rotation(-side * math.pi / 2, 4, "X") @ Matrix.Translation((0, 0, -0.045))
            wheel = turned(bm, [(0, 0), (r - 0.02, 0), (r, 0.02), (r, 0.07), (r - 0.02, 0.09), (r - 0.045, 0.09), (r - 0.055, 0.075), (0.03, 0.075), (0.025, 0.095), (0, 0.095)], 24, dict.fromkeys(range(5), DARK))
            for v in wheel:
                v.co = turn @ v.co
            body += wheel
        body += bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=0.022, radius2=0.022, depth=0.47, matrix=Matrix.Translation((x, 0, r)) @ Matrix.Rotation(math.pi / 2, 4, "X"))["verts"]
    place = Matrix.Translation(at) @ Matrix.Rotation(math.radians(14), 4, "Z") @ Matrix.Scale(long, 4)
    for v in body:
        v.co = place @ v.co


def finish(bm, name, sharp=35):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.transform(Matrix.Scale(0.1, 4))   # the game imports metres
    me = bpy.data.meshes.new(name)
    for look in LOOKS:
        me.materials.append(look)
    bm.to_mesh(me)
    bm.free()
    me.shade_smooth()
    me.set_sharp_from_angle(angle=math.radians(sharp))
    bpy.context.scene.collection.objects.link(bpy.data.objects.new(name, me))


# --- a square plinth in two steps, with a metal plate let in under the cup ---
bm = bmesh.new()
for half, low, high, look in [(0.150, 0, 0.035, DARK), (0.128, 0.035, STAND - 0.008, DARK), (0.108, STAND - 0.008, STAND, METAL)]:
    made = bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Translation((0, 0, (low + high) / 2)) @ Matrix.Diagonal((2 * half, 2 * half, high - low, 1)))["verts"]
    faces = {f for v in made for f in v.link_faces}
    for f in faces:
        f.material_index = look
    bmesh.ops.bevel(bm, geom=list({e for f in faces for e in f.edges}), offset=0.006 if look == DARK else 0.003, segments=2, affect="EDGES", material=-1)
finish(bm, "Plinth")

# --- the cup: foot, stem with a knob, bowl with a chequered band, lid and the car on top ---
bm = bmesh.new()
outline = [(0, 0), (0.088, 0), (0.092, 0.004), (0.092, 0.012), (0.084, 0.018), (0.062, 0.024), (0.040, 0.036), (0.026, 0.054), (0.021, 0.070),
           (0.026, 0.074), (0.034, 0.082), (0.036, 0.090), (0.034, 0.098), (0.026, 0.106), (0.022, 0.110), (0.030, 0.118), (0.054, 0.130), (0.080, 0.148),
           (0.100, 0.172), (0.113, 0.200), (0.119, 0.226), (0.123, 0.229), (0.123, 0.234), (0.1215, 0.237)]
band = len(outline) - 1
outline += [(0.1235, 0.2555), (0.1255, 0.274), (0.129, 0.277), (0.129, 0.282), (0.126, 0.285), (0.129, 0.302), (0.137, 0.312), (0.140, 0.318), (0.137, 0.324),
            (0.126, 0.326), (0.122, 0.332), (0.112, 0.342), (0.088, 0.352), (0.058, 0.360), (0.050, 0.366), (0.054, 0.374), (0.090, 0.380), (0.116, 0.382), (0.120, 0.385), (0.120, 0.391), (0.117, 0.394), (0, 0.394)]
turned(bm, [(r, z + STAND) for r, z in outline], CHECKS * 2, {band: lambda a: a // 2 % 2, band + 1: lambda a: 1 - a // 2 % 2})
ear = curve([(0.104, 0.186), (0.140, 0.182), (0.172, 0.200), (0.192, 0.236), (0.192, 0.274), (0.170, 0.300), (0.144, 0.300), (0.124, 0.284)], 5)
for side in (-1, 1):
    tube(bm, [Vector((p.x * side, 0, p.z + STAND)) for p in ear], 0.0095)
racer(bm, (0, 0, STAND + 0.393), 0.245)
finish(bm, "Cup")

# --- the turntable: a dark foot, a milled edge, and a chequered ring round the top ---
bm = bmesh.new()
turned(bm, [(0, 0), (0.46, 0), (0.46, 0.014), (0.485, 0.014)], 64, {0: DARK, 1: DARK, 2: DARK})
around = CHECKS * 6
outline = [(0.485, 0.014), (0.500, 0.020), (0.500, 0.056), (0.492, 0.064), (0.486, 0.066), (0.468, 0.066), (0.450, 0.066), (0.446, 0.063), (0.440, 0.063), (0.436, 0.066), (0, 0.066)]
turned(bm, outline, around, {4: lambda a: a // 3 % 2, 5: lambda a: 1 - a // 3 % 2, 7: DARK})
for v in bm.verts:      # the milling
    if v.co.xy.length > 0.498 and round(math.atan2(v.co.y, v.co.x) / math.tau * around) % 2:
        v.co.xy *= 0.988
finish(bm, "Turntable", 30)

bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "trophy.glb"), export_format="GLB", export_materials="EXPORT", export_animations=False)
for o in bpy.context.scene.objects:
    print("exported", o.name, sum(len(p.vertices) - 2 for p in o.data.polygons), "triangles,", tuple(round(d, 3) for d in o.dimensions))
