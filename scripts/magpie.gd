class_name Magpie
extends Node3D
## The magpie at Uluru. It sits in a desert oak outside the bend, calls, swoops down, flaps low across the lanes and climbs to
## the oak inside the bend. Later it flies back, high over everything. Like the cat, where it is depends only on the race clock
## and when it set off. It's made here in code, with its bill along +X and its wings along Z.

const CALL := "res://assets/sounds/magpie.ogg"   # from Jim's clip, by tools/build_sounds.py. Without it the bird is silent
const AT := Vector3(-44.8, 0.4, 22.5)            # where it crosses, just as the bend round the oak begins
const PERCHES := [Vector3(-59.4, 7.25, 2.8), Vector3(-42.3, 7.25, 29.2)]   # on top of the oaks, outside and inside. See OAKS in tools/build_uluru.gd
const SEEN_FROM := 44.0    # how far off a careful driver lets go: the way here is downhill
const LEAVES := 1.4        # seconds from the start of its call until it takes off...
const SKIMS := 2.8         # ...until it's down by the lanes...
const CLIMBS := 4.4        # ...and until it's across them
const LANDS := 5.8
const BACK := 10.0         # it sets off home
const HOME := 13.0
const LOW := 0.48          # the middle of its body over the track, then
const OUT := 2.3           # how far to each side of the middle it flaps low
const REACH := 0.9         # how far along the track its body and the roots of its wings reach, each way
const BLACK := Color(0.022, 0.024, 0.04)
const WHITE := Color(0.93, 0.93, 0.9)
const BILL := Color(0.72, 0.76, 0.8)

var crossings: Array = []      # race clock each time it set off. Set these before showing it
var lanes := 2
var _track: Track
var _place := 0.0
var _side := 1.0               # which way across the track the inside of the bend is
var _voice: AudioStreamPlayer3D
var _wings: Array[Node3D] = [] # the shoulder of each, then the elbow of each
var _jaw: Node3D
var _legs: Node3D
var _heard := 0


static func create() -> Magpie:
	return Magpie.new()


func _init() -> void:
	_build()
	if ResourceLoader.exists(CALL):
		_voice = AudioStreamPlayer3D.new()
		_voice.bus = "Cars"
		_voice.unit_size = 25   # heard from where a driver can still stop
		_voice.max_db = 0
		_voice.process_mode = PROCESS_MODE_PAUSABLE
		_voice.stream = load(CALL)
		add_child(_voice)


func use_track(track: Track, lane_count: int) -> void:
	lanes = lane_count
	_track = track
	_place = place_on(track)
	_side = 1.0 if track.pose(_place, 1).origin.distance_to(PERCHES[1]) < track.pose(_place, -1).origin.distance_to(PERCHES[1]) else -1.0
	transform = pose(INF)


## How far round the track it crosses.
static func place_on(track: Track) -> float:
	var best := 0
	for i in track.pos.size():
		if track.pos[i].distance_to(AT) < track.pos[best].distance_to(AT):
			best = i
	return track.length * best / track.pos.size()


# --- where it is ---

static func crossing_time() -> float:
	return HOME


## How long ago it set off, and which time that was.
func _progress(clock: float) -> Dictionary:
	var done := crossings.filter(func(began: float) -> bool: return began <= clock).size()
	return {"since": clock - crossings[done - 1] if done else INF, "number": done}


## How far across the track it is while it's low, from the outside (-OUT) to the inside (OUT).
static func _across(since: float) -> float:
	return lerpf(-OUT, OUT, (since - SKIMS) / (CLIMBS - SKIMS))


func _over(across: float) -> Vector3:
	return _track.pose(_place, across * _side) * Vector3(0, LOW, 0)


static func _facing(way: Vector3) -> Basis:
	var x := way.normalized()
	var z := x.cross(Vector3.UP).normalized()
	return Basis(x, z.cross(x), z)


## Where it is and which way it points, this long after it set off. Any time outside that, it sits in the outer oak.
func pose(since: float) -> Transform3D:
	var inward := (_over(OUT) - _over(-OUT)).normalized()
	if since >= LEAVES and since < SKIMS:
		return _flight(PERCHES[0], PERCHES[0] + inward * 6 + Vector3.UP, _over(-OUT) - inward * 1.35, _over(-OUT), (since - LEAVES) / (SKIMS - LEAVES))
	if since >= SKIMS and since < CLIMBS:
		return Transform3D(_facing(inward), _over(_across(since)))
	if since >= CLIMBS and since < LANDS:
		return _flight(_over(OUT), _over(OUT) + inward * 1.35, PERCHES[1] - inward * 5 + Vector3.UP * 2, PERCHES[1], (since - CLIMBS) / (LANDS - CLIMBS))
	if since >= BACK and since < HOME:
		return _flight(PERCHES[1], PERCHES[1] + Vector3(-4, 5, -6), PERCHES[0] + Vector3(6, 5, 7), PERCHES[0], (since - BACK) / (HOME - BACK))
	var inside := since >= LANDS and since < BACK
	var face: Vector3 = AT - PERCHES[int(inside)]
	return Transform3D(_facing(Vector3(face.x, 0, face.z)), PERCHES[int(inside)])


static func _flight(a: Vector3, b: Vector3, c: Vector3, d: Vector3, f: float) -> Transform3D:
	var way := a.bezier_derivative(b, c, d, f)
	way.y *= 0.6   # it doesn't dive quite beak first
	return Transform3D(_facing(way), a.bezier_interpolate(b, c, d, f))


## Is it on its way, or low over the track?
func in_the_way(clock: float) -> bool:
	return _progress(clock).since < CLIMBS


## Should a careful driver let go, this far before the bird and at this speed? Only if holding space would take the car there
## while it's over the track.
func catches(clock: float, gap: float, speed: float) -> bool:
	const TICK := 0.05
	const MARGIN := 0.35
	var since: float = _progress(clock).since
	var near := REACH + ToyCar.LENGTH / 2 + MARGIN
	var wide := Track.half_width(lanes) + 0.7 + MARGIN
	while gap > -near and since < CLIMBS:
		if gap < near and since > SKIMS - 0.2 and absf(_across(since)) < wide:
			return true
		speed = maxf(speed, minf(speed + RaceCar.ENGINE * (1 - speed / RaceCar.TOP_SPEED) * TICK, RaceCar.TOP_SPEED))
		gap -= maxf(speed, 2) * TICK
		since += TICK
	return false


## Call on the PC that decides, every tick of a race. It sets off when a car is some three and a half seconds away, so it's
## over the track as the car arrives. `plan` comes from think_ahead().
func decide(clock: float, plan: Array, racers: Array[Racer]) -> void:
	for lap: Array in plan:
		var gone: float = racers[int(lap[1]) % racers.size()].rules.dist - lap[0]
		if gone > 0 and gone < 6 and (crossings.is_empty() or clock > crossings[-1] + HOME):
			crossings.append(clock)


## Where in the race it will swoop: in half of the laps, whichever they are, and at least one. So once or twice in a race of 3.
## Gives how far a car has gone by then, and which car.
static func think_ahead(track: Track, laps: int) -> Array:
	var which := range(laps)
	which.shuffle()
	return which.slice(0, maxi(1, int(laps / 2.0 + randf()))).map(func(lap: int) -> Array:
		return [place_on(track) + lap * track.length - randf_range(62, 88), randi() % 4])


## Is a car here about to be hit?
func trips(clock: float, car: Transform3D) -> bool:
	var since: float = _progress(clock).since
	if since < SKIMS or since >= CLIMBS:
		return false
	var roof := pose(since).affine_inverse() * (car * Vector3(0, ToyCar.SIZE.y, 0))
	return absf(roof.x) < 0.7 + ToyCar.SIZE.x / 2 and absf(roof.z) < REACH + ToyCar.LENGTH / 2 and absf(roof.y) < 0.6


# --- how it looks ---

## Move it to where it is at this moment of the race. It doesn't care about the cars.
func show_at(clock: float, _watching: Vector3, _delta := INF) -> void:
	var p := _progress(clock)
	var since: float = p.since
	var flying := (since >= LEAVES and since < LANDS) or (since >= BACK and since < HOME)
	var calling := since < LEAVES
	transform = pose(since)
	if not flying:   # it looks about, and throws its head back to call
		basis = basis * Basis(Vector3.UP, 0.35 * sin(clock * 0.9) * float(not calling)) * Basis(Vector3.BACK, 0.45 if calling else 0.08 * sin(clock * 2.3))
	var crying := since < 0.6 or (since > 1.3 and since < SKIMS)   # the two calls in the clip
	_jaw.rotation.z = -0.45 * absf(sin(since * 9)) if crying else 0.0
	_legs.visible = not flying
	var low := since >= SKIMS - 0.3 and since < CLIMBS + 0.3   # wings held high then, clear of the rails
	var beat := sin(TAU * clock * 3.2)
	for i in 2:
		var shoulder := _wings[i]
		var elbow := _wings[i + 2]
		if flying:
			shoulder.basis = Basis(Vector3.RIGHT, -(0.45 + 0.4 * beat if low else 0.1 + 0.75 * beat))
			elbow.basis = Basis(Vector3.RIGHT, -0.4 * sin(TAU * clock * 3.2 - 1.1))
		else:   # folded along its side
			shoulder.basis = Basis(Vector3(0, 0.75, 0), Vector3(0, 0, -1), Vector3(-0.6, -0.07, 0.02))
			elbow.basis = Basis.IDENTITY
	if _voice and p.number > _heard and since < 1.0:   # the other PC may hear of it a little late
		_voice.play(since)
	_heard = p.number


func _build() -> void:
	var feathers := StandardMaterial3D.new()
	feathers.vertex_color_use_as_albedo = true
	feathers.vertex_color_is_srgb = true
	feathers.roughness = 0.6
	feathers.metallic_specular = 0.15   # or the low sun turns the black brown
	feathers.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Body, head and tail in one: rings of [along, up, half height, half width]
	var rings := [[-1.55, 0.0, 0.05, 0.19], [-1.2, 0.0, 0.09, 0.17], [-0.85, 0.02, 0.14, 0.16], [-0.6, 0.02, 0.23, 0.23], [-0.25, 0.0, 0.33, 0.31],
		[0.2, 0.02, 0.37, 0.34], [0.45, 0.12, 0.31, 0.29], [0.6, 0.24, 0.24, 0.23], [0.74, 0.34, 0.24, 0.22], [0.92, 0.37, 0.22, 0.2], [1.08, 0.35, 0.12, 0.11], [1.12, 0.34, 0.01, 0.01]]
	var body := func(i: int, k: int) -> Array:
		var r: Array = rings[i]
		var a := TAU * k / 16
		return [Vector3(r[0], r[1] + r[2] * sin(a), r[3] * cos(a))]
	var coat := func(i: int, k: int) -> Color:
		var x: float = (rings[i][0] + rings[i + 1][0]) / 2
		var up := sin(TAU * (k + 0.5) / 16)
		var nape := x > 0.3 and x < 0.75 and up > 0.1
		var rump := x > -0.75 and x < -0.3 and up > 0.3
		var tail := x < -0.65 and x > -1.25   # white with a black end
		return WHITE if nape or rump or tail else BLACK
	_sheet(self, feathers, rings.size() - 1, 16, body, coat)
	# The bill: pale, with a dark tip, and its lower half opens
	_jaw = Node3D.new()
	_jaw.position = Vector3(1.04, 0.31, 0)
	add_child(_jaw)
	for half: Array in [[self, Vector3(1.04, 0.36, 0), 0.085], [_jaw, Vector3.ZERO, -0.05]]:
		var from: Vector3 = half[1]
		var high: float = half[2]
		var spike := func(i: int, k: int) -> Array:
			var thin: float = [1.0, 0.55, 0.04][i]
			var a := PI * k / 4
			return [from + Vector3([0.0, 0.3, 0.5][i], high * thin * sin(a) - 0.02 * i, 0.08 * thin * cos(a))]
		_sheet(half[0], feathers, 2, 4, spike, func(i: int, _k: int) -> Color: return BILL if i == 0 else Color(0.2, 0.2, 0.24))
	for z: float in [-0.195, 0.195]:
		_ball(self, feathers, Vector3(0.93, 0.42, z), 0.045, Color(0.5, 0.16, 0.04))
	_legs = Node3D.new()
	add_child(_legs)
	for z: float in [-0.13, 0.13]:
		_rod(_legs, feathers, Vector3(0, -0.25, z), Vector3(0.05, -0.55, z))
		_rod(_legs, feathers, Vector3(-0.08, -0.55, z), Vector3(0.22, -0.55, z))
	# Wings: an arm with a white shoulder, and a hand that ends in fingers. Each row is [out, leading edge, trailing edge]
	var arm := [[0.0, 0.26, -0.34], [0.3, 0.32, -0.42], [0.62, 0.3, -0.42], [0.9, 0.26, -0.4]]
	var hand := [[0.0, 0.26, -0.4], [0.4, 0.17, -0.33], [0.8, 0.05, -0.27], [1.35, -0.16, -0.2]]
	var elbows: Array[Node3D] = []
	for s: float in [1.0, -1.0]:
		var side := Node3D.new()
		side.scale.z = s   # the other wing is its mirror image
		side.position = Vector3(0.1, 0.16, 0.27 * s)
		add_child(side)
		var shoulder := Node3D.new()
		side.add_child(shoulder)
		var elbow := Node3D.new()
		elbow.position.z = 0.9
		shoulder.add_child(elbow)
		for part: Array in [[shoulder, arm], [elbow, hand]]:
			var rows: Array = part[1]
			var blade := func(i: int, k: int) -> Array:
				var r: Array = rows[i]
				return [Vector3(lerpf(r[1], r[2], k / 3.0), 0.03 * sin(PI * k / 3.0), r[0])]
			var white := rows == arm
			_sheet(part[0], feathers, 3, 3, blade, func(i: int, k: int) -> Color: return WHITE if white and k < 2 and i < 2 else BLACK)
		for finger in 3:   # the feathers at the tip
			var tip := func(i: int, k: int) -> Array:
				return [Vector3(-0.08 - 0.11 * finger - 0.05 * k * (1 - i), 0, 0.95 - 0.14 * finger + i * 0.5)]
			_sheet(elbow, feathers, 1, 1, tip, func(_i: int, _k: int) -> Color: return BLACK)
		_wings.append(shoulder)
		elbows.append(elbow)
	_wings.append_array(elbows)


## A sheet of rows by cols quads, through the points that `point` gives, each quad in the colour that `paint` gives.
func _sheet(on: Node3D, feathers: Material, rows: int, cols: int, point: Callable, paint: Callable) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rows:
		for k in cols:
			st.set_color(paint.call(i, k))
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				st.add_vertex(point.call(i + corner.x, k + corner.y)[0])
	st.generate_normals()
	_part(on, st.commit(), feathers, Transform3D.IDENTITY)


func _ball(on: Node3D, feathers: StandardMaterial3D, at: Vector3, radius: float, colour: Color) -> void:
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2
	_plain(on, ball, colour, Transform3D(Basis.IDENTITY, at), feathers)


func _rod(on: Node3D, feathers: StandardMaterial3D, a: Vector3, b: Vector3) -> void:
	var rod := CylinderMesh.new()
	rod.top_radius = 0.03
	rod.bottom_radius = 0.03
	rod.height = a.distance_to(b)
	rod.radial_segments = 6
	_plain(on, rod, BLACK.lightened(0.12), Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) / 2), feathers)


## A shape of one colour, with a material like the feathers'.
func _plain(on: Node3D, mesh: Mesh, colour: Color, at: Transform3D, feathers: StandardMaterial3D) -> void:
	var skin: StandardMaterial3D = feathers.duplicate()
	skin.vertex_color_use_as_albedo = false
	skin.albedo_color = colour
	_part(on, mesh, skin, at)


func _part(on: Node3D, mesh: Mesh, skin: Material, at: Transform3D) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = skin
	part.transform = at
	part.layers = ToyCar.VISUAL_LAYER   # scorch marks leave it alone
	on.add_child(part)
