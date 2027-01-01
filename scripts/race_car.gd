class_name RaceCar
extends RefCounted
## The racing rules for one car, with nothing drawn, so a host can run one per player.
## 1 unit = 10 cm, times in seconds.

enum State { DRIVING, FLYING, WRECKED, JUMPING }   # JUMPING is over a gap and sure to land, FLYING is off the track
enum Ability { BOOST, STICKY, OIL }   # in the order of Menu.ABILITIES, and of the keys 1 to 3

const GRAVITY := 40.0      # under half of real, or a fall is over before anyone sees it
const TOP_SPEED := 24.0
const ENGINE := 34.0       # push from a standstill, fading to nothing at top speed
const FRICTION := 2.0      # slowing when coasting...
const DRAG := 0.6          # ...plus this much for each unit of speed
const BACK := 12.0         # a stalled car with a hill or a loop behind it is drawn back over it this fast, until there's room for a run-up
const HOLD := 12.0         # a stopped car stays put on slopes that pull less than this. Only the loop is steeper
const GRIP := 40.0         # sideways push the wheels and rails can take
const TIP_RATE := 6.0      # how fast an overloaded car tips over
const RETURN_AFTER := 2.0
const LASTS := [2.0, 5.0, 4.0]   # seconds each ability works for. Oil: from when a car runs over it
const BOOST_SPEED := 34.0  # top speed with the rocket on...
const ROCKET := 70.0       # ...and its push from a standstill, instead of the engine's
const BOOST_GRIP := 2.0    # times the usual grip meanwhile, so bends feel as they do at top speed. Without it, almost any use ended in a crash
const SWERVE := 3.0        # at most how many degrees to either side a ridge throws a car. More, and hardly any land back on the track
const UPRIGHT := 25.0      # degrees a car may be tilted and still land on its wheels...
const STRAIGHT := 20.0     # ...or be turned away from the way its lane goes...
const ASIDE := 0.12        # ...or how far from the middle of its lane: a wheel may be up on the rail
const OILY := 0.35         # share of the usual slowing left when coasting on oily tyres
const SHORT := 0.85        # share of its speed left to a car too slow for a gap. With all of it, one that only just misses would slide on across the other side
const SUDS_LAST := 2.0     # seconds the washer's suds make it slip for after it ran through them: round the next bend, but not into the barrel
const WEB_SPEED := 8.0     # a car caught in the spider's web is dragged down to this...
const WEB_PULL := 4.0      # ...by this share of what it has too much, each second...
const WEB_LASTS := 2.0     # ...for this long after it ran in

var track: Track
var model := 0             # which of ToyCar.PAINTS it wears
var offset: float
var state := State.DRIVING
var dist := 0.0
var speed := 0.0           # below zero when rolling back out of a stall
var strain := 0.0          # sideways load as a share of grip. Positive when turning right
var tip := 0.0             # 0 is on its wheels, 1 is over the rail
var fell := false          # left the track by dropping out of a loop or into a gap, not by tipping over
var flew := false          # left the track by going too fast over a ridge
var over := 0.0            # the place on the track that a flying car is nearest to
var wait := 0.0
var crashes := 0           # in this race
var boosted := false       # which abilities are at work on it. Race sets these
var sticky := false
var oily := false
var webbed := false        # threads of web hang from it
var sudsy := false         # it slips on suds. Then it's oily too, as they work the same


func _init(on: Track, lane_offset: float) -> void:
	track = on
	offset = lane_offset


## Standing on the track, ready to go.
func put_at(where: float) -> void:
	dist = where
	state = State.DRIVING
	speed = 0
	strain = 0
	tip = 0
	fell = false
	flew = false


func step(delta: float, gas: bool) -> void:
	match state:
		State.DRIVING:
			_drive(delta, gas)
		State.JUMPING:
			_jump(delta)
		State.WRECKED:
			wait -= delta
			if wait <= 0:
				return_to_track()


func _drive(delta: float, gas: bool) -> void:
	var at := track.pose(dist)
	var pull := GRAVITY * at.basis.z.y
	speed += pull * delta
	if gas and boosted and not webbed:   # a rocket doesn't need the wheels to grip. In the web it pushes no harder than the engine
		speed += ROCKET * (1 - speed / BOOST_SPEED) * delta
	elif gas:
		# Wheels only push as hard as the car presses on the track, so a slow car can't climb a wall: it stalls and rolls back.
		# After a boost it's above top speed, and the engine slows it down gently.
		speed += clampf(_load().dot(at.basis.y), 0, ENGINE * (1 - speed / TOP_SPEED)) * delta
	elif speed < 0 and pull > 1 and not _can_start_at(dist):
		speed = minf(speed, -BACK)
	elif speed >= 0 or speed < -5 or _can_start_at(dist):   # after a stall, keep rolling back until there's room for a run-up
		speed = move_toward(speed, 0, (FRICTION + DRAG * absf(speed)) * (OILY if oily else 1.0) * delta)
		if absf(speed) < 0.3 and absf(pull) < HOLD and not (track.gaps and pull < -1 and not _can_start_at(dist)):   # on a ramp it rolls back until it has a run-up
			speed = 0
	if webbed and speed > WEB_SPEED:   # so it can never get stuck
		speed -= (speed - WEB_SPEED) * WEB_PULL * delta
	dist += speed * delta
	var gap := track.gap_at(dist)
	if gap:
		_reach(gap)
		return

	at = track.pose(dist)
	var load := _load()
	strain = load.dot(at.basis.x) / (GRIP * (BOOST_GRIP if boosted else 1.0))
	if sticky:
		tip = 0
		return
	tip = clampf(tip + ((absf(strain) - 1) * TIP_RATE if absf(strain) > 1 else -3.0) * delta, 0, 1)
	# Only a car near the very top of a loop can drop. One that stalls lower down rolls back, and small humps never throw it.
	fell = at.basis.y.y < -0.85 and load.dot(at.basis.y) <= 0
	flew = absf(speed) > track.take_off_speed(dist)
	if fell or flew or tip >= 1:
		_leave()


## At a gap. Backwards it stops at the edge, or a car that stalls further on would roll into it.
func _reach(gap: Track.Gap) -> void:
	strain = 0
	tip = 0
	if speed < 0:
		dist += gap.to + ToyCar.LENGTH / 2 - fposmod(dist, track.length)
		speed = 0
	elif speed < gap.slowest:
		fell = true
		speed *= SHORT
		_leave()
	else:
		state = State.JUMPING
		speed *= gap.edge.basis.y.y / track.pose(dist).basis.y.y


## In the air it keeps its speed over the ground, whatever is pressed. Track.flight() knows how high it is from that alone.
func _jump(delta: float) -> void:
	var ahead := speed * track.pose(dist).basis.y.y
	dist += speed * delta
	speed = ahead / track.pose(dist).basis.y.y
	if track.flight(dist, speed).x <= 0 and not track.gap_at(dist):
		state = State.DRIVING


func _leave() -> void:
	state = State.FLYING
	over = dist


## What the track has to push against: the car's weight, plus the force of following the curve.
func _load() -> Vector3:
	return track.bend_at(dist) * speed * speed + Vector3.UP * GRAVITY


## Speed and direction as the car leaves the track.
func launch() -> Vector3:
	var at := track.pose(dist)
	if fell:
		return -at.basis.z * speed + (at.basis.y if at.basis.y.y < 0 else Vector3.ZERO)   # out of a loop, away from the track
	if flew:
		var kick := track.ridge_at(dist).kick
		return -at.basis.z.rotated(Vector3.UP, deg_to_rad(randf_range(-SWERVE, SWERVE))) * speed + Vector3.UP * randf_range(kick.x, kick.y) * speed
	return -at.basis.z * speed - at.basis.x * signf(strain) * 2.5 + Vector3.UP * (4 + speed * 0.25)


## Something is in the way on the track. A crawling or sticky car stops at it, a faster one is thrown off. True if it was.
func trip() -> bool:
	if absf(speed) < 4 or sticky:
		speed = 0
		return false
	speed *= 0.45
	strain = 1 if randf() < 0.5 else -1
	_leave()
	return true


## Call on each tick of a flight. If the car is about to come down cleanly on its lane, it drives on. True if it does.
func touch_down(at: Transform3D, velocity: Vector3, spin: Vector3, delta: float) -> bool:
	if track.ridges.is_empty():
		return false
	for i in 3:
		var near := track.pose(over)
		over += (at.origin - near.origin).dot(-near.basis.z)
	var lane := track.pose(over, offset)
	var here := lane.affine_inverse() * at
	var turned := absf(atan2(here.basis.z.x, here.basis.z.z))
	if velocity.dot(lane.basis.y) >= 0 or absf(here.origin.x) > ASIDE or here.basis.y.y < cos(deg_to_rad(UPRIGHT)) or turned > deg_to_rad(STRAIGHT):
		return false
	var lowest := INF
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.5]:
			var corner := at.basis * (ToyCar.SIZE * Vector3(x, 0, z))
			lowest = minf(lowest, (lane.affine_inverse() * (at.origin + corner + (velocity + spin.cross(corner)) * delta)).y)
	if lowest > 0.02 or here.origin.y < -0.1:
		return false
	put_at(over)
	speed = velocity.dot(-lane.basis.z)
	return true


## Call when a flying car hits the floor.
func land() -> void:
	state = State.WRECKED
	wait = RETURN_AFTER
	crashes += 1


## Back where it came off, or far enough before a loop or a gap to clear it.
func return_to_track() -> void:
	while not _can_start_at(dist):
		dist -= 1.0
	put_at(dist)


func _can_start_at(s: float) -> bool:
	if track.pose(s).basis.y.y < 0.9 or track.gap_at(s):
		return false
	var ghost := RaceCar.new(track, offset)
	ghost.dist = s
	while ghost.state in [State.DRIVING, State.JUMPING] and ghost.speed >= 0 and ghost.dist < s + 30:
		ghost.step(1.0 / 60, true)
	return not ghost.fell and ghost.speed >= 0
