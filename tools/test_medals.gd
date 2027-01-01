extends SceneTree
## Checks the Time Trial medals: every level has its three times, and the simulated drivers they come from earn them. No GPU, a few seconds.
## Run: godot --headless --path . -s tools/test_medals.gd

const DT := 1.0 / 60
const DRIVERS := {"Bronze": 0.55, "Silver": 0.7, "Gold": 0.95}   # the share of the grip each uses in bends
var failed := false


func _initialize() -> void:
	for level in Level.all:
		var times: Array = Medals.TIMES.get(level.id, [])
		_check(times.size() == Unlocks.CUPS.size() and times[0] > times[1] and times[1] >= times[2] + 1, "%s has three times, in order: %s" % [level.title, times])
		if times.size() != Unlocks.CUPS.size():
			continue
		var wrong := []
		for i in times.size():
			var slower: String = Unlocks.CUPS[i - 1] if i > 0 else ""
			for each: Array in [[times[i] - 0.01, Unlocks.CUPS[i]], [times[i], Unlocks.CUPS[i]], [times[i] + 0.01, slower]]:
				if Medals.best(level, each[0]) != each[1]:
					wrong.append("%.3f gives '%s'" % [each[0], Medals.best(level, each[0])])
		_check(wrong.is_empty(), "%s: a time on a limit or under it earns that medal, and a hundredth over it doesn't %s" % [level.title, wrong])
		for metal: String in DRIVERS:
			var time := _drive(level.track(2), DRIVERS[metal])
			_check(Medals.best(level, time) == metal, "%s: a clean %s run takes %.2f s" % [level.title, metal, time])
	print("FAILED" if failed else "All medal checks passed")
	quit(1 if failed else 0)


## The total time of a driver alone in the first lane, with nothing in the way.
func _drive(track: Track, grip: float) -> float:
	var cars: Array[RaceCar] = [RaceCar.new(track, Track.lane_offset(2, 0))]
	var race := Race.new(cars, 3)
	race.start()
	race.stage = Race.Stage.RACING
	race.clock = 0
	var pilot := Autopilot.new(track, grip)
	var air := 0.0
	while not race.finished(0) and race.clock < 300:
		var before := cars[0].state
		cars[0].step(DT, pilot.gas(cars[0]))
		if cars[0].state == RaceCar.State.FLYING:
			air = 0.0 if before == RaceCar.State.DRIVING else air + DT
			if air > 0.9:
				cars[0].land()
		race.step(DT)
	return race.total_time(0) if race.finished(0) else INF


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "WRONG ", what)
	failed = failed or not ok
