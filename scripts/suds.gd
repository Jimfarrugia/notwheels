class_name Suds
extends Node3D
## The laundry's washer in its spin cycle. Once a race it roars and shakes, and suds spill out of its door and creep across the
## front straight, over all lanes. They are as slippery as oil, and fizz away before the first car comes round again.
## Like the cat, all of it depends only on the race clock and when it began. tools/build_laundry.gd puts the washer's parts in
## the group "moves".

const SPIN := "res://assets/sounds/spin.ogg"
const SEEN_FROM := 0.0     # nobody has to stop for them. The bot goes by like_oil() instead
const SHAKES := 6.5        # seconds, as long as its noise
const SPILLS := 1.3        # when the first suds come out
const FLOW := 2.7          # how fast they creep
const FIZZES := 9.8        # when they begin to go...
const CLEAR := 10.3        # ...when what is left no longer makes a car slip...
const GONE := 11.3         # ...and when the last are gone
const LONG := 3.0          # how much of the track they cover
const AT := Vector2(LaundryLayout.WASHER.x, LaundryLayout.FRONT)   # the middle of that, x/z
const FROM_Z := 0.18       # the washer's front
const PAST := 1.2          # how far they go beyond the track

const SIT := 9.0           # the longest a big bubble sits in the foam...
const FLOAT := 3.0         # ...or floats

static var _look: ShaderMaterial
static var _clear: Array[ShaderMaterial] = []   # the bubbles that sit, and those that float

var crossings: Array = []      # race clock each time it began. Set these before showing it
var lanes := 2
var _place := 0.0          # how far round the track they lie
var _long := 1.0           # and how long that track is
var _foam := MeshInstance3D.new()
var _voice := AudioStreamPlayer3D.new()
var _heard := 0                # how many of its spins
var _shaking := true           # so that the first look at it puts the washer straight


static func create() -> Suds:
	return Suds.new()


func _init() -> void:
	position = Vector3(AT.x, 0, -4)
	_foam.top_level = true
	_foam.material_override = look()
	_foam.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_foam)
	_voice.bus = "Cars"
	_voice.unit_size = 25   # heard right across the room, or it wouldn't be a warning
	_voice.max_db = 0
	_voice.process_mode = PROCESS_MODE_PAUSABLE
	if ResourceLoader.exists(SPIN):
		_voice.stream = load(SPIN)
	add_child(_voice)


func use_track(track: Track, lane_count: int) -> void:
	lanes = lane_count
	_place = place_on(track)
	_long = track.length
	_foam.mesh = heap(lanes, track.pose(_place).origin.y)
	var box := _foam.mesh.get_aabb()
	box.size.y = 3   # it gets its light from the middle of this box. Any lower, and it's nearly black in the shade
	_foam.custom_aabb = box
	for old in _foam.get_children():
		old.free()
	_add_bubbles(_foam)


## How far round the track they lie.
static func place_on(track: Track) -> float:
	var over := Vector3(AT.x, LaundryLayout.LO, AT.y)
	var best := 0
	for i in track.pos.size():
		if track.pos[i].distance_to(over) < track.pos[best].distance_to(over):
			best = i
	return track.length * best / track.pos.size()


# --- when it happens ---

static func crossing_time() -> float:
	return GONE


## How long ago the last one began, and how many there have been.
func _progress(clock: float) -> Dictionary:
	var done := crossings.filter(func(began: float) -> bool: return began <= clock).size()
	return {"since": clock - crossings[done - 1] if done else INF, "number": done}


## Do suds lie on the track, or will they soon? Then the bot eases off, and saves its abilities.
func in_the_way(clock: float) -> bool:
	return _progress(clock).since < CLEAR


## Where they lie, as if they were a patch of oil that begins in the same place. For the bot. -INF if there are none.
func like_oil(clock: float) -> float:
	return _place - (LONG - Race.PATCH) / 2 if in_the_way(clock) else -INF


## Nobody trips over foam.
func trips(_clock: float, _car: Transform3D) -> bool:
	return false


## Call on the PC that decides, every tick of a race. It begins when the first car is some five seconds away.
func decide(clock: float, plan: Array, racers: Array[Racer]) -> void:
	var first: float = racers.map(func(car: Racer) -> float: return car.rules.dist).max()
	for lap: Array in plan:
		if first > lap[0] and first < lap[0] + 6 and (crossings.is_empty() or clock > crossings[-1] + GONE):
			crossings.append(clock)


## Where in the race it will begin: once, in any lap but the last, for the cars to meet at the start of the next. Gives how far
## the first car has gone by then. A race of one lap is over before that.
static func think_ahead(track: Track, laps: int) -> Array:
	return [[place_on(track) + randi_range(1, laps - 1) * track.length - randf_range(68, 76)]] if laps > 1 else []


## How far towards the front they have come, in z.
static func _laid(since: float) -> float:
	return FROM_Z + FLOW * (since - SPILLS) if since < GONE else -1000.0


## Do they lie in this lane now?
func lies(clock: float, lane: int) -> bool:
	var since: float = _progress(clock).since
	return since < CLEAR and _laid(since) > AT.y - Track.lane_offset(lanes, lane) + Track.LANE


## Is this car, in this lane, running through them?
func catches(clock: float, lane: int, car: RaceCar) -> bool:
	return fposmod(car.dist - _place + LONG / 2, _long) < LONG and lies(clock, lane)


# --- how it looks ---

## Move the washer and its suds to where they are at this moment of the race. They don't care about the cars.
func show_at(clock: float, _watching: Vector3, _delta := INF) -> void:
	var p := _progress(clock)
	if p.number > _heard and p.since < 0.8 and _voice.stream:   # the other PC may hear of it a little late
		_voice.play()
	_heard = p.number
	# Before they spill they are there too, but nothing of them is drawn, so that Low builds their shader before the race and not in it
	look().set_shader_parameter("laid", _laid(p.since))
	look().set_shader_parameter("gone", smoothstep(FIZZES, GONE, p.since))
	for clear in _clear:
		clear.set_shader_parameter("clock", minf(p.since, 50))   # by then all have popped
	var hard := smoothstep(0, 2, p.since) * (1 - smoothstep(SHAKES - 1.2, SHAKES, p.since)) if p.number else 0.0
	if is_inside_tree() and (hard > 0 or _shaking):
		var foot := Transform3D(Basis.IDENTITY, position)
		var rock := foot * _rock(p.since, hard) * foot.affine_inverse() if hard > 0 else Transform3D.IDENTITY
		for thing: Node3D in get_tree().get_nodes_in_group("moves"):
			thing.transform = rock * (thing.get_meta("still") as Transform3D)
	_shaking = hard > 0


## It rocks from foot to foot and walks about a little, never further than its own loops leave room for.
static func _rock(since: float, hard: float) -> Transform3D:
	var turn := Vector3(0.0025 * sin(since * 39), 0.004 * sin(since * 23), 0.006 * sin(since * 31)) * hard
	return Transform3D(Basis.from_euler(turn), Vector3(0.025 * sin(since * 27), 0.014 * absf(sin(since * 31)), 0.02 * sin(since * 35)) * hard)


static func look() -> ShaderMaterial:
	if not _look:
		_look = ShaderMaterial.new()
		_look.shader = load("res://effects/suds.gdshader")
		_look.render_priority = -1   # before the big bubbles, smoke and flames
		_look.set_shader_parameter("bubbles", ImageTexture.create_from_image(froth()))
	return _look


## Round bubbles of all sizes, side by side, that repeat without a seam. Red and green are which way each point leans, blue is a
## number for each bubble, and alpha is how high it is.
static func froth() -> Image:
	const SIZE := 256
	const BIGGEST := 22.0
	var dice := RandomNumberGenerator.new()
	dice.seed = 1
	var high := PackedFloat32Array()
	high.resize(SIZE * SIZE)
	var texels := PackedByteArray()
	texels.resize(SIZE * SIZE * 4)
	texels.fill(128)   # level in the gaps...
	for i in SIZE * SIZE:
		texels[i * 4 + 3] = 0   # ...and low
	for sort: Array in [[14, 15.0, BIGGEST], [90, 8.0, 12.0], [500, 4.5, 7.0], [3000, 2.5, 4.0]]:   # how many, and their radius
		for n: int in sort[0]:
			var x := dice.randi_range(0, SIZE - 1)
			var y := dice.randi_range(0, SIZE - 1)
			var radius := dice.randf_range(sort[1], sort[2])
			var number := dice.randi_range(0, 255)
			var reach := int(radius)
			for dy in range(-reach, reach + 1):
				for dx in range(-reach, reach + 1):
					var up := radius * radius - dx * dx - dy * dy
					var i := posmod(y + dy, SIZE) * SIZE + posmod(x + dx, SIZE)
					if up > high[i]:   # where two meet, a wall stands between them
						high[i] = up
						texels[i * 4] = roundi(127.5 + 127.5 * dx / radius)
						texels[i * 4 + 1] = roundi(127.5 + 127.5 * dy / radius)
						texels[i * 4 + 2] = number
						texels[i * 4 + 3] = roundi(255 * sqrt(up) / BIGGEST)
	var image := Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGBA8, texels)
	image.generate_mipmaps()
	return image


## Put the big clear bubbles on some foam: those that sit in it, and a few that float up.
static func _add_bubbles(foam: MeshInstance3D) -> void:
	if not _clear:
		Explosion.prepare()
		for floats: bool in [false, true]:
			var clear := ShaderMaterial.new()
			clear.shader = load("res://effects/bubble.gdshader")
			clear.set_shader_parameter("noise", Explosion.clouds)
			clear.set_shader_parameter("wraps", 100.0)
			clear.set_shader_parameter("rises", 0.45 if floats else 0.0)
			clear.set_shader_parameter("lasts", FLOAT if floats else SIT)
			_clear.append(clear)
	var mesh := foam.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = mesh[Mesh.ARRAY_VERTEX]
	var foams: PackedVector2Array = mesh[Mesh.ARRAY_TEX_UV2]
	var dice := RandomNumberGenerator.new()
	dice.seed = 1
	for floats: bool in [false, true]:
		var swarm := MultiMesh.new()
		swarm.transform_format = MultiMesh.TRANSFORM_3D
		swarm.use_custom_data = true
		swarm.mesh = QuadMesh.new()
		swarm.instance_count = 24 if floats else 120
		var n := 0
		while n < swarm.instance_count:
			var i := dice.randi_range(0, points.size() - 1)
			if foams[i].x < 0.5:
				continue
			var low := foams[i].y < 0.1   # in a lane, where they mustn't hide a car
			var radius := dice.randf_range(0.04, 0.09) if floats else dice.randf_range(0.03, 0.06) if low else dice.randf_range(0.07, 0.19)
			var at := points[i] + Vector3.UP * (foams[i].y * smoothstep(0, 0.75, foams[i].x) + radius * 0.3)
			var comes := SPILLS + (at.z + 1.3 - FROM_Z) / FLOW + dice.randf_range(0, 0.5)
			var how := dice.randf()   # how long it lasts, from 0.55 to all of the most
			if floats:
				comes = dice.randf_range(comes, FIZZES)
			else:
				how = clampf(inverse_lerp(0.55, 1, (dice.randf_range(8.5, 10.8) - comes) / SIT), 0, 1)
			var drift := Vector3(dice.randf_range(-1, 1), 0, dice.randf_range(-1, 1)) if floats else Vector3.ZERO
			swarm.set_instance_transform(n, Transform3D(Vector3.RIGHT, Vector3.UP, drift, at))
			swarm.set_instance_custom_data(n, Color(comes, radius, how))
			n += 1
		var shown := MultiMeshInstance3D.new()
		shown.multimesh = swarm
		shown.material_override = _clear[int(floats)]
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shown.custom_aabb = foam.mesh.get_aabb().grow(1.5)   # with room to rise
		foam.add_child(shown)


## The suds at their most, over the floor and a track this high: a heap under the washer's door, a low sheet, and a bed of foam in
## each lane. UV2 has how much foam there is at each point, and how high that can be.
static func heap(lane_count: int, track_y: float) -> ArrayMesh:
	const GRAIN := 0.06
	var half := Track.half_width(lane_count)
	var end := AT.y + half + PAST
	var patchy := FastNoiseLite.new()
	patchy.seed = 3
	patchy.frequency = 0.5
	patchy.fractal_octaves = 2
	var lumps := FastNoiseLite.new()   # round ones, side by side
	lumps.noise_type = FastNoiseLite.TYPE_CELLULAR
	lumps.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	lumps.fractal_type = FastNoiseLite.FRACTAL_NONE
	lumps.frequency = 1.4
	# Rows across the track's edges fall just beside them, so that the foam follows each rail and doesn't cut through it
	var rows := []   # z, and the ground's height there
	var z := FROM_Z
	while z < AT.y - half - 0.02:
		rows.append([z, 0.0])
		z += GRAIN
	for rail in lane_count + 1:
		var middle := AT.y + (rail - lane_count / 2.0) * (Track.LANE + Track.RAIL)
		for side: float in [-1, 1]:
			var outside := rail == 0 and side < 0 or rail == lane_count and side > 0
			var edge: float = AT.y + side * half if outside else middle + side * Track.RAIL / 2
			var below := 0.0 if outside else track_y
			var both := [[edge + side * 0.004, below], [edge - side * 0.004, track_y + Track.RAIL_H]]
			rows.append_array(both if side < 0 else [both[1], both[0]])
		if rail < lane_count:
			for i in range(1, 8):
				rows.append([middle + Track.RAIL / 2 + Track.LANE * i / 8, track_y])
	z = AT.y + half + GRAIN
	while z < end:
		rows.append([z, 0.0])
		z += GRAIN
	var wide := 2.6
	var across := roundi(2 * wide / GRAIN)
	var points := PackedVector3Array()
	var tops := PackedVector3Array()
	var foams := PackedVector2Array()
	var along := []   # how far each row is from the first over the ground and the foam, so that no bubbles are drawn out into ribs
	var before := Vector2.ZERO   # the last row's z and height
	for row: Array in rows:
		z = row[0]
		var on_track := absf(z - AT.y) < half
		var reach := lerpf(1.5, LONG / 2 + 0.35, smoothstep(0.3, AT.y - half, z))
		for i in across + 1:
			var x := lerpf(-wide, wide, float(i) / across)
			var foam := 1.15 - 1.15 * (absf(x) / reach) ** 2 + patchy.get_noise_2d(x, z) * 0.8 - 1.9 * smoothstep(AT.y + half + 0.2, end, z)
			var lump := 1 - clampf(lumps.get_noise_2d(x, z) + 1, 0, 1) ** 2
			var high := 0.08 + 0.20 * lump
			if on_track:   # low and thin enough to see the lanes, and the cars in them
				var on_rail: bool = row[1] > track_y
				foam -= 0.55 if on_rail else 0.1
				high = 0.03 if on_rail else 0.03 + 0.06 * lump
			else:
				high += 0.55 * exp(-(z - FROM_Z) / 0.3)   # up to the sill of its door
				high += 0.06 * exp(-maxf(0, absf(z - AT.y) - half) / 0.15)   # and it piles up against the track
			points.append(Vector3(AT.x + x, row[1], z))
			tops.append(Vector3(AT.x + x, high * smoothstep(0, 0.75, foam), z))   # without the ground's own steps, or the rails' sides show zigzags
			foams.append(Vector2(foam, high))
		var level: float = row[1]
		for i in range(-across - 1, 0):
			if absf(tops[i].x - AT.x) < 1:   # where the foam is thickest
				level += tops[i].y / (2 / (2 * wide / across))
		along.append(along[-1] + Vector2(z - before.x, level - before.y).length() if along else z)
		before = Vector2(z, level)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := across + 1
	for j in rows.size():
		for i in n:
			var right := tops[j * n + mini(i + 1, across)] - tops[j * n + maxi(i - 1, 0)]
			var ahead := tops[mini(j + 1, rows.size() - 1) * n + i] - tops[maxi(j - 1, 0) * n + i]
			var p := points[j * n + i]
			# Flat on the track, or the steps beside each rail show as ribs
			st.set_normal(Vector3.UP if absf(p.z - AT.y) < half + 0.01 else ahead.cross(right).normalized())
			st.set_uv(Vector2(p.x, along[j]))
			st.set_uv2(foams[j * n + i])
			st.add_vertex(p)
	for j in rows.size() - 1:
		for i in across:
			var a := j * n + i
			for k: int in [a, a + 1, a + n + 1, a, a + n + 1, a + n]:
				st.add_index(k)
	return st.commit()


## A heap to draw behind a dark screen, so that the graphics card gets ready for it before a race.
static func sample(at: Vector3) -> MeshInstance3D:
	var foam := MeshInstance3D.new()
	foam.mesh = heap(1, 0)
	foam.material_override = look()
	foam.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	foam.position = at - Vector3(AT.x, 0, AT.y)
	_add_bubbles(foam)
	return foam
