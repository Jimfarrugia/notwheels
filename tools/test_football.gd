extends SceneTree
## Checks the roof's football on every track: that it crosses once, away from where cars take off, comes to rest out of their
## reach, what it does to cars, and that nothing depends on anything but the race clock. No GPU.
## Run: godot --headless --path . -s tools/test_football.gd

const TICK := 1.0 / 60
var level: Level = Level.all.filter(func(l: Level) -> bool: return l.animal == Football)[0]
var failed := false


func _initialize() -> void:
	var room := level.room()
	root.add_child(room)
	var football := Football.create()
	root.add_child(football)
	await process_frame
	var balls := get_nodes_in_group("moves")
	_check(balls.size() == 1 and room.find_children("*ootball*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.get_parent() == room) == balls
		and not balls[0].visible, "there's one ball in the room, and it isn't lying about")
	for lanes in [1, 2, 3, 4]:
		_roll(football, balls[0], lanes)
	room.free()
	football.free()
	await _race()
	print("FAILED" if failed else "All football checks passed")
	quit(1 if failed else 0)


## Follow the ball all the way, and drive cars into it.
func _roll(football: Football, ball: Node3D, lanes: int) -> void:
	print("--- %d lane%s" % [lanes, "" if lanes == 1 else "s"])
	var track := level.track(lanes)
	football.use_track(track, lanes)
	football.crossings = [1.0]
	var place := Football.place_on(track)
	var reach := Track.half_width(lanes) + Football.BALL
	var hop := 0.0
	var spun := 0.0
	var sunk := INF
	var visits := 0            # how often it comes within reach of the track...
	var astray := 0.0          # ...and how far round it from where it should cross
	var was_near := false
	var before := football._ball_at(Football.FALL)
	var until := Football.crossing_time()
	for i in int((until - Football.FALL) / TICK) + 30:
		var now := football._ball_at(Football.FALL + i * TICK)
		hop = maxf(hop, now.origin.distance_to(before.origin))
		spun = maxf(spun, now.basis.get_rotation_quaternion().angle_to(before.basis.get_rotation_quaternion()))
		sunk = minf(sunk, now.origin.y - Football.BALL - RoofLayout.ground(now.origin.x, now.origin.z))
		before = now
		var near := false
		for k in range(0, track.pos.size(), 2):
			if Vector2(track.pos[k].x - now.origin.x, track.pos[k].z - now.origin.z).length() < reach and absf(track.pos[k].y - now.origin.y) < 3:
				near = true
				astray = maxf(astray, absf(fposmod(track.length * k / track.pos.size() - place + track.length / 2, track.length) - track.length / 2))
		visits += int(near and not was_near)
		was_near = near
	var rests := football._ball_at(until).origin
	var closest := INF
	for at in track.pos:
		closest = minf(closest, Vector2(at.x - rests.x, at.z - rests.z).length())
	_check(visits == 1 and astray < 12, "it crosses the track once (%d), where it should (%.1f off at most)" % [visits, astray])
	_check(hop < 0.6 and spun < 0.4 and sunk > -0.001, "it rolls smoothly (at most %.2f and %.2f a tick), never through the roof (%.3f)" % [hop, spun, sunk])
	_check(closest > reach + 2 and absf(rests.z - Football.GUTTER_Z) < 0.01 and football._ball_at(until + 100).origin.is_equal_approx(rests),
		"and comes to rest in the back gutter, %.1f from the track, and stays" % closest)
	var from_ridge := track.ridges.map(func(r: Track.Ridge) -> float: return absf(place - (r.from + r.to) / 2))
	_check(from_ridge.min() > 15, "well away from where cars take off (%.0f)" % from_ridge.min())

	var hit := range(lanes).map(func(lane: int) -> float:
		var ticks := 0
		for i in int(8 / TICK):
			ticks += int(range(-12, 13).any(func(k: int) -> bool: return football.trips(i * TICK, track.pose(place + k * 0.5, Track.lane_offset(lanes, lane)))))
		return ticks * TICK)
	_check(hit.all(func(seconds: float) -> bool: return seconds > 0.2 and seconds < 2), "the ball blocks each lane for a moment %s s" % [hit.map(func(s: float) -> String: return "%.2f" % s)])
	_check([-1.0, 0.5, 9.0, 60.0].all(func(clock: float) -> bool: return range(int(track.length)).all(func(s: int) -> bool: return not football.trips(clock, track.pose(s)))),
		"and at other times it's in nobody's way")

	var again := []
	for clock: float in [0.5, 1.4, 2.0, 4.2, 5.8, 20.0]:
		football.show_at(clock, Vector3.ZERO)
		again.append([clock, ball.visible, ball.transform])
	again.reverse()
	_check(again.all(func(was: Array) -> bool:
		football.show_at(was[0], Vector3.ZERO)
		return ball.visible == was[1] and ball.transform.is_equal_approx(was[2])), "is in the same place whenever it's asked about the same moment")
	_check(not again[-1][1] and again[0][1], "unseen until it comes down, then there for good")


## Real races, with the ball sent down in front of a car.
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
	for each in 20:
		game._start_race()
		game.race.clock = 0
		game.driver = func() -> bool: return true
		await _ticks(2)
		game.cat_plan = []
		game.cat.crossings = [game.race.clock - Football.FALL - 2.5 + each * 0.1]   # the ball reaches the track in up to 2 seconds
		game.racer.rules.dist = game.cat_place - 18
		game.racer.rules.speed = 16
		for i in 70:
			await physics_frame
			if game.racer.rules.state != RaceCar.State.DRIVING:
				off += 1
				break
			if game.racer.rules.dist > game.cat_place + 3:
				break
	_check(off >= 3 and off < 17, "holding space past the ball ends badly some of the time (%d of 20)" % off)

	game.menu.mode = Menu.Mode.RACE
	game._line_up()
	var crashed := 0
	var passed := 0
	for ahead: int in range(55, 81, 5):
		game._start_race()
		game.race.clock = 0
		game.driver = func() -> bool: return false
		await _ticks(2)
		game.rival.rules.dist = game.cat_place - 90
		game.rival.rules.speed = 16
		game.cat_plan = [[game.cat_place - ahead, 1]]
		for i in 60 * 14:
			await physics_frame
			if game.rival.rules.state != RaceCar.State.DRIVING:
				crashed += 1
				break
			if game.rival.rules.dist > game.cat_place + 5:
				passed += 1
				break
		_check(game.cat.crossings.size() == 1, "comes down when a car is near")
	_check(passed == 6 and crashed == 0, "the robot lets the ball go by (%d of 6)" % passed)
	Engine.time_scale = 1   # sounds don't hurry along with the race
	for late: float in [0.0, 0.6]:   # the PC that joined hears of it after it set off
		game._start_race()
		game.race.clock = 0
		await _ticks(30)
		game.cat._voice.stop()
		game.cat_plan = []
		game.cat.crossings = [game.race.clock - late]
		await _ticks(2)
		_check(game.cat._voice.playing == (late >= Football.FALL), "silent while it's still in the air")
		await _ticks(int((Football.FALL - late) * 60) + 2)
		_check(game.cat._voice.playing, "then thuds, even if the news of it comes %.1f s late" % late)
		await _ticks(80)
		_check(not game.cat._voice.playing, "and only once")
	game.free()
	var track := level.track()
	var laps := {}
	for i in 300:
		var plan := Football.think_ahead(track, 3)
		var lap := ceili((plan[0][0] - Football.place_on(track)) / track.length)
		laps[lap] = plan.size() + laps.get(lap, 0)
	var seen := laps.keys()
	seen.sort()
	_check(seen == [0, 1, 2] and laps.values().reduce(func(a: int, b: int) -> int: return a + b) == 300, "once in a race, in any of its laps (%s)" % laps)


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed = failed or not ok
