extends SceneTree
## Checks the speed, corner and loop rules. No GPU.
## Run: godot --headless --path . -s tools/test_driving.gd

const DT := 1.0 / 60
var track := LivingRoomLayout.track()
var failed := false


func _initialize() -> void:
	for lane in 2:
		_lane(Track.lane_offset(2, lane))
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

	var recovered := 0
	for entry in 12:
		car = RaceCar.new(track, offset)
		car.dist = 17.5
		car.speed = entry
		_run(car, true, 6)
		var stalled := car.state == RaceCar.State.DRIVING and car.dist < 34
		_run(car, false, 8)
		while car.state == RaceCar.State.DRIVING and car.speed >= 0 and car.dist < 34:
			car.step(DT, true)
		if stalled and car.dist >= 34:
			recovered += 1
	_check(recovered == 12, "too slow for the loop stalls and rolls back, and the next run clears it (%d of 12 speeds)" % recovered)

	car = RaceCar.new(track, offset)
	car.dist = 17.5
	car.speed = 14
	_run(car, true, 5)
	_check(car.fell, "running out of speed at the very top drops out of the loop (at %.0f)" % car.dist)
	car.land()
	var began := Time.get_ticks_usec()
	while car.state == RaceCar.State.WRECKED:
		car.step(DT, false)
	print("      finding a restart took %.1f ms" % ((Time.get_ticks_usec() - began) / 1000.0))
	var from := car.dist
	while car.state == RaceCar.State.DRIVING and car.dist < 34:
		car.step(DT, true)
	_check(car.dist >= 34, "it returns far enough back (at %.0f) to clear the loop" % from)

	car = RaceCar.new(track, offset)
	_run(car, true, 0.4)
	_run(car, false, 8)
	_check(car.state == RaceCar.State.DRIVING and car.speed == 0, "letting go on the flat rolls to a stop (at %.1f)" % car.dist)


func _run(car: RaceCar, gas: bool, seconds: float) -> void:
	for i in roundi(seconds / DT):
		if car.state != RaceCar.State.FLYING:
			car.step(DT, gas)


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed = failed or not ok
