extends SceneTree
## Checks the swing in the park on every track: it hangs clear, sweeps every lane alike without touching the plastic, creaks
## first, and the bot gets past it. No GPU, about half a minute.
## Run: godot --headless --path . -s tools/test_swing.gd

var level: Level = Level.all.filter(func(l: Level) -> bool: return l.animal == Swing)[0]
var failed := false


func _initialize() -> void:
	var swing := Swing.create()
	for lanes in [1, 2, 3, 4]:
		print("--- %d lane%s" % [lanes, "" if lanes == 1 else "s"])
		swing.use_track(level.track(lanes), lanes)
		_sweeps(swing, lanes)
	_sets_off(swing)
	_bots(swing)
	swing.free()
	await _in_the_game()
	print("FAILED" if failed else "All swing checks passed")
	quit(1 if failed else 0)


## How far the underside of its seat is above the rails at this moment, where it's over the track. INF if it isn't.
func _clear(swing: Swing, track: Track, clock: float) -> float:
	var seat := Swing._seat_at(Swing._angle(clock, swing._progress(clock).since)).affine_inverse()
	var least := INF
	for rail in swing.lanes + 1:
		for along: float in [-0.5, 0.0, 0.5]:
			var side := (rail - swing.lanes / 2.0) * (Track.LANE + Track.RAIL)
			var top := seat * (track.pose(Swing.place_on(track) + along * Swing.SEAT.x, side) * Vector3(0, Track.RAIL_H, 0))
			if absf(top.z) < Swing.SEAT.y / 2 + 0.05:
				least = minf(least, -top.y)
	return least


func _sweeps(swing: Swing, lanes: int) -> void:
	const START := 5.0
	var track := level.track(lanes)
	var place := Swing.place_on(track)
	swing.crossings = [START]
	var clear := INF
	var jump := 0.0
	var hit := PackedInt32Array()
	var passes := PackedInt32Array()
	hit.resize(lanes)
	passes.resize(lanes)
	var first := INF
	var last := 0.0
	var before := Swing._angle(0, INF)
	for tick in int((START + Swing.crossing_time() + 8) * 60):
		var clock := tick / 60.0
		clear = minf(clear, _clear(swing, track, clock))
		var angle := Swing._angle(clock, swing._progress(clock).since)
		jump = maxf(jump, absf(angle - before))
		before = angle
		for lane in lanes:
			if swing.trips(clock, track.pose(place, Track.lane_offset(lanes, lane))):
				passes[lane] += int(tick - 1 != hit[lane])   # a new pass, unless it did a tick ago
				hit[lane] = tick
				first = minf(first, clock)
				last = clock
	_check(clear > 0.01 and clear < 0.08, "the seat passes just above the rails (%.3f)" % clear)
	_check(Array(passes).all(func(n: int) -> bool: return n == 2 * Swing.TIMES), "it sweeps every lane %d times, out and back: %s" % [Swing.TIMES, passes])
	_check(first - START > 1.5, "but not until %.1f s after the first creak" % (first - START))
	_check(jump < 0.03, "it never jumps (%.3f a tick)" % jump)
	_check(swing.in_the_way(first) and swing.in_the_way(last) and not swing.in_the_way(START - 1) and not swing.in_the_way(START + Swing.crossing_time()), "the bot watches it as long as it's dangerous")
	swing.crossings = []
	_check(range(600).all(func(i: int) -> bool: return _clear(swing, track, i * 0.05) == INF), "and hangs clear of the track at other times")


## When it sets off, and that two of the same race agree.
func _sets_off(swing: Swing) -> void:
	print("--- setting off")
	var track := level.track(2)
	var cars: Array[Racer] = [Racer.new(track, Track.lane_offset(2, 0)), Racer.new(track, Track.lane_offset(2, 1))]
	var count := 0
	var fine := true
	for i in 3000:
		var plan := Swing.think_ahead(track, 3)
		count += plan.size()
		fine = fine and plan.all(func(lap: Array) -> bool: return lap[0] > track.length - 50)
	_check(fine and count > 2800 and count < 3200, "once in a race of three laps, on average, and never in the first (%.2f)" % (count / 3000.0))
	swing.crossings = []
	for i in 1000:
		cars[1].rules.dist = i
		swing.decide(i / 20.0, [[400.0, 1], [410.0, 1]], cars)
	_check(swing.crossings.size() == 1, "a car that comes near sends it, and not again while it's swinging")
	for car in cars:
		car.free()


## Every bot, sent past it at many moments.
func _bots(swing: Swing) -> void:
	print("--- the bots")
	var hurt := 0
	var tries := 0
	var slowest := 0.0
	var reckless := 0
	for lanes: int in [2, 4]:
		var track := level.track(lanes)
		var place := Swing.place_on(track)
		swing.use_track(track, lanes)
		for care: float in [0.5, 0.6, 0.65, INF]:   # the last never looks at the swing
			var pilot := Autopilot.new(track, minf(care, 0.9))
			for ahead in range(20, 100, 8):
				var lane: int = ahead / 4 % lanes
				var took := []
				for swings: bool in [false, true]:
					var car := RaceCar.new(track, Track.lane_offset(lanes, lane))
					car.put_at(place - 100)
					car.speed = 17
					swing.crossings = []
					var clock := 0.0
					var off := false
					while car.dist < place + 10 and clock < 40 and not off:
						clock += 1.0 / 60
						if swings and not swing.crossings and car.dist > place - ahead:
							swing.crossings = [clock]
						var gap := place - car.dist
						var lets_go := care < 1 and swing.in_the_way(clock) and gap > 1.2 and gap < Swing.SEEN_FROM and swing.catches(clock, gap, car.speed)
						car.step(1.0 / 60, pilot.gas(car) and not lets_go)
						off = swing.trips(clock, track.pose(car.dist, car.offset))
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


## In the real game: the parts in the room move, it creaks, and it wrecks a fast car.
func _in_the_game() -> void:
	print("--- in the game")
	Menu.settings = "user://test_swing.cfg"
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
	_check(things.size() == 4, "chains and seat of both swings move (%d)" % things.size())
	var seat: MeshInstance3D = game.room.get_node("Shell/SwingOverSeat")
	_check(not game.cat._voice.playing, "it hangs there without a sound")
	game.cat.crossings = [game.race.clock - 0.5]   # the PC that joined hears of it a little late
	await _ticks(2)
	_check(game.cat._voice.playing, "then creaks, even if the news of it comes late")
	Engine.time_scale = 4   # the same ticks, only sooner
	var off := 0.0
	var flew := false
	var apart := 0.0
	game.racer.rules.put_at(game.cat_place)
	for i in 60 * 5:
		await physics_frame
	_check(game.racer.rules.state == RaceCar.State.DRIVING, "a car that has stopped is spared, as everywhere")
	game.cat.crossings = [game.race.clock]
	for i in 60 * 5:
		if not off:   # always just driving past
			game.racer.rules.put_at(game.cat_place)
			game.racer.rules.speed = 15
		await physics_frame
		var under: Vector3 = seat.global_transform * (Vector3.DOWN * Swing.LONG)
		apart = maxf(apart, under.distance_to(game.cat.global_position))
		flew = flew or game.racer.rules.state == RaceCar.State.FLYING
		if not off and game.racer.rules.state != RaceCar.State.DRIVING:
			_check(game.racer.rules.state == RaceCar.State.WRECKED and not game.racer.visible, "it explodes on the spot")
			off = game.race.clock - game.cat.crossings[0]
	_check(apart < 0.01, "what you see is where it hits (%.3f off)" % apart)
	_check(off > 1.5 and off < Swing.FIRST and not flew, "one that drives into it explodes without flying off, %.1f s after the first creak" % off)
	for i in 60 * 5:   # until it's back, and the swing has settled
		await physics_frame
	game.cat.crossings = [game.race.clock]
	var stopped := false
	for i in 60 * 5:
		if not stopped:
			game.racer.rules.put_at(game.cat_place)
			game.racer.rules.speed = RaceCar.TOP_SPEED / 2 - 1
		await physics_frame
		stopped = stopped or game.racer.rules.speed == 0
	_check(stopped and game.racer.rules.state == RaceCar.State.DRIVING and game.racer.visible, "a car under half of top speed only stops at it")
	DirAccess.remove_absolute(Menu.settings)
	game.queue_free()
	await process_frame


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed = failed or not ok
