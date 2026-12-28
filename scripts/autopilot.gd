class_name Autopilot
extends RefCounted
## The bot: a careful driver. Also for tests and speed measurements.

## How hard it pushes on each Bot Difficulty: the share of the grip it uses in bends. On Easy it also crashes once or twice.
## Hard loses by a second or two to a careful player who doesn't crash, and beats one who does: see tools/test_bot.gd.
const CARE := {"Easy": 0.5, "Normal": 0.5, "Hard": 0.65}
const SOON := 40.0   # on Easy, it only goes too fast where that throws it off within this distance

var limit := PackedFloat32Array()   # fastest safe speed at each track sample
var blunders := []                  # how far along a race it will hold space until it crashes


func _init(track: Track, care := 0.9) -> void:
	var n := track.pos.size()
	for i in n:
		var right := track.fwd[i].cross(track.up[i])
		var side := track.bend[i].dot(right)
		var hold := care * RaceCar.GRIP - signf(side) * RaceCar.GRAVITY * right.y
		limit.append(RaceCar.TOP_SPEED if absf(side) < 0.001 else minf(RaceCar.TOP_SPEED, sqrt(hold / absf(side))))
		limit[i] = minf(limit[i], sqrt(care) * track.take_off_speed(track.length * i / n))
	for lap in 2:   # leave room to coast down before each bend
		for i in range(n - 1, -1, -1):
			var next := limit[(i + 1) % n]
			var slowing := RaceCar.FRICTION + RaceCar.DRAG * next + RaceCar.GRAVITY * track.fwd[i].y
			limit[i] = minf(limit[i], sqrt(maxf(0, next * next + 2 * slowing * Track.STEP)))


func gas(car: RaceCar) -> bool:
	if blunders and car.dist > blunders[0]:
		if car.state != RaceCar.State.WRECKED:
			return true
		blunders.pop_front()
	return car.speed < _limit_at(car.track, car.dist)


func _limit_at(track: Track, dist: float) -> float:
	return limit[int(fposmod(dist, track.length) / track.length * limit.size()) % limit.size()]


## Pick one or two places in a race where this driver will crash.
func plan_blunders(track: Track, offset: float, laps: int) -> void:
	var weak := []   # where on a lap going too fast ends badly, and soon
	for s in range(0, int(track.length), 8):
		var car := RaceCar.new(track, offset)
		car.put_at(s)
		car.speed = _limit_at(track, s)
		while car.state == RaceCar.State.DRIVING and car.dist < s + SOON and car.speed > 1:
			car.step(1.0 / 60, true)
		if car.state == RaceCar.State.FLYING and not car.flew:   # over a ridge it might land and drive on
			weak.append(s)
	var spots := []
	for lap in laps:
		for s: int in weak:
			spots.append(lap * track.length + s)
	var last := Race.LINE + laps * track.length - SOON * 2
	spots = spots.filter(func(at: float) -> bool: return at > Race.START + 20 and at < last)
	var count := randi_range(1, 2)
	blunders = []
	for i in count:   # one in each half of the race, if there are two
		var part := spots.filter(func(at: float) -> bool: return at >= last * i / count and at < last * (i + 1) / count and (not blunders or at > blunders[-1] + SOON * 1.5))
		if part:
			blunders.append(part.pick_random())
