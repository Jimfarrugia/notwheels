extends "test_unlocks.gd"
## Plays Time Trial by key press: the way there, one car and its ghost on the two-lane track, which runs are kept, the medals,
## and what Reset Progress takes away. No GPU, about 30 seconds.
## Run: godot --headless --path . -s tools/test_time_trial.gd

var home: Level


func _initialize() -> void:
	Menu.settings = "user://test_time_trial.cfg"
	Music.folder = "user://test_time_trial_music/"
	DirAccess.remove_absolute(Menu.settings)
	home = Level.all[0]
	Unlocks.reset()   # what a test that broke off may have left
	_medals()
	game = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await _ticks(5)
	menu = game.menu
	await _menus()
	await _first_run()
	await _slower()
	await _faster()
	await _by_a_robot()
	await _cannot_save()
	await _bad_files()
	await _other_modes()
	await _reset()
	game.free()
	DirAccess.remove_absolute(Unlocks.best_run(home).get_base_dir())
	DirAccess.remove_absolute(Menu.settings)
	print("FAILED" if failed else "All Time Trial checks passed")
	quit(1 if failed else 0)


func _medals() -> void:
	var gold: float = Medals.TIMES[home.id][2]
	_check(Medals.best(home, gold + 0.004) == "Gold" and Medals.best(home, gold + 0.006) == "Silver", "a time that reads the same as gold's is gold")
	_check(Unlocks.win_medal(home, 999).is_empty() and Unlocks.medal(home) == "", "a slow time gives no medal")
	for value: Variant in ["nonsense", 7, [1], {home.id: 3}, {home.id: "Lead"}]:
		Menu._save("unlocked", "medals", value)
		_check(Unlocks.medal(home) == "", "%s in the file is no medal" % [value])
	Unlocks.reset()
	Unlocks.unlock_all()
	_check(Level.all.all(func(level: Level) -> bool: return Unlocks.medal(level) == ""), "Unlock Everything gives no medals")
	var file := ConfigFile.new()
	file.load(Menu.settings)
	file.set_value("unlocked", "levels", [])   # the abilities stay
	file.save(Menu.settings)


func _menus() -> void:
	await _tap()
	_check(_choices() == ["Race", "Time Trial", "Free Ride", "Back"], "Single Player offers all three")
	await _press(KEY_DOWN)
	await _tap()
	_check(menu.title == "Choose a Map" and _icon(home) == "medal_none" and _locked("Garage"), "Time Trial goes to the maps, with an empty medal, and the Garage locked")
	await _press(KEY_ESCAPE)
	_check(menu.title == "Single Player" and root.gui_get_focus_owner().text == "Time Trial", "Escape goes back to it")
	await _tap()
	await _tap()
	_check(menu.title == "Choose a Vehicle" and menu.laps == 3, "from the map to the car, always with 3 laps")
	await _press(KEY_ESCAPE)
	_check(menu.title == "Choose a Map", "and back to the maps")
	await _tap()
	await _tap()
	_check(game.racing and game.race.stage == Race.Stage.COUNTDOWN and game.race.laps == 3, "then it starts")
	_check(game.racers.size() == 1 and not game.rival.visible and game.room.get_node("Track2").visible and game.racer.rules.offset == Track.lane_offset(2, 0), "one car, in the first lane of the two-lane track")
	_check(game.ghost == null and game.cat_place > 0, "with nobody in the other lane yet")


func _first_run() -> void:
	game.cat_plan = []   # waiting for the cat can cost this driver the medal
	game.race.clock = 0
	await _ticks(3)
	await _press(KEY_1)
	_check(game.abilities.is_empty() and game.hud._abilities._slots.is_empty() and game.race.uses.is_empty(), "no abilities, though all of them are earned")
	_check(game.hud._corner.ghost == INF, "no dot for a ghost that isn't there")
	var timer: Hud.Timed = game.hud._timer
	_check(timer.is_visible_in_tree() and absf(float(timer._now) - game.race.clock) < 0.05, "the time so far is in their place (%s)" % timer._now)
	_drive_it()
	var total: float = game.race.total_time(0)
	_check(total > 25 and _saved_best() == total, "the first run (%.2f s) is saved at once" % total)
	_check(game.trial.new and Unlocks.medal(home) == Medals.best(home, total) and Unlocks.medal(home) != "", "and wins its medal: " + Unlocks.medal(home))
	_check(absi(game.run.states.size() - roundi(total * 60)) <= 2, "it's as long as the race")
	await _ticks(2)
	_check(timer.is_visible_in_tree() and timer._now == Hud.Results._clock(total), "it stops at the total (%s)" % timer._now)
	await _until(func() -> bool: return game.hud._prize.visible)
	_check(not timer.visible, "and makes way for the medal")
	_check(_prize() == "You won the %s Medal!" % Unlocks.medal(home), "the medal gets its own moment")
	await _to_results()
	_check(game.hud._results.visible and game.ghost == null and _offers() == ["Race Again", "Change Car", "Watch Replay", "Main Menu"], "then the results, still without a ghost")


func _slower() -> void:
	var kept := _file()
	var medal := Unlocks.medal(home)
	await _tap()   # Race Again
	await _ticks(3)
	var ghost: Ghost = game.ghost
	var places: Array[Transform3D] = game.best.places(game.track, Track.lane_offset(2, 1))
	_check(ghost != null and ghost.position.distance_to(game.track.pose(Race.START, Track.lane_offset(2, 1)).origin) < 0.1, "next time the ghost waits in the other lane")
	game.race.clock = 0.5
	var stood := true
	while game.race.stage == Race.Stage.COUNTDOWN:
		stood = stood and ghost.transform.is_equal_approx(places[0])
		await physics_frame
	_check(stood, "through the countdown")
	var off := 0.0
	for i in 200:
		await physics_frame
		off = maxf(off, ghost.position.distance_to(places[game.replay.frames.size() - 1].origin))
	_check(off < 0.001 and ghost.position.distance_to(places[0].origin) > 1, "it drives in step with the clock (%.4f off)" % off)
	var map: Hud.RaceCorner = game.hud._corner
	_check(absf(map.ghost - game.best.moves[(game.replay.frames.size() - 1) * Run.WIDTH]) < 1 and map.ghost_color == Style.CARS[ToyCar.PAINTS.keys().find(game.best.car)], "and has its dot on the map (at %.0f)" % map.ghost)
	await _press(KEY_ESCAPE)
	var there := ghost.transform
	await _ticks(30)
	_check(ghost.transform == there, "a pause stops it")
	await _press(KEY_DOWN)
	await _tap()
	await _ticks(3)
	_check(game.race.stage == Race.Stage.COUNTDOWN and ghost == game.ghost and ghost.transform.is_equal_approx(places[0]), "Restart puts it back on the line")
	_check(_file() == kept, "and throws the run away")
	await _run_in(Medals.TIMES[home.id][0] + 5)
	_check(_file() == kept and not game.trial.new and game.trial.medal == "" and game.prizes.is_empty() and Unlocks.medal(home) == medal, "a slower run changes nothing, and the medal stays")
	_check(game.trial.times == Medals.TIMES[home.id], "the results have all three times without a medal too")
	await _to_results()
	var followed := true
	for i in 30:
		await physics_frame
		var at: int = posmod(game.replay.at - 1, game.replay.frames.size())
		followed = followed and ghost.transform.is_equal_approx(places[mini(at, places.size() - 1)])
	_check(followed and game.replay.at > 0, "the ghost is in the replay too")


func _faster() -> void:
	var old: Ghost = game.ghost
	var kept := _file()
	game._start_race()
	await _run_in(Medals.TIMES[home.id][2] - 1)
	_check(_file() != kept and _saved_best() == game.race.total_time(0) and game.trial.new, "a faster run takes its place")
	_check(Unlocks.medal(home) == "Gold" and game.trial.times == Medals.TIMES[home.id], "with a gold medal, and all three times to show")
	_check(game.prizes == (["Gold Medal"] if game.trial.before > Medals.TIMES[home.id][2] else []), "shown if it's better than the one before")
	await _to_results()
	_check(game.ghost == old, "the replay still has the ghost that was raced")
	game._start_race()
	_check(game.ghost != null and game.ghost.run == game.best and _saved_best() == game.best.crossings[-1], "and the next start the new one")
	await _run_in(Medals.TIMES[home.id][0] - 0.5)
	_check(game.trial.medal == "Bronze" and Unlocks.medal(home) == "Gold" and game.prizes.is_empty(), "a bronze run doesn't take the gold medal away")


func _by_a_robot() -> void:
	var kept := _file()
	Menu._save("unlocked", "medals", {})
	game._start_race()
	game.driver = func() -> bool: return true
	await _run_in(20)
	game.driver = Callable()
	_check(_file() == kept and Unlocks.medal(home) == "" and game.prizes.is_empty() and not game.trial.new, "a run driven by a robot saves nothing")


func _cannot_save() -> void:
	var kept := _file()
	var in_the_way := Unlocks.best_run(home) + ".new"
	DirAccess.make_dir_absolute(in_the_way)
	game._start_race()
	await _run_in(20)
	await _to_results()
	_check(_file() == kept and game.hud._results.visible and not _offers().is_empty(), "the results show even if the run can't be saved")
	DirAccess.remove_absolute(in_the_way)


func _bad_files() -> void:
	var good := _file()
	for bad: PackedByteArray in [PackedByteArray(), good.slice(0, 200), good.slice(0, 100) + PackedByteArray([1, 2, 3]) + good.slice(103)]:
		var file := FileAccess.open(Unlocks.best_run(home), FileAccess.WRITE)
		file.store_buffer(bad)
		file.close()
		game._to_menu()
		menu.mode = Menu.Mode.TIME_TRIAL
		game._line_up()
		_check(game.ghost == null and game.racing, "a damaged file (%d bytes) leaves the lane empty" % bad.size())
	await _run_in(30)
	_check(_saved_best() == game.race.total_time(0), "and the next run takes its place")
	game._to_menu()
	_check(game.ghost == null, "the ghost isn't behind the menu")


func _other_modes() -> void:
	menu._choose_mode(Menu.Mode.TIME_TRIAL)
	_check(_icon(home) == "medal_gold", "the maps show the medal")
	menu._choose_mode(Menu.Mode.RACE)
	menu._choose_map()
	_check(_icon(home) == "cup_none", "but a race shows the cup")
	menu.laps = 3
	game._line_up()
	await _ticks(2)
	_check(not game.hud._timer.visible, "a race has no timer")
	_check(game.hud._corner.ghost == INF, "and no ghost's dot")
	_check(game.ghost == null and game.run == null and game.racers.size() == 2 and game.abilities.size() == 3, "a race has the bot and the abilities, and no ghost")
	game.race.clock = 0
	await _race_and_win(true)
	_check(game.trial.is_empty(), "and no medals")
	game._to_menu()
	menu._choose_mode(Menu.Mode.FREE_RIDE)
	game._line_up()
	_check(game.ghost == null and game.room.get_node("Track1").visible and game.racer.rules.offset == 0 and game.abilities.size() == 3, "a Free Ride has one lane, and abilities")
	menu.mode = Menu.Mode.TIME_TRIAL   # straight from there
	menu.laps = 3
	game._line_up()
	_check(game.ghost != null and game.room.get_node("Track2").visible, "and Time Trial two again")
	game._to_menu()
	menu._multi()
	_check(menu.mode == Menu.Mode.RACE and menu.laps == 3, "between PCs it's always a race")
	menu.main()


func _reset() -> void:
	var folder := Unlocks.best_run(home).get_base_dir()
	var other := folder + "/mine.txt"
	FileAccess.open(other, FileAccess.WRITE).store_string("x")
	menu._developer()
	await _tap()
	await _press(KEY_DOWN)
	await _tap()
	_check(Unlocks.medal(home) == "" and DirAccess.get_files_at(folder) == PackedStringArray(["mine.txt"]), "Reset Progress deletes the medals and the best runs, and nothing else")
	DirAccess.remove_absolute(other)
	menu._single()
	menu._choose_mode(Menu.Mode.TIME_TRIAL)
	_check(_icon(home) == "medal_none", "so the maps show none")


## A whole race with the space bar, tick by tick but without waiting for each.
func _drive_it() -> void:
	var pilot := Autopilot.new(game.track, 0.6)   # slow enough not to win gold
	game.set_physics_process(false)
	while game.race.stage != Race.Stage.FINISHED:
		if pilot.gas(game.racer.rules) and not game._cat_ahead(game.racer.rules):
			Input.action_press("ui_accept")
		else:
			Input.action_release("ui_accept")
		game._physics_process(1.0 / 60)
	Input.action_release("ui_accept")
	game.set_physics_process(true)


## Finish the race that is starting in about this many seconds, without driving it.
func _run_in(total: float) -> void:
	game.race.clock = 0
	await _until(func() -> bool: return game.race.stage == Race.Stage.RACING and game.race.clock > 0.1)
	game.race.crossings[0] = [total / 3, total * 2 / 3]
	game.race.clock = total - 0.2
	game.racer.rules.put_at(game.track.length * 3 + Race.LINE - 2)
	game.racer.rules.speed = 10
	await _until(func() -> bool: return game.race.stage == Race.Stage.FINISHED)
	_check(absf(game.race.total_time(0) - total) < 0.1, "finished in %.2f s" % game.race.total_time(0))


func _to_results() -> void:
	await _until(func() -> bool: return game.race.clock > 1.5)
	while game.prizes:
		await _until(func() -> bool: return game.patience <= 0)
		await _tap()
	await _until(func() -> bool: return game.patience <= 0)
	await _ticks(3)


func _offers() -> Array:
	return game.hud._offered if game.hud._offer.is_visible_in_tree() else []


func _file() -> PackedByteArray:
	return FileAccess.get_file_as_bytes(Unlocks.best_run(home))


func _saved_best() -> float:
	var saved := Run.read(Unlocks.best_run(home), home, game.track)
	return saved.crossings[-1] if saved else INF


func _icon(level: Level) -> String:
	return _line(level.title).icon.resource_path.get_file().get_basename()
