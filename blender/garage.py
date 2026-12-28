"""Models the garage: walls, open door, workbench, pegboard, the box with open ends and the wood lying about.
Exports assets/garage/garage.glb. Run: blender -b --factory-startup -P blender/garage.py
Places and sizes are the game's: 1 unit = 10 cm, x to the right, y up, z towards the door. Materials are named here and defined in Godot."""
import bmesh, bpy, math, os
from mathutils import Euler, Matrix, Vector

W, D, H = 33, 26, 26                 # half width (x), half depth (z), height
DOOR, LINTEL = 24, 22                # half width and height of the way out
BENCH = 9                            # height of the workbench
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "garage", "garage.glb")

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


def place(x, y, z):
    return Vector((x, -z, y)) / 10


def add(name, bm, mat):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(bpy.data.materials.get(mat) or bpy.data.materials.new(mat))
    me.shade_smooth()
    me.set_sharp_from_angle(angle=math.radians(35))
    scene.collection.objects.link(bpy.data.objects.new(name, me))


def sheets(name, mat, facing, *quads):
    """Flat walls, welded where they meet so baked light has no seams, all facing one way. One UV unit a metre."""
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    facing = place(*facing).normalized()
    a, b = [i for i in range(3) if abs(facing[i]) < 0.5]
    for corners in quads:
        f = bm.faces.new([bm.verts.new(place(*c)) for c in corners])
        f.normal_update()
        if f.normal.dot(facing) < 0:
            f.normal_flip()
        for corner in f.loops:
            corner[uv].uv = corner.vert.co[a], corner.vert.co[b]
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    add(name, bm, mat)


def boxes(name, mat, *parts, bevel=0.05, patch=None):
    """Boxes in one mesh. Each is (x, y, z) of the middle of its foot, its size, and its turn in degrees if it has one.
    The grain runs along each box. With `patch`, every side shows that piece of the picture instead: a corner, then the two edges from it."""
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    for at, size, *turn in parts:
        one = bmesh.new()
        layer = one.loops.layers.uv.new("UVMap")
        bmesh.ops.create_cube(one, size=1)
        size = Vector((size[0], size[2], size[1])) / 10
        for v in one.verts:
            v.co = Vector((v.co.x * size.x, v.co.y * size.y, (v.co.z + 0.5) * size.z))
        if bevel:
            bmesh.ops.bevel(one, geom=one.edges[:], offset=min(bevel / 10, min(size) * 0.3), segments=2, profile=0.6, affect="EDGES")
        for f in one.faces:
            flat = sorted((i for i in range(3) if i != max(range(3), key=lambda i: abs(f.normal[i]))), key=lambda i: -size[i])
            for corner in f.loops:
                u, v = (corner.vert.co[i] for i in flat)
                if patch:
                    u, v = (corner.vert.co[i] / size[i] + (0 if i == 2 else 0.5) for i in flat)   # boxes stand on z = 0
                    x, y = (patch[0][i] + patch[1][i] * u + patch[2][i] * (1 - v) for i in (0, 1))   # texels from the top left
                    corner[layer].uv = x / 1024, 1 - y / 1024
                else:
                    corner[layer].uv = u + at[0] * 0.13, v + at[2] * 0.17   # so no two planks look the same
        x, y, z = turn[0] if turn else (0, 0, 0)
        spin = Euler((math.radians(x), math.radians(-z), math.radians(y))).to_matrix().to_4x4()
        one.transform(Matrix.Translation(place(*at)) @ spin)
        me = bpy.data.meshes.new("part")
        one.to_mesh(me)
        one.free()
        bm.from_mesh(me)
        bpy.data.meshes.remove(me)
    add(name, bm, mat)


# --- the room ---
def upright(x0, x1, y0, y1, z):
    return (x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)


def lying(x0, x1, z0, z1, y):
    return (x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)


sheets("Floor", "floor", (0, 1, 0), lying(-W, W, -D, D, 0))
sheets("Ceiling", "ceiling", (0, -1, 0), lying(-W, W, -D, D, H))
sheets("WallBack", "wall", (0, 0, 1), upright(-W, W, 0, H, -D))
for side in (-1, 1):
    x = W * side
    sheets("WallLeft" if side < 0 else "WallRight", "wall", (-side, 0, 0), ((x, 0, -D), (x, 0, D), (x, H, D), (x, H, -D)))


def round_the_door(z, wide, high):
    """The front wall in four rows and three columns, less the hole."""
    xs, ys = (-wide, -DOOR, DOOR, wide), (0, LINTEL, high)
    return [upright(xs[i], xs[i + 1], ys[j], ys[j + 1], z) for i in range(3) for j in range(2) if (i, j) != (1, 0)]


sheets("WallFront", "wall", (0, 0, -1), *round_the_door(D, W, H))
sheets("WallOutside", "wall", (0, 0, 1), *round_the_door(D + 2.4, W + 2, H + 6))
boxes("DoorFrame", "trim", *[((s * (DOOR - 0.2), 0, D + 1.2), (0.5, LINTEL, 2.6)) for s in (-1, 1)], ((0, LINTEL - 0.5, D + 1.2), (2 * DOOR, 0.5, 2.6)))
sheets("Driveway", "drive", (0, 1, 0), lying(-DOOR - 8, DOOR + 8, D, D + 110, -0.02))
sheets("Lawn", "lawn", (0, 1, 0), lying(-170, -DOOR - 8, D, D + 110, -0.06), lying(DOOR + 8, 170, D, D + 110, -0.06))
boxes("Kerbs", "ceiling", *[((s * (DOOR + 8), -0.4, D + 57), (1, 0.7, 110)) for s in (-1, 1)])

# Solid outer blockers: they stop light leaking round the thin walls while it's baked. Only their shadows show
for n, (at, size) in {"Back": ((0, -1, -D - 1.1), (2 * W + 6, H + 4, 2)), "Left": ((-W - 1.1, -1, 0), (2, H + 4, 2 * D + 4)), "Right": ((W + 1.1, -1, 0), (2, H + 4, 2 * D + 4)),
        "Top": ((0, H + 0.1, 0), (2 * W + 6, 2, 2 * D + 4)), "Under": ((0, -3, 0), (2 * W + 6, 2.99, 2 * D + 0.2)), "FrontLeft": ((-(W + DOOR + 2) / 2, -1, D + 1.2), (W - DOOR + 2, H + 4, 2.2)),
        "FrontRight": (((W + DOOR + 2) / 2, -1, D + 1.2), (W - DOOR + 2, H + 4, 2.2)), "FrontTop": ((0, LINTEL, D + 1.2), (2 * DOOR + 1, H - LINTEL + 3, 2.2))}.items():
    boxes("Blocker" + n, "trim", (at, size), bevel=0)

# --- the door, rolled up under the ceiling, a panel to each row of the picture ---
for i in range(4):
    boxes("Door%d" % i, "door", ((0, 23.5, 22.6 - 5 * i), (2 * DOOR - 1, 0.45, 4.96)))
rails = []
for s in (-1, 1):
    rails += [((s * DOOR, 23.2, 14.5), (0.35, 0.8, 23)), ((s * DOOR, 24, 4), (0.25, 2, 0.25)), ((s * DOOR, 24, 14), (0.25, 2, 0.25)), ((s * (DOOR + 0.3), 0, D - 0.4), (0.3, 23.6, 0.6))]
boxes("DoorRails", "steel", *rails, ((0, 24.7, 11), (0.5, 0.35, 29)), ((0, 24.2, -4.5), (2.6, 1.7, 4)), bevel=0.04)

# --- workbench and pegboard ---
boxes("BenchTop", "plywood", ((0, BENCH - 0.6, -22), (30, 0.6, 8)), ((0, 2.2, -22), (29, 0.35, 7.2)), bevel=0.06)
legs = [((x, 0, z), (0.9, BENCH - 0.6, 0.9)) for x in (-14.2, -4.8, 4.8, 14.2) for z in (-25.3, -18.7)]
boxes("BenchFrame", "timber", *legs, ((0, BENCH - 1.7, -18.5), (28.4, 1.1, 0.4)), ((0, BENCH - 1.7, -25.5), (28.4, 1.1, 0.4)), ((0, 1.4, -18.6), (28.4, 0.8, 0.4)), bevel=0.07)
boxes("Pegboard", "pegboard", ((0, 10.6, -25.72), (30, 9.4, 0.12)), bevel=0)
boxes("PegboardFrame", "timber", ((0, 10.2, -25.7), (31, 0.5, 0.6)), ((0, 19.9, -25.7), (31, 0.5, 0.6)), *[((x, 10.7, -25.7), (0.5, 9.2, 0.6)) for x in (-15.25, 15.25)])

# --- the box: the track runs in at one end and out at the other ---
X0, X1, Z0, Z1, TOP = -11.1, -6.1, -24.2, -20.45, BENCH + 3
middle, long, deep = (X0 + X1) / 2, X1 - X0, Z1 - Z0
printed, plain = ((250, 440), (225, -212), (125, 165)), ((545, 840), (265, -225), (190, 172))
boxes("CartonSides", "card", ((middle, BENCH, Z0), (long, TOP - BENCH, 0.07)), ((middle, BENCH, Z1), (long, TOP - BENCH, 0.07)), bevel=0, patch=printed)
half = deep / 2
boxes("CartonTop", "card", *[((middle, TOP - 0.04, (Z0 + Z1) / 2 + s * half / 2), (long, 0.07, half - 0.02), (s * 1.2, 0, 0)) for s in (-1, 1)], bevel=0, patch=plain)
flaps = []
for x, s in ((X0, -1), (X1, 1)):
    flaps += [((x + s * 0.52, TOP + 0.24, (Z0 + Z1) / 2), (1.15, 0.07, deep - 0.1), (0, 0, s * 28)),     # held up out of the way
              ((x + s * 0.16, BENCH, Z1 + 0.5), (0.07, 2.9, 1.1), (0, s * 20, 0)), ((x + s * 0.12, BENCH, Z0 - 0.48), (0.07, 2.9, 1.05), (0, -s * 16, 0))]
boxes("CartonFlaps", "card", *flaps, bevel=0, patch=plain)

# --- wood: what the saw lies on, and offcuts ---
boxes("Offcuts", "timber", ((2.4, BENCH, -24.9), (1.5, 0.9, 1.1), (0, 8, 0)), ((2.3, BENCH + 0.9, -24.95), (1.3, 0.9, 1.0), (0, -6, 0)), ((2.4, BENCH + 1.8, -24.9), (1.4, 0.45, 1.0), (0, 14, 0)),
      ((2.4, BENCH, -19.75), (1.4, 0.9, 0.9), (0, -4, 0)), ((2.4, BENCH + 0.9, -19.75), (1.2, 0.9, 0.85), (0, 5, 0)), ((2.4, BENCH + 1.8, -19.75), (1.3, 0.45, 0.8)),
      ((10.4, BENCH, -24.7), (3.6, 0.45, 1.5), (0, 9, 0)), ((-20.5, 0, -24.6), (0.45, 13, 1.3), (0, 90, 5)), ((-18.3, 0, -24.9), (0.9, 9, 0.45), (0, 0, -7)), ((-25, 0.02, -24.6), (7, 0.45, 1.3), (0, 6, 0)))

os.makedirs(os.path.dirname(OUT), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_apply=True, export_materials="EXPORT", export_image_format="NONE")
print("exported", OUT, sum(len(o.data.polygons) for o in scene.objects), "faces")
