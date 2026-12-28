extends "test_unlocks.gd"
## Checks what can be done after a race and from the pause menu without other PCs: again, restart, the next level, and random ones. By key
## press, as in the test this builds on. No GPU, about 30 seconds.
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
	game.free()
	DirAccess.remove_absolute(Menu.settings)
	print("FAILED" if failed else "All checks after a race passed")
	quit(1 if failed else 0)


func _random_with_one_level() -> void:
	menu.laps = 1   # too short to open the next level
	menu._choose_rival(true)
	await _press(KEY_UP)
	await _tap()
	_check(menu.random and menu.level == 0 and menu.title == "How Many Laps?", "with only one level open, Random is that one")
	menu._choose_map()
	_check(root.gui_get_focus_owner().text == "Random", "Random stays lit up in the list")
	game._line_up()
	await _finish()
	_check(_offered() == ["Race Again", "Main Menu"], "after a random race there's no next level")
	await _tap()
	_check(game.level == Level.all[0] and game.race.stage == Race.Stage.COUNTDOWN, "again is the same one, for want of another")
	game._to_menu()
	menu.random = false


func _next_level() -> void:
	menu.laps = 5
	game._line_up()
	_check(await _finish(true) == ["Next Level", "Race Again", "Main Menu"], "after a win there's a choice of three")
	game._line_up()
	await _race_and_win(true)
	for i in 60:
		await _tap()
	_check(game.race.stage == Race.Stage.FINISHED and _offered().size() == 3 and game.patience > 0, "someone who keeps tapping space chooses nothing")
	_check(await _finish(true) == ["Next Level", "Race Again", "Main Menu"], "winning a level again also leads on")
	var lit := []
	for key: Key in [KEY_RIGHT, KEY_DOWN, KEY_RIGHT, KEY_LEFT, KEY_UP, KEY_LEFT]:
		await _press(key)
		lit.append(root.gui_get_focus_owner().text)
	_check(lit == ["Race Again", "Main Menu", "Next Level", "Main Menu", "Race Again", "Next Level"], "Next Level starts lit up, and any arrow key moves between them")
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
	_check(_offered() == ["Race Again", "Main Menu"], "after losing there's no Next Level")
	menu.robot = false
	game._line_up()
	_check(await _finish() == ["Race Again", "Main Menu"], "nor after a solo race")
	menu.robot = true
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
		menu.robot = not solo
		game._line_up()
		game.race.clock = 0
		Input.action_press("ui_accept")
		await _ticks(90)
		Input.action_release("ui_accept")
		game._use(RaceCar.Ability.BOOST)
		var song: String = game.music._now
		await _press(KEY_ESCAPE)
		_check(_choices() == ["Continue", "Restart Race", "Quit Race"], "the pause menu %s has Restart" % ("of a solo race" if solo else "against the bot"))
		await _press(KEY_DOWN)
		await _tap()
		await _ticks(3)
		_check(game.race.stage == Race.Stage.COUNTDOWN and not paused and not menu.visible and game.racers.all(func(car: Racer) -> bool: return car.rules.dist == Race.START and car.rules.speed == 0),
			"it puts everyone back on the start line, counting down")
		_check(game.replay.frames.is_empty() and game.music._now == song, "with a new replay and the same song")
	menu.multiplayer_race = true
	menu.pause()
	_check(_choices() == ["Continue", "Quit Race"], "between PCs there's no Restart")
	menu.multiplayer_race = false
	menu.robot = true
	game._to_menu()


func _an_ability_at_once() -> void:
	menu.level = 1
	game._line_up()
	_check(game.abilities.is_empty(), "nothing to use yet")
	await _finish(true)
	_check("Rocket Boost" not in game.abilities, "nor just after winning it")
	await _press(KEY_RIGHT)   # Race Again
	await _tap()
	game.race.clock = 0
	await _ticks(5)
	await _press(KEY_1)
	_check(game.abilities == ["Rocket Boost"] and game.race.marks[0][RaceCar.Ability.BOOST] != INF and game.hud._abilities._slots.size() == 1, "an ability just won works when racing again")
	game._to_menu()


func _random() -> void:
	menu._choose_rival(true)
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
		await _ticks(3)
		been.append(menu.level)
		_check(game.race.stage == Race.Stage.COUNTDOWN and game.level == Level.all[menu.level], "racing again starts on %s" % game.level.title)
	_check(range(6).all(func(i: int) -> bool: return been[i] != been[i + 1]), "never the level just raced (%s)" % [been])
	_check(been.all(func(at: int) -> bool: return at in [0, 1, 2]), "and only those that are open")
	menu.multiplayer_race = true
	var all := {}
	for i in 60:
		menu.roll()
		all[menu.level] = true
	_check(all.size() == Level.all.size(), "between PCs, any level can come up")
	menu.multiplayer_race = false
	menu._choose_map()
	_line("Garage").pressed.emit()
	_check(not menu.random and menu.level == 1, "choosing a level puts an end to it")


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
