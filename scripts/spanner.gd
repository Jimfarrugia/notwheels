class_name Spanner
extends Node3D
## The spanner in the garage. Once a race it shakes loose from the pegboard, drops on its end behind the track, topples and
## bounces across, and stays on the front of the bench. In a
## Free Ride it's back on its hook each time it falls again. Like the dog's ball, where it is depends only on the race clock and
## when it fell. tools/build_garage.gd hangs it up, in the group "moves". This only says where it goes.

const CLATTER := "res://assets/sounds/clatter.ogg"   # its strikes are at the times in KEYS
const SEEN_FROM := 30.0    # how far off a careful driver lets go: enough to stop from top speed
const WARNED := 1.0        # from shaking loose until it hits the bench
const CLEAR := 3.2         # from shaking loose until it's past the track
const AGAIN := 15.0        # the soonest it falls once more
const PLACE := Vector3(1.25, GarageLayout.HI, -21.8)   # where it crosses the track: a gap between the things on the bench
const HALF := Vector3(0.283, 0.108, 1.685)   # half the size of the model, combination_wrench. Its length runs along z
const MIDDLE := Vector3(-0.002, 0.048, -0.071)   # of the model, from its origin

## When (seconds), how high its lowest point is, how high it hops on the way there, z, turned (yaw), stood up (tip) and
## rolled over, in degrees. z is where its lower end is while it stands: its middle is HALF.z * cos(tip) further forward.
const KEYS := [
	[0.0, 14.0, 0.0, -25.51, 0, 90, 0],       # on its hook
	[0.5, 14.25, 0.12, -25.45, 0, 90, 0],     # shakes loose
	[1.0, 9.0, 0.0, -25.0, 0, 90, 0],         # clang, on its end
	[1.5, 9.0, 0.35, -25.0, 0, 78, 0],
	[2.1, 9.23, 0.0, -25.0, 0, 0, 0],         # toppled, across the rails
	[2.45, 9.23, 0.7, -24.185, 30, 0, 180],
	[2.75, 9.23, 0.5, -23.685, 0, 0, 360],
	[3.0, 9.23, 0.3, -22.285, 0, 0, 540],
	[3.35, 9.23, 0.06, -20.485, 0, 0, 540],   # at rest, just over the front edge
]

var crossings: Array = []      # race clock when it fell. Set this before showing it
var _voice := AudioStreamPlayer3D.new()
var _heard := 0


static func create() -> Spanner:
	return Spanner.new()


func _init() -> void:
	_voice.bus = "Cars"
	_voice.unit_size = 25   # heard right across the garage, or it wouldn't be a warning
	_voice.max_db = 0
	_voice.process_mode = PROCESS_MODE_PAUSABLE
	_voice.stream = load(CLATTER)
	add_child(_voice)


func use_track(_track: Track, _lanes: int) -> void:
	pass


## How far round the track it crosses.
static func place_on(track: Track) -> float:
	var best := 0
	for i in track.pos.size():
		if track.pos[i].distance_to(PLACE) < track.pos[best].distance_to(PLACE):
			best = i
	return track.length * best / track.pos.size()


# --- where it is ---

## Its middle, this long after it shook loose.
static func pose(since: float) -> Transform3D:
	var i := 1
	while i < KEYS.size() - 1 and since > KEYS[i][0]:
		i += 1
	var a: Array = KEYS[i - 1]
	var b: Array = KEYS[i]
	var u := clampf((since - a[0]) / (b[0] - a[0]), 0, 1)
	var fall := u * u if b[1] < a[1] or b[5] == 0 and a[5] > 0 else u   # dropping and toppling speed up
	if i == KEYS.size() - 1:
		fall = 1 - (1 - u) * (1 - u)   # it skids to a stop
		u = fall
	var tip := deg_to_rad(lerpf(a[5], b[5], fall))
	var basis_ := Basis(Vector3.UP, deg_to_rad(lerpf(a[4], b[4], u))) * Basis(Vector3.RIGHT, -tip) * Basis(Vector3.BACK, deg_to_rad(lerpf(a[6], b[6], u)))
	# Held up by whichever corner is lowest, so it never goes through what it lands on
	var reach := absf(basis_.x.y) * HALF.x + absf(basis_.y.y) * HALF.y + absf(basis_.z.y) * HALF.z
	var low: float = lerpf(a[1], b[1], fall) + b[2] * 4 * u * (1 - u)
	return Transform3D(basis_, Vector3(PLACE.x, low + reach, lerpf(a[3], b[3], u) + HALF.z * cos(tip)))


## How long ago it fell, and how often it has. Before that it hangs.
func _progress(clock: float) -> Dictionary:
	var done := crossings.filter(func(began: float) -> bool: return began <= clock).size()
	return {"since": clock - crossings[done - 1] if done else 0.0, "number": done}


## Is it on the way across? A careful driver slows down for that.
func in_the_way(clock: float) -> bool:
	var p := _progress(clock)
	return p.number > 0 and p.since > WARNED - 0.2 and p.since < CLEAR


## Call on the PC that decides, every tick of a race. It falls when a car is some four seconds away, so it's likely to be on
## the track as the car arrives. `plan` comes from think_ahead().
func decide(clock: float, plan: Array, racers: Array[Racer]) -> void:
	for lap: Array in plan:
		var gone: float = racers[int(lap[1]) % racers.size()].rules.dist - lap[0]
		if gone > 0 and gone < 6 and (crossings.is_empty() or clock > crossings[-1] + AGAIN):
			crossings.append(clock)


## Where in the race it will fall: once, on any lap. Gives how far a car has gone by then, and which car.
static func think_ahead(track: Track, laps: int) -> Array:
	return [[place_on(track) + (randi() % laps) * track.length - randf_range(58, 82), randi() % 4]]


## Is a car here about to run into it?
func trips(clock: float, car: Transform3D) -> bool:
	var from_car := car.affine_inverse() * pose(_progress(clock).since)
	return range(-3, 4).any(func(k: int) -> bool:
		var at := from_car * Vector3(0, 0, k * HALF.z / 3.4)
		return absf(at.x) < ToyCar.SIZE.x / 2 + 0.12 and absf(at.z) < ToyCar.LENGTH / 2 + 0.12 and absf(at.y) < 0.8)


# --- how it looks ---

## Move it to where it is at this moment of the race. It doesn't care about the cars.
func show_at(clock: float, _watching: Vector3, _delta := INF) -> void:
	var p := _progress(clock)
	transform = pose(p.since)
	if is_inside_tree():
		for thing: Node3D in get_tree().get_nodes_in_group("moves"):
			thing.transform = transform * Transform3D(Basis.IDENTITY, -MIDDLE)
	if p.number > _heard and p.since < WARNED and _voice.stream:   # the other PC may hear of it a little late
		_voice.play(p.since)
	_heard = p.number
