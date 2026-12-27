class_name Race
extends RefCounted
## A race between cars, with nothing drawn, so a host can run it: countdown, laps, winner, rematch.

enum Stage { READY, COUNTDOWN, RACING, FINISHED }

const LAPS := 3            # will become the players' choice
const COUNTDOWN := 3.0
const START := 3.0         # where the cars line up: on the first straight, past the banking of the last bend
const LINE := 3.9          # where a car is when its nose reaches the finish line

var cars: Array[RaceCar] = []
var stage := Stage.READY
var clock := 0.0           # seconds left in the countdown, or since the start or finish
var winner := -1


func _init(racing: Array[RaceCar]) -> void:
	cars = racing


## Line everyone up and count down. Also starts a rematch.
func start() -> void:
	for car in cars:
		car.put_at(START)
	stage = Stage.COUNTDOWN
	clock = COUNTDOWN
	winner = -1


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
				# Both over the line in the same tick: the one further past it was first.
				if laps_done(i) >= LAPS and (winner < 0 or cars[i].dist > cars[winner].dist):
					winner = i
			if winner >= 0:
				stage = Stage.FINISHED
				clock = 0
		Stage.FINISHED:
			clock += delta


func can_drive() -> bool:
	return stage == Stage.RACING


func laps_done(car: int) -> int:
	return floori((cars[car].dist - LINE) / cars[car].track.length)


## 1 for the leader.
func place(car: int) -> int:
	return 1 + cars.filter(func(other: RaceCar) -> bool: return other.dist > cars[car].dist).size()
