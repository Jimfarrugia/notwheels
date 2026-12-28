class_name RaceCar
extends RefCounted
## The racing rules for one car, with nothing drawn, so a host can run one per player.
## 1 unit = 10 cm, times in seconds.

enum State { DRIVING, FLYING, WRECKED }
enum Ability { BOOST, STICKY, OIL }   # in the order of Menu.ABILITIES, and of the keys 1 to 3

const GRAVITY := 40.0      # under half of real, or a fall is over before anyone sees it
const TOP_SPEED := 24.0
const ENGINE := 34.0       # push from a standstill, fading to nothing at top speed
const FRICTION := 2.0      # slowing when coasting...
const DRAG := 0.6          # ...plus this much for each unit of speed
const HOLD := 12.0         # a stopped car stays put on slopes that pull less than this. Only the loop is steeper
const GRIP := 40.0         # sideways push the wheels and rails can take
const TIP_RATE := 6.0      # how fast an overloaded car tips over
const RETURN_AFTER := 2.0
const LASTS := [2.0, 5.0, 4.0]   # seconds each ability works for. Oil: from when a car runs over it
const BOOST_SPEED := 34.0  # top speed with the rocket on...
const ROCKET := 70.0       # ...and its push from a standstill, instead of the engine's
const BOOST_GRIP := 2.0    # times the usual grip meanwhile, so bends feel as they do at top speed. Without it, almost any use ended in a crash
const OILY := 0.35         # share of the usual slowing left when coasting on oily tyres

var track: Track
var model := 0             # which of ToyCar.PAINTS it wears
var offset: float
var state := State.DRIVING
var dist := 0.0
var speed := 0.0           # below zero when rolling back out of a stall
var strain := 0.0          # sideways load as a share of grip. Positive when turning right
var tip := 0.0             # 0 is on its wheels, 1 is over the rail
var fell := false          # left the track by dropping out of a loop, not by tipping over
var wait := 0.0
var boosted := false       # which abilities are at work on it. Race sets these
var sticky := false
var oily := false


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


func step(delta: float, gas: bool) -> void:
	match state:
		State.DRIVING:
			_drive(delta, gas)
		State.WRECKED:
			wait -= delta
			if wait <= 0:
				return_to_track()


func _drive(delta: float, gas: bool) -> void:
	var at := track.pose(dist)
	var pull := GRAVITY * at.basis.z.y
	speed += pull * delta
	if gas and boosted:   # a rocket doesn't need the wheels to grip
		speed += ROCKET * (1 - speed / BOOST_SPEED) * delta
	elif gas:
		# Wheels only push as hard as the car presses on the track, so a slow car can't climb a wall: it stalls and rolls back.
		# After a boost it's above top speed, and the engine slows it down gently.
		speed += clampf(_load().dot(at.basis.y), 0, ENGINE * (1 - speed / TOP_SPEED)) * delta
	elif speed >= 0 or speed < -5 or _can_start_at(dist):   # after a stall, keep rolling back until there's room for a run-up
		speed = move_toward(speed, 0, (FRICTION + DRAG * absf(speed)) * (OILY if oily else 1.0) * delta)
		if absf(speed) < 0.3 and absf(pull) < HOLD:
			speed = 0
	dist += speed * delta

	at = track.pose(dist)
	var load := _load()
	strain = load.dot(at.basis.x) / (GRIP * (BOOST_GRIP if boosted else 1.0))
	if sticky:
		tip = 0
		return
	tip = clampf(tip + ((absf(strain) - 1) * TIP_RATE if absf(strain) > 1 else -3.0) * delta, 0, 1)
	# Only a car near the very top of a loop can drop. One that stalls lower down rolls back, and small humps never throw it.
	fell = at.basis.y.y < -0.85 and load.dot(at.basis.y) <= 0
	if fell or tip >= 1:
		state = State.FLYING


## What the track has to push against: the car's weight, plus the force of following the curve.
func _load() -> Vector3:
	return track.bend_at(dist) * speed * speed + Vector3.UP * GRAVITY


## Speed and direction as the car leaves the track.
func launch() -> Vector3:
	var at := track.pose(dist)
	if fell:
		return -at.basis.z * speed + at.basis.y
	return -at.basis.z * speed - at.basis.x * signf(strain) * 2.5 + Vector3.UP * (4 + speed * 0.25)


## Something is in the way on the track. A crawling or sticky car stops at it, a faster one is thrown off. True if it was.
func trip() -> bool:
	if absf(speed) < 4 or sticky:
		speed = 0
		return false
	speed *= 0.45
	strain = 1 if randf() < 0.5 else -1
	state = State.FLYING
	return true


## Call when a flying car hits the floor.
func land() -> void:
	state = State.WRECKED
	wait = RETURN_AFTER


## Back where it came off, or far enough before a loop to get round it.
func return_to_track() -> void:
	while not _can_start_at(dist):
		dist -= 1.0
	put_at(dist)


func _can_start_at(s: float) -> bool:
	if track.pose(s).basis.y.y < 0.9:
		return false
	var ghost := RaceCar.new(track, offset)
	ghost.dist = s
	while ghost.state == State.DRIVING and ghost.speed >= 0 and ghost.dist < s + 30:
		ghost.step(1.0 / 60, true)
	return not ghost.fell and ghost.speed >= 0
