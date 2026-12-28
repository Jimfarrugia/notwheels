extends SceneTree
## Checks the speed, corner and loop rules on every level. No GPU.
## Run: godot --headless --path . -s tools/test_driving.gd

const DT := 1.0 / 60
var track: Track
var failed := false


func _initialize() -> void:
	for level in Level.all:
		for lanes in [1, 2, 3, 4]:
			track = level.track(lanes)
			print("--- %s, %d lane%s" % [level.title, lanes, "" if lanes == 1 else "s"])
			for lane in lanes:
				_lane(Track.lane_offset(lanes, lane))
				_loop(Track.lane_offset(lanes, lane))
	track = Level.all[0].track()
	_race()
	_dead_heat()
	_solo_with_a_pause()
	print("FAILED" if failed else "All driving checks passed")
	quit(1 if failed else 0)


func _lane(offset: float) -> void:
	var car := RaceCar.new(track, offset)
	var driver := Autopilot.new(track)
	var time := 0.0
	while car.state == RaceCar.State.DRIVING and car.dist < track.length and time < 60:
		car.step(DT, driver.gas(car))
		time += DT
	_check(car.dist >= track.length, "a careful driver completes a lap (%.1f s, got to %.0f of %.0f)" % [time, car.dist, track.length])

	car = RaceCar.new(track, offset)
	_run(car, true, 20)
	_check(car.state == RaceCar.State.FLYING and not car.fell, "holding space all the way tips over in a bend (at %.0f, speed %.1f)" % [car.dist, car.speed])
	var crash := car.dist
	car.land()
	_run(car, true, RaceCar.RETURN_AFTER - 0.1)
	_check(car.state == RaceCar.State.WRECKED, "a wrecked car stays off for %.0f seconds, whatever is pressed" % RaceCar.RETURN_AFTER)
	while car.state == RaceCar.State.WRECKED:
		car.step(DT, false)
	_check(car.speed == 0 and car.tip == 0 and is_equal_approx(car.dist, crash), "it returns where it left, from a standstill")

	car = RaceCar.new(track, offset)
	_run(car, true, 0.4)
	_run(car, false, 8)
	_check(car.state == RaceCar.State.DRIVING and car.speed == 0, "letting go on the flat rolls to a stop (at %.1f)" % car.dist)


## The first loop of the track, if it has one.
func _loop(offset: float) -> void:
	var foot := 0.0
	while track.pose(foot).basis.y.y > 0 and foot < track.length:
		foot += 0.1
	if foot >= track.length:
		print("      no loop")
		return
	var beyond := foot
	while track.pose(foot).basis.y.y < 0.999:
		foot -= 0.1
	while track.pose(beyond).basis.y.y < 0.999:
		beyond += 0.1
	foot -= 1

	var stalls := 0
	var recovered := 0
	var car: RaceCar
	for entry in 12:
		car = RaceCar.new(track, offset)
		car.dist = foot
		car.speed = entry
		_run(car, true, 6)
		var stalled := car.state == RaceCar.State.DRIVING and car.dist < beyond
		stalls += int(stalled)
		_run(car, false, 8)
		while car.state == RaceCar.State.DRIVING and car.speed >= 0 and car.dist < beyond:
			car.step(DT, true)
		if stalled and car.dist >= beyond:
			recovered += 1
	_check(stalls > 0 and recovered == stalls, "too slow for the loop stalls and rolls back, and the next run clears it (%d of %d speeds)" % [recovered, stalls])

	car = RaceCar.new(track, offset)
	var entry := 12.0
	while not (car.fell or entry > RaceCar.TOP_SPEED):   # only a narrow band of speeds gets there
		car = RaceCar.new(track, offset)
		car.dist = foot
		car.speed = entry
		_run(car, true, 5)
		entry += 0.25
	_check(car.fell, "running out of speed at the very top drops out of the loop (at %.0f)" % car.dist)
	car.land()
	var began := Time.get_ticks_usec()
	while car.state == RaceCar.State.WRECKED:
		car.step(DT, false)
	print("      finding a restart took %.1f ms" % ((Time.get_ticks_usec() - began) / 1000.0))
	var from := car.dist
	while car.state == RaceCar.State.DRIVING and car.dist < beyond:
		car.step(DT, true)
	_check(car.dist >= beyond, "it returns far enough back (at %.0f) to clear the loop" % from)


func _race() -> void:
	var cars: Array[RaceCar] = [RaceCar.new(track, Track.lane_offset(2, 0)), RaceCar.new(track, Track.lane_offset(2, 1))]
	var drivers := [Autopilot.new(track, 0.6), Autopilot.new(track, 0.9)]
	var race := Race.new(cars)
	for again in 2:
		race.start()
		var time := 0.0
		var early := 0.0
		while race.stage != Race.Stage.FINISHED and time < 90:
			for i in 2:
				cars[i].step(DT, race.can_drive(i) and drivers[i].gas(cars[i]))
			if race.stage == Race.Stage.COUNTDOWN:
				early = maxf(early, cars[1].speed)
			race.step(DT)
			time += DT
		_check(early == 0, "nobody moves during the countdown")
		_check(race.winner == 1 and race.laps_done(1) == race.laps and race.place(1) == 1 and race.place(0) == 2,
			"the faster car wins %s after %d laps (%.1f s)" % ["the rematch" if again else "the race", race.laps, time])
		var laps := 0.0
		for lap in race.laps:
			laps += race.lap_time(0, lap)
		_check(is_equal_approx(laps, race.total_time(0)) and absf(race.total_time(0) - (time - Race.COUNTDOWN)) < 0.05,
			"the slower car finishes too, and its laps add up (%.2f = %.2f + %.2f + %.2f)" % [race.total_time(0), race.lap_time(0, 0), race.lap_time(0, 1), race.lap_time(0, 2)])
		_check(race.total_time(1) < race.total_time(0) - 1, "the winner's time stops at the line (%.2f)" % race.total_time(1))
		cars[0].dist = cars[1].dist + 5
		_check(race.place(1) == 1, "coasting further after the line doesn't change who won")


## Over the network, each PC hears of its rival's finish after its own. Both must still name the same winner.
func _dead_heat() -> void:
	for late in 2:
		var race := Race.new([RaceCar.new(track, 0), RaceCar.new(track, 0)], 1)
		race.start()
		race.stage = Race.Stage.RACING
		race.reported = [0, 1]
		race.crossings[1 - late] = [12.5]
		race.step(DT)
		race.crossings[late] = [12.5]
		race.step(DT)
		_check(race.winner == 0 and race.place(0) == 1, "a dead heat goes to the car further left, even if car %d's time arrives last" % (late + 1))


func _solo_with_a_pause() -> void:
	var car := RaceCar.new(track, Track.lane_offset(2, 0))
	var pilot := Autopilot.new(track)
	var race := Race.new([car], 1)
	race.start()
	race.clock = 1
	race.pause()
	_check(race.clock == Race.COUNTDOWN and race.hold == 0, "a pause during the countdown starts the countdown again")
	var time := 0.0
	while race.stage != Race.Stage.FINISHED and time < 30:
		car.step(DT, race.can_drive(0) and pilot.gas(car))
		race.step(DT)
		time += DT
	_check(race.winner == 0 and race.crossings[0].size() == 1, "one car alone finishes a race of one lap (%.2f s)" % race.total_time(0))
	race.start()
	race.stage = Race.Stage.RACING
	race.pause()
	_check(race.hold == Race.COUNTDOWN, "a pause while racing holds it for another countdown")


func _run(car: RaceCar, gas: bool, seconds: float) -> void:
	for i in roundi(seconds / DT):
		if car.state != RaceCar.State.FLYING:
			car.step(DT, gas)


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed = failed or not ok
