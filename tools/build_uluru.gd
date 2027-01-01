extends "build_roof.gd"
## Assembles environments/uluru.scn. The rock, the sand, the plants and the trees are all made here, without Blender, because the
## rock and the dune have to stay just under the track.
## Run: godot --headless --path . -s tools/build_uluru.gd      Takes "-- --bake=4" too, for tools/bake.sh
## It's the real Uluru, and sacred: plain flutes as on its sunset side, no caves or markings, nothing on it but the track.

const SUN := Vector3(0.64, -0.42, -0.64)   # low, from the front left, so the side we look at glows
const SHADE_HERE := Color(0.80, 0.80, 0.98)   # the evening sky, which fills the shade until there is a bake
const HAZE := Color(0.90, 0.66, 0.57)
const WEST := Vector2(-15, -15)        # the rock is drawn round a line between these two, x/z
const EAST := Vector2(25, -15)
const WIDE := 20.0                     # from that line to its foot
const HIGH := 15.45
const ROUND := 3.3                     # how square its shoulders are: 2 is an ellipse
const NEAR := 110.0                    # further out the plain is one picture
const GRID := 0.5
const PLANTS := 6000
const LOW_KEEPS := 0.3                 # of the plants
const OAKS := [[-42, 30, 7.0], [72, 30, 7.5], [78, 22, 6.0], [-60, 2, 7.0], [-68, -8, 7.8], [-56, -20, 6.5], [76, -22, 7.5], [26, 38, 4.5], [-70, 24, 6.0], [-58, 14, 5.0]]   # x, z and height: at most half the rock's

var under := {}                        # how high sand or stone may be at each spot of GRID, where the track is near
var big := FastNoiseLite.new()
var fine := FastNoiseLite.new()
var stone: TriangleMesh
var rng := RandomNumberGenerator.new()


func _init() -> void:
	level = Level.all.filter(func(l: Level) -> bool: return l.layout == UluruLayout)[0]
	big.seed = 11
	big.frequency = 1
	big.fractal_octaves = 2
	fine.seed = 5
	fine.frequency = 1
	fine.fractal_octaves = 4


func _materials() -> void:
	super()
	mats.rock = _pbr("worn_rock_natural_01", 1.0, 1.0, Color(1.12, 0.60, 0.44), 1.3)
	mats.sand = _pbr("red_sand", 1.0, 1.0, Color(1.36, 0.96, 0.78), 1.0)
	mats.rock.vertex_color_use_as_albedo = true
	mats.sand.vertex_color_use_as_albedo = true
	mats.plain = _flat(Color.WHITE, 1.0)
	mats.plain.albedo_texture = _scrub()
	mats.plain.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mats.bark = _pbr("plywood", 0.9, 1.0, Color(0.34, 0.27, 0.23), 2.0)
	mats.leaves.albedo_texture = _needles()
	mats.leaves.alpha_scissor_threshold = 0.3
	mats.leaves.backlight = Color(0.13, 0.13, 0.04)
	for look: StandardMaterial3D in [mats.rock, mats.sand, mats.plain, mats.bark]:
		look.metallic_specular = 0.2


# --- shapes ---

## A sheet of points, `point` giving [place, uv, uv2, colour] for each column and row. `closed` joins the last column to the first.
func _sheet(cols: int, rows: int, closed: bool, point: Callable) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for i in cols + 1:
		for j in rows + 1:
			var p: Array = point.call(i % cols if closed else i, j)
			st.set_uv(p[1])
			st.set_uv2(p[2] if p[2] else Vector2(float(i) / cols, float(j) / rows) * 0.98 + Vector2.ONE * 0.01)
			st.set_color(p[3])
			st.add_vertex(p[0])
	for i in cols:
		for j in rows:
			var a := i * (rows + 1) + j
			var b := a + rows + 1
			for corner: int in [a, b, b + 1, a, b + 1, a + 1]:
				st.add_index(corner)
	st.generate_normals()
	st.generate_tangents()
	var simpler := ImporterMesh.from_mesh(st.commit())
	simpler.generate_lods(25, 60, [])
	return simpler.get_mesh()


## Call first: how high the ground may come, so that it stays just under the widest track and falls away gently beside it.
func _find_room() -> void:
	const REACH := 9.0
	for lanes: int in [2, 4]:
		var track := level.track(lanes)
		for i in int(track.length / 0.5):
			var at := track.pose(i * 0.5)
			if at.basis.y.y < 0.7:
				continue
			var low := at.origin.y - 0.24 - absf(at.basis.x.y) * Track.half_width(4)
			var x0 := roundi(at.origin.x / GRID)
			var z0 := roundi(at.origin.z / GRID)
			var n := int(REACH / GRID)
			for x in range(x0 - n, x0 + n + 1):
				for z in range(z0 - n, z0 + n + 1):
					var far := Vector2(x * GRID - at.origin.x, z * GRID - at.origin.z).length()
					if far < REACH:
						var spot := Vector2i(x, z)
						under[spot] = minf(under.get(spot, INF), low + 0.35 * maxf(0, far - 2.2))


func _room_at(x: float, z: float) -> float:
	var at := Vector2(x, z) / GRID
	var a := Vector2i(at.floor())
	var f := at - at.floor()
	var get_it := func(dx: int, dz: int) -> float: return under.get(a + Vector2i(dx, dz), 99.0)
	return lerpf(lerpf(get_it.call(0, 0), get_it.call(1, 0), f.x), lerpf(get_it.call(0, 1), get_it.call(1, 1), f.x), f.y)


func _noise(x: float, y: float, z := 0.0) -> float:
	return big.get_noise_3d(x, y, z)


## Rounded ribs with sharp gullies between them: 0 in a gully, 1 on a rib.
func _rib(x: float) -> float:
	return absf(sin(PI * x)) ** 0.62


## Long, steep and fluted, with round shoulders and a nearly flat top.
func _rock() -> ArrayMesh:
	const COLS := 760
	const ROWS := 84
	var side := EAST.x - WEST.x
	var around := 2 * side + TAU * WIDE
	var profile: Array[Vector2] = []    # how far in, and how high, at equal steps up its side
	var raw: Array[Vector2] = []
	var far: Array[float] = [0.0]
	for i in 401:
		var a := PI / 2 * i / 400
		raw.append(Vector2(cos(a) ** (2 / ROUND), sin(a) ** (2 / ROUND)))
		if i:
			far.append(far[-1] + ((raw[i] - raw[i - 1]) * Vector2(WIDE, HIGH)).length())
	for j in ROWS + 1:
		var want := far[-1] * j / ROWS
		var k := clampi(far.bsearch(want), 1, 400)
		profile.append(raw[k - 1].lerp(raw[k], inverse_lerp(far[k - 1], far[k], want)))
	return _sheet(COLS, ROWS, true, func(i: int, j: int) -> Array:
		var s := around * i / COLS
		var from: Vector2
		var out: Vector2
		if s < side:                      # along the front, round the left end, along the back and round the right one
			from = Vector2(EAST.x - s, EAST.y)
			out = Vector2(0, 1)
		elif s < side + PI * WIDE:
			from = WEST
			out = Vector2.from_angle(PI / 2 + (s - side) / WIDE)
		elif s < 2 * side + PI * WIDE:
			from = Vector2(WEST.x + s - side - PI * WIDE, WEST.y)
			out = Vector2(0, -1)
		else:
			from = EAST
			out = Vector2.from_angle(-PI / 2 + (s - 2 * side - PI * WIDE) / WIDE)
		var foot := from + out * WIDE
		var p := profile[j]
		var top := smoothstep(0.75, 1.0, p.y)          # 0 on its sides, 1 on top
		var high := p.y * HIGH
		var t := float(i) / COLS
		var bend := _noise(foot.x * 0.07, foot.y * 0.07, high * 0.012)
		var ribs := _rib(t * 17 + 1.5 * bend)
		var flutes := _rib(t * 61 + 1.7 * bend + 0.3 * _noise(foot.x * 0.2, foot.y * 0.2, high * 0.06))
		var grooves := _rib(t * 190 + 2.0 * bend + 0.4 * _noise(foot.x * 0.5, foot.y * 0.5, high * 0.12))
		var strong := 0.8 + 1.5 * _noise(foot.x * 0.09, foot.y * 0.09, 7)
		var push := 2.5 * (ribs - 0.75) * strong + 1.0 * (flutes - 0.7) * (0.9 + _noise(foot.x * 0.3, foot.y * 0.3, 3)) + 0.26 * (grooves - 0.7)
		push += 4.5 * _noise(foot.x * 0.035, foot.y * 0.035, 20) + 0.35 * _noise(foot.x * 0.3, foot.y * 0.3, high * 0.35)
		push += 1.3 * (1 - smoothstep(0, 3.2, high)) ** 2   # it spreads a little at the foot
		var aside := lerpf(1, 0.1, top) * smoothstep(0, 0.35, p.x)
		var at := from + out * (p.x * WIDE + push * aside)
		var beds := _rib((at.x + 0.3 * at.y) * 0.19 + 0.6 * _noise(at.x * 0.08, at.y * 0.08, 30))   # the edges of its layers, side by side across the top
		high -= p.y ** 2 * (2.6 * maxf(0, (at.x - 30) / 15) ** 1.5 + 1.4 * maxf(0, (-14 - at.x) / 21) ** 2)
		high += top * (0.55 * (beds - 0.7) + 0.35 * _noise(at.x * 0.16, at.y * 0.16, 9))
		high += 1.5 * smoothstep(-22, -29, at.y) * smoothstep(0.9, 1.0, p.y) * (0.7 + _noise(at.x * 0.06, 4))   # a skyline of its own behind the track
		var clear := _room_at(at.x, at.y)
		high = minf(high, clear)
		if j == 0:
			high = -0.3
		var stain := foot.lerp(at, top)   # runs down its sides
		var streak := 0.5 + 0.5 * fine.get_noise_3d(stain.x * 0.55, stain.y * 0.55, high * 0.035)
		var deep := lerpf(0.5, 1.0, smoothstep(0, 0.55, ribs)) * lerpf(0.68, 1.0, smoothstep(0, 0.5, flutes)) * lerpf(0.85, 1.0, grooves)
		deep = lerpf(deep, lerpf(0.76, 1.0, smoothstep(0, 0.6, beds)), smoothstep(0.1, 0.8, top))
		var shade := deep * lerpf(lerpf(0.62, 0.80, top), 1.0, smoothstep(0.3, 0.62, streak))
		var pale := 0.5 + 0.5 * fine.get_noise_2d(at.x * 0.1, at.y * 0.1 + high * 0.05)
		var tint := Color(shade, shade * lerpf(0.84, 1.0, pale), shade * lerpf(0.78, 1.0, pale))
		var flat := from + out * far[-1] * (1 - float(j) / ROWS)   # as if its sides were folded out, so the picture has no seam
		return [Vector3(at.x, high, at.y), flat * 0.062, null, tint])


## Long, red, with one sharp crest: gentle on the left, steep on the right.
func _dune_height(x: float, z: float) -> float:
	var crest := 51 + 2 * sin(z * 0.09)
	var q := (x - crest) / (17.0 if x < crest else 11.0)
	var e := (z - 3) / 33
	if absf(q) >= 1 or absf(e) >= 1:
		return 0.0
	var high := 8.6 * cos(q * PI / 2) ** 1.5 * cos(e * PI / 2) ** 1.2
	return minf(high + 0.07 * sin(x * 2.3 + 1.4 * sin(z * 0.33) + 2 * _noise(x * 0.05, z * 0.05)) * smoothstep(0, 1.5, high), _room_at(x, z))


func _dune() -> ArrayMesh:
	const EVERY := 0.36
	return _sheet(roundi(68 / EVERY), roundi(31 / EVERY), false, func(i: int, j: int) -> Array:
		var x := 33 + j * EVERY
		var z := 37.5 - i * EVERY
		var high := _dune_height(x, z)
		return [Vector3(x, high - 0.03, z), Vector2(x, z) * 0.06, null, _sandy(x, z).lerp(Color(1, 0.94, 0.84), 0.7 * smoothstep(0.3, 3, high))])


func _sandy(x: float, z: float) -> Color:
	var patch := 0.5 + 0.5 * fine.get_noise_2d(x * 0.03, z * 0.03)
	var shade := lerpf(0.72, 1.0, smoothstep(0.3, 0.7, patch)) * (0.94 + 0.12 * fine.get_noise_2d(x * 0.3, z * 0.3))
	return Color(shade, shade * 0.95, shade * 0.93)


## The plain, in two rings: sand, and far away a picture of it with its scrub.
func _ground_ring(from: float, to: float, rows: int, unit: float) -> ArrayMesh:
	return _sheet(120, rows, true, func(i: int, j: int) -> Array:
		var r := lerpf(from, to, float(j) / rows) if from < 1 else from * (to / from) ** (float(j) / rows)
		var p := Vector2.from_angle(-TAU * i / 120) * r
		return [Vector3(p.x, 0, p.y), p * unit, p / to * 0.49 + Vector2.ONE * 0.5, _sandy(p.x, p.y)])


## The plain from far off: red sand between clumps of spinifex.
func _scrub() -> ImageTexture:
	const SIZE := 512
	var map := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	map.fill(Color(0.59, 0.285, 0.175))
	rng.seed = 9
	for n in 5200:
		var c := Vector2i(rng.randi() % SIZE, rng.randi() % SIZE)
		if big.get_noise_2d(c.x * 0.012, c.y * 0.012) < rng.randf_range(-0.6, 0.2):
			continue
		var r := rng.randi_range(1, 3)
		var look := Color(0.38, 0.31, 0.18).lerp(Color(0.54, 0.43, 0.26), rng.randf())
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				if x * x + y * y <= r * r:
					map.set_pixel(posmod(c.x + x, SIZE), posmod(c.y + y, SIZE), look.darkened(0.35 if y > 0 else 0.0))
	map.generate_mipmaps()
	return ImageTexture.create_from_image(map)


# --- plants ---

## A desert oak's foliage: a tassel of long thin needles that hang down.
func _needles() -> ImageTexture:
	const SIZE := 256
	rng.seed = 3
	var card := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	card.fill(Color(0.25, 0.27, 0.16, 0))
	for i in 105:
		var at := Vector2(rng.randf_range(0.2, 0.8), rng.randf_range(0.0, 0.35)) * SIZE
		var drift := (at.x / SIZE - 0.5) * 0.9 + rng.randf_range(-0.2, 0.2)
		var long := rng.randf_range(0.12, 0.72) * SIZE
		var look := Color(0.25, 0.28, 0.16).lerp(Color(0.52, 0.51, 0.33), rng.randf())
		for s in int(long):
			var f := s / long
			at += Vector2(drift * (1 - f), 1)
			for w in 3 if f < 0.8 else 2:
				if at.y < SIZE - 2:
					card.set_pixel(clampi(int(at.x) + w, 0, SIZE - 1), int(at.y), look * (1.0 if w else 0.8) + Color(0, 0, 0, 1))
	card.generate_mipmaps()
	return ImageTexture.create_from_image(card)


## One unit high. `tassels` is how many bunches of needles it has.
func _oak(tassels: int, cards: int) -> Array[ArrayMesh]:
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var green := SurfaceTool.new()
	green.begin(Mesh.PRIMITIVE_TRIANGLES)
	var limb := func(a: Vector3, b: Vector3, r0: float, r1: float) -> void:
		var bar := CylinderMesh.new()
		bar.bottom_radius = r0
		bar.top_radius = r1
		bar.height = a.distance_to(b)
		bar.radial_segments = 7
		bar.rings = 1
		wood.append_from(bar, 0, Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) / 2))
	limb.call(Vector3(0, -0.03, 0), Vector3(0.015, 0.42, 0.01), 0.032, 0.022)
	limb.call(Vector3(0.015, 0.41, 0.01), Vector3(-0.01, 0.86, 0), 0.022, 0.007)
	for k in tassels:
		var f := (k + 0.5) / tassels
		var turn := k * 2.4 + rng.randf_range(-0.3, 0.3)
		var y := lerpf(0.40, 0.95, f)
		var out := 0.27 * sqrt(maxf(0.02, 1 - ((y - 0.58) / 0.40) ** 2)) * rng.randf_range(0.45, 1.1)
		var tip := Vector3(cos(turn) * out, y, sin(turn) * out)
		if k % 2 == 0 and y < 0.9:
			limb.call(Vector3(0.005, y - 0.13, 0), tip + Vector3.DOWN * 0.02, 0.009, 0.004)
		for c in cards:
			var yaw := turn + PI * c / cards + rng.randf_range(-0.3, 0.3)
			var wide := Vector3(cos(yaw), 0, sin(yaw)) * rng.randf_range(0.065, 0.10)
			var drop := Vector3(cos(turn) * 0.035, -rng.randf_range(0.15, 0.27), sin(turn) * 0.035)
			var head := tip + Vector3(rng.randf_range(-0.04, 0.04), 0.06, rng.randf_range(-0.04, 0.04))
			var facing := (tip - Vector3(0, 0.55, 0)).normalized().lerp(Vector3.UP, 0.25).normalized()
			var quad := [[head - wide, Vector2(0, 0)], [head + wide, Vector2(1, 0)], [head + wide + drop, Vector2(1, 1)], [head - wide + drop, Vector2(0, 1)]]
			for corner: int in [0, 1, 2, 0, 2, 3, 2, 1, 0, 3, 2, 0]:   # both sides, lit alike
				green.set_normal(facing)
				green.set_uv(quad[corner][1])
				green.add_vertex(quad[corner][0])
	wood.generate_tangents()
	green.index()
	return [wood.commit(), green.commit()]


func _plant_oaks(nm: String, spots: Array, shape: Array[ArrayMesh]) -> void:
	for i in 2:
		var all := SurfaceTool.new()
		for spot: Array in spots:
			all.append_from(shape[i], 0, Transform3D(Basis(Vector3.UP, spot[0] * 7.0).scaled(Vector3.ONE * spot[2]), Vector3(spot[0], 0, spot[1])))
		var part := _mesh(all.commit(), Transform3D.IDENTITY, room.get_node("Shell"), nm + ["Trunk", "_leaves"][i], false, [mats.bark, mats.leaves][i])
		part.layers = ToyCar.VISUAL_LAYER


func _blade(st: SurfaceTool, foot: Vector3, tip: Vector3, half: float, root := 0.0) -> void:
	var side := Vector3(tip.z - foot.z, 0, foot.x - tip.x).normalized() * half
	for corner: Array in [[foot - side, root], [tip, 1.0], [foot + side, root]]:
		st.set_normal(Vector3(corner[0].x, 0.45, corner[0].z).normalized())
		st.set_uv(Vector2(0, corner[1]))
		st.add_vertex(corner[0])


func _plant(kind: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var way := func() -> Vector3: return Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU)
	match kind:
		"spinifex", "green":   # a dome, and spikes all over it
			for i in 9:
				for j in 3:
					var corner := func(a: int, b: int) -> Vector3:
						var up := PI / 2 * b / 3
						return Vector3(cos(TAU * a / 9) * cos(up) * 0.5, sin(up) * 0.28 - 0.03, sin(TAU * a / 9) * cos(up) * 0.5)
					for c: Array in [[i, j], [i, j + 1], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i + 1, j]]:
						var p: Vector3 = corner.call(c[0], c[1])
						st.set_normal(Vector3(p.x, p.y + 0.1, p.z).normalized())
						st.set_uv(Vector2(0, 0.25 * c[1] / 3.0))
						st.add_vertex(p)
			for i in 84:
				var out: Vector3 = way.call()
				var up := asin(rng.randf())
				var along := Vector3(out.x * cos(up), sin(up), out.z * cos(up))
				var bent := along + (way.call() as Vector3) * 0.3
				_blade(st, along * Vector3(0.42, 0.24, 0.42), bent * Vector3(0.9, 0.72, 0.9) * rng.randf_range(0.65, 1.15), 0.03, 0.15)
		"straw":
			for i in 22:
				var out: Vector3 = way.call()
				var foot := out * rng.randf() * 0.16
				_blade(st, foot + Vector3.DOWN * 0.03, foot + out * rng.randf_range(0.08, 0.42) + Vector3.UP * rng.randf_range(0.5, 1.05), 0.026)
		"bush":
			for i in 13:
				var out: Vector3 = way.call()
				var fork := out * rng.randf_range(0.1, 0.5) + Vector3.UP * rng.randf_range(0.3, 0.75)
				_blade(st, Vector3.DOWN * 0.04, fork, 0.03)
				for k in 5:
					_blade(st, fork * rng.randf_range(0.6, 1.0), fork + (way.call() as Vector3) * 0.34 + Vector3.UP * rng.randf_range(0.05, 0.45), 0.024, 0.5)
		"twigs":
			for i in 5:
				var out: Vector3 = way.call()
				var foot := (way.call() as Vector3) * rng.randf() * 0.4 + Vector3.UP * 0.04
				_blade(st, foot, foot + out * rng.randf_range(0.6, 1.3) + Vector3.UP * rng.randf_range(0, 0.25), 0.03)
	return st.commit()


## Dry plants all over the plain, in patches, so that those out of sight aren't drawn.
func _scatter() -> void:
	const PATCH := 24.0
	const LOOKS := {"spinifex": [Color(0.38, 0.32, 0.17), Color(0.80, 0.71, 0.44)], "green": [Color(0.30, 0.30, 0.17), Color(0.63, 0.62, 0.38)],
		"straw": [Color(0.50, 0.37, 0.20), Color(0.90, 0.76, 0.48)], "bush": [Color(0.28, 0.23, 0.19), Color(0.56, 0.53, 0.43)], "twigs": [Color(0.27, 0.20, 0.16), Color(0.44, 0.35, 0.28)]}
	rng.seed = 3
	var middle := PackedVector2Array()
	for lanes: int in [2, 4]:
		var track := level.track(lanes)
		for i in int(track.length):
			var p := track.pose(i).origin
			middle.append(Vector2(p.x, p.z))
	var spots := {}   # [patch, kind]: [[x, z, size]...]
	var add := func(kind: String, at: Vector2, size: float) -> void:
		var near: float = Array(middle).reduce(func(least: float, p: Vector2) -> float: return minf(least, p.distance_squared_to(at)), INF)
		var high := _ground(Vector3(at.x, 0, at.y))
		if near < (1.9 + size) ** 2 or high > 2.5 or _is_rock(at, size + 0.3) or at.distance_to(Vector2(UluruLayout.SHOW_CAR.x, UluruLayout.SHOW_CAR.z)) < 4.5:
			return
		var key := [Vector2i((at / PATCH).round()), kind]
		if key not in spots:
			spots[key] = []
		spots[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1, rng.randf_range(0.8, 1.2), 1) * size), Vector3(at.x, high, at.y)))
	var count := 0
	while count < PLANTS:
		var at := Vector2(rng.randfn(4, 58), rng.randf_range(-105, 90))
		if at.length() > NEAR or sin(at.x * 0.09 + 1) + sin(at.y * 0.12 + at.x * 0.05) < rng.randf_range(-2.2, 0.9):   # it grows in patches
			continue
		count += 1
		var size := rng.randf_range(0.7, 1.25)
		var kind := rng.randf()
		if kind < 0.42:
			add.call(["spinifex", "spinifex", "green"][rng.randi() % 3], at, size)
		elif kind < 0.80:
			add.call("straw", at, size)
		elif kind < 0.89:
			add.call("bush", at, size * 1.15)
		elif kind < 0.92:   # old spinifex dies in the middle and grows on in a ring
			var r := rng.randf_range(1.6, 2.4)
			for k in 9:
				add.call("spinifex", at + Vector2.from_angle(TAU * k / 9) * r, rng.randf_range(0.6, 0.85))
		else:
			add.call("twigs", at, size)
	var holder := Node3D.new()
	holder.name = "Plants"
	room.add_child(holder)
	var shapes := {}
	for kind: String in LOOKS:
		shapes[kind] = _plant(kind)
		var look := ShaderMaterial.new()
		look.shader = load("res://effects/dry_plant.gdshader")
		look.set_shader_parameter("root", LOOKS[kind][0])
		look.set_shader_parameter("tip", LOOKS[kind][1])
		shapes[kind].surface_set_material(0, look)
	for key: Array in spots:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = shapes[key[1]]
		many.instance_count = spots[key].size()
		var patch := Grass.new()
		patch.multimesh = many
		var box := AABB(spots[key][0].origin, Vector3.ZERO)
		for spot: Transform3D in spots[key]:
			for row in 3:
				patch.tufts.append_array([spot.basis.x[row], spot.basis.y[row], spot.basis.z[row], spot.origin[row]])
			patch.tufts.append_array([rng.randf(), 0, 0, 0])
			box = box.expand(spot.origin)
		patch.low = ceili(spots[key].size() * LOW_KEEPS)
		patch.custom_aabb = box.grow(2)
		patch.name = "Patch"
		patch.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		patch.layers = ToyCar.VISUAL_LAYER
		holder.add_child(patch, true)


func _is_rock(at: Vector2, spare: float) -> bool:
	for way: Vector2 in [Vector2.ZERO, Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		if stone.intersect_ray(Vector3(at.x + way.x * spare, 60, at.y + way.y * spare), Vector3.DOWN):
			return true
	return false


# --- the room ---

func _shell(_model := "") -> void:
	var shell := Node3D.new()
	shell.name = "Shell"
	room.add_child(shell)
	_find_room()
	var rock := _rock()
	stone = rock.generate_triangle_mesh()
	_mesh(rock, Transform3D.IDENTITY, shell, "Rock", true, mats.rock).layers = ToyCar.VISUAL_LAYER   # no scorch marks on Uluru
	_mesh(_dune(), Transform3D.IDENTITY, shell, "Dune", true, mats.sand)
	_mesh(_ground_ring(0.01, NEAR, 36, 0.06), Transform3D.IDENTITY, shell, "Sand", true, mats.sand)
	_mesh(_ground_ring(NEAR - 2, 1500, 20, 0.007), Transform3D.IDENTITY, shell, "Plain", false, mats.plain)
	rock.lightmap_size_hint = Vector2i(820, 180)
	shell.get_node("Dune").mesh.lightmap_size_hint = Vector2i(272, 124)
	shell.get_node("Sand").mesh.lightmap_size_hint = Vector2i(512, 512)
	for part: String in ["Sand", "Plain"]:
		shell.get_node(part).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var plain: MeshInstance3D = shell.get_node("Plain")
	plain.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if _is_baked():
		plain.material_override = _shaded(mats.plain)


func _furniture() -> void:
	_scatter()
	rng.seed = 21
	for oak: Array in OAKS:
		assert(oak[2] < UluruLayout.TOP / 2)
		_plant_oaks("Oak", [oak], _oak(40, 4))
	var far := []   # out on the plain
	for i in 70:
		var at := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(120, 420)
		far.append([at.x, at.y, rng.randf_range(4.5, 7.9)])
	_plant_oaks("FarOaks", far, _oak(16, 2))


## What the track's posts stand on.
func _ground(under_it: Vector3) -> float:
	var hit: Dictionary = stone.intersect_ray(Vector3(under_it.x, 60, under_it.z), Vector3.DOWN)
	return maxf(hit.position.y if hit else 0.0, _dune_height(under_it.x, under_it.z))


func _sky() -> ProceduralSkyMaterial:
	var sky := super()
	sky.sky_top_color = Color(0.20, 0.31, 0.55)
	sky.sky_horizon_color = HAZE
	sky.sky_curve = 0.16
	sky.energy_multiplier = 1.15
	sky.ground_horizon_color = sky.sky_horizon_color
	sky.ground_bottom_color = sky.sky_horizon_color   # hidden in the haze, where the plain ends
	sky.sky_cover_modulate = Color(0.55, 0.30, 0.24)   # the clouds catch the last sun
	return sky


func _lights() -> void:
	super()
	var sun: DirectionalLight3D = room.get_node("Sun")
	sun.basis = Basis.looking_at(SUN)
	sun.light_color = Color(1.0, 0.72, 0.48)
	sun.light_energy = 4.2
	sun.set_meta("low", 2.5)
	sun.set_meta("low_reach", 90)
	sun.directional_shadow_max_distance = 190
	var probe: ReflectionProbe = room.get_node("RoomReflection")
	probe.size = Vector3(190, 80, 180)
	probe.origin_offset = Vector3(0, 14, 24)
	var env: Environment = room.get_node("Environment").environment
	env.fog_light_color = HAZE
	env.fog_density = 0.0013
	env.set_meta("low_haze", env.fog_light_color)
	env.set_meta("low_haze_density", env.fog_density)
	if not _is_baked():
		env.ambient_light_color = SHADE_HERE
		env.ambient_light_energy = 0.7


## Where a bake measures the light for cars and plants: along the track, and over the ground round the rock.
func _probes() -> void:
	var holder := Node3D.new()
	holder.name = "Probes"
	room.add_child(holder)
	var spots: Array[Vector3] = []
	var track := level.track(showing)
	for i in roundi(track.length / 4):
		spots.append(track.pose(4.0 * i) * Vector3.UP)
	var on_track := spots.duplicate()
	for x in range(-96, 97, 12):
		for z in range(-84, 85, 12):
			for up: float in [1.2, 9.0]:
				var spot := Vector3(x, _ground(Vector3(x, 0, z)) + up, z)
				if on_track.all(func(p: Vector3) -> bool: return p.distance_to(spot) > 3.5):
					spots.append(spot)
	for spot in spots:
		var probe := LightmapProbe.new()
		probe.position = spot
		holder.add_child(probe, true)
