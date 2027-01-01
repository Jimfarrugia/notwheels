extends SceneTree
## Checks that the level chosen in the menu is the one that gets raced on, with a stand-in as the second level. No GPU.
## Run: godot --headless --path . -s tools/test_levels.gd      Other PCs following the host's choice: tools/test_two_pcs.py

const StandIn := preload("stand_in_level.gd")
var game: Node
var failed := false


func _initialize() -> void:
	var ids := Level.all.map(func(level: Level) -> String: return level.id)
	_check(ids.all(func(id: String) -> bool: return ids.count(id) == 1), "no two levels share their files")
	StandIn.add()
	game = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await _ticks(2)
	var home: float = game.track.length
	_check(game.level == Level.all[0] and is_equal_approx(home, Level.all[0].track().length), "the game opens on the first level")
	for solo: bool in [false, true]:
		var kind := "Free Ride" if solo else "against the robot"
		game.menu._choose_mode(Menu.Mode.FREE_RIDE if solo else Menu.Mode.RACE)
		game.menu._choose_map()   # past "Difficulty"
		_check(_choices() == ["Random"] + Level.all.map(func(level: Level) -> String: return level.title) + ["Back"], "the menu lists every level")
		var old: Node = game.room
		_press(StandIn.TITLE)
		await _ticks(2)
		_check(game.level.title == StandIn.TITLE and not is_instance_valid(old) and game.get_children().count(game.room) == 1, "choosing another brings out its room at once, and only its room")
		_check(game.cat == null, "and no cat, because it has no animal")
		game.menu._choose_car()
		await _ticks(2)
		_check(game.racer.position.is_equal_approx(game.level.layout.SHOW_CAR + Vector3.UP * Showcase.HIGH), "the car to choose stands where that level says")
		_check(await _turns_with_table(), "and is drawn turning with the turntable")
		game._line_up()
		await _ticks(2)
		_check(game.menu.level == Level.all.size() - 1 and game.racers.size() == (1 if solo else 2) and game.racers.all(func(car: Racer) -> bool: return car.rules.track == game.track)
			and is_equal_approx(game.track.length, StandIn.track(1 if solo else 2).length), "%s, the race is on its track (%.0f long)" % [kind, game.track.length])
		_check(game.line.position.distance_to(game.track.pose(Race.LINE).origin) < 1, "with the start line across it")
		if not solo:
			await _whole_race()
		game._to_menu()
		await _ticks(2)
		_check(game.level.title == StandIn.TITLE, "it stays behind the menu afterwards")
		game.menu._choose_map()
		_check(root.gui_get_focus_owner().text == StandIn.TITLE, "and stays lit up in the list")
		_press(Level.all[0].title)
		await _ticks(2)
		_check(game.level == Level.all[0] and is_equal_approx(game.track.length, home) and (game.cat != null) == ResourceLoader.exists(Cat.MODEL), "choosing the first level brings all of it back")
	print("FAILED" if failed else "All level checks passed")
	game.free()
	Level.all.pop_back()
	quit(1 if failed else 0)


## It was once drawn on its way round from how it stood on the track, over and over, so it twitched.
func _turns_with_table() -> bool:
	for i in 20:
		await physics_frame
		await process_frame
		var table: Transform3D = game.showcase._table.get_global_transform_interpolated()
		var car: Transform3D = game.racer.get_global_transform_interpolated()
		if not car.origin.is_equal_approx(table.origin + Vector3.UP * Showcase.HIGH) or car.basis.get_rotation_quaternion().angle_to(table.basis.get_rotation_quaternion()) > 0.02:
			return false
	return true


## Race the robot for a lap, and watch the start of the replay.
func _whole_race() -> void:
	game.race.laps = 1
	game._start_race()
	game.race.clock = 0
	var pilot := Autopilot.new(game.track)
	game.driver = func() -> bool: return pilot.gas(game.racer.rules)
	await game._to_replay()
	await _ticks(5)
	_check(game.race.finished(0) and game.race.finished(1), "both cars get round it (%.1f s and %.1f s)" % [game.race.total_time(0), game.race.total_time(1)])


func _choices() -> Array:
	return game.menu._list.get_children().filter(func(b: Node) -> bool: return b is Button).map(func(b: Button) -> String: return b.text)


func _press(line: String) -> void:
	for button in game.menu._list.get_children():
		if button is Button and button.text == line:
			button.pressed.emit()
			return


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed = failed or not ok
