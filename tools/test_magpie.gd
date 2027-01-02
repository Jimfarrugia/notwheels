extends SceneTree
## Checks the magpie at Uluru: it flies through nothing, crosses every lane alike just above the rails, the bots get past it,
## and it depends on nothing but the race clock. No GPU.
## Run: godot --headless --path . -s tools/test_magpie.gd

var level: Level = Level.all.filter(func(l: Level) -> bool: return l.animal == Magpie)[0]
var failed := false


func _initialize() -> void:
	var bird := Magpie.create()
	root.add_child(bird)
	await _touches_nothing(bird)
	for lanes in [1, 2, 3, 4]:
		print("--- %d lane%s" % [lanes, "" if lanes == 1 else "s"])
		bird.use_track(level.track(lanes), lanes)
		_swoops(bird, lanes)
	_sets_off(bird)
	_bots(bird)
	bird.free()
	await _in_the_game()
	print("FAILED" if failed else "All magpie checks passed")
	quit(1 if failed else 0)


## All its way there and home, against everything in the room.
func _touches_nothing(bird: Magpie) -> void:
	var room := level.room()
	root.add_child(room)
	level.use_track(room, 4)
	await physics_frame
	await physics_frame
	var space := room.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 0.5
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.collision_mask = Racer.ROOM | Racer.TRACK
	var through := {}
	bird.use_track(level.track(4), 4)
	for tick in int(Magpie.HOME * 30):
		var since := tick / 30.0
		query.transform.origin = bird.pose(since).origin
		if since < Magpie.SKIMS - 0.1 or since > Magpie.CLIMBS + 0.1:   # it's just over the rails between
			for hit: Dictionary in space.intersect_shape(query):
				through[str((hit.collider as Node).get_parent().name)] = snappedf(since, 0.1)
	_check(through.is_empty(), "it flies through nothing in the room, nor four lanes %s" % [through])
	room.free()


func _swoops(bird: Magpie, lanes: int) -> void:
	const START := 5.0
	var track := level.track(lanes)
	var place := Magpie.place_on(track)
	bird.crossings = [START]
	var low := INF
	var jump := 0.0
	var first := INF
	var last := 0.0
	var before := bird.pose(INF).origin
	var blocked := []
	blocked.resize(lanes)
	blocked.fill(0.0)
	for tick in int((START + Magpie.HOME + 2) * 60):
		var clock := tick / 60.0
		var at: Vector3 = bird.pose(bird._progress(clock).since).origin
		jump = maxf(jump, at.distance_to(before))
		before = at
		if clock - START >= Magpie.SKIMS and clock - START < Magpie.CLIMBS:
			var over := track.pose(place).affine_inverse() * at
			low = minf(low, over.y - 0.37 - Track.RAIL_H)   # its belly
		for lane in lanes:
			if bird.trips(clock, track.pose(place, Track.lane_offset(lanes, lane))):
				blocked[lane] += 1 / 60.0
				first = minf(first, clock)
				last = clock
	_check(low > -0.05 and low < 0.15, "its belly passes just over the rails (%.3f)" % low)
	_check(blocked.all(func(s: float) -> bool: return s > 0.4) and blocked.max() - blocked.min() < 0.15, "it blocks every lane alike: %s s" % [blocked.map(func(s: float) -> float: return snappedf(s, 0.01))])
	_check(first - START > 2.5, "not until %.1f s after it calls" % (first - START))
	_check(jump < 0.6, "it never jumps (%.2f a tick)" % jump)
	_check(bird.in_the_way(first) and bird.in_the_way(last) and not bird.in_the_way(START - 1) and not bird.in_the_way(START + Magpie.CLIMBS), "the bot watches it as long as it's dangerous")
	bird.crossings = []
	_check(range(int(track.length * 2)).all(func(i: int) -> bool: return not bird.trips(3.0, track.pose(i * 0.5))), "and it's in no car's way at other times")


## When it sets off, and that two of the same race agree.
func _sets_off(bird: Magpie) -> void:
	print("--- setting off")
	var track := level.track(2)
	var cars: Array[Racer] = [Racer.new(track, Track.lane_offset(2, 0)), Racer.new(track, Track.lane_offset(2, 1))]
	var count := 0
	var fine := true
	for i in 3000:
		var plan := Magpie.think_ahead(track, 3)
		count += plan.size()
		fine = fine and plan.size() in [1, 2] and Magpie.think_ahead(track, 1).size() == 1
	_check(fine and count > 4200 and count < 4800, "once or twice in a race of three laps, and always in one of a single lap (%.2f)" % (count / 3000.0))
	bird.crossings = []
	for i in 1000:
		cars[1].rules.dist = i
		bird.decide(i / 20.0, [[400.0, 1], [410.0, 1]], cars)
	_check(bird.crossings.size() == 1, "a car that comes near sends it, and not again while it's out")
	for car in cars:
		car.free()


## Every bot, sent past it at many moments.
func _bots(bird: Magpie) -> void:
	print("--- the bots")
	var hurt := 0
	var tries := 0
	var slowest := 0.0
	var reckless := 0
	for lanes: int in [2, 4]:
		var track := level.track(lanes)
		var place := Magpie.place_on(track)
		bird.use_track(track, lanes)
		for care: float in [0.5, 0.6, 0.65, 0.9, INF]:   # the last never looks at the bird
			var pilot := Autopilot.new(track, minf(care, 0.9))
			for ahead in range(20, 100, 8):
				var lane: int = ahead / 4 % lanes
				var took := []
				for counts: bool in [false, true]:
					var car := RaceCar.new(track, Track.lane_offset(lanes, lane))
					car.put_at(place - 100)
					car.speed = 17
					bird.crossings = []
					var clock := 0.0
					var off := false
					while car.dist < place + 10 and clock < 40 and not off:
						clock += 1.0 / 60
						if counts and not bird.crossings and car.dist > place - ahead:
							bird.crossings = [clock]
						var gap := place - car.dist
						var lets_go := care < 1 and bird.in_the_way(clock) and gap > 1.2 and gap < Magpie.SEEN_FROM and bird.catches(clock, gap, car.speed)
						car.step(1.0 / 60, pilot.gas(car) and not lets_go)
						off = bird.trips(clock, track.pose(car.dist, car.offset))
					took.append(clock)
					if care < 1:
						hurt += int(off)
					else:
						reckless += int(off)
				if care < 1:
					tries += 1
					slowest = maxf(slowest, took[1] - took[0])
	_check(hurt <= tries * 0.05, "it hits the bots hardly ever (%d of %d)" % [hurt, tries])
	_check(slowest < 3, "and holds them up for %.1f s at most" % slowest)
	_check(reckless >= 2, "but a driver who doesn't look gets hit (%d of 20)" % reckless)


## In the real game: it sits, swoops, and wrecks a fast car.
func _in_the_game() -> void:
	print("--- in the game")
	Menu.settings = "user://test_magpie.cfg"
	DirAccess.remove_absolute(Menu.settings)
	var game: Node = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	AudioServer.set_bus_mute(0, true)
	await _ticks(2)
	game.menu.level = Level.all.find(level)
	game.menu.mode = Menu.Mode.FREE_RIDE
	game.menu.laps = 1
	game._line_up()
	game._start_race()
	game.race.clock = 0
	game.cat_plan = []
	game.driver = func() -> bool: return false
	await _ticks(30)
	var bird: Magpie = game.cat
	_check(bird.position.distance_to(Magpie.PERCHES[0]) < 0.01, "it sits in the outer oak")
	Engine.time_scale = 4   # the same ticks, only sooner
	game.racer.rules.put_at(game.cat_place - 3.0)
	bird.crossings = [game.race.clock]
	while game.race.clock < bird.crossings[0] + 7:
		await physics_frame
	_check(game.racer.rules.state == RaceCar.State.DRIVING, "a car that has stopped short of it is spared")
	_check(bird.position.distance_to(Magpie.PERCHES[1]) < 0.01, "then it sits in the inner oak")
	bird.crossings = [game.race.clock]
	var off := 0.0
	var flew := false
	for i in 60 * 2:
		if not off:   # always just driving under it
			game.racer.rules.put_at(game.cat_place)
			game.racer.rules.speed = 15
		await physics_frame
		flew = flew or game.racer.rules.state == RaceCar.State.FLYING
		if not off and game.racer.rules.state != RaceCar.State.DRIVING:
			_check(game.racer.rules.state == RaceCar.State.WRECKED and not game.racer.visible, "it explodes on the spot")
			off = game.race.clock - bird.crossings[0]
	_check(off > Magpie.SKIMS and off < Magpie.CLIMBS and not flew, "one that drives into it explodes without flying off, %.2f s after it calls" % off)
	DirAccess.remove_absolute(Menu.settings)
	game.queue_free()
	await process_frame


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed = failed or not ok
