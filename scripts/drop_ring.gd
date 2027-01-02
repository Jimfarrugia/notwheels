class_name DropRing
extends Node3D
## The ring of seats on the theme park's drop tower. Now and then it climbs with a clacking, hangs for a moment, drops over the track
## and rises again. Like the cat, where it is depends only on the race clock and when it set off. tools/build_theme_park.gd puts it in
## the room, in the group "moves". This only says how high it is.

const CLIMBS := "res://assets/sounds/tower_climb.ogg"   # the clacking climb: the warning.
const DROPS := "res://assets/sounds/tower_drop.ogg"     # starts as the climb's ends. The ring is down 1 second before it's over
const SEEN_FROM := 30.0    # how far off a careful driver lets go: enough to stop from top speed
const R := 6.1             # from the tower's middle to the middle of the tube it ends in at the bottom. As in blender/theme_park.py
const TUBE := 0.3
const REST := 7.0          # how high its underside is when nothing happens...
const TOP := 23.0          # ...where it hangs, below the tower's head...
const DOWN := ThemeParkLayout.LO + Track.RAIL_H + 0.02   # ...and at the bottom, just above the rails
const CLIMB := 2.4         # seconds
const HANG := 1.85         # it's down this and DROP after CLIMB, 1 second before the drop's sound ends
const LETS_GO := 3.0       # when the drop's sound starts, as the climb's ends. It still hangs a while
const DROP := 0.6
const HOLD := 1.4          # at the bottom
const RISE := 1.4          # back to REST

var crossings: Array = []      # race clock each time it set off. Set these before showing it
var lanes := 2
var _track: Track
var _place := 0.0
var _voice := AudioStreamPlayer3D.new()
var _heard := Vector2i.ZERO    # which time it set off, and how many of its two sounds have been heard since


static func create() -> DropRing:
	return DropRing.new()


func _init() -> void:
	_voice.bus = "Cars"
	_voice.unit_size = 25   # heard right across the fair, or it wouldn't be a warning
	_voice.max_db = 0
	_voice.process_mode = PROCESS_MODE_PAUSABLE
	add_child(_voice)


func use_track(track: Track, lane_count: int) -> void:
	_track = track
	lanes = lane_count
	_place = place_on(track)


## How far round the track a car first comes under it.
static func place_on(track: Track) -> float:
	for i in track.pos.size():
		if track.pos[i].y < 1 and _out(track.pos[i]) < R + TUBE:
			return track.length * i / track.pos.size()
	return 0.0


## How far from the tower's middle a point is, seen from above.
static func _out(at: Vector3) -> float:
	return Vector2(at.x, at.z).distance_to(ThemeParkLayout.TOWER)


# --- where it is ---

static func crossing_time() -> float:
	return CLIMB + HANG + DROP + HOLD + RISE


## How long ago it set off, and which time that was.
func _progress(clock: float) -> Dictionary:
	var done := crossings.filter(func(began: float) -> bool: return began <= clock).size()
	return {"since": clock - crossings[done - 1] if done else INF, "number": done}


## How high its underside is, this long after it set off.
static func height(since: float) -> float:
	if since < CLIMB:
		return lerpf(REST, TOP, since / CLIMB)
	var t := since - CLIMB - HANG
	if t < DROP + HOLD:
		return lerpf(TOP, DOWN, smoothstep(0, DROP, t))
	return lerpf(DOWN, REST, smoothstep(0, RISE, t - DROP - HOLD))


## Is it coming down, or about to?
func in_the_way(clock: float) -> bool:
	return _progress(clock).since < CLIMB + HANG + DROP + HOLD + RISE / 4


## Is the tube, with its underside this high, down into this point?
static func _hits(under: float, point: Vector3) -> bool:
	return absf(_out(point) - R) < TUBE and point.y > under and point.y < under + 2 * TUBE


## Should a careful driver let go, this far before the ring and at this speed? Only if holding space would have the car under the
## tube while it's down, on the way in or on the way out. The lanes meet it at slightly different places, so there's room to spare.
func catches(clock: float, gap: float, speed: float) -> bool:
	const TICK := 0.04
	const MARGIN := 0.6
	var since: float = _progress(clock).since
	var s := _place - gap
	var long := ToyCar.LENGTH + 2 * MARGIN
	var out := _place + 2 * (R + TUBE)   # no lane is under it for longer
	while s - long / 2 < out and since < crossing_time():
		var under := height(since)
		if under < 1:
			for k in 7:
				if _hits(under, _track.pose(s + (k / 6.0 - 0.5) * long) * Vector3(0, ToyCar.SIZE.y, 0)):
					return true
		speed = maxf(speed, minf(speed + RaceCar.ENGINE * (1 - speed / RaceCar.TOP_SPEED) * TICK, RaceCar.TOP_SPEED))
		s += maxf(speed, 2) * TICK
		since += TICK
	return false


## Call on the PC that decides, every tick of a race. It sets off when a car is some five seconds away, so it's down, or about to be,
## as the car arrives. `plan` comes from think_ahead().
func decide(clock: float, plan: Array, racers: Array[Racer]) -> void:
	for lap: Array in plan:
		var gone: float = racers[int(lap[1]) % racers.size()].rules.dist - lap[0]
		if gone > 0 and gone < 6 and (crossings.is_empty() or clock > crossings[-1] + crossing_time()):
			crossings.append(clock)


## Where in the race it will set off: never in the first lap, where it comes too soon after the start, and so never in a race of one.
## Otherwise in half of the later laps, and at least one. Gives how far a car has gone by then, and which car.
static func think_ahead(track: Track, laps: int) -> Array:
	var which := range(1, laps)
	which.shuffle()
	return which.slice(0, maxi(1, int(laps / 2.0 + randf()))).map(func(lap: int) -> Array:
		return [place_on(track) + lap * track.length - randf_range(85, 125), randi() % 4])


## Is a car here about to run into it?
func trips(clock: float, car: Transform3D) -> bool:
	var under := height(_progress(clock).since)
	return under < 1 and range(7).any(func(k: int) -> bool: return _hits(under, car * Vector3(0, ToyCar.SIZE.y, (k / 6.0 - 0.5) * ToyCar.LENGTH)))


# --- how it looks ---

## Move it to where it is at this moment of the race. It doesn't care about the cars.
func show_at(clock: float, _watching: Vector3, _delta := INF) -> void:
	var p := _progress(clock)
	var up := Vector3.UP * height(p.since)
	position = Vector3(ThemeParkLayout.TOWER.x, 0, ThemeParkLayout.TOWER.y) + up
	if is_inside_tree():
		for thing: Node3D in get_tree().get_nodes_in_group("moves"):
			thing.transform = (thing.get_meta("still") as Transform3D).translated(up)
	var sounds := 0
	var late := 0.0
	if p.since < crossing_time():
		sounds = 1 if p.since < LETS_GO else 2
		late = p.since if sounds == 1 else p.since - LETS_GO
	var heard := Vector2i(p.number, sounds)
	var clip := CLIMBS if sounds == 1 else DROPS
	if sounds and heard != _heard and late < 0.8 and ResourceLoader.exists(clip):   # the other PC may hear of it a little late
		_voice.stream = load(clip)
		_voice.play(late)
	_heard = heard
