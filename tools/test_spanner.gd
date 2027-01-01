extends SceneTree
## Checks the spanner in the garage on every track: it crosses every lane, goes through nothing, ends out of reach, can be
## seen from up in the corner, and depends on nothing but the race clock. Then real races with it. No GPU.
## Run: godot --headless --path . -s tools/test_spanner.gd

const TICK := 1.0 / 60
var level: Level = Level.all.filter(func(l: Level) -> bool: return l.animal == Spanner)[0]
var failed := false


func _initialize() -> void:
	var room := level.room()
	root.add_child(room)
	var spanner := Spanner.create()
	root.add_child(spanner)
	await process_frame
	_hangs(spanner)
	for lanes in [1, 2, 3, 4]:
		print("--- %d lane%s" % [lanes, "" if lanes == 1 else "s"])
		level.use_track(room, lanes)
		await physics_frame
		await physics_frame
		_flight(room, level.track(lanes), lanes)
		_cars(spanner, level.track(lanes), lanes)
	_clock(spanner)
	room.free()
	spanner.free()
	await _race()
	print("FAILED" if failed else "All spanner checks passed")
	quit(1 if failed else 0)


func _hangs(spanner: Spanner) -> void:
	var thing: Node3D = get_nodes_in_group("moves")[0]
	var hung: Transform3D = thing.get_meta("still")
	spanner.crossings = [5.0]
	spanner.show_at(0, Vector3.ZERO)
	_check(get_nodes_in_group("moves").size() == 1 and thing.transform.is_equal_approx(hung) and thing.position.y > 14, "it hangs on the pegboard until it falls")
	spanner.show_at(20, Vector3.ZERO)
	_check(thing.position.y < 9.5 and thing.position.z > -20, "and stays on the front of the bench afterwards")


## The whole way down and across, against the bench, everything on it and the plastic.
func _flight(room: Node3D, track: Track, lanes: int) -> void:
	var lowest := INF
	var onto := INF       # lowest corner over the track, above its rails
	var through := {}
	var jump := 0.0
	var seen := 0
	var over := 0
	var behind := false
	var across := false
	var before := Spanner.pose(0).origin
	var space := room.get_world_3d().direct_space_state
	var box := BoxShape3D.new()
	box.size = Spanner.HALF * 2 - Vector3.ONE * 0.04
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.collision_mask = Racer.ROOM | Racer.TRACK
	var z := track.pose(Spanner.place_on(track)).origin.z
	for i in int(Spanner.KEYS[-1][0] / TICK) + 1:
		var since := i * TICK
		var at := Spanner.pose(since)
		jump = maxf(jump, at.origin.distance_to(before))
		before = at.origin
		query.transform = at
		for hit: Dictionary in space.intersect_shape(query):
			through[str((hit.collider as Node).get_parent().name)] = since
		var reach := 0.0
		for k in [-1, 1]:
			for m in [-1, 1]:
				for n in [-1, 1]:
					var corner := at * (Spanner.HALF * Vector3(k, m, n))
					lowest = minf(lowest, corner.y)
					if absf(corner.z - z) < Track.half_width(lanes):
						onto = minf(onto, corner.y - GarageLayout.HI - Track.RAIL_H)
		var on_track := absf(at.origin.z - z) < Track.half_width(lanes)
		behind = behind or at.origin.z < z - Track.half_width(lanes)
		across = across or behind and at.origin.z > z + Track.half_width(lanes)
		if on_track:
			over += 1
			var ray := PhysicsRayQueryParameters3D.create(GarageLayout.WHOLE_ROOM_FROM, at.origin, Racer.ROOM)
			seen += int(space.intersect_ray(ray).is_empty())
	_check(behind and across, "it comes from behind the track and crosses it")
	_check(lowest > GarageLayout.BENCH_Y - 0.001 and onto > -0.01, "never into the bench (%.3f above it) or the track (%.3f above the rails)" % [lowest - GarageLayout.BENCH_Y, onto])
	_check(through.is_empty(), "nor through anything on the way %s" % [through])
	_check(jump < 0.4, "it never jumps (%.2f a tick at most, as it drops from the hook)" % jump)
	_check(seen > over * 0.6, "the replay camera sees most of the crossing (%d%%)" % (100 * seen / maxi(over, 1)))


func _cars(spanner: Spanner, track: Track, lanes: int) -> void:
	spanner.crossings = [0.0]
	var place := Spanner.place_on(track)
	var hit := range(lanes).map(func(lane: int) -> float:
		var ticks := 0
		for i in int(6 / TICK):
			ticks += int(range(-8, 9).any(func(k: int) -> bool: return spanner.trips(i * TICK, track.pose(place + k * 0.25, Track.lane_offset(lanes, lane)))))
		return ticks * TICK)
	_check(hit.all(func(seconds: float) -> bool: return seconds > 0.2 and seconds < 1.4), "it blocks each lane for a moment %s s" % [hit.map(func(s: float) -> String: return "%.2f" % s)])
	var free := [-1.0, 0.5, Spanner.CLEAR, 30.0].all(func(clock: float) -> bool: return range(int(track.length * 4)).all(func(s: int) -> bool:
		return range(lanes).all(func(lane: int) -> bool: return not spanner.trips(clock, track.pose(s / 4.0, Track.lane_offset(lanes, lane))))))
	_check(free, "and at other times, and where it comes to rest, it's out of reach")
	var early := range(int(Spanner.CLEAR / TICK)).filter(func(i: int) -> bool:
		return range(lanes).any(func(lane: int) -> bool: return range(-8, 9).any(func(k: int) -> bool: return spanner.trips(i * TICK, track.pose(place + k * 0.25, Track.lane_offset(lanes, lane))))))
	_check(early[0] * TICK > Spanner.WARNED + 0.5 and spanner.in_the_way(early[0] * TICK) and spanner.in_the_way(early[-1] * TICK), "not until well after the clang, and the bot watches it all that time (%.2f to %.2f s)" % [early[0] * TICK, early[-1] * TICK])
	_check(not spanner.in_the_way(0) and not spanner.in_the_way(Spanner.CLEAR), "but no longer")


func _clock(spanner: Spanner) -> void:
	print("--- the race clock")
	spanner.crossings = [2.0]
	var there := range(100).map(func(i: int) -> Transform3D:
		spanner.show_at(i * 0.07, Vector3.ZERO)
		return spanner.transform)
	var again := range(99, -1, -1).all(func(i: int) -> bool:
		spanner.show_at(i * 0.07, Vector3.ONE)
		return spanner.transform.is_equal_approx(there[i]))
	_check(again, "it's in the same place whenever it's asked about the same moment")
	var track := level.track()
	var once := range(1000).all(func(_i: int) -> bool:
		var plan := Spanner.think_ahead(track, 3)
		return plan.size() == 1 and plan[0][0] > 0 and plan[0][0] < 3 * track.length)
	_check(once, "it's planned once in a race")
	var cars: Array[Racer] = [Racer.new(track, Track.lane_offset(2, 0))]
	spanner.crossings = []
	cars[0].rules.dist = 401
	for i in int(Spanner.AGAIN * 60):   # a car that dawdles just there
		spanner.decide(i * TICK, [[400.0, 0]], cars)
	_check(spanner.crossings.size() == 1, "a car that comes near drops it, and only once")
	cars[0].free()


## Real races, with the spanner dropped in front of a car.
func _race() -> void:
	print("--- in the game")
	var game: Node = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	Engine.time_scale = 4   # the same ticks, only sooner
	await _ticks(2)
	AudioServer.set_bus_mute(0, true)
	seed(2)
	game.menu.level = Level.all.find(level)
	game.menu.laps = 1
	game.menu.mode = Menu.Mode.FREE_RIDE
	game._line_up()
	await _ticks(2)
	var off := 0
	for try in 20:
		game._start_race()
		game.race.clock = 0
		game.driver = func() -> bool: return true
		await _ticks(2)
		game.cat_plan = []
		game.cat.crossings = [game.race.clock - 0.8 - try * 0.1]
		game.racer.rules.dist = game.cat_place - 18
		game.racer.rules.speed = 18
		for i in 70:
			await physics_frame
			if game.racer.rules.state != RaceCar.State.DRIVING:
				off += 1
				break
			if game.racer.rules.dist > game.cat_place + 3:
				break
	_check(off >= 3 and off < 17, "holding space past the spanner ends badly some of the time (%d of 20)" % off)

	game.menu.mode = Menu.Mode.RACE
	game._line_up()
	var crashed := 0
	var passed := 0
	for ahead: int in [60, 70, 80]:
		game._start_race()
		game.race.clock = 0
		game.driver = func() -> bool: return false
		await _ticks(2)
		game.rival.rules.dist = game.cat_place - 90
		game.rival.rules.speed = 18
		game.cat_plan = [[game.cat_place - ahead, 1]]
		for i in 60 * 14:
			await physics_frame
			if game.rival.rules.state != RaceCar.State.DRIVING:
				crashed += 1
				break
			if game.rival.rules.dist > game.cat_place + 5:
				passed += 1
				break
		_check(game.cat.crossings.size() == 1, "falls when a car comes near")
	_check(passed == 3 and crashed == 0, "the robot lets it go by (%d of 3)" % passed)
	Engine.time_scale = 1   # sounds don't hurry along with the race
	for late: float in [0.0, 0.6]:   # the PC that joined hears of it after it began
		game._start_race()
		game.race.clock = 0
		await _ticks(30)
		game.cat._voice.stop()
		game.cat_plan = []
		game.cat.crossings = [game.race.clock - late]
		await _ticks(2)
		_check(game.cat._voice.playing, "clatters even if the news of it comes %.1f s late" % late)
		await _ticks(300)
		_check(not game.cat._voice.playing, "and only once")
	game.free()


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed = failed or not ok
