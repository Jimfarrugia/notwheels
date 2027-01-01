class_name CrashCymbal
extends Node3D
## The crash cymbal in the recording studio. Now and then four quick kicks of the bass drum count in, it crashes, and for three seconds it
## rocks along the track, slapping the rails with one edge and then the other. Like the cat, where it is depends only on the race
## clock and when the count began. tools/build_recording_studio.gd puts it in the room, in the group "moves". This only says how it hangs.

const COUNT := "res://assets/sounds/crash_cymbal.ogg"   # the kicks and the crash, at the times below
const SEEN_FROM := 30.0    # how far off a careful driver lets go: enough to stop from top speed
const PLACE := Vector3(7, 9.45, 0)   # what it rocks on, right over the middle of the track so it dips the same for all. As in blender/recording_studio.py
const RADIUS := 2.95
const BOW := 0.28          # how far its edge lies below its middle
const BEAT := 0.45         # seconds. Two kicks to each
const CRASHES := 2 * BEAT  # from the first kick
const ROCKS := 3.0         # from the crash until it no longer comes down to the cars
const TURN := 1.5          # seconds to rock there and back
const TILT := 0.3488       # how far it tips, in radians: its edge just clears the rails
const DIES := 3.0          # from then until it hangs still again
const AGAIN := 12.0        # the soonest it counts in once more

var crossings: Array = []      # race clock each time the count began. Set these before showing it
var lanes := 2
var _voice := AudioStreamPlayer3D.new()
var _heard := 0


static func create() -> CrashCymbal:
	return CrashCymbal.new()


func _init() -> void:
	_voice.bus = "Cars"
	_voice.unit_size = 25   # heard right across the studio, or it wouldn't be a warning
	_voice.max_db = 0
	_voice.process_mode = PROCESS_MODE_PAUSABLE
	_voice.stream = load(COUNT)
	add_child(_voice)


func use_track(_track: Track, lane_count: int) -> void:
	lanes = lane_count


## How far round the track it hangs.
static func place_on(track: Track) -> float:
	var over := Vector3(PLACE.x, RecordingStudioLayout.HI, PLACE.z)
	var best := 0
	for i in track.pos.size():
		if track.pos[i].distance_to(over) < track.pos[best].distance_to(over):
			best = i
	return track.length * best / track.pos.size()


# --- where it is ---

static func crossing_time() -> float:
	return CRASHES + ROCKS


## How long ago the count began, and which time that was.
func _progress(clock: float) -> Dictionary:
	var done := crossings.filter(func(began: float) -> bool: return began <= clock).size()
	return {"since": clock - crossings[done - 1] if done else INF, "number": done}


## How far it's tipped towards the cars that are coming, in radians, this long after the count began.
static func _angle(since: float) -> float:
	var t := since - CRASHES
	if t <= 0 or t >= ROCKS + DIES:
		return 0.0
	# It would swing further than the rails let it, so it lies on them for a moment
	var big := 1.7 if t < ROCKS else 0.8 * (1 - (t - ROCKS) / DIES) ** 2
	return TILT * sin(PI / 2 * clampf(big * sin(TAU * t / TURN), -1, 1))


## Its middle, tipped this far.
static func pose(angle: float) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -angle), PLACE)


## Is it rocking, or about to?
func in_the_way(clock: float) -> bool:
	return _progress(clock).since < crossing_time()


## Does the cymbal come down into this point? Its underside falls away towards the edge.
static func _hits(cymbal: Transform3D, point: Vector3) -> bool:
	var from := cymbal.affine_inverse() * point
	var out := Vector2(from.x, from.z).length() / RADIUS
	return out < 1 and from.y > -BOW * out * out - 0.03 and from.y < 0.6


## Should a careful driver let go, this far before the cymbal and at this speed? Only if the car would come there just as an edge is
## down, whether it speeds up from here or keeps its speed for the bend to come. So it goes while the near edge is up.
func catches(clock: float, gap: float, speed: float) -> bool:
	return _meets(clock, gap, speed, 1.0) or _meets(clock, gap, speed, 0.0)


func _meets(clock: float, gap: float, speed: float, gas: float) -> bool:
	const TICK := 0.04
	const MARGIN := 0.3
	var long := ToyCar.LENGTH + 2 * MARGIN
	var since: float = _progress(clock).since
	while gap > -RADIUS - long / 2 and since < crossing_time():
		if gap < RADIUS + long / 2:
			var cymbal := pose(_angle(since))
			for k in 7:
				if _hits(cymbal, Vector3(PLACE.x, RecordingStudioLayout.HI + ToyCar.SIZE.y + 0.12, PLACE.z - gap + (k / 6.0 - 0.5) * long)):
					return true
		speed = maxf(speed, minf(speed + gas * RaceCar.ENGINE * (1 - speed / RaceCar.TOP_SPEED) * TICK, RaceCar.TOP_SPEED))
		gap -= maxf(speed, 2) * TICK
		since += TICK
	return false


## Call on the PC that decides, every tick of a race. The count begins when a car is two to four and a half seconds away, so it's rocking, or has just stopped, as
## the car arrives. `plan` comes from think_ahead().
func decide(clock: float, plan: Array, racers: Array[Racer]) -> void:
	for lap: Array in plan:
		var gone: float = racers[int(lap[1]) % racers.size()].rules.dist - lap[0]
		if gone > 0 and gone < 6 and (crossings.is_empty() or clock > crossings[-1] + AGAIN):
			crossings.append(clock)


## Where in the race it will crash: in half of the laps, whichever they are, and at least one. So once or twice in a race of 3.
## Gives how far a car has gone by then, and which car.
static func think_ahead(track: Track, laps: int) -> Array:
	var which := range(laps)
	which.shuffle()
	return which.slice(0, maxi(1, int(laps / 2.0 + randf()))).map(func(lap: int) -> Array:
		return [place_on(track) + lap * track.length - randf_range(40, 80), randi() % 4])


## Is a car here about to be knocked off by an edge?
func trips(clock: float, car: Transform3D) -> bool:
	var since: float = _progress(clock).since
	if since < CRASHES or since > crossing_time():
		return false
	var cymbal := pose(_angle(since))
	return range(13).any(func(k: int) -> bool: return _hits(cymbal, car * Vector3(0, ToyCar.SIZE.y, (k / 12.0 - 0.5) * ToyCar.LENGTH)))   # only the edge comes so low, so look closely


# --- how it looks ---

## Move it to where it is at this moment of the race. It doesn't care about the cars.
func show_at(clock: float, _watching: Vector3, _delta := INF) -> void:
	var p := _progress(clock)
	transform = pose(_angle(p.since))
	if is_inside_tree():
		for thing: Node3D in get_tree().get_nodes_in_group("moves"):
			thing.transform = transform
	if p.number > _heard and p.since < 1.0:   # the other PC may hear of it a little late
		_voice.play(p.since)
	_heard = p.number
