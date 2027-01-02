extends "build_back_yard.gd"
## Assembles environments/theme_park.scn from what blender/theme_park.py makes and the track. The trestles under the track and the torn steel at
## its two gaps are made here, because they follow it.
## Run: godot --headless --path . -s tools/build_theme_park.gd      Takes "-- --bake=4" too, for tools/bake.sh

const DUSK := Vector3(0.78, -0.42, -0.50)   # the way the last sunlight shines: low, from the left and a little in front
const SKY_TURN := -115.0                    # degrees. It puts the glow in the sky's picture on that side too
const LIGHTS := Rect2(-100, -62, 208, 122)  # what the picture of the bulbs' light covers, x and z
const DOT := 2.0                            # how big one dot of that is
const LEGS := 2.5                           # track higher than this stands on trestles, and the rest on the usual pillars
const CRACKLE := "res://assets/sounds/sparks.ogg"   # of the sparks at the gaps
const TURNS := {"Merry": Vector3(0, 0.32, 0), "Wheel": Vector3(0, 0, -0.09)}   # parts of the shell, by how their names begin, and how fast they go round
const STILL := ["WheelLegs"]
var _points := PackedVector3Array()         # of the track whose trestles are being built, half a unit apart


func _init() -> void:
	level = Level.all.filter(func(l: Level) -> bool: return l.layout == ThemeParkLayout)[0]
	model = "res://assets/theme_park/theme_park.glb"
	coarse = ["Floor", "Lawn"]
	flat = ["Floor", "Lawn", "Beyond", "Glows", "Bulbs", "MerryBulbs", "WheelBulbs", "RingBulbs", "Flags", "CartGlass", "Edging", "LeavesBeyond", "WoodsBeyond"]


func _materials() -> void:
	super()
	mats.paving = _shader("fairground", {"stone": _tex("gravel_concrete_03", "diff"), "bumps": _tex("gravel_concrete_03", "nor"),
		"area": Vector4(LIGHTS.position.x, LIGHTS.position.y, LIGHTS.size.x, LIGHTS.size.y)})
	mats.lawn.set_shader_parameter("dark", Color(0.10, 0.16, 0.07))
	mats.lawn.set_shader_parameter("light", Color(0.27, 0.36, 0.17))
	mats.leaves.albedo_color = Color(0.42, 0.50, 0.42)
	mats.leaves.backlight = Color(0.08, 0.10, 0.03)
	mats.canvas = _shader("canvas", {"weave": _tex("rough_linen", "nor")})
	mats.flag = _flat(Color.WHITE, 0.85)
	mats.flag.cull_mode = BaseMaterial3D.CULL_DISABLED
	mats.paint = _flat(Color.WHITE, 0.42)
	mats.gloss = _flat(Color.WHITE, 0.22)
	mats.mirror = _flat(Color(0.9, 0.92, 0.95), 0.08, 1.0)
	mats.glass = _flat(Color(0.8, 0.9, 1.0, 0.12), 0.05)
	mats.glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mats.warm = _flat(Color(0.85, 0.6, 0.42), 1.0)   # lit from inside
	mats.warm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for look: String in ["flag", "paint", "gloss", "warm", "bark"]:
		mats[look].vertex_color_use_as_albedo = true
	mats.bulb = _shader("bulbs", {})
	mats.torn = _flat(Color(0.55, 0.53, 0.52), 0.35, 0.6)   # bare steel, where it broke
	mats.torn.disable_specular_occlusion = true


func _shell(_model := "") -> void:
	super()
	var shell: Node3D = room.get_node("Shell")
	for what: String in TURNS:
		var turning := Turning.new()
		turning.name = {"Merry": "MerryGoRound", "Wheel": "BigWheel"}[what]
		turning.speed = TURNS[what]
		for part: MeshInstance3D in shell.get_children():
			if part.name.begins_with(what) and part.name not in STILL:
				if turning.get_child_count() == 0:
					turning.position = (shell.get_node(what + "Bulbs") as Node3D).position
				shell.remove_child(part)
				part.position -= turning.position
				turning.add_child(part)
				part.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
				part.layers = ToyCar.VISUAL_LAYER   # no scorch marks on it
		room.add_child(turning)
	for part: MeshInstance3D in shell.get_children():
		if part.name.begins_with("Ring"):   # the drop tower's seats, which scripts/drop_ring.gd moves
			part.add_to_group("moves", true)
			part.set_meta("still", part.transform)
			part.position.y = DropRing.REST
			part.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
			part.layers = ToyCar.VISUAL_LAYER
	for part: MeshInstance3D in shell.get_children():
		if part.name in ["Bulbs", "Glows", "Flags", "CartGlass", "Wires", "Balloons", "PaintedFront"]:   # too thin or too many for a lightmap
			part.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	mats.paving.set_shader_parameter("lights", _light_from_bulbs())


func _furniture() -> void:
	# As small as the rest of the fair
	for seat: Array in [[-13, 17, 160], [-10.5, 15.8, 185], [17.6, 17.2, 170], [27, 20, 200], [-17.5, -40.5, 180], [-0.5, -40.5, 180], [16.5, -40.5, 180]]:
		_put("painted_wooden_bench", Vector3(seat[0], 0, seat[1]), seat[2], 0.16)
	for bin: Array in [[-11.8, 16.3], [19, 18], [-15.6, -40.5], [1.4, -40.5]]:
		var cans := _put("metal_trash_can", Vector3(bin[0], 0, bin[1]), 0, 0.17, false)
		for part: Node3D in cans.get_children():   # the model is two cans side by side. Leave the rusty one out
			if part.name.contains("rust"):
				cans.remove_child(part)
				part.free()


func _grass(_lanes: int) -> void:
	pass   # the track only runs over tarmac


## How much light falls on the tarmac from all the bulbs and doorways, seen from above.
func _light_from_bulbs() -> ImageTexture:
	const CELL := 2.0
	var lamps := {}   # bulbs near each other count as one: where it is, and its colour
	for part: MeshInstance3D in room.find_children("*Bulbs", "MeshInstance3D", true, false) + [room.get_node("Shell/Glows")]:
		if part.name == "RingBulbs":
			continue   # it moves, so it leaves no light on the ground
		var at := part.position + (Vector3.ZERO if part.get_parent().name == "Shell" else (part.get_parent() as Node3D).position)
		var arrays := part.mesh.surface_get_arrays(0)
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var share := 0.09 if part.name == "Glows" else 0.016   # of a bulb's light, for each corner of it
		for i in arrays[Mesh.ARRAY_VERTEX].size():
			var p: Vector3 = at + arrays[Mesh.ARRAY_VERTEX][i]
			if p.y > 16:
				continue
			var cell := (p / CELL).floor()
			var so_far: Array = lamps.get(cell, [Vector3.ZERO, Vector3.ZERO, 0])
			lamps[cell] = [so_far[0] + p, so_far[1] + Vector3(colors[i].r, colors[i].g, colors[i].b) * share, so_far[2] + 1]
	var picture := Image.create_empty(int(LIGHTS.size.x / DOT), int(LIGHTS.size.y / DOT), false, Image.FORMAT_RGBH)
	for y in picture.get_height():
		for x in picture.get_width():
			var here := Vector3(LIGHTS.position.x + (x + 0.5) * DOT, 0, LIGHTS.position.y + (y + 0.5) * DOT)
			var light := Vector3.ZERO
			for lamp: Array in lamps.values():
				var away: Vector3 = lamp[0] / lamp[2] - here
				var far := away.length_squared()
				if far < 900:
					light += lamp[1] * maxf(away.y, 0.4) / pow(far + 2.0, 1.5) * 9.0
			picture.set_pixel(x, y, Color(light.x, light.y, light.z))
	return ImageTexture.create_from_image(picture)


func _supports(lanes: int) -> void:
	super(lanes)
	var track := level.track(lanes)
	var holder: Node3D = room.get_node("Supports%d" % lanes)
	for pillar: MeshInstance3D in holder.get_children():
		if pillar.mesh.get_aabb().size.y > LEGS:
			holder.remove_child(pillar)
			pillar.free()
	_trestles(track, lanes, holder)
	for gap in track.gaps.size():
		_wreck(track, lanes, holder, gap)


## A bar between two points, added to a mesh.
func _bar(st: SurfaceTool, a: Vector3, b: Vector3, radius: float, sides := 8) -> void:
	var bar := CylinderMesh.new()
	bar.top_radius = radius
	bar.bottom_radius = radius
	bar.height = a.distance_to(b)
	bar.radial_segments = sides
	bar.rings = 0
	var up := (b - a).normalized()
	st.append_from(bar, 0, Transform3D(Basis(Quaternion(Vector3.UP, up)) if up.y > -0.999 else Basis(Vector3.RIGHT, PI), (a + b) / 2))


func _new_mesh() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


## As under a roller coaster: a leg on either side with bars across. Where there's more track underneath, a leg stands further out.
func _trestles(track: Track, lanes: int, holder: Node3D) -> void:
	_points.clear()
	for s in int(track.length * 2):
		_points.append(track.pose(s / 2.0).origin)
	var wide := Track.half_width(lanes)
	var n := roundi(track.length / Track.PIECE)
	var st := _new_mesh()
	var count := 0
	for i in n:
		var p := track.pose(track.length * i / n)
		if p.origin.y < LEGS or p.basis.y.y < 0.85 or not track.has_joint(track.length * i / n):
			continue
		var out := Vector3(p.basis.x.x, 0, p.basis.x.z).normalized()
		var tops := []
		var feet := []
		for side: float in [-1, 1]:
			var reach := maxf(wide * 0.72, 0.42)
			while reach < 5:
				var top := p * Vector3(side * reach, -Track.BASE - 0.16, 0)
				var foot := Vector3(top.x, 0, top.z) + out * side * top.y * 0.05
				if _is_free(top, foot, wide, top.y - 1.2):
					tops.append(top)
					feet.append(foot)
					break
				reach += 0.25
		if tops.is_empty() or tops.any(func(top: Vector3) -> bool: return not _is_free(top, p.origin, wide, p.origin.y - 1.2)):
			continue
		for k in tops.size():
			_bar(st, tops[k], feet[k], 0.10)
			_bar(st, feet[k], feet[k] + Vector3.UP * 0.12, 0.26, 12)
			_bar(st, tops[k], p * Vector3(0, -Track.BASE - 0.1, 0), 0.08)
		if tops.size() == 2:
			var y := minf(tops[0].y, tops[1].y) - 2.2
			while y > 0.8:
				var ends := [0, 1].map(func(k: int) -> Vector3: return feet[k].lerp(tops[k], y / tops[k].y))
				if _is_free(ends[0], ends[1], wide, p.origin.y - 1.2):
					_bar(st, ends[0], ends[1], 0.06, 6)
					var higher: Vector3 = feet[1].lerp(tops[1], minf(1, (y + 2.1) / tops[1].y))
					if _is_free(ends[0], higher, wide, p.origin.y - 1.2):
						_bar(st, ends[0], higher, 0.045, 6)
				y -= 2.2
		count += 1
		if count % 8 == 0:   # a few at a time, so that those out of sight aren't drawn
			_mesh(st.commit(), Transform3D.IDENTITY, holder, "Trestle", false, mats.clip)
			st = _new_mesh()
	if count % 8:
		_mesh(st.commit(), Transform3D.IDENTITY, holder, "Trestle", false, mats.clip)
	print("%d lanes: %d trestles" % [lanes, count])


## Does a bar from here to there keep clear of all the track lower than `under`, and of the merry-go-round?
func _is_free(from: Vector3, to: Vector3, wide: float, under: float) -> bool:
	var steps := maxi(2, int(from.distance_to(to) / 0.5))
	for i in range(0, steps + 1):
		var at := from.lerp(to, float(i) / steps)
		if Vector2(at.x, at.z).distance_to(ThemeParkLayout.MERRY) < ThemeParkLayout.MERRY_R + 0.2:
			return false
		for q in _points:
			if absf(q.y - at.y) < 1.1 and q.y < under and Vector2(q.x - at.x, q.z - at.z).length() < wide + 0.45:
				return false
	return true


## Both ends of a gap: the track torn open like sheet steel, buckled legs of its own, bits on the ground, and sparks off one corner.
## Nothing of it sticks up where cars fly, and none of it is solid: a car that falls in explodes on the ground.
func _wreck(track: Track, lanes: int, holder: Node3D, which: int) -> void:
	var gap := track.gaps[which]
	var rng := RandomNumberGenerator.new()
	var wide := Track.half_width(lanes)
	var parts: Array[ArrayMesh] = []
	for attempt in 200:   # they bend at random, until nothing is where cars fly
		rng.seed = 11 + which + 2 * attempt
		parts = _tear(track, gap, lanes, which, rng)
		if _is_clear(track, gap, lanes, parts):
			break
		if attempt == 199:
			push_error("Torn steel in the cars' way at the gap at %.0f" % gap.from)
	for i in 3:
		_mesh(parts[i], Transform3D.IDENTITY, holder, ["Torn", "TornEdges", "Buckled"][i], false, [mats.orange, mats.torn, mats.clip][i])
	# The sparks come off a right-hand corner: of the near end at the first gap, and of the far one at the second
	var corner := track.pose(gap.from if which == 0 else gap.to, wide - 0.02)
	_mesh(_sparks(rng), Transform3D(Basis.IDENTITY, corner.origin), holder, "Sparks", false, _shader("sparks", {"ground": 0.03 - corner.origin.y,
		"way": (corner.basis.x * 0.9 + Vector3.UP * 0.5 + corner.basis.z * (-0.5 if which == 0 else 0.5))})).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if lanes == 2 and ResourceLoader.exists(CRACKLE):   # one for all the tracks: their corners are too close to tell apart by ear
		var crackle := AudioStreamPlayer3D.new()
		crackle.name = "Crackle%d" % which
		crackle.stream = load(CRACKLE)   # its .import says loop=true. Set here, it wouldn't be saved with the room
		crackle.bus = "Cars"   # so only in a race
		crackle.unit_size = 14   # about how far the camera is. Less, and the engine drowns it
		crackle.max_db = 0
		crackle.max_distance = 60
		crackle.process_mode = Node.PROCESS_MODE_PAUSABLE
		crackle.autoplay = true
		crackle.position = corner.origin
		room.add_child(crackle)


## Past its cut, each lane goes on by itself: it buckles, hangs down and ends in tongues of torn steel. -z points into the gap.
func _torn_end(skin: SurfaceTool, bare: SurfaceTool, blue: SurfaceTool, at: Transform3D, lanes: int, rng: RandomNumberGenerator) -> void:
	for lane in lanes:
		var from := at * Transform3D(Basis.IDENTITY, Vector3(Track.lane_offset(lanes, lane), -0.001, 0.02))
		var side := -1.0 if lane < lanes / 2.0 else 1.0
		var end := _lane_piece(skin, bare, from, rng.randf_range(0.45, 0.85), rng.randf_range(0.9, 1.7), side * rng.randf_range(0.3, 0.9), rng)
		for i in 5:
			var x := (i - 2) * Track.LANE / 5
			_strip(skin, bare, end * Transform3D(Basis.IDENTITY, Vector3(x, -0.005, 0.1)), rng.randf_range(0.12, 0.2), rng.randf_range(0.25, 0.75), rng.randf_range(-1.6, 1.9), rng.randf_range(-1.4, 1.4), 0.025, rng)
	for outer: float in [-1, 1]:
		var x := outer * (Track.half_width(lanes) - Track.RAIL * 0.75)
		_rail_end(skin, bare, at * Transform3D(Basis.IDENTITY, Vector3(x, 0, 0.02)), rng.randf_range(0.7, 1.3), outer, rng)
	for i in lanes + 1:   # bits of blue underneath
		var x := rng.randf_range(-1, 1) * Track.half_width(lanes) * 0.8
		_strip(blue, bare, at * Transform3D(Basis.IDENTITY, Vector3(x, -Track.BASE - 0.05, 0.1)), 0.13, rng.randf_range(0.5, 1.1), rng.randf_range(1.4, 2.6), rng.randf_range(-2, 2), 0.05, rng)


## A length of one lane with its two rails, creased in a few places as it bends down and twists, and ragged at the end. Gives back where it ends.
func _lane_piece(skin: SurfaceTool, bare: SurfaceTool, at: Transform3D, long: float, bend: float, twist: float, rng: RandomNumberGenerator) -> Transform3D:
	const STEPS := 10
	var h := Track.LANE / 2
	var r := Track.RAIL / 2
	var top := Track.RAIL_H
	var outline := [Vector2(-h - r, top), Vector2(-h, top), Vector2(-h, 0), Vector2(-h / 3, 0), Vector2(h / 3, 0), Vector2(h, 0), Vector2(h, top), Vector2(h + r, top), Vector2(h + r, -Track.BASE), Vector2(-h - r, -Track.BASE)]
	var rows := []
	var here := at
	var dents := outline.map(func(_p: Vector2) -> Vector2: return Vector2.ZERO)
	for i in STEPS + 1:
		var t := float(i) / STEPS
		var row := []
		for k in outline.size():
			var ragged := rng.randf_range(-0.16, 0.10) if i == STEPS else 0.0
			if i > 1 and i % 2 == 0:
				dents[k] = Vector2(rng.randf_range(-1, 1) * 0.05 * t, rng.randf_range(-1.3, 0) * 0.06 * t)
			var p: Vector2 = outline[k] + dents[k]
			row.append(here * Vector3(p.x, p.y, -ragged))
		rows.append(row)
		var crease := 2.6 if i in [2, 5, 8] else 0.31   # nearly all of the bend is in three creases
		here.basis = here.basis * Basis(Vector3.RIGHT, -bend / STEPS * crease) * Basis(Vector3.BACK, twist / STEPS * crease * t * 1.5)
		here.origin -= here.basis.z * long / STEPS
	_skin_rows(rows, outline.map(func(_p: Vector2) -> SurfaceTool: return skin), bare)
	return here


## A tongue of sheet metal from a place, along its -z, that gets narrower, bends down and twists. Its cut sides are bare.
func _strip(skin: SurfaceTool, bare: SurfaceTool, at: Transform3D, width: float, long: float, bend: float, twist: float, thick: float, rng: RandomNumberGenerator) -> void:
	const STEPS := 12
	var rows := []
	var here := at
	var lean := [1.0, 1.0]   # each side is torn on its own
	for i in STEPS + 1:
		var t := float(i) / STEPS
		var half := width / 2 * (1 - 0.93 * t ** 1.7)
		if i > 1:
			for side in 2:
				lean[side] = clampf(lean[side] + rng.randf_range(-0.28, 0.24), 0.45, 1.05)
		var l: float = -half * lean[0]
		var r: float = half * lean[1]
		rows.append([here * Vector3(l, 0, 0), here * Vector3(r, 0, 0), here * Vector3(r, -thick, 0), here * Vector3(l, -thick, 0)])
		var kink := 2.9 if i % 4 == 2 else 0.35
		here.basis = here.basis * Basis(Vector3.RIGHT, -bend / STEPS * (0.35 + 1.3 * t) * kink) * Basis(Vector3.BACK, twist / STEPS * t * 1.6)
		here.origin -= here.basis.z * long / STEPS
	_skin_rows(rows, [skin, bare, skin, bare], bare)


## The outer edge of a rail, wrenched up and out, away from the cars.
func _rail_end(skin: SurfaceTool, bare: SurfaceTool, at: Transform3D, long: float, outer: float, rng: RandomNumberGenerator) -> void:
	const STEPS := 14
	var rows := []
	var here := at
	var half := Track.RAIL / 2
	var bend := rng.randf_range(0.6, 1.5)
	for i in STEPS + 1:
		var t := float(i) / STEPS
		var tall := Track.RAIL_H * (1 - 0.6 * t)
		var w := half * (1 - 0.55 * t)
		rows.append([here * Vector3(-w, tall, 0), here * Vector3(w, tall, 0), here * Vector3(w, -Track.BASE * (1 - t), 0), here * Vector3(-w, -Track.BASE * (1 - t), 0)])
		var crease := 2.6 if i % 4 == 1 else 0.47
		here.basis = here.basis * Basis(Vector3.UP, -outer * 1.3 / STEPS * crease) * Basis(Vector3.RIGHT, bend / STEPS * crease) * Basis(Vector3.BACK, outer * 2.4 * t / STEPS * crease)
		here.origin -= here.basis.z * long / STEPS
	_skin_rows(rows, [skin, skin, skin, skin], bare)


## Joins rows of corners into a bar, each row clockwise from its top left as seen from behind. Each side goes to a mesh of its own, and the end to the last.
func _skin_rows(rows: Array, to: Array, tip: SurfaceTool) -> void:
	var n: int = rows[0].size()
	for i in rows.size() - 1:
		for side in n:
			var next := (side + 1) % n
			_quad(to[side], rows[i][side], rows[i + 1][side], rows[i + 1][next], rows[i][next], i)
	var end: Array = rows[-1]
	if n == 4:
		_quad(tip, end[0], end[3], end[2], end[1], 0)
	else:   # a lane's floor and its two rails
		for face: Array in [[2, 9, 8, 5], [0, 9, 2, 1], [6, 5, 8, 7]]:
			_quad(tip, end[face[0]], end[face[1]], end[face[2]], end[face[3]], 0)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, along: int) -> void:
	st.set_smooth_group(-1)
	var spots := [[a, Vector2(0, along)], [b, Vector2(0, along + 1)], [c, Vector2(1, along + 1)], [a, Vector2(0, along)], [c, Vector2(1, along + 1)], [d, Vector2(1, along)]]
	for spot: Array in spots:
		st.set_uv(spot[1] * 0.1)
		st.add_vertex(spot[0])


## What held the track up here: one leg has buckled, and the other has snapped.
func _buckled_legs(blue: SurfaceTool, bare: SurfaceTool, at: Transform3D, wide: float, rng: RandomNumberGenerator) -> void:
	for side: float in [-1, 1]:
		var top := at * Vector3(side * wide * 0.68, -Track.BASE - 0.02, 0.62)
		var into := -at.basis.z * Vector3(1, 0, 1)
		var high := top.y
		var knee := Vector3(top.x, high * 0.52, top.z) + into * rng.randf_range(0.28, 0.45) + at.basis.x * side * 0.22
		var foot := Vector3(top.x, 0, top.z) + into * rng.randf_range(-0.1, 0.1)
		if side < 0:
			_bar(blue, top, knee, 0.095, 10)
			_bar(blue, knee, foot, 0.095, 10)
			_ball(blue, knee, 0.105)
		else:
			_bar(blue, top, top.lerp(knee, 0.55), 0.095, 10)
			_bar(bare, top.lerp(knee, 0.55), top.lerp(knee, 0.57), 0.08, 10)
			var stump := foot + Vector3(0, high * 0.36, 0) - into * 0.16
			_bar(blue, foot, stump, 0.095, 10)
			_bar(bare, stump, stump + (stump - foot).normalized() * 0.03, 0.08, 10)
		_bar(blue, foot, foot + Vector3.UP * 0.1, 0.3, 14)


func _ball(st: SurfaceTool, at: Vector3, radius: float) -> void:
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = 2 * radius
	ball.radial_segments = 10
	ball.rings = 5
	st.append_from(ball, 0, Transform3D(Basis.IDENTITY, at))


## The orange, bare and blue parts of both ends of a gap, and what lies between them.
func _tear(track: Track, gap: Track.Gap, lanes: int, which: int, rng: RandomNumberGenerator) -> Array[ArrayMesh]:
	var skin := _new_mesh()
	var bare := _new_mesh()
	var blue := _new_mesh()
	var wide := Track.half_width(lanes)
	for end in 2:
		var at := track.pose(gap.from if end == 0 else gap.to)
		if end == 1:   # seen from the gap, both ends are alike: -z points into it
			at.basis = Basis(-at.basis.x, at.basis.y, -at.basis.z)
		_torn_end(skin, bare, blue, at, lanes, rng)
		_buckled_legs(blue, bare, at, wide, rng)
	for i in 9 + 3 * lanes:   # on the ground
		var p := track.pose(rng.randf_range(gap.from - 0.6, gap.to + 0.6), rng.randf_range(-wide - 0.9, wide + 0.9)).origin
		var lying := Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(p.x, 0.07, p.z))
		if i % 3 == 2:
			var along := lying.basis.x * rng.randf_range(0.2, 0.5)
			_bar(blue, lying.origin - along, lying.origin + along + Vector3.UP * rng.randf_range(0, 0.12), 0.055)
		else:
			_strip(skin, bare, lying, rng.randf_range(0.14, 0.32), rng.randf_range(0.3, 0.8), rng.randf_range(-0.5, 0.2), rng.randf_range(-0.3, 0.3), Track.BASE, rng)
	var fell := track.pose((gap.from + gap.to) / 2, wide + 0.75 if which else -wide - 0.75).origin   # a whole length that came off
	var turn := Basis(Vector3.UP, rng.randf_range(0.5, 1.1)) * track.pose(gap.from).basis
	_lane_piece(skin, bare, Transform3D(Basis(Vector3.UP, atan2(turn.z.x, turn.z.z)), Vector3(fell.x, 0.06, fell.z)), 1.3, -0.5, 0.35, rng)
	var made: Array[ArrayMesh] = []
	for part: SurfaceTool in [skin, bare, blue]:
		part.generate_normals()
		part.generate_tangents()
		made.append(part.commit())
	return made


func _is_clear(track: Track, gap: Track.Gap, lanes: int, parts: Array[ArrayMesh]) -> bool:
	var points := PackedVector3Array()
	for part in parts:
		points.append_array(part.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	var s := gap.from
	while s < gap.to:
		for here in track.pose(s).affine_inverse() * points:
			if here.y > 0.03 and here.y < 0.8 and absf(here.z) < 0.06:
				for lane in lanes:
					if absf(here.x - Track.lane_offset(lanes, lane)) < Track.LANE / 2 - 0.02:
						return false
		s += 0.1
	return true


func _sparks(rng: RandomNumberGenerator) -> ArrayMesh:
	var st := _new_mesh()
	for i in 71:   # the last is the flash
		var look := Color(rng.randf(), rng.randf(), rng.randf(), rng.randf())
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			st.set_color(look)
			st.set_uv(c)
			st.set_uv2(Vector2(1.0 if i == 70 else 0.0, 0))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3.ZERO)
	var mesh := st.commit()
	mesh.custom_aabb = AABB(Vector3(-6, -2, -6), Vector3(12, 8, 12))
	return mesh


func _collisions() -> void:
	super()
	for body in room.find_children("*", "StaticBody3D", true, false):
		var part := body.get_parent()
		if part.get_parent() is Turning or part.is_in_group("moves") or part.name in ["Bulbs", "Glows", "Flags", "Wires", "Balloons", "CartGlass"] \
				or ["Torn", "Buckled", "Sparks"].any(func(word: String) -> bool: return part.name.begins_with(word)):
			body.free()
	# In place of what turns
	var merry := StaticBody3D.new()
	merry.name = "MerrySolid"
	merry.collision_layer = Racer.ROOM
	merry.position = Vector3(ThemeParkLayout.MERRY.x, 0, ThemeParkLayout.MERRY.y)
	for drum: Vector3 in [Vector3(7, 0, 1.05), Vector3(2, 1.05, 10), Vector3(8, 10, 12)]:   # its radius, and from what height to what height
		var shape := CollisionShape3D.new()
		shape.shape = CylinderShape3D.new()
		shape.shape.radius = drum.x
		shape.shape.height = drum.z - drum.y
		shape.position.y = (drum.y + drum.z) / 2
		merry.add_child(shape)
	room.get_node("Shell").add_child(merry)


func _lights() -> void:
	super()
	var sun: DirectionalLight3D = room.get_node("Sun")
	sun.basis = Basis.looking_at(DUSK)
	sun.light_color = Color(1.0, 0.66, 0.46)
	sun.light_energy = 1.35
	sun.directional_shadow_max_distance = 190
	sun.set_meta("low", 1.3)
	var gi: LightmapGI = room.get_node("LightmapGI")
	gi.environment_custom_color = Color(0.72, 0.70, 0.95)
	gi.environment_custom_energy = 0.55
	var probe: ReflectionProbe = room.get_node("RoomReflection")
	probe.position = Vector3(4, 24, -8)
	probe.size = Vector3(250, 49, 190)
	probe.origin_offset = Vector3(2, -14, 24)
	var env: Environment = room.get_node("Environment").environment
	env.sky_rotation = Vector3(0, deg_to_rad(SKY_TURN), 0)
	env.sky.sky_material.set_shader_parameter("panorama", load("res://assets/hdri/belfast_sunset_puresky.hdr"))
	env.sky.sky_material.set_shader_parameter("energy", 0.27)
	env.sky.sky_material.set_shader_parameter("cap", 5.0)
	env.sky.sky_material.set_shader_parameter("grey", 0.0)
	env.sky.sky_material.set_shader_parameter("low_gamma", 0.36)
	if not ResourceLoader.exists(level.light_data(2)):
		env.ambient_light_color = Color(0.66, 0.66, 0.95)
		env.ambient_light_energy = 0.34
	env.fog_enabled = true   # the woods fade into the dusk
	env.fog_light_color = Color(0.30, 0.25, 0.36)
	env.fog_density = 0.0011
	env.fog_sky_affect = 0
	env.set_meta("low_ambient", 0.75)
	env.set_meta("low_haze", Color(0.30, 0.25, 0.36))
	env.set_meta("low_haze_density", 0.0012)
	room.get_node("Dust").position = Vector3(4, 10.5, 2)
