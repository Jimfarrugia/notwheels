extends SceneTree
## Checks the crash cymbal in the recording studio: on every track its edges come down to just above the rails on all lanes alike,
## it touches nothing in the room, the bots get past it, and it depends on nothing but the race clock. No GPU.
## Run: godot --headless --path . -s tools/test_crash_cymbal.gd

var level: Level = Level.all.filter(func(l: Level) -> bool: return l.animal == CrashCymbal)[0]
var failed := false


func _initialize() -> void:
	var cymbal := CrashCymbal.create()
	root.add_child(cymbal)
	await _touches_nothing()
	_swings()
	for lanes in [1, 2, 3, 4]:
		print("--- %d lane%s" % [lanes, "" if lanes == 1 else "s"])
		cymbal.use_track(level.track(lanes), lanes)
		_rocks(cymbal, lanes)
	_sets_off(cymbal)
	_bots(cymbal)
	cymbal.free()
	await _in_the_game()
	print("FAILED" if failed else "All crash cymbal checks passed")
	quit(1 if failed else 0)


## From one edge down to the other, against everything in the room.
func _touches_nothing() -> void:
	var room := level.room()
	root.add_child(room)
	level.use_track(room, 4)
	await physics_frame
	await physics_frame
	var space := room.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 0.03
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.collision_mask = Racer.ROOM | Racer.TRACK
	var through := {}
	for step in 9:
		var at := CrashCymbal.pose(lerpf(-CrashCymbal.TILT, CrashCymbal.TILT, step / 8.0))
		for out: float in [0.3, 0.45, 0.6, 0.8, 1.0]:
			for k in 24:
				query.transform.origin = at * (Vector3(out * CrashCymbal.RADIUS, -CrashCymbal.BOW * out * out, 0).rotated(Vector3.UP, TAU * k / 24))
				for hit: Dictionary in space.intersect_shape(query):
					through[str((hit.collider as Node).get_parent().name)] = out
	_check(through.is_empty(), "it touches nothing in the room, nor four lanes %s" % [through])
	room.free()


## Back and forth without resting at an end, and no jerk where it starts to die.
func _swings() -> void:
	var longest := 0
	var run := 0
	for tick in int((CrashCymbal.crossing_time() + CrashCymbal.DIES) * 1000):
		run = run + 1 if absf(CrashCymbal._angle(tick / 1000.0)) > 0.99 * CrashCymbal.TILT else 0
		longest = maxi(longest, run)
	var plain := CrashCymbal.TURN * acos(0.99) / PI
	_check(longest / 1000.0 < plain + 0.01, "it never rests at an end (within 1%% of full tilt for %.2f s, a plain swing %.2f s)" % [longest / 1000.0, plain])
	const H := 0.001
	var ends := CrashCymbal.crossing_time()
	var jerk := absf(CrashCymbal._angle(ends + H) - 2 * CrashCymbal._angle(ends) + CrashCymbal._angle(ends - H)) / H
	_check(jerk < 0.05, "its speed doesn't jerk as it starts to die (%.3f)" % jerk)


## How far its edge is above the rails at this moment, where it's lowest.
func _clear(cymbal: CrashCymbal, track: Track, clock: float) -> float:
	var at := CrashCymbal.pose(CrashCymbal._angle(cymbal._progress(clock).since)).affine_inverse()
	var least := INF
	for rail in cymbal.lanes + 1:
		for along in range(-15, 16):
			var side := (rail - cymbal.lanes / 2.0) * (Track.LANE + Track.RAIL)
			var top := at * (track.pose(CrashCymbal.place_on(track) + along * 0.2, side) * Vector3(0, Track.RAIL_H, 0))
			var out := Vector2(top.x, top.z).length() / CrashCymbal.RADIUS
			if out < 1:
				least = minf(least, -CrashCymbal.BOW * out * out - 0.035 - top.y)
	return least


func _rocks(cymbal: CrashCymbal, lanes: int) -> void:
	const START := 5.0
	var track := level.track(lanes)
	var place := CrashCymbal.place_on(track)
	cymbal.crossings = [START]
	var clear := INF
	var jump := 0.0
	var first := INF
	var last := 0.0
	var before := 0.0
	var blocked := []   # seconds that each lane is, at the near edge and the far one
	for lane in lanes:
		blocked.append([0.0, 0.0])
	for tick in int((START + CrashCymbal.crossing_time() + 4) * 60):
		var clock := tick / 60.0
		if tick % 3 == 0:
			clear = minf(clear, _clear(cymbal, track, clock))
		var angle := CrashCymbal._angle(cymbal._progress(clock).since)
		jump = maxf(jump, absf(angle - before))
		before = angle
		for lane in lanes:
			for end in 2:
				if range(5).any(func(k: int) -> bool: return cymbal.trips(clock, track.pose(place + (2 * end - 1) * (1.6 + 0.3 * k), Track.lane_offset(lanes, lane)))):
					blocked[lane][end] += 1 / 60.0
					first = minf(first, clock)
					last = clock
	_check(clear > 0.0 and clear < 0.06, "its edge comes down to just above the rails (%.3f)" % clear)
	var all := blocked.map(func(lane: Array) -> float: return lane[0] + lane[1])   # each edge only briefly: a slow swing is down once or twice at each end
	_check(blocked.all(func(lane: Array) -> bool: return lane[0] > 0.15 and lane[1] > 0.15) and all.max() - all.min() < 0.25, "it blocks every lane alike, before and behind: %s s" % [all.map(func(s: float) -> float: return snappedf(s, 0.01))])
	_check(first - START > 1.0, "but not until %.1f s after the first kick" % (first - START))
	_check(last - START - CrashCymbal.CRASHES < 3.0, "nor longer than 3 seconds after the crash (%.1f)" % (last - START - CrashCymbal.CRASHES))
	_check(jump < 0.075, "it never jumps (%.3f a tick)" % jump)
	_check(cymbal.in_the_way(first) and cymbal.in_the_way(last) and not cymbal.in_the_way(START - 1) and not cymbal.in_the_way(START + CrashCymbal.crossing_time()), "the bot watches it as long as it's dangerous")
	cymbal.crossings = []
	_check(range(int(track.length * 2)).all(func(i: int) -> bool: return not cymbal.trips(3.0, track.pose(i * 0.5))) and _clear(cymbal, track, 3.0) > 0.9, "and it hangs well clear at other times")


## When it sets off, and that two of the same race agree.
func _sets_off(cymbal: CrashCymbal) -> void:
	print("--- setting off")
	var track := level.track(2)
	var cars: Array[Racer] = [Racer.new(track, Track.lane_offset(2, 0)), Racer.new(track, Track.lane_offset(2, 1))]
	var count := 0
	var fine := true
	for i in 3000:
		var plan := CrashCymbal.think_ahead(track, 3)
		count += plan.size()
		fine = fine and plan.size() in [1, 2] and CrashCymbal.think_ahead(track, 1).size() == 1
	_check(fine and count > 4200 and count < 4800, "once or twice in a race of three laps, and always in one of a single lap (%.2f)" % (count / 3000.0))
	cymbal.crossings = []
	for i in 1000:
		cars[1].rules.dist = i
		cymbal.decide(i / 20.0, [[400.0, 1], [410.0, 1]], cars)
	_check(cymbal.crossings.size() == 1, "a car that comes near sends it, and not again while it's rocking")
	for car in cars:
		car.free()


## Every bot, sent past it at many moments.
func _bots(cymbal: CrashCymbal) -> void:
	print("--- the bots")
	var hurt := 0
	var tries := 0
	var slowest := 0.0
	var reckless := 0
	for lanes: int in [2, 4]:
		var track := level.track(lanes)
		var place := CrashCymbal.place_on(track)
		cymbal.use_track(track, lanes)
		for care: float in [0.5, 0.6, 0.65, 0.9, INF]:   # the last never looks at the cymbal
			var pilot := Autopilot.new(track, minf(care, 0.9))
			for ahead in range(20, 100, 8):
				var lane: int = ahead / 4 % lanes
				var took := []
				for counts: bool in [false, true]:
					var car := RaceCar.new(track, Track.lane_offset(lanes, lane))
					car.put_at(place - 100)
					car.speed = 17
					cymbal.crossings = []
					var clock := 0.0
					var off := false
					while car.dist < place + 10 and clock < 40 and not off:
						clock += 1.0 / 60
						if counts and not cymbal.crossings and car.dist > place - ahead:
							cymbal.crossings = [clock]
						var gap := place - car.dist
						var lets_go := care < 1 and cymbal.in_the_way(clock) and gap > 1.2 and gap < CrashCymbal.SEEN_FROM and cymbal.catches(clock, gap, car.speed)
						car.step(1.0 / 60, pilot.gas(car) and not lets_go)
						off = cymbal.trips(clock, track.pose(car.dist, car.offset))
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


## In the real game: the parts in the room move, it counts in, and it wrecks a fast car.
func _in_the_game() -> void:
	print("--- in the game")
	Menu.settings = "user://test_cymbal.cfg"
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
	var things := root.get_tree().get_nodes_in_group("moves")
	_check(things.size() == 3, "the cymbal, its felt and its nut move (%d)" % things.size())
	var brass: MeshInstance3D = game.room.get_node("Shell/CrashCymbal")
	_check(not game.cat._voice.playing, "it hangs there without a sound")
	game.cat.crossings = [game.race.clock - 0.5]   # the PC that joined hears of it a little late
	await _ticks(2)
	_check(game.cat._voice.playing, "then the kicks count in, even if the news of it comes late")
	Engine.time_scale = 4   # the same ticks, only sooner
	var off := 0.0
	var flew := false
	var apart := 0.0
	game.racer.rules.put_at(game.cat_place - 3.7)
	for i in 60 * 5:
		await physics_frame
	_check(game.racer.rules.state == RaceCar.State.DRIVING, "a car that has stopped is spared, as everywhere")
	game.cat.crossings = [game.race.clock]
	for i in 60 * 5:
		if not off:   # always just driving up to its edge
			game.racer.rules.put_at(game.cat_place - 3.7)
			game.racer.rules.speed = 15
		await physics_frame
		var edge := Vector3(0, -CrashCymbal.BOW, -CrashCymbal.RADIUS)
		apart = maxf(apart, (brass.global_transform * edge).distance_to(game.cat.global_transform * edge))
		flew = flew or game.racer.rules.state == RaceCar.State.FLYING
		if not off and game.racer.rules.state != RaceCar.State.DRIVING:
			_check(game.racer.rules.state == RaceCar.State.WRECKED and not game.racer.visible, "it explodes on the spot")
			off = game.race.clock - game.cat.crossings[0]
	_check(apart < 0.01, "what you see is where it hits (%.3f off)" % apart)
	_check(off > CrashCymbal.CRASHES and off < CrashCymbal.CRASHES + 0.5 and not flew, "one that drives into it explodes without flying off, %.2f s after the first kick" % off)
	DirAccess.remove_absolute(Menu.settings)
	game.queue_free()
	await process_frame


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed = failed or not ok
