class_name Swing
extends Node3D
## The swing in the park. Now and then its chains creak and it swings up, sweeps across the track and back a few times, and
## dies down. Like the cat, where it is depends only on the race clock and when it set off. tools/build_park.gd puts its chains
## and seat in the room, in the group "moves", together with those of the swing beside it. This only says how they hang.

const CREAKS := ["res://assets/sounds/creak_1.ogg", "res://assets/sounds/creak_2.ogg"]   # as it swings away from the track, and towards it
const SEEN_FROM := 30.0    # how far off a careful driver lets go: enough to stop from top speed
const TURN := 4.3          # seconds to swing out and back
const TIMES := 3           # how often it sweeps across the track
const HIGH := 0.54         # how far out it swings then, in radians: right past four lanes
const IDLE := 0.03         # and when nothing happens
const FIRST := TURN * 0.75 # it swings away from the track first, and is furthest over it this long after the first creak
const DIES := TURN * 0.8   # from the last of those until it hangs almost still
const LONG := 19.354       # from the bar to the underside of its seat: just clears the rails. As in blender/park.py
const SEAT := Vector2(4.4, 1.8)   # along the track, and across it
const THICK := 0.3

var crossings: Array = []      # race clock each time it set off. Set these before showing it
var lanes := 2
var _voice := AudioStreamPlayer3D.new()
var _creaked := Vector2i.ZERO  # which time it set off, and how many of its creaks have been heard since


static func create() -> Swing:
	return Swing.new()


func _init() -> void:
	_voice.bus = "Cars"
	_voice.unit_size = 25   # heard right across the play area, or it wouldn't be a warning
	_voice.max_db = 0
	_voice.process_mode = PROCESS_MODE_PAUSABLE
	_voice.stream = load(CREAKS[0])
	add_child(_voice)


func use_track(_track: Track, lane_count: int) -> void:
	lanes = lane_count


## How far round the track it crosses.
static func place_on(track: Track) -> float:
	var over := Vector3(ParkLayout.SWING.x, ParkLayout.PAST, ParkLayout.START_Z)
	var best := 0
	for i in track.pos.size():
		if track.pos[i].distance_to(over) < track.pos[best].distance_to(over):
			best = i
	return track.length * best / track.pos.size()


# --- where it is ---

static func crossing_time() -> float:
	return FIRST + (TIMES - 1) * TURN + DIES


## How long ago it set off, and which time that was.
func _progress(clock: float) -> Dictionary:
	var done := crossings.filter(func(began: float) -> bool: return began <= clock).size()
	return {"since": clock - crossings[done - 1] if done else INF, "number": done}


## How far it has swung towards the track, in radians, this long after it set off.
static func _angle(clock: float, since: float) -> float:
	if since >= crossing_time():
		return IDLE * sin(TAU * clock / TURN)
	var big := smoothstep(0, FIRST, since) * (1 - smoothstep(crossing_time() - DIES, crossing_time(), since))
	return IDLE * (1 - big) * sin(TAU * clock / TURN) - HIGH * big * sin(TAU * since / TURN)


## The middle of the underside of its seat, hanging at this angle. Its y axis points up the chains.
static func _seat_at(angle: float) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -angle), ParkLayout.SWING) * Transform3D(Basis.IDENTITY, Vector3.DOWN * LONG)


## Is it swinging right across the track, or about to?
func in_the_way(clock: float) -> bool:
	return _progress(clock).since < crossing_time() - DIES / 2   # until it has come back from the last time


## Should a careful driver let go, this far before the swing and at this speed? Only if holding space would take the car there
## just as the seat comes by. So it waits for the seat to pass, and goes while it's out on either side.
func catches(clock: float, gap: float, speed: float) -> bool:
	const TICK := 0.05
	const MARGIN := 0.35
	var since: float = _progress(clock).since
	if since > crossing_time():
		return false
	var near := (SEAT.x + ToyCar.LENGTH) / 2 + MARGIN
	var wide := Track.half_width(lanes) + SEAT.y / 2 + MARGIN
	var later := 0.0
	while gap > -near:
		if gap < near and absf(_seat_at(_angle(clock + later, since + later)).origin.z - ParkLayout.START_Z) < wide:
			return true
		speed = maxf(speed, minf(speed + RaceCar.ENGINE * (1 - speed / RaceCar.TOP_SPEED) * TICK, RaceCar.TOP_SPEED))
		gap -= speed * TICK
		later += TICK
	return false


## Call on the PC that decides, every tick of a race. It sets off when a car is some four seconds away, so it's sweeping across
## the track as the car arrives. `plan` comes from think_ahead().
func decide(clock: float, plan: Array, racers: Array[Racer]) -> void:
	for lap: Array in plan:
		var gone: float = racers[int(lap[1]) % racers.size()].rules.dist - lap[0]
		if gone > 0 and gone < 6 and (crossings.is_empty() or clock > crossings[-1] + crossing_time()):
			crossings.append(clock)


## Where in the race it will set off: every second lap or so, but never in the first, where it comes too soon after the start.
## Gives how far a car has gone by then, and which car.
static func think_ahead(track: Track, laps: int) -> Array:
	var plan := []
	for lap in range(1, laps):
		if randf() < 0.5:
			plan.append([place_on(track) + lap * track.length - randf_range(50, 85), randi() % 4])
	return plan


## Is a car here about to be swept off? The seat passes just above the rails, lower than the roof of any car.
func trips(clock: float, car: Transform3D) -> bool:
	var seat := _seat_at(_angle(clock, _progress(clock).since))
	var roof := seat.affine_inverse() * (car * Vector3(0, ToyCar.SIZE.y, 0))
	return absf(roof.x) < (SEAT.x + ToyCar.LENGTH) / 2 and absf(roof.z) < (SEAT.y + ToyCar.SIZE.x) / 2 and roof.y > 0 and roof.y < 0.6


# --- how it looks ---

## Move both swings to where they are at this moment of the race. They don't care about the cars.
func show_at(clock: float, _watching: Vector3, _delta := INF) -> void:
	var p := _progress(clock)
	var angle := _angle(clock, p.since)
	transform = _seat_at(angle)
	if is_inside_tree():
		for thing: Node3D in get_tree().get_nodes_in_group("moves"):
			var over := thing.name.begins_with("SwingOver")
			thing.transform = (thing.get_meta("still") as Transform3D) * Transform3D(Basis(Vector3.RIGHT, -angle if over else 0.05 * sin(TAU * clock / TURN + 2)), Vector3.ZERO)
	# It creaks as it sets off, and again each time it's furthest out
	var creaks := 0
	var late := 0.0
	if p.since < crossing_time() - DIES / 2:
		creaks = 1 + maxi(0, floori((p.since - TURN / 4) / (TURN / 2)) + 1)
		late = p.since if creaks == 1 else fposmod(p.since - TURN / 4, TURN / 2)
	var heard := Vector2i(p.number, creaks)
	if creaks and heard != _creaked and late < 0.8:   # the other PC may hear of it a little late
		_voice.stream = load(CREAKS[(creaks + 1) % 2])   # the first is as it swings away
		_voice.play()
	_creaked = heard
