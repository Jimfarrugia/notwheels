class_name Race
extends RefCounted
## A race between cars, or one car against the clock, with nothing drawn: countdown, laps, pauses, winner, rematch.

enum Stage { READY, COUNTDOWN, RACING, FINISHED }

const COUNTDOWN := 3.0
const START := 3.0         # where the cars line up: on the first straight, past the banking of the last bend
const PATCH := 1.4         # length of a patch of oil on the track
const AGAIN := 30.0        # seconds from using an ability until it can be used again
const LINE := 3.9          # where a car is when its nose reaches the finish line

var cars: Array[RaceCar] = []
var laps := 3              # 0 is a Free Ride: it never ends, and keeps nothing for results or a replay
var reported := []         # the cars driven on other PCs, which time their own laps
var out := []              # cars whose player left for good. It doesn't count if they had already finished
var stage := Stage.READY
var clock := 0.0           # seconds left in the countdown, or since the start or finish
var hold := 0.0            # seconds until a paused race carries on
var winner := -1
var crossings := []        # for each car, the time it crossed the line at the end of each lap
var uses := PackedVector4Array()       # every use of an ability: the car, which one, the clock then, and how far round the track the car was
var slips := PackedFloat64Array()      # for each car, the clock when it last ran over oil. -INF if it hasn't
var webs := PackedFloat64Array()       # the same for the spider's web. Not sent: each PC sees where every car is, and only its own driver's PC slows it
var suds := PackedFloat64Array()       # the same for the washer's suds


func _init(racing: Array[RaceCar], lap_count := 3) -> void:
	cars = racing
	laps = lap_count
	crossings = cars.map(func(_car: RaceCar) -> Array: return [])
	_clear_abilities()


## Line everyone up and count down. Also starts a rematch.
func start() -> void:
	for car in cars:
		car.put_at(START)
		car.crashes = 0
	stage = Stage.COUNTDOWN
	clock = COUNTDOWN
	hold = 0
	winner = -1
	out = []
	crossings = cars.map(func(_car: RaceCar) -> Array: return [])
	_clear_abilities()


func _clear_abilities() -> void:
	uses.clear()
	slips.resize(cars.size())
	slips.fill(-INF)
	webs.resize(cars.size())
	webs.fill(-INF)
	suds.resize(cars.size())
	suds.fill(-INF)
	apply_abilities(0)


## Use an ability, only while driving and once it's charged. False if it can't be used now.
func use(car: int, ability: RaceCar.Ability) -> bool:
	if not can_drive(car) or cars[car].state != RaceCar.State.DRIVING or charge(car, ability) < 1:
		return false
	if ability == RaceCar.Ability.OIL and not cars[car].track.is_whole(cars[car].dist, PATCH / 2):   # it would hang over a gap
		return false
	if not laps:   # with no replay, only the last use of each matters
		for i in range(uses.size() - 1, -1, -1):
			if uses[i].x == car and uses[i].y == ability:
				uses.remove_at(i)
	uses.append(Vector4(car, ability, clock, fposmod(cars[car].dist, cars[car].track.length)))
	apply_abilities(clock)   # now, not after the car has moved again
	return true


## The clock when a car last used an ability. -INF if it hasn't.
func last_use(car: int, ability: RaceCar.Ability) -> float:
	var last := -INF
	for each in uses:
		if each.x == car and each.y == ability:
			last = maxf(last, each.z)
	return last


## How far an ability has come since it was used, from 0 up to 1 when it can be used again.
func charge(car: int, ability: RaceCar.Ability) -> float:
	return clampf((clock - last_use(car, ability)) / AGAIN, 0, 1)


## Put into effect whatever is at work at this moment of the race, or of its replay.
func apply_abilities(now: float) -> void:
	for i in cars.size():
		cars[i].boosted = false
		cars[i].sticky = false
		cars[i].sudsy = now >= suds[i] and now < suds[i] + RaceCar.SUDS_LAST
		cars[i].oily = cars[i].sudsy or left_of(slips[i], RaceCar.Ability.OIL, now) > 0
		cars[i].webbed = now >= webs[i] and now < webs[i] + RaceCar.WEB_LASTS
	for each in uses:   # all of them, for the replay
		if left_of(each.z, int(each.y), now) > 0:
			match int(each.y):
				RaceCar.Ability.BOOST:
					cars[int(each.x)].boosted = true
				RaceCar.Ability.STICKY:
					cars[int(each.x)].sticky = true


## How much of an ability that began at `since` is left, from 1 down to 0. 0 before it begins too.
static func left_of(since: float, ability: RaceCar.Ability, now: float) -> float:
	return 0.0 if now < since else maxf(0, 1 - (now - since) / RaceCar.LASTS[ability])


## The oil on the track at this moment of the race or its replay, as places in `uses`. It's in every lane but its owner's, and stays
## until that player leaves some elsewhere.
func oil(now: float) -> Array:
	var newest := {}   # by car
	for i in uses.size():
		var each := uses[i]
		if each.y == RaceCar.Ability.OIL and now >= each.z and (not newest.has(each.x) or each.z > uses[newest[each.x]].z):
			newest[each.x] = i
	return newest.values()


## Each PC decides for the cars it drives whether they are running over any oil. Each time, it works for its full time again.
func _look_for_oil() -> void:
	var patches := oil(clock).map(func(i: int) -> Vector4: return uses[i])
	for lane in cars.size():
		if lane in reported or finished(lane) or cars[lane].state != RaceCar.State.DRIVING:
			continue
		for each: Vector4 in patches:
			if each.x != lane and fposmod(cars[lane].dist - each.w + PATCH / 2, cars[lane].track.length) < PATCH:
				slips[lane] = clock


## This car is running into the web. A rocket doesn't help.
func catch(car: int) -> void:
	if not finished(car) and cars[car].state == RaceCar.State.DRIVING:
		webs[car] = clock


## This car is running through suds.
func lather(car: int) -> void:
	if not finished(car) and cars[car].state == RaceCar.State.DRIVING:
		suds[car] = clock


## Take in what another PC knows. Nothing that has happened is ever undone, so any use that's new here is added.
func learn(their_uses: PackedVector4Array, their_slips: PackedFloat64Array) -> void:
	for each in their_uses:
		if each not in uses:
			uses.append(each)
	for i in cars.size():
		slips[i] = maxf(slips[i], their_slips[i])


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
				if laps and i not in reported and not finished(i) and laps_done(i) > crossings[i].size():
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
	return laps > 0 and crossings[car].size() == laps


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
