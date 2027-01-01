extends SceneTree
## Checks the spider in the attic on every track: it walks without sliding or stepping into the plastic, its legs hold
## together, its web lies behind it and slows cars, and it sets off once in every race. No GPU, about a minute.
## Run: godot --headless --path . -s tools/test_spider.gd

var level: Level = Level.all.filter(func(l: Level) -> bool: return l.animal == Spider)[0]
var failed := false


func _initialize() -> void:
	var spider := Spider.create()
	root.add_child(spider)
	await process_frame   # until then, bones are read back as they were
	for lanes in [1, 2, 3, 4]:
		spider.use_track(level.track(lanes), lanes)
		print("--- %d lane%s" % [lanes, "" if lanes == 1 else "s"])
		_walk(spider, lanes)
	_sets_off(spider)
	spider.free()
	_slows()
	await _in_the_game()
	print("FAILED" if failed else "All spider checks passed")
	quit(1 if failed else 0)


func _walk(spider: Spider, lanes: int) -> void:
	const START := 5.0
	spider.crossings = [START]
	var slid := 0.0
	var loose := 0.0
	var short := 0.0
	var early := false
	var before := []
	var down := 0
	var fewest := 8
	var clock := START - 0.5
	while clock < START + Spider.crossing_time() + 0.5:
		spider.show_at(clock, Vector3.ZERO)
		var p := spider._progress(clock)
		var paws := spider._paws(p)
		down = 0
		for i in 8:
			var at: Vector3 = paws[i][0].origin
			if paws[i][1] == 0.0:
				down += 1
				if before and before[i][1] == 0.0:
					slid = maxf(slid, at.distance_to(before[i][0].origin))
			# Its bones, from the hip to the toe
			var names := ["thigh%d%s", "shin%d%s", "foot%d%s"].map(func(part: String) -> String: return part % [i / 2, "R" if i % 2 == 0 else "L"])
			var joints := names.map(func(part: String) -> Vector3: return spider._skeleton.get_bone_global_pose(spider._skeleton.find_bone(part)).origin)
			var rests := names.map(func(part: String) -> Vector3: return (spider._rest[part] as Transform3D).origin)
			for k in 2:
				loose = maxf(loose, absf(joints[k].distance_to(joints[k + 1]) - rests[k].distance_to(rests[k + 1])))
			var toe: Vector3 = spider.transform.affine_inverse() * at + Vector3.UP * paws[i][1] * Spider.LIFT
			var long: float = rests[2].distance_to(Spider._toe(i))
			if paws[i][1] == 0.0:
				short = maxf(short, absf(joints[2].distance_to(toe) - long))
		fewest = mini(fewest, down)
		for lane in lanes:   # never in front of it
			early = early or (spider.web_lies(clock, lane) and spider.position.z < Spider.TRACK_Z - Track.lane_offset(lanes, lane))
		before = paws
		clock += 1.0 / 60
	_check(slid < 0.001, "feet on the ground stay where they are (%.4f)" % slid)
	_check(fewest >= 3, "at least three feet are down at any time (%d)" % fewest)
	_check(loose < 0.005 and short < 0.06, "its legs hold together, and reach the ground (%.3f and %.3f off)" % [loose, short])
	_check(not early and range(lanes).all(func(lane: int) -> bool: return spider.web_lies(clock, lane)), "its web ends up in every lane, and never in front of it")
	_check(absf(spider.position.z - Spider.TO_Z) < 0.01, "it ends up on the other side")
	spider.crossings = []
	spider.show_at(clock, Vector3.ZERO)
	_check(spider._veil.get_shader_parameter("laid") < -100 and not range(lanes).any(func(lane: int) -> bool: return spider.web_lies(clock, lane)), "without a crossing there's no web")
	# A car in the middle of the track, as the spider stands on it
	spider.crossings = [0.0]
	var on := Spider.NOTICE + (Spider.TRACK_Z - Spider.FROM_Z) / Spider.SPEED + Animal.EASE / 2
	var track := level.track(lanes)
	var place := Spider.place_on(track)
	_check(spider.trips(on, track.pose(place)) and not spider.trips(on, track.pose(place - 3)) and not spider.trips(on + 3, track.pose(place)), "a car runs into it only where it is")
	_check(spider.in_the_way(on) and not spider.in_the_way(on + 3), "the bot lets go for it only while it's there")


## The first car to come near sends it, once.
func _sets_off(spider: Spider) -> void:
	print("--- setting off")
	var track := level.track(2)
	var cars: Array[Racer] = []
	for lane in 2:
		cars.append(Racer.new(track, Track.lane_offset(2, lane)))
	var late := true
	for i in 50:
		var plan := Spider.think_ahead(track, 3)
		late = late and plan.size() == 1 and plan[0][0] > 150 and plan[0][0] < track.length - 40
	_check(late, "it plans to set off once, late in the first lap")
	var sent := []
	spider.crossings = []
	for i in 600:   # one car stays behind, the other does more than two laps
		cars[1].rules.dist = i
		spider.decide(i / 20.0, [[190.0]], cars)
		sent.append(spider.crossings.size())
	_check(sent[190] == 0 and sent[191] == 1 and sent[-1] == 1, "the first car to come near sends it, and nobody does again")
	for car in cars:
		car.free()


## What its web does to a car that runs into it.
func _slows() -> void:
	print("--- the web and a car")
	var track := level.track(2)
	var after := func(speed: float, seconds: float, what := "") -> RaceCar:
		var car := RaceCar.new(track, 0)
		car.put_at(Spider.place_on(track))
		car.speed = speed
		car.webbed = true
		if what:
			car.set(what, true)
		for i in roundi(seconds * 60):
			car.step(1.0 / 60, true)
		return car
	var caught: float = after.call(20, 1).speed
	_check(caught > RaceCar.WEB_SPEED and caught < 13, "it drags a car down (from 20 to %.1f in a second)" % caught)
	_check(after.call(0, 1).speed > RaceCar.WEB_SPEED, "but never holds one fast: from a standstill it gets going (%.1f)" % after.call(0, 1).speed)
	_check(absf(after.call(20, 1, "sticky").speed - caught) < 0.01, "Sticky Tyres don't help")
	for seconds in [1, 2]:
		var usual: RaceCar = after.call(24, seconds)
		var rocket: RaceCar = after.call(RaceCar.BOOST_SPEED, seconds, "boosted")
		_check(absf(rocket.speed - usual.speed) < 0.2 and rocket.state == RaceCar.State.DRIVING, "a rocket at full speed is held as strongly (%.1f after %d s, %.1f without)" % [rocket.speed, seconds, usual.speed])
	var held: RaceCar = after.call(20, 1)
	held.boosted = true   # used while caught
	for i in 60:
		held.step(1.0 / 60, true)
	_check(absf(held.speed - after.call(20, 2).speed) < 0.01, "and one lit in the web doesn't free it (%.1f)" % held.speed)
	held.webbed = false
	for i in 30:
		held.step(1.0 / 60, true)
	_check(held.speed > RaceCar.TOP_SPEED, "but what's left of it works again afterwards (%.1f)" % held.speed)
	var race := Race.new([RaceCar.new(track, 0), RaceCar.new(track, 0)] as Array[RaceCar], 1)
	race.stage = Race.Stage.RACING
	race.clock = 10
	race.cars[1].boosted = true
	race.catch(0)
	race.catch(1)
	_check(race.webs[0] == 10 and race.webs[1] == 10, "it catches a car on a rocket too")
	var on := [9.9, 10.0, 11.9, 12.1].map(func(now: float) -> bool:
		race.apply_abilities(now)
		return race.cars[0].webbed)
	_check(on == [false, true, true, false], "it works for %.0f seconds" % RaceCar.WEB_LASTS)


## A whole race against the bot, and its replay.
func _in_the_game() -> void:
	print("--- in a race")
	Menu.settings = "user://test_spider.cfg"
	DirAccess.remove_absolute(Menu.settings)
	var game: Node = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	var pilot := Autopilot.new(level.track(2), 0.5)
	game.driver = func() -> bool: return pilot.gas(game.racer.rules) and not game._cat_ahead(game.racer.rules)
	game.menu.level = Level.all.find(level)
	game.menu.mode = Menu.Mode.RACE
	game.menu.laps = 2
	game._line_up()
	game.race.clock = 0
	var caught := [[], []]   # the race clock each time a car is caught
	var was := [false, false]
	var blasts := 0
	while game.race.stage != Race.Stage.FINISHED:
		await physics_frame
		for lane in 2:
			var car: RaceCar = game.racers[lane].rules
			blasts += int(car.state != RaceCar.State.DRIVING)
			if car.webbed and not was[lane]:
				caught[lane].append(game.race.clock)
			was[lane] = car.webbed
	_check(game.cat.crossings.size() == 1 and game.cat.crossings[0] < game.race.crossings[0][0], "the spider sets off once, in the first lap")
	_check(caught.all(func(times: Array) -> bool: return times.size() == 2), "its web catches both cars at the end of both laps: %s" % [caught])
	_check(blasts == 0, "nobody flies off, the bot included")
	await _until(func() -> bool: return game.race.clock > 1.6)
	var shown := 0
	for i in game.replay.frames.size():
		await physics_frame
		shown += int(game.racer.rules.webbed) + int(game.rival.rules.webbed)
	var due: int = game.replay.webbed.reduce(func(sum: int, both: Array) -> int: return sum + int(both[0]) + int(both[1]), 0)
	_check(due > 4 * RaceCar.WEB_LASTS * 60 and absi(shown - due) < 5, "and the replay shows it (%d ticks of %d)" % [shown, due])
	DirAccess.remove_absolute(Menu.settings)
	game.queue_free()
	await process_frame


func _until(done: Callable) -> void:
	while not done.call():
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed = failed or not ok
