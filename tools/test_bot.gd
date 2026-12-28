extends SceneTree
## Checks the bot on each Bot Difficulty and level: how often it crashes, and that a careful player can beat Hard without abilities.
## No GPU, about 30 seconds. Run: godot --headless --path . -s tools/test_bot.gd

const DT := 1.0 / 60
const PLAYER := 0.65     # the careful player: the share of the grip they use in bends. Any more, and they fly off the Roof's ramp...
const REACTS := 6        # ...and how many ticks late they do everything
var failed := false


func _initialize() -> void:
	Menu.settings = "user://test_bot.cfg"
	for level in Level.all:
		_rules(level.title, level.track(2))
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
