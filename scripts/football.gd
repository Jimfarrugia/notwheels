class_name Football
extends Node3D
## The football on the roof. Once in a race or so it comes down on the back slope with a thud, rolls down across the track
## and comes to rest in the back gutter, past the end of the track. Like the dog's ball, where it is depends only on the race
## clock and when it set off. tools/build_roof.gd puts the ball in the room, in the group "moves". This only moves it.

const THUD := "res://assets/sounds/thud.ogg"
const BALL := 1.11          # radius, as the model is
const SEEN_FROM := 36.0     # how far off a careful driver lets go. Before the ridge: past it, a car can't stop on the way down
const FALL := 1.0           # seconds until it hits the slates...
const ROLL := 4.0           # ...from there to the gutter...
const SETTLE := 1.25        # ...and along that until it lies still
const CLEAR := 3.3          # after the thud, it's off the track
const SPEED := 4.0          # along the roof. Down it, it speeds up
const LANDS := Vector2(5, -7)          # x and z: on the back slope, below where cars take off
const CROSSES := Vector2(15.05, -18)   # where it meets the way down the back
const GUTTER_Z := -35.1
const STEEP := 1.077        # its middle is this much higher over a slope than over level

var crossings: Array = []   # race clock each time it set off. Set these before showing it
var lanes := 2
var early := false:         # shown where it lands while the game gets ready, so that it doesn't hitch when it first comes down
	set(on):
		early = on
		_move(-INF)
var _middle := CROSSES.x    # of the track where it crosses
var _lift := 0.5            # and how high that is above the slates
var _voice := AudioStreamPlayer3D.new()
var _heard := 0             # how many of its thuds


static func create() -> Football:
	return Football.new()


func _init() -> void:
	_voice.bus = "Cars"
	_voice.unit_size = 25   # heard right across the roof, or it wouldn't be a warning
	_voice.max_db = 0
	_voice.process_mode = PROCESS_MODE_PAUSABLE
	_voice.stream = load(THUD)
	add_child(_voice)


func use_track(track: Track, lane_count: int) -> void:
	lanes = lane_count
	var at := track.pose(place_on(track)).origin
	_middle = at.x
	_lift = at.y - (RoofLayout.TOP - RoofLayout.PITCH * absf(at.z))


## How far round the track the ball crosses it.
static func place_on(track: Track) -> float:
	var best := 0
	for i in track.pos.size():
		if Vector2(track.pos[i].x, track.pos[i].z).distance_to(CROSSES) < Vector2(track.pos[best].x, track.pos[best].z).distance_to(CROSSES):
			best = i
	return track.length * best / track.pos.size()


# --- where it is ---

static func crossing_time() -> float:
	return FALL + ROLL + SETTLE


func _begun(clock: float) -> int:
	return crossings.filter(func(began: float) -> bool: return began <= clock).size()


## How long ago it last set off. Before the first time, less than nothing.
func _since(clock: float) -> float:
	return clock - crossings[_begun(clock) - 1] if _begun(clock) else -INF


## Where its middle is, this long after it set off, and how it has rolled.
func _ball_at(since: float) -> Transform3D:
	var rolled := since - FALL
	var at := Vector2(LANDS.x + SPEED * rolled, lerpf(LANDS.y, GUTTER_Z, pow(clampf(rolled / ROLL, 0, 1), 2)))
	if rolled > ROLL:   # along the gutter, slower and slower
		var along := minf(rolled - ROLL, SETTLE)
		at.x = LANDS.x + SPEED * (ROLL + along - along * along / (2 * SETTLE))
	# Dropping in from the sky, two bounces, and one more as it drops into the gutter
	var up := 16 * (1 - pow(clampf(since / FALL, 0, 1), 2)) + _bounce(rolled, 0.7, 1.6) + _bounce(rolled - 0.7, 0.4, 0.45) + _bounce(rolled - ROLL, 0.4, 0.5)
	var gone := at - LANDS if rolled > 0 else Vector2.ZERO
	var spin := Basis.IDENTITY
	if gone.length() > 0.001:
		spin = Basis(Vector3.UP.cross(Vector3(gone.x, 0, gone.y)).normalized(), gone.length() / BALL)
	return Transform3D(spin, Vector3(at.x, _height(at) + up, at.y))


static func _bounce(since: float, long: float, high: float) -> float:
	var u := clampf(since / long, 0, 1)
	return 4 * high * u * (1 - u)


## How high its middle is as it rolls here: on the slates, in the gutter, or bumping over the track and its rails.
func _height(at: Vector2) -> float:
	var slates := RoofLayout.TOP - RoofLayout.PITCH * absf(at.y)
	var high := maxf(slates + BALL * STEEP, RoofLayout.GUTTER + BALL)
	var off := at.x - _middle
	if absf(off) < Track.half_width(lanes):
		high = maxf(high, slates + _lift + BALL * STEEP)
	for rail in lanes + 1:
		var across := absf(off - (rail - lanes / 2.0) * (Track.LANE + Track.RAIL))
		if across < BALL:
			high = maxf(high, slates + _lift + Track.RAIL_H + sqrt(BALL * BALL - across * across) * STEEP)
	return high


## Is the ball on its way across? A careful driver slows down for that.
func in_the_way(clock: float) -> bool:
	var since := _since(clock)
	return since > FALL and since < FALL + CLEAR


## Call on the PC that decides, every tick of a race. The ball sets off when that car is some four seconds away, so it's
## likely to be on the track as the car arrives. `plan` comes from think_ahead().
func decide(clock: float, plan: Array, racers: Array[Racer]) -> void:
	for lap: Array in plan:
		var gone: float = racers[int(lap[1]) % racers.size()].rules.dist - lap[0]
		if gone > 0 and gone < 6 and (crossings.is_empty() or clock > crossings[-1] + crossing_time()):
			crossings.append(clock)


## Once, in one of the laps. Gives how far a car has gone by then, and which car.
static func think_ahead(track: Track, laps: int) -> Array:
	return [[place_on(track) + (randi() % laps) * track.length - randf_range(55, 80), randi() % 4]]


## Is a car here about to run into the ball?
func trips(clock: float, car: Transform3D) -> bool:
	var since := _since(clock)
	if since < FALL or since > FALL + ROLL:
		return false
	var from_car := car.affine_inverse() * _ball_at(since).origin
	return absf(from_car.x) < ToyCar.SIZE.x / 2 + BALL * 0.75 and absf(from_car.z) < ToyCar.LENGTH / 2 + BALL * 0.75 and absf(from_car.y) < 2


# --- how it looks ---

## Put the ball where it is at this moment of the race. It doesn't care about the cars.
func show_at(clock: float, _watching: Vector3, _delta := INF) -> void:
	var since := _since(clock)
	var thuds := _begun(clock) - (0 if since >= FALL else 1)
	if thuds > _heard and since < FALL + 0.8:   # the other PC may hear of it a little late
		_voice.play()
	_heard = maxi(thuds, 0)
	_move(since)


func _move(since: float) -> void:
	if early:
		since = FALL
	var here := since >= 0
	var ball := _ball_at(since) if here else Transform3D(Basis.IDENTITY, Vector3.DOWN * 1000)
	position = ball.origin   # where the sound comes from, and what a camera keeps clear of
	if is_inside_tree():
		for thing: Node3D in get_tree().get_nodes_in_group("moves"):
			var came := here and not thing.visible
			thing.visible = here
			thing.transform = ball * (thing.get_meta("still") as Transform3D)
			if came:
				thing.reset_physics_interpolation()   # or it would be drawn on its way from where it was last
