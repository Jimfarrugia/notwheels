class_name Race
extends RefCounted
## A race between cars, or one car against the clock, with nothing drawn: countdown, laps, pauses, winner, rematch.

enum Stage { READY, COUNTDOWN, RACING, FINISHED }

const COUNTDOWN := 3.0
const START := 3.0         # where the cars line up: on the first straight, past the banking of the last bend
const LINE := 3.9          # where a car is when its nose reaches the finish line

var cars: Array[RaceCar] = []
var laps := 3
var reported := []         # the cars driven on other PCs, which time their own laps
var out := []              # cars whose player left for good. It doesn't count if they had already finished
var stage := Stage.READY
var clock := 0.0           # seconds left in the countdown, or since the start or finish
var hold := 0.0            # seconds until a paused race carries on
var winner := -1
var crossings := []        # for each car, the time it crossed the line at the end of each lap


func _init(racing: Array[RaceCar], lap_count := 3) -> void:
	cars = racing
	laps = lap_count
	crossings = cars.map(func(_car: RaceCar) -> Array: return [])


## Line everyone up and count down. Also starts a rematch.
func start() -> void:
	for car in cars:
		car.put_at(START)
	stage = Stage.COUNTDOWN
	clock = COUNTDOWN
	hold = 0
	winner = -1
	out = []
	crossings = cars.map(func(_car: RaceCar) -> Array: return [])


## Call on every tick of a pause. Another countdown runs before the race carries on.
func pause() -> void:
	if stage == Stage.COUNTDOWN:
		clock = COUNTDOWN
	else:
		hold = COUNTDOWN


## Call once per physics tick, after moving the cars.
func step(delta: float) -> void:
	match stage:
		Stage.COUNTDOWN:
			clock -= delta
			if clock <= 0:
				stage = Stage.RACING
				clock = 0
		Stage.RACING:
			clock += delta
			for i in cars.size():
				if i not in reported and not finished(i) and laps_done(i) > crossings[i].size():
					var past := cars[i].dist - LINE - laps_done(i) * cars[i].track.length
					crossings[i].append(clock - past / cars[i].speed)   # to better than a tick
			var home := range(cars.size()).filter(finished)
			for i: int in home:   # a better time can still arrive from the other PC a moment later
				if winner < 0 or total_time(i) < total_time(winner):
					winner = i
			if range(cars.size()).all(func(i: int) -> bool: return finished(i) or i in out):
				stage = Stage.FINISHED
				clock = 0
		Stage.FINISHED:
			clock += delta


func can_drive(car: int) -> bool:
	return stage == Stage.RACING and not finished(car)


func finished(car: int) -> bool:
	return crossings[car].size() == laps


func laps_done(car: int) -> int:
	return floori((cars[car].dist - LINE) / cars[car].track.length)


func lap_time(car: int, lap: int) -> float:
	return crossings[car][lap] - (crossings[car][lap - 1] if lap > 0 else 0.0)


func total_time(car: int) -> float:
	return crossings[car][laps - 1]


## 1 for the leader. Cars that are home keep the order they finished in, however far they coast. Those that left come last.
func place(car: int) -> int:
	return 1 + range(cars.size()).filter(func(other: int) -> bool: return _ahead(other, car)).size()


func _ahead(a: int, b: int) -> bool:
	if finished(a) and finished(b):
		return total_time(a) < total_time(b) or (total_time(a) == total_time(b) and a < b)   # like the winner
	if finished(a) or finished(b):
		return finished(a)
	if (a in out) != (b in out):
		return b in out
	return cars[a].dist > cars[b].dist
