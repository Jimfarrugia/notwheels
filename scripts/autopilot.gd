class_name Autopilot
extends RefCounted
## The bot: a careful driver. Also for tests and speed measurements.

## How hard it pushes on each Bot Difficulty: the share of the grip it uses in bends. On Easy it also crashes once or twice.
## Hard loses by a second or two to a careful player who doesn't crash, and beats one who does: see tools/test_bot.gd.
const CARE := {"Easy": 0.5, "Normal": 0.5, "Hard": 0.6}
const LOOK := 2.0    # seconds before Sticky Tyres stop working that it begins to think about slowing down
const LET_GO := 0.2  # seconds between the moments it looks at when it thinks ahead
const CRAWL := 11.0  # it never slows down further than this for oil
const SPARE := 1.05  # how much faster than it has to be it wants to reach the edge of a gap
const PUSH := 8.0    # what the engine surely gives it on the way into a loop
const RISK := 1.3    # how much more of the grip it dares to use with its rocket on...
const OIL_RISK := 1.1   # ...and on oil
const SOON := 40.0   # on Easy, it only goes too fast where that throws it off within this distance
const TRY_EVERY := 6     # how far apart the places are where it tries out its abilities before a race
const TRY_FOR := 150.0     # how far it drives each time at most, to see what it gained...
const RUN_UP := 50.0       # ...and how long before oil it starts. It also looks this far ahead for oil in a race

## The same once the player has abilities. Then Hard has them too, and only a player who uses them well should beat it. Together
## with "Hard" above, this is what makes it harder or easier.
const ARMED := 0.65

var limit := PackedFloat32Array()   # fastest safe speed at each track sample
var blunders := []                  # how far along a race it will hold space until it crashes
var plan := {}                      # on Hard, each ability it has still to use, and how far along the race
var care: float
var _fast := PackedFloat32Array()   # the same as limit, for a car that a rocket has taken past top speed. Empty unless it's on Hard
var _rocket := PackedFloat32Array() # and for one with the rocket on, which grips better
var _edge := PackedFloat32Array()   # and for one on oily tyres
var _least := PackedFloat32Array()  # below this it has to hold space, or it drops out of the loop or into the gap ahead
var _left := [0.0, 0.0, 0.0]        # seconds that its rocket, its Sticky Tyres and the oil on its tyres still work for
var _puddles := {}                  # how far round the track there's oil in its lane, and how fast to go there


func _init(track: Track, grip := 0.9) -> void:
	care = grip
	limit = _limits(track, RaceCar.TOP_SPEED)


## `grips`: how well it grips, against the usual.
func _limits(track: Track, top: float, grips := 1.0) -> PackedFloat32Array:
	var limits := PackedFloat32Array()
	var n := track.pos.size()
	for i in n:
		var right := track.fwd[i].cross(track.up[i])
		var side := track.bend[i].dot(right)
		var hold := care * grips * RaceCar.GRIP - signf(side) * RaceCar.GRAVITY * right.y
		limits.append(top if absf(side) < 0.001 else minf(top, sqrt(hold / absf(side))))
		limits[i] = minf(limits[i], sqrt(care) * track.take_off_speed(track.length * i / n))
	for lap in 2:   # leave room to coast down before each bend
		for i in range(n - 1, -1, -1):
			var next := limits[(i + 1) % n]
			var slowing := RaceCar.FRICTION + RaceCar.DRAG * next + RaceCar.GRAVITY * track.fwd[i].y
			if track.flight(track.length * i / n, next).x > 0:   # letting go doesn't slow it in the air
				slowing = 0
			limits[i] = minf(limits[i], sqrt(maxf(0, next * next + 2 * slowing * Track.STEP)))
	var least := _for_gaps(track)
	for i in n if track.gaps else 0:
		limits[i] = maxf(limits[i], least[i])
	return limits


## The slowest a car can be at each track sample and still clear the gap ahead by holding space from there on. 0 where it can even stop.
func _for_gaps(track: Track) -> PackedFloat32Array:
	var least := PackedFloat32Array()
	var n := track.pos.size()
	least.resize(n)
	for gap in track.gaps:
		var speed := gap.slowest * SPARE
		for i in range(int(gap.from / track.length * n), 0, -1):
			least[i] = speed
			var press := track.up[i].y * RaceCar.GRAVITY + track.bend[i].dot(track.up[i]) * speed * speed   # as in RaceCar._drive()
			var push := clampf(press, 0, RaceCar.ENGINE * (1 - speed / RaceCar.TOP_SPEED)) - RaceCar.GRAVITY * track.fwd[i].y
			speed = sqrt(maxf(0, speed * speed - 2 * push * Track.STEP))
			if speed == 0:
				break
	return least


func gas(car: RaceCar) -> bool:
	if blunders and car.dist > blunders[0]:
		if car.state != RaceCar.State.WRECKED:
			return true
		blunders.pop_front()
	return car.speed < _at(limit, car.track, car.dist) if _fast.is_empty() else _gas_on_hard(car)


func _gas_on_hard(car: RaceCar) -> bool:
	if _left[RaceCar.Ability.STICKY] > LOOK or car.speed < _at(_least, car.track, car.dist):
		return true
	for at: float in _puddles:
		var gap := fposmod(at - Race.PATCH / 2 - car.dist, car.track.length)
		if gap < RUN_UP and _coasts(car, gap) > _puddles[at]:
			return false
	var slows := RaceCar.OILY if car.oily else 1.0
	if car.sticky:
		return _safe(car.track, car.speed, car.dist, _left[RaceCar.Ability.STICKY], slows, false)
	if car.boosted:
		return car.speed < _at(_rocket, car.track, car.dist) and _safe(car.track, car.speed, car.dist, _left[RaceCar.Ability.BOOST], slows, false)
	if car.oily and _left[RaceCar.Ability.OIL] > 0:   # or it hasn't noticed
		return _safe(car.track, car.speed, car.dist, _left[RaceCar.Ability.OIL], slows, true)
	return car.speed < _at(_fast if car.speed > RaceCar.TOP_SPEED else limit, car.track, car.dist)


## If a car lets go here for so many seconds, will it be slow enough by the end, or `throughout`?
func _safe(track: Track, speed: float, dist: float, seconds: float, slows: float, throughout: bool) -> bool:
	var limits := _edge if throughout else _fast
	while seconds > 0:
		if throughout and speed > _at(limits, track, dist):
			return false
		var t := minf(LET_GO, seconds)
		var pushed := RaceCar.ENGINE * (1 - speed / RaceCar.TOP_SPEED) * t if speed < _at(_least, track, dist) else 0.0
		speed = _let_go(track, speed, dist, slows, t) + pushed
		dist += speed * t
		seconds -= t
	return speed < _at(limits, track, dist)


## The speed of a car that lets go now, so many units further on.
func _coasts(car: RaceCar, units: float) -> float:
	var speed := car.speed
	var gone := 0.0
	while gone < units and speed > 1:
		var t := minf(LET_GO, (units - gone) / speed)
		speed = _let_go(car.track, speed, car.dist + gone, RaceCar.OILY if car.oily else 1.0, t)
		gone += maxf(speed * t, 0.01)
	return speed


func _let_go(track: Track, speed: float, dist: float, slows: float, seconds: float) -> float:
	if track.flight(dist, speed).x > 0:
		return speed
	var slope := track.fwd[int(fposmod(dist, track.length) / track.length * track.fwd.size()) % track.fwd.size()].y
	return maxf(0, speed - ((RaceCar.FRICTION + RaceCar.DRAG * speed) * slows + RaceCar.GRAVITY * slope) * seconds)


## The fastest a car can run over oil here and still get round what follows. Never less than a crawl.
func _through_oil(track: Track, at: float, seconds: float = RaceCar.LASTS[RaceCar.Ability.OIL]) -> float:
	var slow := CRAWL
	var fast := RaceCar.TOP_SPEED
	for i in 6:
		var middle := (slow + fast) / 2
		if _safe(track, middle, at, seconds, RaceCar.OILY, true):
			slow = middle
		else:
			fast = middle
	return slow


func _at(limits: PackedFloat32Array, track: Track, dist: float) -> float:
	return limits[int(fposmod(dist, track.length) / track.length * limits.size()) % limits.size()]


## Pick one or two places in a race where this driver will crash.
func plan_blunders(track: Track, offset: float, laps: int) -> void:
	var weak := []   # where on a lap going too fast ends badly, and soon
	for s in range(0, int(track.length), 8):
		var car := RaceCar.new(track, offset)
		car.put_at(s)
		car.speed = _at(limit, track, s)
		while car.state == RaceCar.State.DRIVING and car.dist < s + SOON and car.speed > 1:
			car.step(1.0 / 60, true)
		if car.state == RaceCar.State.FLYING and not car.flew:   # over a ridge it might land and drive on
			weak.append(s)
	var spots := []
	for lap in laps:
		for s: int in weak:
			spots.append(lap * track.length + s)
	var last := Race.LINE + laps * track.length - SOON * 2
	spots = spots.filter(func(at: float) -> bool: return at > Race.START + 12 and at < last)
	var count := randi_range(1, 2)
	blunders = []
	for i in count:   # one in each half of the race, if there are two
		var part := spots.filter(func(at: float) -> bool: return at >= last * i / count and at < last * (i + 1) / count and (not blunders or at > blunders[-1] + SOON * 1.5))
		if part:
			blunders.append(part.pick_random())


# --- abilities, on Hard ---

## Before a race on Hard: get ready for oil and rockets, and choose how far along the race to use each of these abilities, by trying
## them out all round the lap. `web` is how far round the spider's web will lie, if there's one.
## shortcut: it all runs in one go, up to 0.3 s on Jim's PC. Put it on a thread if starting a race stutters on the laptop.
func plan_abilities(track: Track, offset: float, laps: int, abilities: Array, web := -INF) -> void:
	_fast = _limits(track, RaceCar.BOOST_SPEED)
	_rocket = _limits(track, RaceCar.BOOST_SPEED, RaceCar.BOOST_GRIP * RISK)
	_edge = _limits(track, RaceCar.BOOST_SPEED, OIL_RISK)
	var n := track.pos.size()
	_least.resize(n)
	_least.fill(0)
	for lap in 2:
		for i in range(n - 1, -1, -1):
			var next := _least[(i + 1) % n]
			var slowing := RaceCar.GRAVITY * track.fwd[i].y - PUSH
			var holds := track.bend[i].dot(track.up[i])   # upside down, only speed presses it on the track
			var least := 1.3 * RaceCar.GRAVITY * -track.up[i].y / holds if track.up[i].y < 0 and holds > 0.001 else 0.0
			_least[i] = sqrt(maxf(least, next * next + 2 * slowing * Track.STEP))
	var gaps := _for_gaps(track)
	for i in n:
		_least[i] = maxf(_least[i], gaps[i])
	plan = {}
	if abilities.is_empty():
		return
	var usual := []
	var car := RaceCar.new(track, offset)
	car.put_at(Race.START)
	_try(car, ceilf(2 * track.length + TRY_FOR + RUN_UP) + 1, [], web, usual)
	var gains := {}   # seconds won, or that oil costs a rival, at each place along the lap
	var gain := func(using: Array) -> float:
		gains[using] = {}
		for s in range(0, int(track.length), TRY_EVERY * (2 if using == [RaceCar.Ability.OIL] else 1)):   # oil takes longest to work out
			car.put_at(int(track.length) + s - (RUN_UP if using == [RaceCar.Ability.OIL] else 0.0))
			gains[using][s] = _try(car, track.length + s + TRY_FOR, using, web, usual)
		return gains[using].values().max()
	var sets := abilities.map(func(ability: int) -> Array: return [ability])
	var apart := 0.0
	for using: Array in sets:
		var most: float = gain.call(using)
		apart += most if using != [RaceCar.Ability.OIL] else 0.0
	var both := [RaceCar.Ability.STICKY, RaceCar.Ability.BOOST]
	if both.all(func(ability: int) -> bool: return ability in abilities) and gain.call(both) > apart:
		sets = [both] + sets.filter(func(using: Array) -> bool: return using == [RaceCar.Ability.OIL])
	for using: Array in sets:
		var lap := 0 if using == [RaceCar.Ability.OIL] else randi() % laps   # oil stays there, so the sooner the better
		var best := -1
		for s: int in gains[using]:
			var at := lap * track.length + s
			if track.flight(s, usual[int(track.length) + s][1]).x > 0:   # nothing can be used in the air
				continue
			if at > Race.START and at < _last_chance(track, laps) and (best < 0 or gains[using][s] > gains[using][best]):
				best = s
		for ability: int in using:
			plan[ability] = lap * track.length + best


## Later than this, an ability would hardly have time to work.
func _last_chance(track: Track, laps: int) -> float:
	return Race.LINE + laps * track.length - SOON * 1.5


## Drive on from the usual speed here with these abilities. Gives the seconds it gained on its usual lap, or lost to oil.
## With an empty `usual`, it fills that in instead: the time, speed and how long the web still holds it, at each unit along the way.
func _try(car: RaceCar, to: float, using: Array, web: float, usual: Array) -> float:
	const TICK := 1.0 / 30
	var learning := usual.is_empty()
	var from: Array = [0.0, 0.0, 0.0] if learning else usual[int(car.dist)]
	var start := car.dist
	var oil := start + RUN_UP if RaceCar.Ability.OIL in using else INF
	var slip := INF   # seconds since it ran over the oil
	var webbed: float = from[2]
	var time := 0.0
	var asked := [true, true, true] if oil < INF else []   # a player reacts a tenth of a second late, and has to have a chance
	car.speed = from[1]
	_puddles = {}
	if oil < INF:
		_puddles[fposmod(oil, car.track.length)] = _through_oil(car.track, oil)
	while car.dist < to:
		for ability: int in 2:
			_left[ability] = RaceCar.LASTS[ability] - time if ability in using else 0.0
		car.boosted = _left[RaceCar.Ability.BOOST] > 0
		car.sticky = _left[RaceCar.Ability.STICKY] > 0
		if slip == INF and car.dist > oil:
			slip = 0
		_left[RaceCar.Ability.OIL] = RaceCar.LASTS[RaceCar.Ability.OIL] - slip
		car.oily = _left[RaceCar.Ability.OIL] > 0
		if fposmod(car.dist - web + Spider.WEB_LONG / 2, car.track.length) < Spider.WEB_LONG:
			webbed = RaceCar.WEB_LASTS
		car.webbed = webbed > 0
		if learning:
			while usual.size() <= car.dist:
				usual.append([time, car.speed, webbed])
		elif time > 1 and not (car.boosted or car.sticky or car.oily) and (oil == INF or car.dist > oil + 1) and absf(car.speed - usual[int(car.dist)][1]) < 0.1:
			break   # back to its usual lap
		asked.append(gas(car))
		car.step(TICK, asked.pop_front())
		time += TICK
		webbed -= TICK
		slip += TICK
		if car.state in [RaceCar.State.FLYING, RaceCar.State.WRECKED]:
			_puddles = {}
			return -INF
	_puddles = {}
	if learning:
		return 0
	var here := int(car.dist)
	var won: float = usual[here][0] + (car.dist - here) / car.speed - from[0] - (start - int(start)) / maxf(from[1], 1) - time
	return -won if oil < INF else won


## Call on every tick before gas(). Uses each ability when its moment has come, and looks out for oil. `wait`: not now.
## `suds`: where the washer's lie, if they do. Every bot looks out for those, but on Easy and Normal not for oil.
func use_abilities(race: Race, lane: int, wait := false, suds := -INF) -> void:
	if _fast.is_empty():   # it doesn't know how
		return
	var car := race.cars[lane]
	for ability: RaceCar.Ability in plan.keys():
		if wait or car.dist < plan[ability]:
			continue
		if ability != RaceCar.Ability.OIL and (car.webbed or car.oily and not car.sticky):
			continue   # a rocket is wasted in the web, and no help on oily tyres
		if car.dist > plan[ability] + TRY_EVERY / 2.0 and plan[ability] + car.track.length < _last_chance(car.track, race.laps):
			plan[ability] += car.track.length   # it missed the place, so there again on the next lap
		elif race.use(lane, ability):
			plan.erase(ability)
	for ability: RaceCar.Ability in [RaceCar.Ability.BOOST, RaceCar.Ability.STICKY]:
		_left[ability] = Race.left_of(race.last_use(lane, ability), ability, race.clock) * RaceCar.LASTS[ability]
	var sees_oil: bool = care >= CARE["Hard"]
	_left[RaceCar.Ability.OIL] = maxf(race.suds[lane] + RaceCar.SUDS_LAST - race.clock,
		Race.left_of(race.slips[lane], RaceCar.Ability.OIL, race.clock) * RaceCar.LASTS[RaceCar.Ability.OIL] if sees_oil else 0.0)
	var places := race.oil(race.clock).filter(func(i: int) -> bool: return sees_oil and race.uses[i].x != lane).map(func(i: int) -> float: return race.uses[i].w)
	if suds > -INF:
		places.append(suds)
	if places != _puddles.keys():
		_puddles = {}
		for at: float in places:
			_puddles[at] = _through_oil(car.track, at, RaceCar.SUDS_LAST) if at == suds else _through_oil(car.track, at)
