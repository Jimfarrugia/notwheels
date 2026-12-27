"""Models the living room shell and soft furnishings, then exports assets/room/room.glb.
Run: blender -b --factory-startup -P blender/living_room.py
Real-world metres, Z up. Godot import scales by 10. Materials are named here and defined in Godot."""
import bmesh, bpy, math, os, random
from mathutils import Matrix, Vector

random.seed(7)
W, D, H = 3.0, 2.5, 2.6                      # half width (x), half depth (y), height
WINDOWS = [(-1.75, -0.35), (0.35, 1.75)]     # y ranges on the west wall
SILL, LINTEL, REVEAL = 0.10, 2.25, 0.20
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "room", "room.glb")

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


def material(name):
    return bpy.data.materials.get(name) or bpy.data.materials.new(name)


def add(name, bm, mat, smooth=False):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(material(mat))
    for p in me.polygons:
        p.use_smooth = smooth
    ob = bpy.data.objects.new(name, me)
    scene.collection.objects.link(ob)
    return ob


def box_uv(ob):
    """One UV unit per metre, projected along each face's main axis."""
    me = ob.data
    uv = me.uv_layers.new(name="UVMap").data
    for p in me.polygons:
        a = max(range(3), key=lambda i: abs(p.normal[i]))
        for li in p.loop_indices:
            c = me.vertices[me.loops[li].vertex_index].co
            uv[li].uv = (c.y, c.z) if a == 0 else (c.x, c.z) if a == 1 else (c.x, c.y)


def quad(bm, *pts):
    return bm.faces.new([bm.verts.new(p) for p in pts])


def box(name, lo, hi, mat, bevel=0.004):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    lo, hi = Vector(lo), Vector(hi)
    for v in bm.verts:
        v.co = Vector(lo[i] + (v.co[i] + 0.5) * (hi[i] - lo[i]) for i in range(3))
    if bevel:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=2, profile=0.6, affect="EDGES")
    ob = add(name, bm, mat, True)
    ob.data.set_sharp_from_angle(angle=math.radians(35))
    box_uv(ob)
    return ob


# --- shell ---
bm = bmesh.new(); quad(bm, (-W, -D, 0), (W, -D, 0), (W, D, 0), (-W, D, 0)); box_uv(add("Floor", bm, "floor"))
bm = bmesh.new(); quad(bm, (-W, D, H), (W, D, H), (W, -D, H), (-W, -D, H)); box_uv(add("Ceiling", bm, "ceiling"))
bm = bmesh.new(); quad(bm, (-W, D, 0), (W, D, 0), (W, D, H), (-W, D, H)); box_uv(add("WallNorth", bm, "wall"))
bm = bmesh.new(); quad(bm, (W, -D, 0), (-W, -D, 0), (-W, -D, H), (W, -D, H)); box_uv(add("WallSouth", bm, "wall"))
bm = bmesh.new(); quad(bm, (W, D, 0), (W, -D, 0), (W, -D, H), (W, D, H)); box_uv(add("WallEast", bm, "wall"))

# West wall: one welded sheet with holes, so baked light has no seams between panels.
ys = sorted({-D, D, *(y for w in WINDOWS for y in w)})
zs = [0, SILL, LINTEL, H]
bm = bmesh.new()
grid = {(y, z): bm.verts.new((-W, y, z)) for y in ys for z in zs}
for y0, y1 in zip(ys, ys[1:]):
    for z0, z1 in zip(zs, zs[1:]):
        if (y0, y1) in WINDOWS and z0 == SILL:
            continue
        bm.faces.new([grid[y0, z0], grid[y1, z0], grid[y1, z1], grid[y0, z1]])
box_uv(add("WallWest", bm, "wall"))
bm = bmesh.new()
for y0, y1 in WINDOWS:
    a, b = -W - REVEAL, -W
    quad(bm, (a, y0, SILL), (b, y0, SILL), (b, y0, LINTEL), (a, y0, LINTEL))
    quad(bm, (b, y1, SILL), (a, y1, SILL), (a, y1, LINTEL), (b, y1, LINTEL))
    quad(bm, (b, y0, LINTEL), (b, y1, LINTEL), (a, y1, LINTEL), (a, y0, LINTEL))
box_uv(add("Reveals", bm, "trim"))
# Solid outer blocker: stops light leaking around the thin walls while baking.
for n, lo, hi in (("N", (-W - .3, D + .01, -.1), (W + .3, D + .2, H + .2)), ("S", (-W - .3, -D - .2, -.1), (W + .3, -D - .01, H + .2)),
                  ("E", (W + .01, -D - .2, -.1), (W + .2, D + .2, H + .2)), ("T", (-W - .3, -D - .2, H + .01), (W + .3, D + .2, H + .2)), ("B", (-W - .3, -D - .2, -.3), (W + .3, D + .2, -.0004))):
    box("Blocker" + n, lo, hi, "trim", 0)

# --- windows ---
for i, (y0, y1) in enumerate(WINDOWS):
    x0, x1, t = -W - 0.13, -W - 0.07, 0.06
    parts = [((x0, y0, SILL), (x1, y0 + t, LINTEL)), ((x0, y1 - t, SILL), (x1, y1, LINTEL)),
             ((x0, y0 + t, SILL), (x1, y1 - t, SILL + t)), ((x0, y0 + t, LINTEL - t), (x1, y1 - t, LINTEL))]
    mid = (y0 + y1) / 2
    parts.append(((x0, mid - .045, SILL + t), (x1, mid + .045, LINTEL - t)))
    for k in (1, 2):
        z = SILL + (LINTEL - SILL) * k / 3
        parts.append(((x0 + .015, y0 + t, z - .014), (x1 - .015, y1 - t, z + .014)))
    for j, (lo, hi) in enumerate(parts):
        box(f"Window{i}_{j}", lo, hi, "trim", 0.006)
    box(f"Sill{i}", (-W - REVEAL, y0 - .05, SILL - .035), (-W + .05, y1 + .05, SILL), "trim", 0.008)
    box(f"HandleA{i}", (-W - .07, mid - .012, 1.02), (-W - .035, mid + .012, 1.16), "metal", 0.005)


# --- skirting and cornice: a profile swept along each wall ---
def sweep(name, profile, runs, mat):
    for k, (p0, p1, inward) in enumerate(runs):
        bm = bmesh.new()
        p0, p1, inward = Vector(p0), Vector(p1), Vector(inward)
        rows = [[bm.verts.new(p + inward * d + Vector((0, 0, z))) for d, z in profile] for p in (p0, p1)]
        for a in range(len(profile) - 1):
            bm.faces.new([rows[0][a], rows[0][a + 1], rows[1][a + 1], rows[1][a]])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if bm.faces[:][0].normal.dot(inward) < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
        ob = add(f"{name}{k}", bm, mat, True)
        ob.data.set_sharp_from_angle(angle=math.radians(40))
        box_uv(ob)


runs = [((-W, D, 0), (W, D, 0), (0, -1, 0)), ((W, -D, 0), (-W, -D, 0), (0, 1, 0)), ((W, D, 0), (W, -D, 0), (-1, 0, 0))]
west = [(-D, WINDOWS[0][0] - .05), (WINDOWS[0][1] + .05, WINDOWS[1][0] - .05), (WINDOWS[1][1] + .05, D)]
skirt = [(.018, 0), (.018, .095), (.015, .104), (.012, .108), (.012, .118), (.008, .128), (0, .132)]
sweep("Skirting", skirt, runs + [((-W, a, 0), (-W, b, 0), (1, 0, 0)) for a, b in west], "trim")
corn = [(0, H - .09), (.012, H - .088), (.018, H - .07), (.035, H - .045), (.06, H - .022), (.075, H - .015), (.08, H)]
sweep("Cornice", corn, runs + [((-W, -D, 0), (-W, D, 0), (1, 0, 0))], "trim")

# --- curtains ---
def curtain(name, y0, y1, folds, phase):
    nx, nz = folds * 14, 40
    top, bottom, x = LINTEL + 0.12, 0.012, -W + 0.11
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    rows = []
    for j in range(nz + 1):
        v = j / nz
        row = []
        for i in range(nx + 1):
            u = i / nx
            fold = math.sin(u * folds * math.tau + phase + 0.5 * math.sin(v * 2.2 + u * 9))
            depth = (0.026 + 0.022 * v) * (0.8 + 0.3 * math.sin(u * 17 + phase))
            gather = 1 - 0.10 * math.sin(v * math.pi)
            y = (y0 + y1) / 2 + (u - .5) * (y1 - y0) * gather + 0.007 * math.sin(v * 5 + u * 23)
            row.append((bm.verts.new((x + fold * depth, y, top + (bottom - top) * v)), (u * (y1 - y0) * 1.9, v * (top - bottom))))
        rows.append(row)
    for j in range(nz):
        for i in range(nx):
            c = [rows[j][i], rows[j + 1][i], rows[j + 1][i + 1], rows[j][i + 1]]
            f = bm.faces.new([p[0] for p in c])
            for l, p in zip(f.loops, c):
                l[uv].uv = p[1]
    add(name, bm, "curtain", True)


for i, (y0, y1) in enumerate(WINDOWS):
    curtain(f"CurtainL{i}", y0 - .26, y0 + .16, 6, i * 1.3)
    curtain(f"CurtainR{i}", y1 - .16, y1 + .26, 6, i * 2.1 + .7)
bm = bmesh.new()
bmesh.ops.create_cone(bm, cap_ends=True, segments=20, radius1=.013, radius2=.013, depth=4.5,
                      matrix=Matrix.Translation((-W + .11, 0, LINTEL + .13)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
for s in (-1, 1):
    bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=12, radius=.028, matrix=Matrix.Translation((-W + .11, s * 2.27, LINTEL + .13)))
box_uv(add("CurtainRod", bm, "metal", True))

# --- rug, with a soft rounded edge and a fringe on the short sides ---
RX, RY, RW, RD, RT = 0.35, -0.55, 1.45, 1.0, 0.011
bm = bmesh.new()
nx, ny = 96, 66
vs = {}
for i in range(nx + 1):
    for j in range(ny + 1):
        u, v = i / nx * 2 - 1, j / ny * 2 - 1
        edge = min((1 - abs(u)) * RW, (1 - abs(v)) * RD)
        h = RT * min(1, edge / .012) ** .5 if edge > 1e-6 else 0.0005
        wob = .004 * math.sin(v * 9) * (abs(u) > .97) + .003 * math.sin(u * 13) * (abs(v) > .97)
        h += .0012 * math.sin(u * 5 + v * 3) * math.sin(v * 7) if edge > .05 else 0
        vs[i, j] = bm.verts.new((RX + u * RW + wob, RY + v * RD + wob, h))
for i in range(nx):
    for j in range(ny):
        bm.faces.new([vs[i, j], vs[i + 1, j], vs[i + 1, j + 1], vs[i, j + 1]])
box_uv(add("Rug", bm, "rug", True))
bm = bmesh.new()
for s in (-1, 1):
    y = -RD
    while y < RD:
        a, l = random.uniform(-.25, .25), random.uniform(.05, .065)
        x0, prev = RX + s * RW, None
        for k in range(5):
            t = k / 4
            c = Vector((x0 + s * l * t, RY + y + a * l * t + .004 * math.sin(t * 5 + y * 90), .006 * (1 - t) + .0016))
            w = .0021 * (1 - .4 * t)
            cur = [bm.verts.new(c + Vector((0, -w, 0))), bm.verts.new(c + Vector((0, 0, w * 1.2))), bm.verts.new(c + Vector((0, w, 0)))]
            if prev:
                for q in range(2):
                    f = bm.faces.new([prev[q], cur[q], cur[q + 1], prev[q + 1]])
            prev = cur
        y += random.uniform(.0065, .0095)
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
ob = add("RugFringe", bm, "fringe", True)
box_uv(ob)

bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_apply=True, export_materials="EXPORT", export_image_format="NONE")
print("exported", OUT, sum(len(o.data.polygons) for o in scene.objects), "faces")
