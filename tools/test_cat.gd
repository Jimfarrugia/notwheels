extends SceneTree
## Checks the cat: where its paws go, what happens to cars, and that it never depends on anything but the race clock. No GPU.
## Run: godot --headless --path . -s tools/test_cat.gd      Needs the cat's model: see tools/fetch_assets.py

const TICK := 1.0 / 60
var failed := false


func _initialize() -> void:
	var cat := Cat.create()
	if not cat:
		print("No cat model on this PC, so nothing to check")
		quit()
		return
	root.add_child(cat)
	await process_frame
	for lanes in [1, 2, 3, 4]:
		_walk(cat, lanes)
	cat.free()
	await _race()
	print("FAILED" if failed else "All cat checks passed")
	quit(1 if failed else 0)


## Follow every paw through two crossings, there and back.
func _walk(cat: Cat, lanes: int) -> void:
	print("--- %d lane%s" % [lanes, "" if lanes == 1 else "s"])
	var track := LivingRoomLayout.track(lanes)
	cat.use_track(track, lanes)
	cat.crossings = [1.0, 14.0]
	var edge := Track.half_width(lanes)
	var before := cat._paws(cat._progress(0))
	var worst_step := 0.0
	var slid := 0.0
	var on_rails := 0
	var on_track := 0
	var stretched := 0.0
	var when := ""
	var sides := []
	var again := []
	for i in int(26 / TICK):
		var clock := i * TICK
		var paws := cat._paws(cat._progress(clock))
		cat.show_at(clock, Vector3(0, 1, -5), TICK)
		for k in 4:
			var at: Vector3 = paws[k][0].origin
			var step := at.distance_to(before[k][0].origin)
			worst_step = maxf(worst_step, step)
			if paws[k][1] == 0 and before[k][1] == 0:
				slid = maxf(slid, step)
			if paws[k][1] == 0:
				var off: float = (paws[k][0] * Vector3(0.12, 0, 0)).z - cat._track_z
				var in_lane := range(lanes).any(func(l: int) -> bool: return absf(off - Track.lane_offset(lanes, l)) < 0.05)
				on_track += int(in_lane)
				on_rails += int(absf(off) < edge + 0.2 and not in_lane)
			var leg: Array = Cat.PAWS[k].leg
			var chain: Array = leg + [Cat.PAWS[k].foot]
			for b in leg.size():   # does each bone end where the next begins?
				var bone := cat._skeleton.get_bone_global_pose(cat._skeleton.find_bone(chain[b]))
				var rest: Transform3D = cat._rest[chain[b]]
				var end: Vector3 = bone * (rest.affine_inverse() * cat._rest[chain[b + 1]].origin)
				var gap: float = end.distance_to(cat._skeleton.get_bone_global_pose(cat._skeleton.find_bone(chain[b + 1])).origin)
				if gap > stretched:
					stretched = gap
					when = "%s at %.2f" % [chain[b], clock]
		before = paws
		if i % 60 == 0:
			again.append([clock, cat.transform])
		if clock in [0.0] or i == int(13 / TICK) or i == int(25.9 / TICK):
			sides.append(signf(cat.position.z - cat._track_z))
			_check(paws.all(func(p: Array) -> bool: return absf(p[0].origin.z - cat._track_z) > edge + 0.4 and p[1] == 0), "sits clear of the track with every paw down")
	_check(sides == [1.0, -1.0, 1.0], "crosses to the other side, and back")
	_check(slid < 0.001 and worst_step < 0.35, "paws on the ground stay put (%.3f), and none jumps (%.2f a tick)" % [slid, worst_step])
	_check(on_rails == 0 and on_track > 0, "steps between the rails, never on them (%d ticks in a lane)" % on_track)
	_check(stretched < 0.15, "legs reach their paws (at worst %.2f short: %s)" % [stretched, when])
	again.reverse()
	_check(again.all(func(was: Array) -> bool: cat.show_at(was[0], Vector3.ZERO, TICK); return cat.transform.is_equal_approx(was[1])), "is in the same place whenever it's asked about the same moment")


## Real races, with the cat sent across in front of a car.
func _race() -> void:
	print("--- in the game")
	var game: Node = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await _ticks(2)
	AudioServer.set_bus_mute(0, true)
	seed(2)
	game.menu.laps = 1
	var full := 0
	var hidden := 0.0
	var flown := 0.0
	for try in 20:
		game.menu.mode = Menu.Mode.FREE_RIDE
		game._line_up()
		game._start_race()
		game.race.clock = 0
		game.driver = func() -> bool: return true
		await _ticks(2)
		game.cat_plan = []
		game.cat.crossings = [game.race.clock - Cat.NOTICE - 1.2 + try * 0.1]   # paws reach the track in half a second or so
		game.racer.rules.dist = game.cat_place - 18
		game.racer.rules.speed = 18
		for i in 90:
			await physics_frame
			if game.racer.rules.state != RaceCar.State.DRIVING:
				full += 1
				break
			if game.racer.rules.dist > game.cat_place + 3:   # past it. The hairpin comes next
				break
	for try in 20:   # the paws no longer throw a car, so send one off the track beside the cat as a bend would
		game._start_race()
		game.race.clock = 0
		game.driver = func() -> bool: return true
		await _ticks(2)
		game.cat_plan = []
		game.cat.crossings = [game.race.clock - Cat.NOTICE - 1.2 + try * 0.1]
		var rules: RaceCar = game.racer.rules
		rules.put_at(game.cat_place)
		rules.speed = 18
		rules.strain = 1 if try % 2 else -1
		rules._leave()
		game.racer._take_off()
		var blind := 0.0
		while rules.state == RaceCar.State.FLYING:
			await physics_frame
			flown += TICK
			blind = 0.0 if game._sees(game.cam.position, game.racer.position) and not game._by_the_cat(game.cam.position, 2.0) else blind + TICK
			hidden = maxf(hidden, blind)
	print("      flew %.1f s in all" % flown)
	_check(flown > 5 and hidden < 0.2, "the crash camera sees the car nearly all the time (hidden %.2f s at most)" % hidden)
	_check(full >= 3 and full < 15, "holding space past the cat ends badly some of the time (%d of 20)" % full)

	AudioServer.add_bus()   # to hear the cat without the engines
	AudioServer.set_bus_name(AudioServer.bus_count - 1, "Cat")
	game.cat._voice.bus = "Cat"
	game.menu.mode = Menu.Mode.RACE
	game._line_up()
	game._start_race()
	game.race.clock = 0
	game.driver = func() -> bool: return false
	await _ticks(2)
	game.cat_plan = [[game.cat_place - 66, 1]]
	var crashed := false
	var heard := -200.0
	var passed := false
	var meowed := 0
	var was := false
	for i in 60 * 16:
		await physics_frame
		crashed = crashed or game.rival.rules.state != RaceCar.State.DRIVING
		var now: bool = game.cat._voice.playing
		meowed += int(now and not was)
		was = now
		if meowed and game.cat_clock < game.cat.crossings[0] + Cat.NOTICE:
			heard = maxf(heard, AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index("Cat"), 0))
		passed = passed or game.rival.rules.dist > game.cat_place + 5
		if passed:
			break
	_check(game.cat.crossings.size() == 1, "sets off when a car comes near")
	_check(meowed == 1 and heard > -20, "meows once as it gets up (%d), loud enough to hear (%.0f dB)" % [meowed, heard])
	_check(passed and not crashed, "the robot lets it cross")
	for late: float in [0.0, 0.15, 0.6]:   # the PC that joined hears of a crossing after it began
		game._start_race()
		game.race.clock = 0
		await _ticks(30)
		game.cat._voice.stop()
		game.cat_plan = []
		game.cat.crossings = [game.race.clock - late]
		await _ticks(2)
		_check(game.cat._voice.playing, "meows even if the news of it comes %.2f s late" % late)
		await _ticks(70)
		_check(not game.cat._voice.playing, "and only once")
	game.free()
	var laps := 0
	for i in 3000:
		laps += Cat.think_ahead(LivingRoomLayout.track() if i == 0 else _track, 3).size()
	_check(laps > 2700 and laps < 3300, "crosses about once in three laps (%.2f)" % (laps / 3000.0))


var _track := LivingRoomLayout.track()


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed = failed or not ok
