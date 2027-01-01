extends SceneTree
## Plays through Single Player from an empty settings file, by key press: what is locked, what a win earns and shows, and when the
## Great Scoot's song plays. No GPU, about 20 seconds.
## Run: godot --headless --path . -s tools/test_unlocks.gd      With "-- --abilities" too, which mustn't save any.

const StandIn := preload("stand_in_level.gd")
const SONG := "great_scoot/song.wav"
var game: Node
var menu: Menu
var failed := false


func _initialize() -> void:
	Menu.settings = "user://test_unlocks.cfg"
	DirAccess.remove_absolute(Menu.settings)
	Music.folder = "user://test_unlocks_music/"
	DirAccess.make_dir_recursive_absolute(Music.folder + "great_scoot")
	for file: String in ["1.wav", "2.wav", "3.wav", SONG]:
		DirAccess.copy_absolute("res://assets/sounds/wheels.wav", Music.folder + file)
	_table()
	_odd_files()
	_for_developers()
	game = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await _ticks(5)
	menu = game.menu
	menu._save("volume", "Music", 25)
	await _nothing_won()
	await _living_room()
	await _what_does_not_count()
	await _garage()
	await _song()
	game.free()
	for file: String in ["1.wav", "2.wav", "3.wav", SONG, "great_scoot", ""]:
		DirAccess.remove_absolute(Music.folder + file)
	DirAccess.remove_absolute(Menu.settings)
	print("FAILED" if failed else "All unlocking checks passed")
	quit(1 if failed else 0)


func _table() -> void:
	var all := []
	for prizes: Array in Unlocks.PRIZES.values():
		all.append_array(prizes)
	var cars := ToyCar.PAINTS.keys().slice(2)
	_check(all.size() == cars.size() + Menu.ABILITIES.size() and (cars + Menu.ABILITIES.keys()).all(func(prize: String) -> bool: return prize in all),
		"every ability, and every car but Green and Blue, can be won on one level")
	_check(Unlocks.giver("Ice Cream Van").id == "park", "the Ice Cream Van is won in the Park")
	var later: Array = Unlocks.PRIZES.keys().filter(func(id: String) -> bool: return Level.all.all(func(level: Level) -> bool: return level.id != id))
	var before := Level.all.duplicate()
	for id: String in later:
		_check(Unlocks.PRIZES[id].all(func(prize: String) -> bool: return prize in Menu.ABILITIES or Unlocks.has_car(prize)), "cars of the level %s are free until it exists" % id)
	for id: String in later:
		Level.all.push_front(Level.new(id, id, StandIn))   # in the wrong order, which mustn't matter
	_check(cars.all(func(car: String) -> bool: return not Unlocks.has_car(car)), "and locked once it does")
	for i in Unlocks.PRIZES.size():
		var open := Level.all.filter(Unlocks.is_open).map(func(level: Level) -> String: return level.id)
		_check(open.size() == i + 1 and Unlocks.PRIZES.keys()[i] in open, "with %d levels won, %d are open" % [i, i + 1])
		Unlocks.win(Level.all.filter(func(level: Level) -> bool: return level.id == Unlocks.PRIZES.keys()[i])[0], "Normal")
	_check(cars.all(Unlocks.has_car) and Unlocks.abilities() == Menu.ABILITIES.keys(), "winning them all earns everything")
	Level.all.assign(before)
	DirAccess.remove_absolute(Menu.settings)


func _odd_files() -> void:
	for value: Variant in ["nonsense", 7, {"a": 1}, [3, null, {}, "No such thing"], true]:
		var file := ConfigFile.new()
		file.set_value("volume", "Music", 75)
		for key: String in ["levels", "abilities", "song_next"]:
			file.set_value("unlocked", key, value)
		file.save(Menu.settings)
		Unlocks.take_song()
		var fresh: bool = not Unlocks.has_car("Not Rod") and Unlocks.abilities().is_empty()
		Unlocks.win(Level.all[0], "Normal")
		file.load(Menu.settings)
		_check(fresh and Unlocks.has_car("Not Rod") and file.get_value("volume", "Music") == 75, "%s in the file earns nothing, breaks nothing and loses nothing" % [value])
	DirAccess.remove_absolute(Menu.settings)


## What the Developer menu does to the file.
func _for_developers() -> void:
	Unlocks.reset()   # with no file at all
	Menu._save("volume", "Music", 75)
	Unlocks.reset()   # and with nothing won
	Unlocks.unlock_all()
	_check(Unlocks.won() == Level.all.map(func(level: Level) -> String: return level.id) and Unlocks.abilities() == Menu.ABILITIES.keys() and not Unlocks.take_song(),
		"unlocking everything wins every map and earns every ability")
	Unlocks.reset()
	var file := ConfigFile.new()
	file.load(Menu.settings)
	_check(not file.has_section("unlocked") and file.get_value("volume", "Music") == 75, "a reset forgets that and nothing else")
	DirAccess.remove_absolute(Menu.settings)


func _nothing_won() -> void:
	menu._single()
	await _tap()   # Race the robot
	await _tap()   # Normal
	_check(menu.title == "Choose a Map" and _locked("Garage") and not _locked("Living Room") and _choices()[0] == "Random", "only the first level is open")
	_check(_hints().is_empty(), "no hint beside an open one")
	_line("Back Yard").grab_focus()
	await process_frame
	_check(_hints() == ["Win the Garage race to unlock."], "a locked one says which race opens it %s" % [_hints()])
	var hint: Label = _line("Back Yard").get_child(0)
	_check(menu._scroll.get_global_rect().encloses(hint.get_global_rect()), "and the hint isn't cut off")
	_line("Garage").pressed.emit()
	_check(menu.title == "Choose a Map" and menu.level == 0, "choosing a locked one does nothing")
	menu.level = 1   # as after hosting a race there
	menu._choose_map()
	_check(root.gui_get_focus_owner().text == "Living Room", "a locked level doesn't start lit up either")
	menu.level = 0
	menu._choose_mode(Menu.Mode.FREE_RIDE)
	_check(_locked("Garage"), "it's locked for a Free Ride too")
	menu.multiplayer_race = true
	menu._choose_map()
	_check(not _locked("Garage"), "but not for races against each other")
	menu._single()
	menu._choose_mode(Menu.Mode.RACE)
	menu._choose_map()   # past "Difficulty"
	await _tap()
	_check(menu.title == "How Many Laps?" and _notes().any(func(text: String) -> bool: return "Win to earn" in text), "the menu says to win")
	await _tap()   # 3 laps
	var lines := _choices()
	var secrets := ToyCar.PAINTS.keys().filter(func(paint: String) -> bool: return not Unlocks.has_car(paint))
	_check(secrets == ToyCar.PAINTS.keys().filter(func(paint: String) -> bool: return Unlocks.giver(paint) != null) and lines.count("?") == secrets.size() and secrets.all(func(paint: String) -> bool: return paint not in lines), "cars still to be won have no name in the list")
	for i in 2:
		await _press(KEY_DOWN)
	await _ticks(3)
	_check(menu.shown == 2 and menu.car == 1 and menu.hides_car() and "Living Room" in menu._secret.get_child(1).text, "moving to one says where to win it")
	_check((game.racer.car._model.get_child(0) as MeshInstance3D).material_override is StandardMaterial3D, "and shows only its shape")
	await _tap()
	_check(menu.title == "Choose a Vehicle" and not game.racing, "it can't be chosen")
	menu.car = 2
	menu._choose_car()
	_check(menu.car == 0 and not menu.hides_car(), "a locked car that was chosen somehow gives way to a free one")


## A whole race, driven with the space bar.
func _living_room() -> void:
	await _tap()   # Green
	_check(game.racing and game.rival.rules.model in Unlocks.cars_on(Level.all[0]), "the robot drives a car that can be won there")
	await _race_and_win(false)
	_check(game.race.total_time(0) > 25 and Unlocks.won() == ["living_room"], "a win over 3 laps (%.1f s) is saved at once" % game.race.total_time(0))
	await _until(func() -> bool: return game.hud._prize.visible)
	for i in 8:   # someone still tapping
		await _tap()
	_check(game.hud._prize.visible and _prize() == "You won the Not Rod!" and game.racer.rules.model == 2, "the first prize shows before the replay, and tapping space doesn't skip it")
	var facing: Basis = game.racer.basis
	await _ticks(100)
	_check(not game.racer.basis.is_equal_approx(facing), "it turns on the spot")
	await _tap()
	await _ticks(3)
	_check(_prize() == "You won the Kind Man Van!" and game.racer.rules.model == 4, "then the second one")
	await _ticks(100)
	await _tap()
	await _ticks(3)
	_check(game.hud._results.visible and game.racer.rules.model == 0 and game.replay.at > 0 and game.cam.fov == 62, "then the replay, with the player's own car")
	await _tap()
	_check(game.race.stage == Race.Stage.FINISHED, "a second tap there doesn't start another race by accident")
	await _ticks(100)
	_check(root.gui_get_focus_owner().text == "Next Level", "Next Level starts lit up")
	await _press(KEY_RIGHT)
	await _tap()
	await _tap()   # the same difficulty
	_check(game.race.stage == Race.Stage.COUNTDOWN and menu.level == 0, "a later one does")
	await _race_and_win(true)
	_check(game.prizes.is_empty(), "winning again earns nothing new")
	game._to_menu()
	menu._choose_mode(Menu.Mode.RACE)
	menu._choose_map()   # past "Difficulty"
	_check(not _locked("Garage") and "Not Rod" not in _choices(), "the Garage is open")
	menu._collection()
	_check("Not Rod" in _choices() and "Kind Man Van" in _choices() and _choices().count("?") == ToyCar.PAINTS.keys().filter(func(paint: String) -> bool: return not Unlocks.has_car(paint)).size(), "and both cars are in the Collection")
	var file := ConfigFile.new()
	file.load(Menu.settings)
	_check(file.get_value("volume", "Music") == 25, "the other settings are still there")


func _what_does_not_count() -> void:
	menu.level = 1
	for what: String in ["one lap", "a Time Trial", "a race the robot wins", "a race that a robot drives", "a race between PCs"]:
		menu.laps = 1 if what == "one lap" else 3
		menu.mode = Menu.Mode.TIME_TRIAL if what == "a Time Trial" else Menu.Mode.RACE
		game._line_up()
		game.race.clock = 0
		match what:
			"a race the robot wins":
				game.rival.rules.put_at(game.track.length * 3 - 5)
				await _until(func() -> bool: return game.race.winner == 1)
				await _race_and_win(true)
			"a race that a robot drives":
				game.driver = func() -> bool: return true
				await _race_and_win(true)
				game.driver = Callable()
			"a race between PCs":
				game.link = Link.new(true)
				_check(not game._counts(), what + " doesn't count")
				game.link = null
				continue
			_:
				await _race_and_win(true)
		_check(game.race.finished(0) and Unlocks.won() == ["living_room"] and game.prizes.all(func(prize: String) -> bool: return prize.ends_with(Unlocks.MEDAL)), what + " opens no level and wins no car")
	game._to_menu()


func _garage() -> void:
	menu.level = 1
	menu.mode = Menu.Mode.RACE
	menu.laps = 3
	menu.car = 0
	game._line_up()
	_check(game.rival.rules.model == 3, "in the Garage, the robot drives the Great Scoot")
	_check(game.music._now not in [SONG, ""], "its song hasn't played yet")
	game.race.clock = 0
	game.race.uses.append(Vector4(0, RaceCar.Ability.BOOST, 0, 0))   # abilities don't spoil a win
	await _race_and_win(true)
	_check(Unlocks.abilities() == ["Rocket Boost"], "winning it earns Rocket Boost, and saves no other ability")
	await _until(func() -> bool: return game.hud._prize.visible)
	await _ticks(100)
	var words := _words()
	_check(_prize() == "You won Rocket Boost!" and Menu.ABILITIES["Rocket Boost"] in words and game.racer.rules.model == 0, "it shows with what it does")
	await _tap()
	await _ticks(3)
	_check(_prize() == "You won the Great Scoot!" and game.racer.rules.model == 3, "and then the Great Scoot")
	await _press(KEY_ESCAPE)
	_check(not game.racing and Unlocks.has_car("Great Scoot"), "leaving early loses nothing")


func _song() -> void:
	_check(game.music._now != SONG, "its song waits for the next race")
	menu.car = 1
	game._line_up()
	_check(game.music._now == SONG, "which it starts, whatever the car")
	await create_timer(0.5).timeout
	_check(game.music.playing, "and it can be heard")
	game._to_menu()
	game._line_up()
	_check(game.music._now not in [SONG, ""], "it stops for the next race with another car")
	var heard := func(times: int) -> int:
		var count := 0
		for i in times:
			game.music._next()
			count += int(game.music._now == SONG)
		return count
	_check(heard.call(20) == 0, "and doesn't come back with that car")
	menu.car = 3
	game._line_up()
	_check(heard.call(20) in [5, 6], "with the Great Scoot it's one of the four songs")
	game._to_menu()
	_check(heard.call(20) == 0, "and in the menu it isn't")
	game.music._songs.clear()
	var after := Music.new()   # as after a restart
	root.add_child(after)
	_check(after._songs.size() == 3 and SONG in after._songs + [after._now] and after._now != SONG, "after a restart it's still among them, waiting for the car")
	after.free()


## Hold space like a careful driver until both cars are home. `skip` leaves out most of the race.
func _race_and_win(skip: bool) -> void:
	var pilot := Autopilot.new(game.track, 0.9)
	if game.race.stage == Race.Stage.COUNTDOWN:
		game.race.clock = 0
	if skip and not game.race.finished(0):
		game.racer.rules.put_at(game.track.length * game.race.laps - 5)
	var hurried: bool = not skip or game.racers.size() == 1
	Engine.time_scale = 8
	while game.race.stage != Race.Stage.FINISHED:
		var gas: bool = pilot.gas(game.racer.rules) and not game._cat_ahead(game.racer.rules)
		if gas:
			Input.action_press("ui_accept")
		else:
			Input.action_release("ui_accept")
		if not hurried and game.race.finished(0):
			hurried = true
			game.rival.rules.put_at(game.track.length * game.race.laps - 5)
		await physics_frame
	Input.action_release("ui_accept")
	Engine.time_scale = 1


func _prize() -> String:
	return _words()[0]


func _words() -> Array:
	return game.hud._prize.get_children().filter(func(part: Node) -> bool: return part is Label).map(func(label: Label) -> String: return label.text)


func _line(text: String) -> Button:
	return menu._list.get_children().filter(func(b: Node) -> bool: return b is Button and b.text == text)[0]


func _locked(text: String) -> bool:
	return _line(text).icon == load("res://assets/lock.svg")


func _choices() -> Array:
	return menu._list.get_children().filter(func(b: Node) -> bool: return b is Button).map(func(b: Button) -> String: return b.text)


## The words showing beside the lines.
func _hints() -> Array:
	return menu._list.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.is_visible_in_tree()).map(func(l: Label) -> String: return l.text)


func _notes() -> Array:
	return menu._menu.get_children().filter(func(b: Node) -> bool: return b is Label).map(func(l: Label) -> String: return l.text)


func _tap() -> void:
	await _press(KEY_SPACE)


func _press(key: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.physical_keycode = key
		e.pressed = down
		Input.parse_input_event(e)
		await _ticks(2)
		await process_frame


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _until(done: Callable) -> void:
	while not done.call():
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "WRONG ", what)
	failed = failed or not ok
