extends "build_back_yard.gd"
## Assembles environments/park.scn from what blender/park.py makes, garden things and the track. The slide and whatever else
## carries the track are made here, because they follow it.
## Run: godot --headless --path . -s tools/build_park.gd      Takes "-- --bake=4" too, for tools/bake.sh

const CHAIN_SHADE := 0.2   # how thick the chains are for their shadow. In truth 0.09


func _init() -> void:
	level = Level.all.filter(func(l: Level) -> bool: return l.layout == ParkLayout)[0]
	model = "res://assets/park/park.glb"
	coarse = ["Kerbs", "Path", "HedgeCore"]
	flat = ["Lawn", "Beyond", "Path", "MatPyramid", "MatSwings", "MatRoundabout", "MatSlide", "MatBars", "PipeFloor"]


func _materials() -> void:
	super()
	mats.red_mat = _pbr("rubberized_track", 0.8, 1.0, Color(1.35, 1.05, 0.95))
	mats.blue_mat = _pbr("rubberized_track", 0.8, 1.0, Color(0.10, 0.27, 0.42))
	mats.blue_mat.albedo_texture = null
	mats.sand = _pbr("playground_sand", 0.7, 1.0, Color(1.75, 1.6, 1.5))
	mats.path = _pbr("gravel_concrete_03", 0.4, 1.0, Color(1.3, 1.24, 1.14))
	mats.concrete = _pbr("granular_concrete", 0.6, 1.0, Color(1.35, 1.35, 1.32))
	mats.bark = _pbr("plywood", 0.9, 1.0, Color(0.34, 0.31, 0.28), 2.0)
	mats.leaves.albedo_color = Color(0.72, 0.8, 0.74)
	mats.rope = _flat(Color(0.09, 0.08, 0.075), 0.95)
	mats.rubber = _flat(Color(0.025, 0.025, 0.03), 0.65)
	mats.iron = _flat(Color(0.03, 0.045, 0.04), 0.5)
	mats.frame = _flat(Color(0.03, 0.22, 0.45), 0.35)
	mats.lime = _flat(Color(0.34, 0.60, 0.06), 0.42)
	mats.green = _flat(Color(0.05, 0.36, 0.20), 0.5)
	mats.slide = _flat(Color(0.86, 0.58, 0.03), 0.36)
	mats.hedge = _flat(Color(0.035, 0.06, 0.018), 1.0)


func _shell(_model := "") -> void:
	super()
	for chains: MeshInstance3D in [room.get_node("Shell/SwingOverChains"), room.get_node("Shell/SwingBesideChains")]:
		chains.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # so thin that their shadows broke up
		for x: float in [-2.0, 2.0]:
			_rod(Vector3(x, 0, 0), Vector3(x, 0.25 - Swing.LONG, 0), CHAIN_SHADE, chains, "Shade", mats.steel)
			(chains.get_child(-1) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func _furniture() -> void:
	_put("painted_wooden_bench", Vector3(61, 0, 8), -90)   # at the sides, or they hide the track from above
	_put("painted_wooden_bench", Vector3(-62, 0, 8), 90)
	_put("wooden_picnic_table", Vector3(58, 0, -12), 25, 0.8)
	_put("street_lamp_02", Vector3(-56, 21, 35.4), 0, 1.0, false)   # on the posts from blender/park.py
	_put("street_lamp_02", Vector3(58, 21, 35.4), 0, 1.0, false)
	_put("wooden_bucket_01", Vector3(0.8, 0.3, -5.6), 30, 0.62, false)
	var bin := _put("metal_trash_can", Vector3(61, 0, 17), 0, 1.0, false)
	for part: Node3D in bin.get_children():   # the model is two cans side by side. Leave the rusty one out
		if part.name.contains("rust"):
			bin.remove_child(part)
			part.free()


func _is_lawn(p: Vector3) -> bool:
	return p.z < 37 and not [["MatPyramid", -32, 11, 18.1, 18.1], ["MatSwings", -3, 20, 10.8, 12.6], ["MatRoundabout", 34, 17, 13.1, 13.1],
		["MatSlide", 18, -31, 13.1, 13.1], ["Pipe", 11, -9.5, 3.7, 5.9]].any(func(mat: Array) -> bool:   # as in blender/park.py
			return Vector2((p.x - mat[1]) / mat[3], (p.z - mat[2]) / mat[4]).length() < 1)


func _supports(lanes: int) -> void:
	super(lanes)
	var track := level.track(lanes)
	var holder: Node3D = room.get_node("Supports%d" % lanes)
	_slide(track, lanes, holder)
	_hangers(track, lanes, holder)
	_ties(track, lanes, holder)


## A round bar between two points.
func _rod(a: Vector3, b: Vector3, radius: float, holder: Node3D, nm: String, look: Material) -> void:
	var bar := CylinderMesh.new()
	bar.top_radius = radius
	bar.bottom_radius = radius
	bar.height = a.distance_to(b)
	bar.radial_segments = 10
	bar.rings = 0
	_mesh(bar, Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) / 2), holder, nm, false, look)


## The spiral slide: a trough right under the track, held by arms from its pole.
func _slide(track: Track, lanes: int, holder: Node3D) -> void:
	const EVERY := 0.25
	var w := Track.half_width(lanes) + 0.32
	var half := [Vector2(w + 0.5, 1.02), Vector2(w + 0.5, 1.12), Vector2(w + 0.3, 1.15), Vector2(w + 0.13, 0.95), Vector2(w, 0.2), Vector2(w - 0.24, -0.07)]
	var under := [Vector2(w - 0.14, -0.24), Vector2(w + 0.16, 0.1), Vector2(w + 0.3, 0.9)]
	var outline := PackedVector2Array()   # from the left lip across the floor to the right one, and back underneath
	for p: Vector2 in half:
		outline.append(p * Vector2(-1, 1))
	half.reverse()
	outline.append_array(half)
	under.reverse()
	outline.append_array(under)
	under.reverse()
	for p: Vector2 in under:
		outline.append(p * Vector2(-1, 1))
	var poses: Array[Transform3D] = []
	for i in int(track.length / EVERY):
		var at := track.pose(i * EVERY)
		if Vector2(at.origin.x, at.origin.z).distance_to(ParkLayout.SLIDE) < ParkLayout.SLIDE_R + 1:
			poses.append(at)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := outline.size()
	for i in poses.size() - 1:
		for k in n:
			st.set_smooth_group(0)
			var corners := []
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var q := outline[(k + c.y) % n]
				corners.append([poses[i + c.x] * Vector3(q.x, q.y, 0), Vector2((i + c.x) * EVERY, k + c.y) * 0.1])
			for c: int in [0, 1, 2, 0, 2, 3]:
				st.set_uv(corners[c][1])
				st.add_vertex(corners[c][0])
	for end: Array in [[poses[0], [0, 1, 2]], [poses[-1], [0, 2, 1]]]:   # close it off at both ends
		var ears := Geometry2D.triangulate_polygon(outline)
		for i in range(0, ears.size(), 3):
			for c: int in end[1]:
				var q := outline[ears[i + c]]
				st.set_smooth_group(1)
				st.set_uv(q * 0.1)
				st.add_vertex(end[0] * Vector3(q.x, q.y, 0))
	st.generate_normals()
	st.index()
	st.generate_tangents()
	var mesh := st.commit()
	mesh.lightmap_unwrap(Transform3D.IDENTITY, 0.12)
	_mesh(mesh, Transform3D.IDENTITY, holder, "Slide", lanes == showing or ResourceLoader.exists(level.light_data(lanes)), mats.slide)
	var turned := 0.0
	for i in poses.size() - 1:
		var out := Vector3(poses[i].origin.x - ParkLayout.SLIDE.x, 0, poses[i].origin.z - ParkLayout.SLIDE.y)
		turned += rad_to_deg(poses[i].basis.z.angle_to(poses[i + 1].basis.z))
		if turned > 70 and poses[i].origin.y > 2.5:
			turned = 0
			var pole := Vector3(ParkLayout.SLIDE.x, 0, ParkLayout.SLIDE.y) + out.normalized() * 0.6
			var to := poses[i] * Vector3(0, -0.22, 0)
			_rod(Vector3(pole.x, to.y - 1.6, pole.z), to, 0.16, holder, "Arm", mats.red)


## Under the monkey bars the track hangs from the rungs, in slings.
func _hangers(track: Track, lanes: int, holder: Node3D) -> void:
	var bar := BoxMesh.new()
	var out := Track.half_width(lanes) + 0.1
	bar.size = Vector3(0.22, 0.07, 2 * out + 0.16)
	for k in range(1, 15):
		var x := ParkLayout.BARS.x + 3 * k
		var best := track.pose(0)
		for i in track.pos.size():
			var p := track.pos[i]
			if p.y > 12 and absf(p.z - ParkLayout.BARS_Z) < 3 and absf(p.x - x) < absf(best.origin.x - x) + (0.0 if best.origin.y > 12 else 99.0):
				best = track.pose(track.length * i / track.pos.size())
		var foot := best.origin - best.basis.y * (Track.BASE + 0.045)
		_mesh(bar, Transform3D(best.basis * Basis(Vector3.UP, PI / 2), foot), holder, "Sling", false, mats.clip)
		for side: float in [-out, out]:
			var end := foot + best.basis.x * side
			_rod(end, Vector3(x, ParkLayout.BARS_Y, end.z), 0.05, holder, "Hanger", mats.clip)


## Inside the foot of the rope pyramid's net no pillar could stand, so the track is braced against the net.
func _ties(track: Track, lanes: int, holder: Node3D) -> void:
	var n := roundi(track.length / Track.PIECE)
	for i in n:
		var at := track.pose(track.length * i / n)
		var out := Vector2(at.origin.x, at.origin.z) - ParkLayout.PYRAMID
		if out.length() > 11 or at.origin.y < 2:
			continue
		for brace: Array in [[1.0, -0.5], [-0.35, -1.9]]:   # from under its inner edge and its outer half
			var from := at * Vector3(brace[0] * Track.half_width(lanes), -Track.BASE - 0.06, 0)
			var high: float = at.origin.y + brace[1]
			var net := Vector2.from_angle(snappedf(out.angle(), TAU / 12)) * 12 * (1 - high / 23.5)   # the nearest of its 12 long ropes, as in blender/park.py
			_rod(from, Vector3(ParkLayout.PYRAMID.x + net.x, high, ParkLayout.PYRAMID.y + net.y), 0.08, holder, "Tie", mats.clip)


func _collisions() -> void:
	super()
	for part: Node3D in room.get_node("Shell").get_children():
		if part.name.begins_with("Mat") or part.name in ["Path", "Sand", "PipeFloor"]:
			part.get_child(-1).add_to_group("floor", true)


func _lights() -> void:
	super()
	var probe: ReflectionProbe = room.get_node("RoomReflection")
	probe.position = Vector3(0, 21, -2)
	probe.size = Vector3(180, 43, 128)
	probe.origin_offset = Vector3(0, -12, 4)
	var dust: GPUParticles3D = room.get_node("Dust")
	dust.position = Vector3(0, 10.5, 2)
