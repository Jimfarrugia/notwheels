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
				_ridges(Track.lane_offset(lanes, lane))
			for ridge in track.ridges:
				await _landing(ridge, Track.lane_offset(lanes, lanes - 1))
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
	while _is_on(car) and car.dist < track.length and time < 60:
		car.step(DT, driver.gas(car))
		time += DT
	_check(car.dist >= track.length, "a careful driver completes a lap (%.1f s, got to %.0f of %.0f)" % [time, car.dist, track.length])

	car = RaceCar.new(track, offset)
	_run(car, true, 20)
	_check(car.state == RaceCar.State.FLYING and not car.fell and car.flew == not track.ridges.is_empty(), "holding space all the way %s (at %.0f, speed %.1f)" % ["flies off the ridge" if track.ridges else "tips over in a bend", car.dist, car.speed])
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


## The first loop of the track, if it has one, and any that follow it at once.
func _loop(offset: float) -> void:
	var foot := 0.0
	while track.pose(foot).basis.y.y > 0 and foot < track.length:
		foot += 0.1
	if foot >= track.length:
		print("      no loop")
		return
	var beyond := foot
	for i in 300:
		if track.pose(foot + i * 0.1).basis.y.y < 0:
			beyond = foot + i * 0.1
	while track.pose(foot).basis.y.y < 0.95:   # it may lean into a bend just before
		foot -= 0.1
	while track.pose(beyond).basis.y.y < 0.95:
		beyond += 0.1
	foot -= 1

	var stalls := 0
	var recovered := 0
	var car: RaceCar
	for entry in 24:   # with space held all the way in, then having let go
		car = RaceCar.new(track, offset)
		car.dist = foot
		car.speed = entry % 12
		_run(car, entry < 12, 6)
		var stalled := car.state == RaceCar.State.DRIVING and car.dist < beyond
		stalls += int(stalled)
		_run(car, false, 8)
		while _is_on(car) and car.speed >= 0 and car.dist < beyond:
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
	while _is_on(car) and car.dist < beyond:
		car.step(DT, true)
	_check(car.dist >= beyond, "it returns far enough back (at %.0f) to clear the loop" % from)


## Going too fast over a ridge, and what counts as landing cleanly afterwards.
func _ridges(offset: float) -> void:
	for ridge in track.ridges:
		var top := INF
		for i in 200:
			top = minf(top, track.take_off_speed(lerpf(ridge.from, ridge.to, i / 200.0)))
		var flew := []   # just below that speed, just above it, sticky at top speed, and boosted
		for how in 4:
			var car := RaceCar.new(track, offset)
			car.dist = ridge.from
			car.sticky = how == 2
			car.boosted = how == 3
			while car.state == RaceCar.State.DRIVING and car.dist < ridge.to:
				car.speed = [top - 0.3, top + 0.3, RaceCar.TOP_SPEED, RaceCar.BOOST_SPEED][how]
				car.step(DT, false)
			flew.append(car.flew)
		_check(flew == [false, true, false, true], "above %.1f it flies off the ridge at %.0f, boosted too, but not with sticky tyres" % [top, (ridge.from + ridge.to) / 2])
	if track.ridges.is_empty():
		var car := RaceCar.new(track, offset)
		car.state = RaceCar.State.FLYING
		_check(not car.touch_down(track.pose(0, offset), Vector3.DOWN, Vector3.ZERO, DT), "a car that comes off here never lands back on the track")
		return
	for hold: bool in [true, false]:   # the ramp is made for this
		var car := RaceCar.new(track, offset)
		var pilot := Autopilot.new(track)
		car.dist = track.ridges[1].from - 60
		while car.state == RaceCar.State.DRIVING and car.dist < track.ridges[1].to:
			car.step(DT, pilot.gas(car) or (hold and car.dist > track.ridges[1].from - 33))
		_check(car.flew == hold, "%s up the ramp %s (at %.1f)" % ["holding space all the way" if hold else "a careful driver", "flies off its top" if hold else "stays on", car.speed])

	var from := track.ridges[0].from
	var spot := track.pose(from + 5, offset)
	var ahead := -spot.basis.z * 18
	var down := ahead - spot.basis.y * 3
	var tries := {   # where the car is as seen from its lane, and how it moves
		"level, in its lane": [Transform3D.IDENTITY, down], "a little crooked": [Transform3D(Basis.from_euler(Vector3(0.2, 0.2, 0.1)), Vector3(0.08, 0.05, 0)), down],
		"on its roof": [Transform3D(Basis(Vector3.BACK, PI), Vector3.ZERO), down], "nose down": [Transform3D(Basis(Vector3.RIGHT, -0.8), Vector3.ZERO), down],
		"sideways": [Transform3D(Basis(Vector3.UP, 0.8), Vector3.ZERO), down], "backwards": [Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), down],
		"in the next lane": [Transform3D(Basis.IDENTITY, Vector3(0.57, 0, 0)), down], "still above it": [Transform3D(Basis.IDENTITY, Vector3(0, 0.4, 0)), down],
		"on its way up": [Transform3D.IDENTITY, ahead + spot.basis.y]}
	var landed := []
	for how: String in tries:
		var car := RaceCar.new(track, offset)
		car.dist = from
		car._leave()
		if car.touch_down(spot * tries[how][0], tries[how][1], Vector3.ZERO, DT):
			landed.append(how)
			_check(car.state == RaceCar.State.DRIVING and absf(car.dist - from - 5) < 0.1 and absf(car.speed - 18) < 0.1, "a car that lands %s drives on from there" % how)
	_check(landed == ["level, in its lane", "a little crooked"], "and only these land: %s" % ", ".join(landed))


## The same with the physics engine: a real flight without any tumbling comes down on the track.
func _landing(ridge: Track.Ridge, offset: float) -> void:
	var racer := Racer.new(track, offset)
	root.add_child(racer)
	await physics_frame   # until it's in the scene
	racer.rules.dist = ridge.from
	racer.rules.speed = 18
	var pilot := Autopilot.new(track, 0.9)
	var air := 0
	var hop := 0.0
	var square := false
	for i in 90:
		var was := racer.position
		var before := racer.rules.state
		racer.drive(DT, pilot.gas(racer.rules) or not air)
		if before == RaceCar.State.DRIVING and racer.rules.state == RaceCar.State.FLYING:
			racer.linear_velocity = -racer.basis.z * racer.rules.speed + Vector3.UP * 0.5
			racer.angular_velocity = -racer.basis.x * ridge.dive
		air += int(racer.rules.state == RaceCar.State.FLYING)
		hop = maxf(hop, racer.position.distance_to(was) - racer.rules.speed * DT if i else 0.0)
		square = racer.transform.is_equal_approx(racer._on_track()) and racer._askew == Transform3D.IDENTITY
		await physics_frame
	_check(air > 2 and racer.rules.state == RaceCar.State.DRIVING and racer.freeze and racer.visible, "a car that flies straight is in the air for %.2f s, then drives on" % (air * DT))
	_check(hop < 0.1 and square, "without a jump (%.3f), and soon sits square on its lane" % hop)
	racer.free()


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


## On the track, or sure to land on it beyond a gap.
func _is_on(car: RaceCar) -> bool:
	return car.state in [RaceCar.State.DRIVING, RaceCar.State.JUMPING]


func _run(car: RaceCar, gas: bool, seconds: float) -> void:
	for i in roundi(seconds / DT):
		if car.state != RaceCar.State.FLYING:
			car.step(DT, gas)


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed = failed or not ok
