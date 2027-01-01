extends SceneTree
## Checks the Laundry's suds on every track: when they come and go, in which lanes, that they slip like oil, how the washer shakes,
## that every bot takes them, and a whole race with its replay. No GPU, under a minute.
## Run: godot --headless --path . -s tools/test_suds.gd

const DT := 1.0 / 60
const RACES := 16
var level: Level = Level.all.filter(func(l: Level) -> bool: return l.animal == Suds)[0]
var failed := false


func _initialize() -> void:
	var suds := Suds.create()
	root.add_child(suds)
	for lanes in [1, 2, 3, 4]:
		suds.use_track(level.track(lanes), lanes)
		print("--- %d lane%s" % [lanes, "" if lanes == 1 else "s"])
		_lie(suds, lanes)
	_sets_off(suds)
	suds.free()
	_slips()
	await _shakes()
	_bots()
	await _in_the_game()
	print("FAILED" if failed else "All suds checks passed")
	quit(1 if failed else 0)


func _lie(suds: Suds, lanes: int) -> void:
	var track := level.track(lanes)
	suds.crossings = [5.0]
	var all := range(lanes)
	var covered := func(clock: float) -> Array: return all.filter(func(lane: int) -> bool: return suds.lies(clock, lane))
	_check(covered.call(4.9) == [] and covered.call(5 + Suds.SPILLS) == [], "no suds before the washer spills them")
	_check(covered.call(5 + 4.0) == all, "after 4 seconds they're in every lane")
	_check(covered.call(5 + Suds.GONE) == [], "and later in none")
	var car := RaceCar.new(track, 0)
	var place := Suds.place_on(track)
	var at := func(dist: float) -> bool:
		car.dist = dist
		return suds.catches(10, 0, car)
	_check(at.call(place) and at.call(place + track.length * 2) and not at.call(place - Suds.LONG) and not at.call(place + Suds.LONG), "a car runs through them only where they lie")
	_check(track.pose(place).origin.distance_to(Vector3(Suds.AT.x, LaundryLayout.LO, Suds.AT.y)) < 0.1, "on the front straight, in front of the washer")
	# What is drawn covers each lane there, and no more of the track than is slippery
	var mesh := suds._foam.mesh.surface_get_arrays(0)
	var most := all.map(func(_lane: int) -> float: return 0.0)
	var high := 0.0
	for i: int in mesh[Mesh.ARRAY_VERTEX].size():
		var p: Vector3 = mesh[Mesh.ARRAY_VERTEX][i]
		var foam: Vector2 = mesh[Mesh.ARRAY_TEX_UV2][i]
		for lane: int in lanes:
			if foam.x > 0.1 and absf(p.z - Suds.AT.y + Track.lane_offset(lanes, lane)) < Track.LANE / 2:
				most[lane] = maxf(most[lane], absf(p.x - Suds.AT.x))
				high = maxf(high, foam.y)
	_check(most.all(func(far: float) -> bool: return absf(far - Suds.LONG / 2) < 0.6), "the foam in each lane is about as long as what's slippery: %s either way" % [most])
	_check(high < ToyCar.SIZE.y / 2, "and doesn't hide a car (%.2f)" % high)


func _sets_off(suds: Suds) -> void:
	print("--- setting off")
	var track := level.track(2)
	var place := Suds.place_on(track)
	var right := Suds.think_ahead(track, 1).is_empty()
	for i in 50:
		for laps in [3, 5, 10]:
			var plan := Suds.think_ahead(track, laps)
			var lap: float = (plan[0][0] + 80) / track.length
			right = right and plan.size() == 1 and lap > 1 and lap < laps
	_check(right, "once in every race, never before the first lap is nearly done, and not at all in a race of one lap")
	var soonest := INF
	for care: float in [0.5, 0.65, 0.9, 1.0]:   # from the slowest bot to the best anyone can do
		for late: float in [68, 76]:
			var time := 0.0
			var car := RaceCar.new(track, 0)
			var pilot := Autopilot.new(track, care)
			car.put_at(Race.START)
			while car.dist < place + track.length - Suds.LONG / 2:
				car.step(DT, pilot.gas(car))
				time += DT if car.dist > place + track.length - late else 0.0
			soonest = minf(soonest, time)
			_check(time < 7, "at %.2f of the grip, the first car has %.1f seconds from the first noise until it gets there" % [care, time])
	suds.use_track(track, 4)
	suds.crossings = [0.0]
	_check(range(4).all(func(lane: int) -> bool: return suds.lies(soonest, lane)), "and then they lie there already")
	var cars: Array[Racer] = []
	for lane in 2:
		cars.append(Racer.new(track, Track.lane_offset(2, lane)))
	suds.crossings = []
	for i in 4000:   # the second car stays 1.5 laps behind
		cars[0].rules.dist = i * 0.25
		cars[1].rules.dist = i * 0.25 - 200
		suds.decide(i / 60.0, [[190.0]], cars)
	_check(suds.crossings.size() == 1 and absf(suds.crossings[0] - 190 * 4 / 60.0) < 0.1, "only the first car sends them, once")
	for car in cars:
		car.free()


func _slips() -> void:
	print("--- suds and a car")
	var track := level.track(2)
	var race := Race.new([RaceCar.new(track, 0), RaceCar.new(track, 0)] as Array[RaceCar], 3)
	race.stage = Race.Stage.RACING
	race.clock = 10
	race.lather(0)
	var on := [9.9, 10.0, 11.9, 12.1].map(func(now: float) -> Array:
		race.apply_abilities(now)
		return [race.cars[0].oily, race.cars[0].sudsy])
	_check(on == [[false, false], [true, true], [true, true], [false, false]], "they make it slip for %.0f seconds" % RaceCar.SUDS_LAST)
	race.slips[0] = 11
	race.apply_abilities(13)
	_check(race.cars[0].oily and not race.cars[0].sudsy and not race.cars[1].oily, "oil lasts longer, and looks like oil")
	race.cars[1].state = RaceCar.State.FLYING
	race.lather(1)
	_check(race.suds[1] == -INF, "not a car in the air")
	race.start()
	_check(race.suds[0] == -INF, "and a new race starts clean")
	# Someone who uses all the grip there is, and lets go a fifth of a second late
	var ends := {}
	for slips: bool in [false, true]:
		var car := RaceCar.new(track, 0)
		var pilot := Autopilot.new(track, 1.0)
		var asked := []
		var left := 0.0
		car.put_at(Race.START)
		while car.dist < track.length * 1.5 and car.state == RaceCar.State.DRIVING:
			if slips and absf(car.dist - track.length - Suds.place_on(track)) < Suds.LONG / 2:
				left = RaceCar.SUDS_LAST
			asked.append(pilot.gas(car))
			car.oily = left > 0
			car.step(DT, asked.pop_front() if asked.size() > 12 else true)
			left -= DT
		ends[slips] = car.state
	_check(ends[false] == RaceCar.State.DRIVING and ends[true] == RaceCar.State.FLYING, "they throw off a fast driver who lets go as late as usual")


func _shakes() -> void:
	print("--- the washer")
	var room := level.room()
	root.add_child(room)
	level.use_track(room, 2)
	var suds := Suds.create()
	root.add_child(suds)
	await process_frame
	suds.use_track(level.track(2), 2)
	var things := get_nodes_in_group("moves")
	_check(things.size() > 15 and things.any(func(thing: Node) -> bool: return thing.name == "WasherDrum") and things.any(func(thing: Node) -> bool: return thing.name.begins_with("rubber_duck")), "the washer and what stands on it can shake: %d parts" % things.size())
	suds.crossings = [3.0]
	var furthest := 0.0
	var most := {}
	for i in 900:
		suds.show_at(i * DT, Vector3.ZERO)
		for thing: Node3D in things:
			var still: Transform3D = thing.get_meta("still")
			var off := 0.0
			for corner: Vector3 in [Vector3(-5.5, 0, 0), Vector3(2.5, 9.6, 0), Vector3(-5.5, 9.6, -8)]:   # of the washer
				off = maxf(off, ((thing.transform * still.affine_inverse()) * corner).distance_to(corner))
			furthest = maxf(furthest, off)
			if off > 0.0001:
				most[i] = true
	_check(furthest > 0.03 and furthest < 0.15, "it shakes, but not into its own loops (%.2f at most)" % furthest)
	_check(most.keys().min() >= 3 * 60 and most.keys().max() < (3 + Suds.SHAKES) * 60 + 1, "only during its noise")
	_check(things.all(func(thing: Node3D) -> bool: return thing.transform == thing.get_meta("still")), "and stands exactly where it did afterwards")
	_check(absf((load(Suds.SPIN) as AudioStream).get_length() - Suds.SHAKES) < 0.1, "the noise lasts as long")
	room.free()
	suds.free()


## RACES of 3 laps on each difficulty, with suds and without. The car in front sends them, and that's the bot.
func _bots() -> void:
	print("--- the bots")
	var track := level.track(2)
	for difficulty: String in Autopilot.CARE:
		var crashes := {false: 0, true: 0}
		var times := {false: 0.0, true: 0.0}
		var met := 0
		for with: bool in crashes:
			for n in RACES:
				seed(n)
				var bot := Autopilot.new(track, Autopilot.CARE[difficulty])
				bot.plan_abilities(track, Track.lane_offset(2, 1), 3, [])
				if difficulty == "Easy":
					bot.plan_blunders(track, Track.lane_offset(2, 1), 3)
				var race := _race(track, bot, with)
				crashes[with] += race.cars[1].crashes
				times[with] += race.total_time(1) / RACES
				met += int(race.suds[1] > 0)
		_check(met == RACES and crashes[true] <= crashes[false] + 1 and absf(times[true] - times[false]) < 1.0,
			"%s, %d races: %.2f s and %d crashes without suds, %.2f s and %d with" % [difficulty, RACES, times[false], crashes[false], times[true], crashes[true]])


## The bot alone in lane 1, as game.gd drives it. A crash costs about as long as in the game.
func _race(track: Track, bot: Autopilot, with: bool) -> Race:
	var suds := Suds.new()
	suds.use_track(track, 2)
	var plan := Suds.think_ahead(track, 3) if with else []
	var race := Race.new([RaceCar.new(track, Track.lane_offset(2, 0)), RaceCar.new(track, Track.lane_offset(2, 1))] as Array[RaceCar])
	race.start()
	race.stage = Race.Stage.RACING
	race.clock = 0
	race.out = [0]
	var car := race.cars[1]
	var air := 0.0
	while race.stage == Race.Stage.RACING and race.clock < 300:
		bot.use_abilities(race, 1, suds.in_the_way(race.clock), suds.like_oil(race.clock))
		var before := car.state
		car.step(DT, race.can_drive(1) and bot.gas(car))
		if car.state == RaceCar.State.FLYING:
			air = 0.0 if before == RaceCar.State.DRIVING else air + DT
			if air > 0.9:
				car.land()
		race.step(DT)
		if race.stage == Race.Stage.RACING:
			if plan and suds.crossings.is_empty() and car.dist > plan[0][0]:
				suds.crossings.append(race.clock)
			if suds.catches(race.clock, 1, car):
				race.lather(1)
			race.apply_abilities(race.clock)
	suds.free()
	return race


## A whole race against the bot, and its replay.
func _in_the_game() -> void:
	print("--- in a race")
	Menu.settings = "user://test_suds.cfg"
	DirAccess.remove_absolute(Menu.settings)
	var game: Node = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	var pilot := Autopilot.new(level.track(2), 0.55)
	pilot.plan_abilities(level.track(2), 0, 3, [])
	game.driver = func() -> bool:
		pilot.use_abilities(game.race, 0, false, game.cat.like_oil(game.cat_clock))
		return pilot.gas(game.racer.rules)
	game.menu.level = Level.all.find(level)
	game.menu.mode = Menu.Mode.RACE
	game.menu.difficulty = "Normal"
	game.menu.laps = 3
	game._line_up()
	game.race.clock = 0
	var caught := [0, 0]
	var was := [false, false]
	var blasts := 0
	Engine.time_scale = 4
	Engine.physics_ticks_per_second = 240   # so that every tick is still a 60th of a second of the race
	while game.race.stage != Race.Stage.FINISHED:
		await physics_frame
		for lane in 2:
			var car: RaceCar = game.racers[lane].rules
			blasts += int(car.state != RaceCar.State.DRIVING)
			caught[lane] += int(car.sudsy and not was[lane])
			was[lane] = car.sudsy
	_check(game.cat.crossings.size() == 1, "the washer spins once")
	_check(caught == [1, 1], "each car runs through the suds once: %s" % [caught])
	_check(blasts == 0, "nobody flies off, the bot included")
	await _until(func() -> bool: return game.race.clock > 1.6)
	var shown := 0
	for i in game.replay.frames.size():
		await physics_frame
		shown += int(game.racer.rules.sudsy) + int(game.rival.rules.sudsy)
	var due: int = game.replay.sudsy.reduce(func(sum: int, both: Array) -> int: return sum + int(both[0]) + int(both[1]), 0)
	_check(due > 2 * RaceCar.SUDS_LAST * 60 and absi(shown - due) < 5, "and the replay shows it (%d ticks of %d)" % [shown, due])
	Engine.time_scale = 1
	Engine.physics_ticks_per_second = 60
	DirAccess.remove_absolute(Menu.settings)
	game.queue_free()
	await process_frame


func _until(done: Callable) -> void:
	while not done.call():
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed = failed or not ok
