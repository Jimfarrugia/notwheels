extends "test_unlocks.gd"
## Checks what can be done after a race and from the pause menu without other PCs: again, restart, the next level, random ones,
## another car, and watching the replay. Also counts crashes. By key press, as in the test this builds on. No GPU, about 45 seconds.
## Run: godot --headless --path . -s tools/test_after_race.gd


func _initialize() -> void:
	Menu.settings = "user://test_after_race.cfg"
	Music.folder = "user://test_after_race_music/"
	DirAccess.remove_absolute(Menu.settings)
	game = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await _ticks(5)
	menu = game.menu
	menu.car = 1
	await _random_with_one_level()
	await _next_level()
	await _restart()
	await _an_ability_at_once()
	await _random()
	await _crashes()
	await _change_car()
	await _watch_replay()
	game.free()
	DirAccess.remove_absolute(Menu.settings)
	print("FAILED" if failed else "All checks after a race passed")
	quit(1 if failed else 0)


func _random_with_one_level() -> void:
	menu.laps = 1   # too short to open the next level
	menu._choose_mode(Menu.Mode.RACE)
	menu._choose_map()   # past "Difficulty"
	await _press(KEY_UP)
	await _tap()
	_check(menu.random and menu.level == 0 and menu.title == "How Many Laps?", "with only one level open, Random is that one")
	menu._choose_map()
	_check(root.gui_get_focus_owner().text == "Random", "Random stays lit up in the list")
	game._line_up()
	await _finish()
	_check(_offered() == ["Race Again", "Change Car", "Watch Replay", "Main Menu"], "after a random race there's no next level")
	await _tap()
	await _tap()   # the same difficulty
	_check(game.level == Level.all[0] and game.race.stage == Race.Stage.COUNTDOWN, "again is the same one, for want of another")
	game._to_menu()
	menu.random = false


func _next_level() -> void:
	menu.laps = 5
	game._line_up()
	_check(await _finish(true) == ["Next Level", "Race Again", "Change Car", "Watch Replay", "Main Menu"], "after a win there's a choice of five")
	_check(game.hud.verdict(game.race) == "You win!", "and it says so, loudly")
	_check(game.hud._offer.position.x + game.hud._offer.get_combined_minimum_size().x <= 1920 - Style.EDGE / 2, "and all five fit on the screen")
	game._line_up()
	await _race_and_win(true)
	while game.race.clock < 1.5 + game.PATIENCE or game.race.stage != Race.Stage.FINISHED:   # the clock starts again at the finish
		await _tap()
	_check(game.race.stage == Race.Stage.FINISHED and _offered().size() == 5 and game.patience > 0, "someone who keeps tapping space chooses nothing at first")
	var tapping := Time.get_ticks_msec()
	while game.race.stage == Race.Stage.FINISHED and Time.get_ticks_msec() < tapping + 3000:
		await _tap()
	_check(game.race.stage != Race.Stage.FINISHED, "but doesn't have to wait for ever (%.1f s more)" % ((Time.get_ticks_msec() - tapping) / 1000.0))
	game.menu.level = 0
	game._line_up()
	_check(await _finish(true) == ["Next Level", "Race Again", "Change Car", "Watch Replay", "Main Menu"], "winning a level again also leads on")
	var lit := []
	for key: Key in [KEY_RIGHT, KEY_DOWN, KEY_RIGHT, KEY_DOWN, KEY_RIGHT, KEY_LEFT, KEY_UP, KEY_LEFT, KEY_UP, KEY_LEFT]:
		await _press(key)
		lit.append(root.gui_get_focus_owner().text)
	_check(lit == ["Race Again", "Change Car", "Watch Replay", "Main Menu", "Next Level", "Main Menu", "Watch Replay", "Change Car", "Race Again", "Next Level"], "Next Level starts lit up, and any arrow key moves between them")
	await _tap()
	await _ticks(3)
	_check(game.level == Level.all[1] and game.race.stage == Race.Stage.COUNTDOWN and game.racers.size() == 2, "Next Level starts a race on the next one")
	_check(game.racer.rules.model == 1 and game.race.laps == 5 and game.rival.rules.model in Unlocks.cars_on(Level.all[1]), "with the same car and laps, and the bot in a car to be won there")
	menu.laps = 3
	game._line_up()
	game.race.clock = 0
	game.rival.rules.put_at(game.track.length * 3 - 5)
	await _until(func() -> bool: return game.race.winner == 1)
	await _finish()
	_check(_offered() == ["Race Again", "Change Car", "Watch Replay", "Main Menu"], "after losing there's no Next Level")
	menu.mode = Menu.Mode.TIME_TRIAL
	game._line_up()
	_check(await _finish() == ["Race Again", "Change Car", "Watch Replay", "Main Menu"], "nor after a Time Trial")
	menu.mode = Menu.Mode.RACE
	menu.level = Level.all.size() - 1
	game._line_up()
	game.race.winner = 0
	_check("Next Level" not in game._what_next(), "nor on the last level")
	menu.level = 0
	await _tap_main_menu()


func _tap_main_menu() -> void:
	game._line_up()
	await _finish()
	await _press(KEY_LEFT)
	await _tap()
	_check(not game.racing and menu.visible and menu.title == "", "Main Menu goes there")


func _restart() -> void:
	for solo: bool in [false, true]:
		menu.mode = Menu.Mode.TIME_TRIAL if solo else Menu.Mode.RACE
		game._line_up()
		game.race.clock = 0
		Input.action_press("ui_accept")
		await _ticks(90)
		Input.action_release("ui_accept")
		game._use(RaceCar.Ability.BOOST)
		var song: String = game.music._now
		await _press(KEY_ESCAPE)
		_check(_choices() == ["Continue", "Restart Race", "Next Song", "Settings", "Quit Race"], "the pause menu %s has Restart" % ("of a Time Trial" if solo else "against the bot"))
		await _press(KEY_DOWN)
		await _tap()
		await _ticks(3)
		_check(game.race.stage == Race.Stage.COUNTDOWN and not paused and not menu.visible and game.racers.all(func(car: Racer) -> bool: return car.rules.dist == Race.START and car.rules.speed == 0),
			"it puts everyone back on the start line, counting down")
		_check(game.replay.frames.is_empty() and game.music._now == song, "with a new replay and the same song")
	menu.multiplayer_race = true
	menu.pause()
	_check(_choices() == ["Continue", "Next Song", "Settings", "Quit Race"], "between PCs there's no Restart")
	menu.multiplayer_race = false
	menu.mode = Menu.Mode.RACE
	game._to_menu()


func _an_ability_at_once() -> void:
	menu.level = 1
	game._line_up()
	_check(game.abilities.is_empty(), "nothing to use yet")
	await _finish(true)
	_check("Rocket Boost" not in game.abilities, "nor just after winning it")
	await _press(KEY_RIGHT)   # Race Again
	await _tap()
	await _tap()   # the same difficulty
	game.race.clock = 0
	await _ticks(5)
	await _press(KEY_1)
	_check(game.abilities == ["Rocket Boost"] and game.race.uses.size() == 1 and game.hud._abilities._slots.size() == 1, "an ability just won works when racing again")
	game._to_menu()


func _random() -> void:
	menu._choose_mode(Menu.Mode.RACE)
	menu._choose_map()   # past "Difficulty"
	await _press(KEY_UP)   # from the second level, which was the last
	await _press(KEY_UP)
	_check(root.gui_get_focus_owner().text == "Random", "Random is above the levels")
	await _tap()
	menu.laps = 1
	game._line_up()
	var been := [menu.level]
	for i in 6:
		await _finish()
		await _tap()
		await _tap()   # the same difficulty
		await _ticks(3)
		been.append(menu.level)
		_check(game.race.stage == Race.Stage.COUNTDOWN and game.level == Level.all[menu.level], "racing again starts on %s" % game.level.title)
	_check(range(6).all(func(i: int) -> bool: return been[i] != been[i + 1]), "never the level just raced (%s)" % [been])
	_check(been.all(func(at: int) -> bool: return at in [0, 1, 2]), "and only those that are open")
	menu.multiplayer_race = true
	var all := {}
	for i in 300:
		menu.roll()
		all[menu.level] = true
	_check(all.size() == Level.all.size(), "between PCs, any level can come up")
	menu.multiplayer_race = false
	menu._choose_map()
	_line("Garage").pressed.emit()
	_check(not menu.random and menu.level == 1, "choosing a level puts an end to it")


## Holding space all the way flies off the first bend.
func _crashes() -> void:
	menu.level = 0
	menu.car = 1
	menu.laps = 1
	game._line_up()
	game.race.clock = 0
	var mine: RaceCar = game.racer.rules
	Input.action_press("ui_accept")
	for i in 2:
		await _until(func() -> bool: return mine.state == RaceCar.State.WRECKED)
		await _until(func() -> bool: return mine.state == RaceCar.State.DRIVING)
	Input.action_release("ui_accept")
	_check(mine.crashes == 2 and game.rival.rules.crashes == 0, "two crashes are counted, and none for the bot")
	await _finish()
	_check(mine.crashes == 2, "the results still have them")
	await _tap()
	_check(game.race.stage == Race.Stage.COUNTDOWN and mine.crashes == 0, "the next race starts from none")
	game._to_menu()


## Jim's example: he wins 007, takes it, and drives it on the next level.
func _change_car() -> void:
	var paints := ToyCar.PAINTS.keys()
	var prize := paints.find("007")
	menu.level = Level.all.find(Unlocks.giver("007"))
	menu.car = 1
	menu.laps = 3
	game._line_up()
	_check(game.rival.rules.model == prize, "the bot has the car to be won")
	await _finish(true)
	var next: int = Unlocks.after(game.level)
	await _open_the_cars()
	_check(menu.visible and menu.title == "Choose a Vehicle" and root.gui_get_focus_owner().text == paints[1], "Change Car opens the list, on the car just raced")
	_check(not game.hud.visible and not game.rival.visible and game.racer.visible and game.racer.rules.model == 1, "with only that car on show")
	await _press(KEY_UP)
	_check(menu.car == 0, "another one lights up")
	await _press(KEY_ESCAPE)
	await _ticks(3)
	_check(game.racing and not menu.visible and menu.car == 1 and game.racer.rules.model == 1, "Escape goes back to the results with the same car")
	_check(_offered().size() == 5 and root.gui_get_focus_owner().text == "Next Level", "and to the same choices, from the first")
	await _tap()
	_check(game.race.stage == Race.Stage.FINISHED, "tapping space once too often there chooses nothing")
	await _until(func() -> bool: return game.patience <= 0)
	await _open_the_cars()
	_line("007").grab_focus()
	await _ticks(3)
	await _tap()
	await _ticks(3)
	_check(not menu.visible and game.racer.rules.model == prize and game.cam.fov == 62, "a car that was just won can be chosen")
	_check(game.rival.rules.model != prize, "and the bot, which had it, takes another")
	_check(_offered() == ["Next Level", "Race Again", "Change Car", "Watch Replay", "Main Menu"], "Next Level is still there")
	await _until(func() -> bool: return game.patience <= 0)
	await _tap()
	await _ticks(3)
	_check(menu.level == next and game.level == Level.all[next] and game.race.stage == Race.Stage.COUNTDOWN and game.racer.rules.model == prize and game.rival.rules.model != prize,
		"and starts there with the new car")
	await _finish()
	await _open_the_cars()
	_line("Green").grab_focus()
	await _ticks(3)
	await _tap()
	await _until(func() -> bool: return game.patience <= 0)
	await _ticks(3)
	while root.gui_get_focus_owner().text != "Race Again":
		await _press(KEY_RIGHT)
	await _tap()
	await _ticks(3)
	_check(menu.visible and menu.title == "Difficulty" and root.gui_get_focus_owner().text == "Normal" and not game.hud.visible and game.race.stage == Race.Stage.FINISHED,
		"Race Again asks how hard, with the last one lit up")
	await _press(KEY_ESCAPE)
	await _ticks(3)
	_check(game.racing and not menu.visible and _offered().has("Race Again"), "Escape goes back to the results")
	await _until(func() -> bool: return game.patience <= 0)
	await _ticks(3)
	while root.gui_get_focus_owner().text != "Race Again":
		await _press(KEY_RIGHT)
	await _tap()
	await _ticks(3)
	await _press(KEY_DOWN)
	await _tap()
	await _ticks(3)
	_check(menu.difficulty == "Hard" and not menu.visible and game.cup_won == "" and game.robot.limit[0] > Autopilot.new(game.track, Autopilot.CARE["Normal"]).limit[0], "another one counts at once, and the last race's cup is forgotten")
	_check(game.race.stage == Race.Stage.COUNTDOWN and game.racer.rules.model == 0 and game.rival.visible, "Race Again has the new car too")
	game._to_menu()


func _open_the_cars() -> void:
	await _choose("Change Car")
	await _ticks(3)


## Move along the row after a race to this one, and choose it.
func _choose(what: String) -> void:
	while root.gui_get_focus_owner().text != what:
		await _press(KEY_RIGHT)
	await _tap()


func _watch_replay() -> void:
	menu.level = 0
	menu.laps = 1
	game._line_up()
	await _finish()
	var row := _offered().duplicate()
	await _choose("Watch Replay")
	_check(game.watching and _only_the_hint(), "Watch Replay leaves only the replay and a hint")
	await _tap()
	_check(game.watching, "a tap too many doesn't bring it all back")
	await _until(func() -> bool: return game.patience <= 0)
	await _tap()
	_check(not game.watching and game.hud._results.visible and _offered() == row and root.gui_get_focus_owner().text == "Watch Replay",
		"space brings it all back, with Watch Replay lit")
	await _tap()
	_check(not game.watching and game.race.stage == Race.Stage.FINISHED, "and a tap too many there chooses nothing")
	await _until(func() -> bool: return game.patience <= 0)
	await _ticks(3)
	await _tap()
	await _press(KEY_ESCAPE)
	_check(not game.watching and game.racing and not menu.visible and _offered() == row and root.gui_get_focus_owner().text == "Watch Replay",
		"Escape brings it back too, without leaving")
	await _until(func() -> bool: return game.patience <= 0)
	await _ticks(3)
	await _tap()
	_check(game.watching, "it can be watched again")
	game._start_race()
	await _ticks(3)
	_check(not game.watching and game.hud._corner.visible, "a new race starts with it off")
	await _finish()
	_check(game.hud._results.visible and "Watch Replay" in _offered(), "and ends with the results")
	game._to_menu()


func _only_the_hint() -> bool:
	var hud: Hud = game.hud
	var parts := hud.get_children().filter(func(part: Control) -> bool: return part.visible and part not in [hud._tags, hud._count])
	return parts == [hud._prompt] and hud.said == "{space} Show Results" and hud._count.text == "" and hud._tags.names.is_empty()


## Race to the end, look at any prizes, and wait until there's something to choose. Gives back the choices.
func _finish(win := false) -> Array:
	await _race_and_win(true)
	await _until(func() -> bool: return game.race.clock > 1.5)
	await _ticks(3)
	while game.prizes:
		await _until(func() -> bool: return game.patience <= 0)
		await _tap()
	await _ticks(3)
	_check(not win or game.race.winner == 0, "won")
	await _until(func() -> bool: return game.patience <= 0)
	await _ticks(3)
	return _offered()


func _offered() -> Array:
	return game.hud._offered if game.hud._offer.is_visible_in_tree() else []
