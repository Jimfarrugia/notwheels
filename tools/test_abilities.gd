extends SceneTree
## Checks the three special abilities: what each does to a car, using one again, by key press, through a pause, and in the replay.
## Between PCs, tools/test_two_pcs.py checks them. No GPU.
## Run: godot --headless --path . -s tools/test_abilities.gd

const DT := 1.0 / 60
const BOOST := RaceCar.Ability.BOOST
const STICKY := RaceCar.Ability.STICKY
const OIL := RaceCar.Ability.OIL
var failed := false
var game: Node


func _initialize() -> void:
	for level in Level.all:
		print("--- ", level.title)
		_boost(level.track())
		for lanes in [1, 2, 3, 4]:
			_sticky(level.track(lanes), lanes)
		_oil(level.track())
		_last_moment(level.track())
	_uses()
	_oil_in_a_race()
	await _in_the_game()
	print("FAILED" if failed else "All ability checks passed")
	quit(1 if failed else 0)


func _boost(track: Track) -> void:
	var flat := _straightest(track)
	var fastest := {}
	for boosted: bool in [false, true]:
		var car := _car(track, flat, 20)
		car.boosted = boosted
		var time := 0.0
		while car.state == RaceCar.State.DRIVING and car.dist < flat + 20:
			car.step(DT, true)
			time += DT
		fastest[boosted] = [car.speed, time, car.state]
	_check(fastest[true][0] > RaceCar.TOP_SPEED + 3 and fastest[true][1] < fastest[false][1], "a boost goes past top speed (%.1f against %.1f)" % [fastest[true][0], fastest[false][0]])
	_check(fastest[true][2] == RaceCar.State.DRIVING, "and doesn't throw the car off a straight")
	var car := _car(track, flat, 30)
	_run(car, true, 0.5)
	_check(car.speed < 30 and car.speed > RaceCar.TOP_SPEED - 1, "once it's over, the engine slows the car down gently, not at once (%.1f after half a second)" % car.speed)
	car = _car(track, flat, 20)
	car.boosted = true
	_run(car, false, 0.5)
	_check(car.speed < 20, "letting go still slows a boosted car")


## Hold space the whole way, much too fast, and a sticky car stays on.
func _sticky(track: Track, lanes: int) -> void:
	for lane in lanes:
		var held := 0
		var tried := 0
		for from in range(0, int(track.length), 8):
			if track.gap_at(from):
				continue
			for boosted: bool in [false, true]:
				var car := _car(track, from, 24, Track.lane_offset(lanes, lane))
				car.sticky = true
				car.boosted = boosted
				_run(car, true, 3)
				tried += 1
				held += int(car.state in [RaceCar.State.DRIVING, RaceCar.State.JUMPING] and car.tip == 0)
		_check(held == tried, "%d lanes, lane %d: a sticky car can't come off anywhere, even with a boost (%d of %d)" % [lanes, lane + 1, held, tried])
	var car := _car(track, 10, 20)
	car.sticky = true
	_check(not car.trip() and car.state == RaceCar.State.DRIVING and car.speed == 0, "it stops at a paw instead of flying off")


## Sticky Tyres used on the very last tick before a take-off still hold, though the car moves before anything else happens.
func _last_moment(track: Track) -> void:
	if track.ridges.is_empty():
		return
	for boosted: bool in [false, true]:
		var speed := RaceCar.BOOST_SPEED if boosted else RaceCar.TOP_SPEED
		var scout := _car(track, track.ridges[0].from, speed)
		var ticks := 0
		while scout.state == RaceCar.State.DRIVING and scout.dist < track.ridges[0].to:
			scout.step(DT, true)
			ticks += 1
		var car := _car(track, track.ridges[0].from, speed)
		var race := Race.new([car] as Array[RaceCar])
		race.stage = Race.Stage.RACING
		if boosted:
			race.use(0, BOOST)
		for i in ticks - 1:
			car.step(DT, true)
		var used := race.use(0, STICKY)
		car.step(DT, true)
		_check(scout.flew and used and car.state == RaceCar.State.DRIVING, "Sticky Tyres used just before a take-off hold the car%s" % (", with a boost" if boosted else ""))


func _oil(track: Track) -> void:
	var lost := []
	for oily: bool in [false, true]:
		var car := _car(track, _straightest(track), 20)
		car.oily = oily
		var high := track.pose(car.dist).origin.y
		_run(car, false, 0.5)
		high = track.pose(car.dist).origin.y - high
		lost.append(sqrt(20 * 20 - 2 * RaceCar.GRAVITY * high) - car.speed)   # Uluru's straightest bit is its climb: leave out what the hill takes
	_check(lost[1] < lost[0] * 0.5 and lost[1] > 0, "on oil, letting go slows a car much less (by %.1f instead of %.1f)" % [lost[1], lost[0]])


func _uses() -> void:
	var race := _race(3)
	race.stage = Race.Stage.COUNTDOWN
	_check(not race.use(0, BOOST), "nothing can be used in the countdown")
	race.stage = Race.Stage.RACING
	race.clock = 5
	race.cars[0].state = RaceCar.State.WRECKED
	_check(not race.use(0, BOOST) and race.uses.is_empty(), "a wrecked car can't use one, and doesn't lose it")
	race.cars[0].state = RaceCar.State.DRIVING
	_check(race.use(0, BOOST) and not race.use(0, BOOST), "one can't be used twice running")
	race.apply_abilities(5 + RaceCar.LASTS[BOOST] - 0.1)
	_check(race.cars[0].boosted and not race.cars[1].boosted, "it works for its time, for that car only")
	race.apply_abilities(5 + RaceCar.LASTS[BOOST])
	_check(not race.cars[0].boosted, "and then stops")
	race.clock = 20
	_check(not race.use(0, BOOST) and race.charge(0, BOOST) == 0.5 and race.charge(0, STICKY) == 1, "halfway through its wait it can't be used again")
	race.clock = 5 + Race.AGAIN - 0.01
	_check(not race.use(0, BOOST), "nor just before the end of it")
	race.clock = 5 + Race.AGAIN
	_check(race.use(0, BOOST) and not race.use(0, BOOST), "then it can, and the wait begins again")
	var at_work := []
	for now: float in [4.9, 6, 20, 36, 38]:
		race.apply_abilities(now)
		at_work.append(race.cars[0].boosted)
	_check(at_work == [false, true, false, true, false], "a replay shows both uses at their moments")

	# What another PC knows. Then this one quits, and comes back knowing nothing
	var other := _race(3)
	other.stage = Race.Stage.RACING
	other.use(1, STICKY)
	other.learn(race.uses.slice(0, 1), race.slips)   # an older report, then the latest one twice
	for i in 2:
		other.learn(race.uses, race.slips)
	_check(other.uses.size() == 3 and other.last_use(0, BOOST) == 35 and other.last_use(1, STICKY) == 0, "PCs add what the others know to what they know, once")
	race.learn(other.uses, other.slips)
	other.learn(race.uses.slice(0, 1), race.slips)
	_check(race.last_use(1, STICKY) == 0 and other.uses.size() == 3, "both ways, and older news takes nothing away")
	other.clock = 40
	_check(not other.use(0, BOOST), "so quitting and coming back doesn't give an early use")
	race.start()
	race.stage = Race.Stage.RACING
	_check(race.use(0, BOOST), "a rematch gives everything back")


func _oil_in_a_race() -> void:
	var race := _race(3)
	race.stage = Race.Stage.RACING
	race.cars[0].put_at(60)
	race.cars[1].put_at(40)
	race.cars[2].put_at(80)
	race.use(0, OIL)
	race.step(DT)
	race.apply_abilities(race.clock)
	_check(not race.cars.any(func(c: RaceCar) -> bool: return c.oily), "oil does nothing to cars that aren't at it")
	race.cars[0].dist = 60.3
	race.step(DT)
	_check(race.oil(race.clock) == [0] and race.slips[0] == -INF, "it lies there, but not in your own lane")
	race.cars[1].dist = 60.3
	race.step(DT)
	race.apply_abilities(race.clock)
	_check(race.cars[1].oily and race.oil(race.clock) == [0], "a car that runs over it is oily, and the oil stays")
	race.cars[1].dist = 70
	for i in roundi(RaceCar.LASTS[OIL] / DT) + 2:
		race.step(DT)
	race.apply_abilities(race.clock)
	_check(not race.cars[1].oily, "not for ever")
	race.cars[1].dist = 60 + race.cars[1].track.length
	race.step(DT)
	race.apply_abilities(race.clock)
	_check(race.cars[1].oily and race.slips[1] == race.clock, "a lap later it does the same again")
	var knows := _race(3)   # another PC, which has only heard of the first time
	var first := PackedFloat64Array([-INF, 0.1, -INF])
	knows.learn(race.uses, first)
	knows.learn(race.uses, race.slips)
	var latest := knows.slips[1]
	knows.learn(race.uses, first)
	_check(latest == race.clock and knows.slips[1] == latest, "other PCs go by the last time, even if older news comes later")
	race.cars[2].dist = 60 + race.cars[2].track.length
	race.step(DT)
	race.apply_abilities(race.clock)
	_check(race.cars[2].oily, "a car that was ahead finds it a lap later")
	race.clock = Race.AGAIN + 1
	race.cars[1].dist = 90
	race.use(1, OIL)
	race.cars[0].dist = 120
	race.slips[2] = race.clock - 1
	race.use(0, OIL)
	race.apply_abilities(race.clock + RaceCar.LASTS[OIL] - 1.1)
	_check(race.cars[2].oily, "a car still slipping from oil that has just been replaced goes on slipping")
	race.apply_abilities(race.clock + RaceCar.LASTS[OIL] - 0.9)
	_check(not race.cars[2].oily, "for its full time, and no longer")
	var caught := []
	for at: float in [60.0, 90.0, 120.0]:
		race.slips[2] = -INF
		race.cars[2].dist = at + race.cars[2].track.length
		race.step(DT)
		caught.append(race.slips[2] == race.clock)
	_check(caught == [false, true, true], "a second use replaces that player's patch, and leaves another player's alone")
	_check(race.oil(Race.AGAIN) == [0] and race.oil(race.clock) == [2, 1], "a replay shows the first patch until then")
	race.reported = [1]
	race.slips[1] = -INF
	race.cars[1].dist = 60
	race.step(DT)
	_check(race.slips[1] == -INF, "another PC's car is left for that PC to judge")


## By key press in the real game, against the robot and then alone.
func _in_the_game() -> void:
	Menu.settings = "user://test_abilities.cfg"
	DirAccess.remove_absolute(Menu.settings)
	game = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	game.driver = func() -> bool: return game.robot.gas(game.racer.rules)
	print("--- by key press")
	game.menu.laps = 1
	await _start(true)
	for key: Key in [KEY_1, KEY_2, KEY_3]:
		await _press(key, key)
	_check(_used().is_empty(), "locked abilities can't be used")

	game.menu._save("unlocked", "abilities", ["Sticky Tyres"])
	await _start(true)
	for key: Key in [KEY_1, KEY_2, KEY_3]:
		await _press(key, key)
	_check(_used() == [STICKY], "only those unlocked can be")

	game.menu._save("unlocked", "abilities", Menu.ABILITIES.keys())
	# What each key types: the number row, the number pad, and the number pad with Num Lock off
	for keys: Array in [[KEY_1, KEY_2, KEY_3, KEY_1, KEY_2, KEY_3], [KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_1, KEY_KP_2, KEY_KP_3], [KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_END, KEY_DOWN, KEY_PAGEDOWN]]:
		await _start(keys[0] == KEY_1)
		var order := []
		for i in 3:
			await _press(keys[i], keys[i + 3])
			order.append(_used().size() == i + 1 and i in _used())
		_check(order == [true, true, true], "%s, %s: 1, 2 and 3 use one each" % ["against the robot" if game.racers.size() == 2 else "alone", OS.get_keycode_string(keys[3])])

	await _the_row()
	await _start(true)
	await _press(KEY_1, KEY_1)
	_check(game.racer.rules.boosted, "the boost is on")
	game.menu.pause()
	await _press(KEY_2, KEY_2)
	await _ticks(200)
	_check(game.racer.rules.boosted and _used() == [BOOST], "a pause doesn't use it up, and nothing new can be used in one")
	game.menu.close()
	await _until(func() -> bool: return game.race.hold <= 0)
	await _ticks(roundi(RaceCar.LASTS[BOOST] / DT))
	_check(not game.racer.rules.boosted, "it runs out after the pause")

	await _press(KEY_3, KEY_3)
	await _until(func() -> bool: return game.rival.rules.oily)
	_check(game.race.slips[1] > 0, "the robot runs over the oil")
	var began: Array = [game.race.last_use(0, BOOST), game.race.slips[1]]
	game.rival.rules.dist = game.race.uses[-1].w + 5   # once is enough here
	var laid: float = game.race.last_use(0, OIL)
	game.race.uses.append(Vector4(0, OIL, 0, 30))   # as if it were the second patch, and news of the first came late
	Engine.time_scale = 4
	await _until(func() -> bool: return game.race.stage == Race.Stage.FINISHED)
	Engine.time_scale = 1
	await _until(func() -> bool: return game.race.clock > 1.6)
	var right := [0, 0]
	var wrong := 0
	var patches := {1: 0, 2: 0}   # the ticks that each was seen, by its place in race.uses
	for i in game.replay.frames.size():
		var clock: float = game.replay.clocks[game.replay.at]
		await physics_frame
		var seen: Array = game.puddles.keys().filter(func(place: Vector2i) -> bool: return game.puddles[place].visible)
		if seen == [Vector2i(1 if game.cat_clock >= laid else 2, 1)]:
			patches[seen[0].x] += 1
		var now := [game.racer.rules.boosted, game.rival.rules.oily]
		for j in 2:
			var due: bool = clock >= began[j] and clock < began[j] + RaceCar.LASTS[[BOOST, OIL][j]]
			right[j] += int(now[j] and due)
			wrong += int(now[j] != due)
	_check(right[0] > 60 and right[1] > 60 and wrong <= 8, "the replay shows both at the right moments (%d and %d ticks, %d out of step)" % [right[0], right[1], wrong])
	_check(patches[1] > 60 and patches[2] > 60 and patches[1] + patches[2] >= game.replay.frames.size() - 8, "and one patch of oil at a time, each until the next (%d and %d ticks)" % [patches[2], patches[1]])
	var ours: Dictionary = game._report()
	ours.version = 1
	ours.grid = PackedInt64Array([1, 2])   # as if it had been between two PCs
	for key: String in ["cars", "dists", "slips", "crashes"]:
		ours[key].resize(2)
	ours.homes = PackedStringArray(["", ""])
	ours.times.resize(2 * ours.laps)
	var older := ours.duplicate()
	older.erase("uses")
	_check(Link._same_shape(ours, ours) and not Link._same_shape(older, ours) and not Link._same_shape(ours, older), "a PC without abilities and one with them each see that their versions differ")
	var takes := func(use: Vector4) -> bool:
		var theirs := ours.duplicate()
		theirs.uses = PackedVector4Array([use])
		return Link._same_shape(theirs, ours)
	_check(takes.call(Vector4(1, OIL, 40, 9)) and not [Vector4(2, OIL, 40, 9), Vector4(-1, OIL, 40, 9), Vector4(1, 3, 40, 9), Vector4(1, OIL, NAN, 9), Vector4(1, OIL, INF, 9)].any(takes),
		"a report about a car, an ability or a moment that can't be is refused")
	DirAccess.remove_absolute(Menu.settings)
	game.queue_free()
	await process_frame


## The row of pictures: what's in it, and that nothing is written across it.
func _the_row() -> void:
	var row: Control = game.hud._abilities
	game.menu._save("unlocked", "abilities", ["Rocket Boost", "Oil Slick"])
	await _start(true)
	_check(row._slots.map(func(slot: Array) -> int: return slot[0]) == [BOOST, OIL], "the row shows only what has been earned")
	game.menu._save("unlocked", "abilities", Menu.ABILITIES.keys())
	await _start(true)
	game.set_physics_process(false)   # or it says something else
	_check(row.visible and row._slots.size() == 3, "all three, once they are")
	var left: float = row.global_position.x + row._slots[0][2].position.x
	var widest := 0.0
	for text: String in ["Let go of {space} to roll back", "Hold {space} to go", "Oil on your tyres! Let go early", "Your opponent wins! Finish your race", "Player 4 wins! Finish your race"]:
		game.hud.say(text)
		await process_frame
		await process_frame
		var last: Control = game.hud._prompt.get_child(-1)
		widest = maxf(widest, last.global_position.x + last.size.x)
	_check(widest < left, "nothing said during the race reaches it (%.0f, and it begins at %.0f)" % [widest, left])
	game.race.use(0, BOOST)
	game.race.clock += RaceCar.LASTS[BOOST] / 2
	game.hud.show_race(game.race)
	_check(is_equal_approx(row._left[BOOST], 0.5) and row._left[STICKY] == 1, "a picture drains as its ability runs out")
	game.race.clock += RaceCar.LASTS[BOOST]
	game.hud.show_race(game.race)
	_check(row._left[BOOST] == 0 and row._slots.size() == 3 and row._slots[0][2].modulate.a == row.GHOST, "and stays in the row as a ghost")
	game.race.clock = game.race.last_use(0, BOOST) + Race.AGAIN * 0.75
	game.hud.show_race(game.race)
	_check(is_equal_approx(row._filled[BOOST], 0.75) and row._left[BOOST] == 0, "which fills up while it waits")
	game.race.clock = game.race.last_use(0, BOOST) + Race.AGAIN
	game.hud.show_race(game.race)
	_check(row._left[BOOST] == 1 and row._slots[0][2].modulate.a == 1 and game.race.use(0, BOOST), "and is whole again just when it can be used")
	game.hud.show_results(game.race)
	_check(not row.visible, "it goes away for the results")
	game.set_physics_process(true)


## A new race, already past GO.
func _start(robot: bool) -> void:
	game.menu.mode = Menu.Mode.RACE if robot else Menu.Mode.FREE_RIDE
	game._line_up()
	game.race.clock = 0
	await _until(func() -> bool: return game.race.stage == Race.Stage.RACING and game.race.clock > 0.2)


func _used() -> Array:
	return [BOOST, STICKY, OIL].filter(func(a: int) -> bool: return game.race.last_use(0, a) > -INF)


func _press(where: Key, types: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = types
		e.physical_keycode = where
		e.pressed = down
		Input.parse_input_event(e)
		await _ticks(3)


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _until(done: Callable) -> void:
	while not done.call():
		await physics_frame


func _race(count: int) -> Race:
	var track: Track = Level.all[0].track(count)
	var cars: Array[RaceCar] = []
	for lane in count:
		cars.append(RaceCar.new(track, Track.lane_offset(count, lane)))
	var race := Race.new(cars)
	race.start()
	race.clock = 0
	return race


func _car(track: Track, at: float, speed: float, offset := 0.0) -> RaceCar:
	var car := RaceCar.new(track, offset)
	car.put_at(at)
	car.speed = speed
	return car


## Where the least curved 20 units of the track begin, without a gap in them.
func _straightest(track: Track) -> float:
	var best := 0.0
	var least := INF
	for from in range(0, int(track.length), 2):
		if not track.is_whole(from + 10, 10):
			continue
		var most := 0.0
		for i in 40:
			most = maxf(most, track.bend_at(from + i * 0.5).length())
		if most < least:
			least = most
			best = from
	return best


func _run(car: RaceCar, gas: bool, seconds: float) -> void:
	for i in roundi(seconds / DT):
		if car.state in [RaceCar.State.DRIVING, RaceCar.State.JUMPING]:
			car.step(DT, gas)


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed = failed or not ok
