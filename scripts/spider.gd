class_name Spider
extends Animal
## The spider in the attic. In the first lap of every race it crawls out from behind the books, across the track just before
## the finish line, and leaves its web across all lanes for the rest of the race. Like the cat, where it is depends only on
## the race clock and when it set off, and so does how much of its web is there.

const MODEL := "res://assets/models/spider/spider.glb"
const NOTICE := 1.0        # from the rustle until the first step
const SEEN_FROM := 30.0    # how far off a careful driver lets go: enough to stop from top speed
const SPEED := 3.6
const REST := 0.6          # settling down again
const STRIDE := 0.75
const DOWN := 0.58
const FIRST := 0.1
const LIFT := 0.26         # clears the rails
const AT_X := 12.0         # it walks straight towards the front
const FROM_Z := 17.3
const TO_Z := 29.85
const TRACK_Z := AtticLayout.FRONT
const REACH := 0.62        # from its middle to where most of its feet are, for what a car can hit
const WEB_LONG := 2.0      # of the web along the track...
const WEB_ASIDE := 1.3     # ...and beyond its edges

# The model stands facing +X. Legs from front to back: the way each points, where it joins the body, and its reach. As in blender/spider.py
const LEGS := [[48.0, 0.17, 1.20], [17.0, 0.06, 1.02], [-20.0, -0.05, 0.95], [-52.0, -0.16, 1.18]]
const HIP := Vector2(0.39, 0.11)   # how high, and how far to the side

var crossings: Array = []      # race clock when it set off, if it has. Set this before showing it
var lanes := 2
var _track_y := 0.1
var _place := 0.0          # how far round the track its web lies
var _long := 1.0           # and how long that track is
var _web := MeshInstance3D.new()
var _veil := threads()
var _voice := AudioStreamPlayer3D.new()
var _heard := false


static func create() -> Spider:
	return Spider.new()


func _init() -> void:
	walk = {"half": TO_Z - FROM_Z, "speed": SPEED, "stride": STRIDE, "down": DOWN, "first": FIRST,
		"order": [0.0, 0.5, 0.55, 0.05, 0.1, 0.6, 0.65, 0.15]}   # four legs at a time: front right, front left, and so on
	var model: Node3D = (load(MODEL) as PackedScene).instantiate()
	add_child(model)
	_learn_bones(model)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		mesh.layers = ToyCar.VISUAL_LAYER   # no scorch marks on it
		var skin := StandardMaterial3D.new()
		if mesh.name.begins_with("eyes"):
			skin.albedo_color = Color(0.01, 0.008, 0.008)
			skin.roughness = 0.08
		else:
			skin.albedo_texture = load("res://assets/models/spider/spider.png")
			skin.albedo_color = Color(0.62, 0.58, 0.55)
			skin.roughness = 0.75
			skin.rim_enabled = true   # the finest hairs catch the light
			skin.rim = 0.12
			skin.rim_tint = 0.6
		mesh.material_override = skin
	_web.material_override = _veil
	_web.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_web.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_web.top_level = true   # it stays where it was laid
	add_child(_web)
	_voice.bus = "Cars"
	_voice.unit_size = 14
	_voice.process_mode = PROCESS_MODE_PAUSABLE
	if ResourceLoader.exists("res://assets/sounds/rustle.ogg"):
		_voice.stream = load("res://assets/sounds/rustle.ogg")
	add_child(_voice)


## The track it walks across, with a web to fit.
func use_track(track: Track, lane_count: int) -> void:
	lanes = lane_count
	_place = place_on(track)
	_long = track.length
	_track_y = track.pose(_place).origin.y
	_web.mesh = _spin()


## How far round the track it crosses.
static func place_on(track: Track) -> float:
	var best := 0
	for i in track.pos.size():
		if track.pos[i].distance_to(Vector3(AT_X, AtticLayout.LO, TRACK_Z)) < track.pos[best].distance_to(Vector3(AT_X, AtticLayout.LO, TRACK_Z)):
			best = i
	return track.length * best / track.pos.size()


# --- where it is ---

static func crossing_time() -> float:
	return NOTICE + (TO_Z - FROM_Z) / SPEED + EASE + REST


## Is it crossing, or about to? A careful driver slows down for that.
func in_the_way(clock: float) -> bool:
	if crossings.is_empty():
		return false
	var since: float = clock - crossings[0]
	return since > 0.5 and since < NOTICE + (TRACK_Z + Track.half_width(lanes) + REACH - FROM_Z) / SPEED + EASE / 2


## Call on the PC that decides, every tick of a race. It sets off once a race, when the first car is some four seconds away.
func decide(clock: float, plan: Array, racers: Array[Racer]) -> void:
	if plan and crossings.is_empty() and racers.any(func(car: Racer) -> bool: return car.rules.dist > plan[0][0]):
		crossings.append(clock)


## Where in the race it will set off: always in the first lap. Gives how far the first car has gone by then.
static func think_ahead(track: Track, _laps: int) -> Array:
	return [[place_on(track) - randf_range(52, 66)]]


func _progress(clock: float) -> Dictionary:
	var since: float = clock - crossings[0] if crossings and crossings[0] <= clock else -INF
	if since < 0:
		return {"walked": 0.0, "from": 0.0, "sit": 1.0, "since": INF, "number": 0}
	var up := smoothstep(0.35, NOTICE, since)
	var down := smoothstep(0, 1, (since - NOTICE - walk.half / SPEED - EASE) / REST)
	return {"walked": _walked(since - NOTICE), "from": 0.0, "sit": 1 - up + down, "since": since, "number": 1}


static func _on_path(s: float) -> Transform3D:
	return Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(AT_X, 0, FROM_Z + s))


## The leg that paw i belongs to, and which side it's on: 1 is right.
static func _leg(i: int) -> Array:
	return LEGS[i / 2] + [1.0 if i % 2 == 0 else -1.0]


static func _hip(i: int) -> Vector3:
	var leg := _leg(i)
	return Vector3(leg[1], HIP.x, HIP.y * leg[3])


## Where paw i stands in the model.
static func _toe(i: int) -> Vector3:
	var leg := _leg(i)
	var turn := deg_to_rad(leg[0])
	return (_hip(i) + Vector3(sin(turn), 0, cos(turn) * leg[3]) * leg[2]) * Vector3(1, 0, 1)


func _foothold(i: int, s: float) -> Transform3D:
	var on := _on_path(s) * Transform3D(Basis.IDENTITY, _toe(i))
	on.origin.y = _ground(on.origin.z)
	return on


## On the floor, in a lane or on a rail.
func _ground(z: float) -> float:
	var off := absf(z - TRACK_Z)
	if off > Track.half_width(lanes):
		return 0
	for rail in lanes + 1:
		if absf(absf(z - TRACK_Z) - absf(rail - lanes / 2.0) * (Track.LANE + Track.RAIL)) < Track.RAIL:
			return _track_y + Track.RAIL_H
	return _track_y


## Is a car here about to run into it? Its legs are thin, but it's bigger than a lane.
func trips(clock: float, car: Transform3D) -> bool:
	var from_car := car.affine_inverse() * _on_path(_progress(clock).walked).origin
	return absf(from_car.x) < ToyCar.SIZE.x / 2 + REACH and absf(from_car.z) < ToyCar.LENGTH / 2 + REACH * 0.7 and absf(from_car.y) < 0.6


# --- the web ---

static func threads() -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = load("res://effects/web.gdshader")
	look.set_shader_parameter("threads", load("res://assets/models/spider/web.png"))
	return look


## Is its web lying in this lane by now? It lays it as it goes.
func web_lies(clock: float, lane: int) -> bool:
	return _progress(clock).number > 0 and _laid(clock) > TRACK_Z - Track.lane_offset(lanes, lane) + Track.LANE / 2


## Is this car, in this lane, running through the web?
func catches(clock: float, lane: int, car: RaceCar) -> bool:
	return fposmod(car.dist - _place + WEB_LONG / 2, _long) < WEB_LONG and web_lies(clock, lane)


## How far towards the front the web reaches: just behind the spider.
func _laid(clock: float) -> float:
	return FROM_Z + _progress(clock).walked - 0.5


## The web lies over the rails, sags a little into each lane, and slopes down to the floor on both sides.
func _spin() -> ArrayMesh:
	const ACROSS := 90
	const ALONG := 24
	var half := Track.half_width(lanes)
	var wide := half + WEB_ASIDE
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in ACROSS + 1:
		var z := lerpf(-wide, wide, float(i) / ACROSS)
		var high := 0.0
		if absf(z) < half:
			var in_lane := absf(fposmod(z / (Track.LANE + Track.RAIL) + lanes / 2.0, 1) - 0.5) * 2   # 1 at a rail, 0 between two
			high = _track_y + Track.RAIL_H + 0.012 - 0.05 * (1 - in_lane * in_lane)
		else:
			high = lerpf(_track_y + Track.RAIL_H + 0.012, 0.015, 1 - (1 - (absf(z) - half) / WEB_ASIDE) ** 2)
		for j in ALONG + 1:
			st.set_uv(Vector2(float(i) / ACROSS, float(j) / ALONG))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(AT_X + lerpf(-0.5, 0.5, float(j) / ALONG) * WEB_LONG, high + 0.01 * sin(j * 1.7 + i * 0.4), TRACK_Z + z))
	for i in ACROSS:
		for j in ALONG:
			var a := i * (ALONG + 1) + j
			for k: int in [a, a + 1, a + ALONG + 2, a, a + ALONG + 2, a + ALONG + 1]:
				st.add_index(k)
	return st.commit()


# --- how it looks ---

## Move it to where it is at this moment of the race. It doesn't care about the cars.
func show_at(clock: float, _watching: Vector3, _delta := INF) -> void:
	var p := _progress(clock)
	if p.number and not _heard and p.since < 0.8 and _voice.stream:   # the other PC may hear of it a little late
		_voice.play()
	_heard = p.number > 0
	# Before it sets off the web is there but clear, so that Low builds its shader before the race and not in it
	_veil.set_shader_parameter("laid", _laid(clock) if p.number else -1000.0)
	var paws := _paws(p)
	transform = _on_path(p.walked)
	for paw: Array in paws:   # it rides as high as its feet, on average
		position.y += paw[0].origin.y / paws.size()

	var swing: float = TAU * p.walked / STRIDE
	var walking: float = 1 - p.sit
	var low := Vector3(0, -0.13 * p.sit + walking * 0.012 * sin(2 * swing) + 0.004 * sin(clock * 2.3), 0)
	var body := _bone("body", (_rest["body"] as Transform3D).origin + low, 0.03 * walking * sin(2 * swing + 1))
	_on("belly", "body", body, 0.05 * walking * sin(2 * swing + 2) - 0.03 * p.sit, 0.05 * walking * sin(swing))
	var here := transform.affine_inverse()
	for i in 8:
		var toe: Vector3 = here * (paws[i][0] as Transform3D).origin + Vector3.UP * paws[i][1] * LIFT
		_step(i, body * (_rest["body"] as Transform3D).affine_inverse() * _hip(i), toe)


## Set a leg from its hip to its toe: the knee is the highest point of it, and the foot comes down steeply.
func _step(i: int, hip: Vector3, toe: Vector3) -> void:
	var names := ["thigh%d%s", "shin%d%s", "foot%d%s"].map(func(part: String) -> String: return part % [i / 2, "R" if i % 2 == 0 else "L"])
	var rests: Array = names.map(func(part: String) -> Vector3: return (_rest[part] as Transform3D).origin)
	var home := _toe(i)
	var out := (toe - hip) * Vector3(1, 0, 1)
	var foot: float = rests[2].distance_to(home)
	var a: float = rests[0].distance_to(rests[1])
	var b: float = rests[1].distance_to(rests[2])
	var way := Vector3.ZERO
	for lean: float in [0.64, 0.8, 0.95, 1.1, 1.25]:   # flatter, the further it has to reach
		way = toe + (Vector3.UP * cos(lean) - out.normalized() * sin(lean)) * foot - hip
		if way.length() < a + b - 0.004:
			break
	var d := clampf(way.length(), absf(a - b) + 0.02, a + b - 0.004)
	way = way.normalized()
	var ankle := hip + way * d
	var up := (Vector3.UP - way * way.y).normalized()
	var along := (a * a - b * b + d * d) / (2 * d)
	var knee := hip + way * along + up * sqrt(maxf(0, a * a - along * along))
	for part: Array in [[0, hip, knee, rests[1]], [1, knee, ankle, rests[2]], [2, ankle, toe, home]]:
		var rest: Transform3D = _rest[names[part[0]]]
		var turn := Basis(Quaternion((part[3] - rest.origin).normalized(), (part[2] - part[1]).normalized()))
		_put(names[part[0]], Transform3D(turn * rest.basis, part[1]))
