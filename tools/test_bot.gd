extends SceneTree
## Checks the bot on each Bot Difficulty and level: how often it crashes, that a careful player can beat Hard without abilities, and that
## once there are some, it takes using them. No GPU, about a minute. Run: godot --headless --path . -s tools/test_bot.gd

const DT := 1.0 / 60
const PLAYER := 0.65     # the careful player: the share of the grip they use in bends. Any more, and they fly off the Roof's ramp...
const REACTS := 6        # ...and how many ticks late they do everything
var failed := false


func _initialize() -> void:
	Menu.settings = "user://test_bot.cfg"
	for level in Level.all:
		_rules(level.title, level.track(2))
		_on_oil(level)
		for abilities: Array in _stages(level):
			_with_abilities(level, abilities)
	await _in_the_game()
	DirAccess.remove_absolute(Menu.settings)
	print("FAILED" if failed else "All bot checks passed")
	quit(1 if failed else 0)


func _rules(where: String, track: Track) -> void:
	var tally := {1: 0, 2: 0}
	var wrong := 0
	for laps: int in Menu.LAPS:
		for n in 5:
			seed(n)
			var bot := _bot(track, "Easy")
			bot.plan_blunders(track, Track.lane_offset(2, 1), laps)
			var crashes: int = _race(track, bot, laps)[1]
			if tally.has(crashes):
				tally[crashes] += 1
			else:
				wrong += 1
	_check(wrong == 0 and tally[1] > 0 and tally[2] > 0, "%s: on Easy it crashes once (%d) or twice (%d) in every race, of any length" % [where, tally[1], tally[2]])
	for laps: int in [3, 10]:
		var easy := _bot(track, "Easy")
		easy.plan_blunders(track, Track.lane_offset(2, 1), laps)
		var times := [_race(track, easy, laps), _race(track, _bot(track, "Normal"), laps), _race(track, _bot(track, "Hard"), laps)]
		var player := _race(track, Autopilot.new(track, PLAYER), laps, REACTS)
		_check(times[1][1] + times[2][1] == 0 and times[0][0] > times[1][0] + 2 and times[1][0] > times[2][0] + 0.4 * laps, "%d laps take it %.1f s on Easy, %.1f on Normal and %.1f on Hard" % [laps, times[0][0], times[1][0], times[2][0]])
		_check(player[1] == 0 and player[0] < times[2][0] - 0.2, "a careful player beats Hard (%.1f s)" % player[0])


## The abilities a player has on first reaching a level, if any, and all three.
func _stages(level: Level) -> Array:
	var order := Unlocks._order()
	var earned := []
	for id: String in order.slice(0, order.find(level.id)):
		earned.append_array(Unlocks.PRIZES[id])
	var first := range(3).filter(func(ability: int) -> bool: return Menu.ABILITIES.keys()[ability] in earned)
	return [first, [0, 1, 2]] if first.size() in [1, 2] else [[0, 1, 2]]


## Oil in Hard's lane, at 8 places round the lap: it doesn't crash more than a bot that doesn't notice. In places nobody could help it.
func _on_oil(level: Level) -> void:
	var crashes := {false: 0, true: 0}
	var track := level.track(2)
	for notices: bool in crashes:
		for n in 8:
			var bot := _bot(track, "Hard")
			if notices:
				bot.plan_abilities(track, Track.lane_offset(2, 1), 3, [])
			crashes[notices] += _duel(level, null, bot, track.length * n / 8).cars[1].crashes
	_check(crashes[true] < crashes[false] or crashes[false] == 0 and crashes[true] == 0, "%s: on oil at 8 places, Hard crashes %d times, and %d if it didn't notice" % [level.title, crashes[true], crashes[false]])


## Hard has these abilities too: a player who leaves them alone loses, and one who uses them well can win.
func _with_abilities(level: Level, abilities: Array) -> void:
	var track := level.track(2)
	var wins := {false: 0, true: 0}
	var behind := INF
	var once := true
	var crashes := 0
	for uses: bool in wins:
		for n in 3:
			seed(n)
			var bot := _hard(level, 1, Autopilot.ARMED, abilities)
			var race := _duel(level, _hard(level, 0, PLAYER, abilities if uses else []), bot)
			wins[uses] += int(race.winner == 0)
			if not uses:
				behind = minf(behind, race.total_time(0) - race.total_time(1))
				crashes += race.cars[1].crashes
			var used := Array(race.uses).filter(func(use: Vector4) -> bool: return use.x == 1).map(func(use: Vector4) -> int: return int(use.y))
			used.sort()
			once = once and used == abilities
	var names := ", ".join(abilities.map(func(ability: int) -> String: return Menu.ABILITIES.keys()[ability]))
	_check(once and crashes == 0, "%s with %s: Hard uses each once in every race, and doesn't crash" % [level.title, names])
	_check(wins[false] == 0 and wins[true] > 0, "a careful player who uses none wins %d of 3 (behind by %.1f s or more), and one who does %d of 3" % [wins[false], behind, wins[true]])


func _hard(level: Level, lane: int, care: float, abilities: Array) -> Autopilot:
	var track := level.track(2)
	var pilot := Autopilot.new(track, care)
	pilot.plan_abilities(track, Track.lane_offset(2, lane), 3, abilities, Spider.place_on(track) if level.animal == Spider else -INF)
	return pilot


## Three laps between the careful player and the bot, with the web but no other animals. Or with no player, and `oil` in the bot's lane.
func _duel(level: Level, player: Autopilot, bot: Autopilot, oil := -1.0) -> Race:
	var track := level.track(2)
	var cars: Array[RaceCar] = [RaceCar.new(track, Track.lane_offset(2, 0)), RaceCar.new(track, Track.lane_offset(2, 1))]
	var race := Race.new(cars)
	race.start()
	race.stage = Race.Stage.RACING
	race.clock = 0
	if oil >= 0:
		race.uses.append(Vector4(0, RaceCar.Ability.OIL, 0, oil))
		race.out = [0]
	var asked := []
	var air := [0.0, 0.0]
	while race.stage == Race.Stage.RACING and race.clock < 300:
		if player:
			player.use_abilities(race, 0)
			asked.append(player.gas(cars[0]))
		bot.use_abilities(race, 1)
		var gas := [asked.pop_front() if asked.size() > REACTS else player != null, bot.gas(cars[1])]
		for lane in [0, 1] if player else [1]:
			var before := cars[lane].state
			cars[lane].step(DT, race.can_drive(lane) and gas[lane])
			if cars[lane].state == RaceCar.State.FLYING:
				air[lane] = 0.0 if before == RaceCar.State.DRIVING else air[lane] + DT
				if air[lane] > 0.9:
					cars[lane].land()
			if level.animal == Spider and cars[lane].dist > track.length / 2 and absf(fposmod(cars[lane].dist - Spider.place_on(track) + track.length / 2, track.length) - track.length / 2) < Spider.WEB_LONG / 2:
				race.catch(lane)
		race.step(DT)
		if race.stage == Race.Stage.RACING:
			race.apply_abilities(race.clock)
	return race


func _bot(track: Track, difficulty: String) -> Autopilot:
	return Autopilot.new(track, Autopilot.CARE[difficulty])


## How long a race takes, and how many crashes it had. A crash costs about as long as in the game.
func _race(track: Track, pilot: Autopilot, laps: int, late := 0) -> Array:
	var car := RaceCar.new(track, Track.lane_offset(2, 1))
	car.put_at(Race.START)
	var asked := []
	var crashes := 0
	var time := 0.0
	var air := 0.0
	while car.dist < Race.LINE + laps * track.length and time < 1000:
		asked.append(pilot.gas(car))
		var before := car.state
		car.step(DT, asked.pop_front() if asked.size() > late else true)
		if car.state == RaceCar.State.FLYING:
			if before == RaceCar.State.DRIVING:
				crashes += 1
				air = 0
			air += DT
			if air > 0.9:
				car.land()
		time += DT
	return [time, crashes]


## The setting, and a race on every level against the bot on Easy.
func _in_the_game() -> void:
	var file := ConfigFile.new()
	file.set_value("bot", "difficulty", 7)
	file.save(Menu.settings)
	var game: Node = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	var menu: Menu = game.menu
	_check(menu.difficulty == "Normal", "it's Normal unless something sensible was saved")
	var seen := []
	for i in 3:
		menu._settings()
		var line: Button = menu._list.get_children().filter(func(b: Node) -> bool: return b is Button and b.text.begins_with("Bot Difficulty"))[0]
		seen.append(line.text)
		line.pressed.emit()
	_check(seen == ["Bot Difficulty: Normal", "Bot Difficulty: Hard", "Bot Difficulty: Easy"], "the button in Settings goes through all three")
	menu._switch_difficulty()
	file.load(Menu.settings)
	_check(file.get_value("bot", "difficulty") == "Hard", "and it's remembered")
	menu.laps = 1
	for difficulty: String in ["Hard", "Normal", "Easy"]:
		menu.difficulty = difficulty
		game._line_up()
		_check(is_equal_approx(game.robot.limit[0], Autopilot.new(game.track, Autopilot.CARE[difficulty]).limit[0]) and (game.robot.blunders.size() > 0) == (difficulty == "Easy"), "the next race is against %s" % difficulty)
	file.set_value("unlocked", "abilities", ["Rocket Boost", "Oil Slick"])
	file.save(Menu.settings)
	for difficulty: String in ["Hard", "Normal", "Easy"]:
		menu.difficulty = difficulty
		game._line_up()
		var has: Array = game.robot.plan.keys()
		has.sort()
		_check(has == ([RaceCar.Ability.BOOST, RaceCar.Ability.OIL] if difficulty == "Hard" else []), "the player's abilities are for the bot too only on Hard, not %s" % difficulty if difficulty != "Hard" else "on Hard the bot has the player's abilities")
	for i in Level.all.size():
		menu.level = i
		game._line_up()
		game.race.clock = 0
		game.driver = func() -> bool: return false
		var crashes := [0]
		var count := func() -> void: crashes[0] += 1
		game.rival.exploded.connect(count)
		Engine.time_scale = 8
		Engine.physics_ticks_per_second = 480   # so that every tick is still a 60th of a second of the race
		while not game.race.finished(1):
			await physics_frame
		Engine.time_scale = 1
		Engine.physics_ticks_per_second = 60
		game.rival.exploded.disconnect(count)
		_check(crashes[0] in [1, 2], "%s: in a real race of one lap it blew up %d times" % [Level.all[i].title, crashes[0]])
	game._to_menu()
	_check(game.robot.blunders.is_empty(), "the cars behind the menu don't crash")
	game.free()


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "WRONG ", what)
	failed = failed or not ok
