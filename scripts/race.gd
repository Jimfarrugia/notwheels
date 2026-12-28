class_name Race
extends RefCounted
## A race between cars, or one car against the clock, with nothing drawn: countdown, laps, pauses, winner, rematch.

enum Stage { READY, COUNTDOWN, RACING, FINISHED }

const COUNTDOWN := 3.0
const START := 3.0         # where the cars line up: on the first straight, past the banking of the last bend
const PATCH := 1.4         # length of a patch of oil on the track
const SPOT := 3            # places in `marks`, after the three abilities
const SLIP := 4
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
var marks := []            # for each car: the clock when it used each ability, how far round the track it left its oil,
						   # and the clock when it last ran over each car's oil. INF for whatever hasn't happened


func _init(racing: Array[RaceCar], lap_count := 3) -> void:
	cars = racing
	laps = lap_count
	crossings = cars.map(func(_car: RaceCar) -> Array: return [])
	_clear_abilities()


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
	_clear_abilities()


func _clear_abilities() -> void:
	marks = cars.map(func(_car: RaceCar) -> Array:
		var none := []
		none.resize(SLIP + cars.size())
		none.fill(INF)
		return none)
	apply_abilities(0)


## Use an ability, once a race and only while driving. False if it can't be used now.
func use(car: int, ability: RaceCar.Ability) -> bool:
	if not can_drive(car) or cars[car].state != RaceCar.State.DRIVING or marks[car][ability] != INF:
		return false
	marks[car][ability] = clock
	if ability == RaceCar.Ability.OIL:
		marks[car][SPOT] = fposmod(cars[car].dist, cars[car].track.length)
	return true


## Put into effect whatever is at work at this moment of the race, or of its replay.
func apply_abilities(now: float) -> void:
	for i in cars.size():
		cars[i].boosted = left_of(marks[i][RaceCar.Ability.BOOST], RaceCar.Ability.BOOST, now) > 0
		cars[i].sticky = left_of(marks[i][RaceCar.Ability.STICKY], RaceCar.Ability.STICKY, now) > 0
		cars[i].oily = marks[i].slice(SLIP).any(func(since: float) -> bool: return left_of(since, RaceCar.Ability.OIL, now) > 0)


## How much of an ability that began at `since` is left, from 1 down to 0. 0 before it begins too.
static func left_of(since: float, ability: RaceCar.Ability, now: float) -> float:
	return 0.0 if now < since else maxf(0, 1 - (now - since) / RaceCar.LASTS[ability])


## Is one car's oil lying in another's lane? It stays for the rest of the race.
func oil_lies(from: int, lane: int, now: float) -> bool:
	return from != lane and now >= marks[from][RaceCar.Ability.OIL]


## Each PC decides for the cars it drives whether they are running over any oil. Each time, it works for its full time again.
func _look_for_oil() -> void:
	for lane in cars.size():
		if lane in reported or finished(lane) or cars[lane].state != RaceCar.State.DRIVING:
			continue
		for from in cars.size():
			if oil_lies(from, lane, clock) and fposmod(cars[lane].dist - marks[from][SPOT] + PATCH / 2, cars[lane].track.length) < PATCH:
				marks[lane][SLIP + from] = clock


## Take in what another PC knows. Nothing that has happened is ever undone, so INF gives way to a time. Of oil, the last time counts.
func learn(theirs: PackedFloat64Array) -> void:
	var row := SLIP + cars.size()
	for i in cars.size():
		for j in row:
			var told := theirs[i * row + j]
			if marks[i][j] == INF or (told != INF and (told > marks[i][j] if j >= SLIP else told < marks[i][j])):
				marks[i][j] = told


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
			_look_for_oil()
			for i in cars.size():
				if i not in reported and not finished(i) and laps_done(i) > crossings[i].size():
					var past := cars[i].dist - LINE - laps_done(i) * cars[i].track.length
					crossings[i].append(clock - past / cars[i].speed)   # to better than a tick
			var home := range(cars.size()).filter(finished)
			for i: int in home:   # a better time can still arrive from the other PC a moment later
				if winner < 0 or _ahead(i, winner):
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
