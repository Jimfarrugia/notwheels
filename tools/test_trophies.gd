extends SceneTree
## Wins cups and trophies by key press, from a file with one old win, in a game with only the first levels: a cup for each difficulty, never a
## lesser one, a trophy once every level has its cup, and what the map list, the prizes, the Collection's tabs and the Developer menu show of it.
## And that each trophy is larger than the last, that only the best one glows, and that the turntable is always the same wooden one.
## No GPU, about 20 seconds.
## Run: godot --headless --path . -s tools/test_trophies.gd

var game: Node
var menu: Menu
var failed := false


func _initialize() -> void:
	Menu.settings = "user://test_trophies.cfg"
	DirAccess.remove_absolute(Menu.settings)
	_odd_files()
	var third := Level.all[2]
	Level.all.assign(Level.all.slice(0, 2))
	Menu._save("unlocked", "levels", ["living_room"])   # as from before there were cups
	Menu._save("developer", "on", true)
	game = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await _ticks(5)
	menu = game.menu

	_check(Unlocks.cup(Level.all[0]) == "" and Unlocks.trophies().is_empty(), "a win from before the cups gives none")
	_sizes()
	_glows()
	await _collection([], "")
	await _race("Easy", "Living Room")
	_check(_cups() == ["Bronze", ""] and Unlocks.trophies().is_empty() and game.prizes.is_empty(), "winning that level again on Easy gives its Bronze cup, without a screen for it")
	await _results("Bronze", "Easy")
	await _race("Hard", "Garage")
	_check(_cups() == ["Bronze", "Gold"] and Unlocks.trophies() == ["Bronze"], "a win on Hard gives a Gold cup, and the last cup that was missing gives the Bronze trophy")
	_check(game.prizes == ["Rocket Boost", "Great Scoot", "Bronze Trophy"], "which comes after what the level gives")
	await _until(func() -> bool: return game.hud._prize.visible)
	_check(not game.showcase.visible, "an ability has no turntable")
	await _next_prize()
	_check(game.racer.visible and game.showcase.visible and _shown() == [] and _glow() == "", "the car stands on the turntable, and doesn't give away the trophy")
	_check(_standing() == [], "with no trophy or empty plinth behind it")
	await _next_prize()
	_check("You won the Bronze Trophy!" in _words() and "You beat the bot on every level, on Easy or harder" in _words() and _shown() == ["Bronze"] and _glow() == "Bronze" and not game.racer.visible and game.showcase._trophies["Bronze"].position.y > 0, "then the trophy stands there itself")
	_check(_standing() == Unlocks.CUPS, "with the other plinths behind it")
	var facing: float = game.showcase._trophies["Bronze"].rotation.y
	var eye: Transform3D = game.cam.transform
	await _ticks(20)
	_check(not is_equal_approx(facing, game.showcase._trophies["Bronze"].rotation.y) and eye.is_equal_approx(game.cam.transform), "and turns, while the camera stands still")
	await _next_prize()
	_check(game.prizes.is_empty() and game.racer.visible and not game.showcase.visible, "then the replay, without them")
	await _race("Easy", "Garage")
	_check(_cups() == ["Bronze", "Gold"] and game.prizes.is_empty(), "a lesser cup doesn't replace a better one")
	await _results("", "Easy")
	await _race("Normal", "Living Room")
	_check(_cups() == ["Silver", "Gold"] and Unlocks.trophies() == ["Bronze", "Silver"] and game.prizes == ["Silver Trophy"], "one on Normal is Silver, and so is the trophy")
	await _race("Hard", "Living Room")
	_check(_cups() == ["Gold", "Gold"] and game.prizes == ["Gold Trophy"], "and the last Gold cup gives the Gold one")
	await _press(KEY_ESCAPE)
	_check(not game.racing and not game.showcase.visible and Unlocks.trophies() == Unlocks.CUPS, "leaving before seeing it loses nothing")

	Level.all.append(third)
	await _maps()
	_check(_icons() == ["cup_gold", "cup_gold", "cup_none"], "a level added later has an empty cup")
	_check((menu._list.get_child(0) as Button).icon == null, "and Random has none at all")
	await _press(KEY_ESCAPE, 3)
	await _collection(Unlocks.CUPS, "Gold")
	await _race("Easy", "Back Yard")
	await _until(func() -> bool: return game.hud._prize.visible)
	while game.prizes and game.prizes[0] in Menu.ABILITIES:
		await _next_prize()
	_check(not game.prizes.is_empty() and game.showcase.visible and game.racer.visible and _standing() == [] and _glow() == "", "a car won with every trophy already there stands alone too %s" % [game.prizes])
	_check(_cups() == ["Gold", "Gold", "Bronze"] and Unlocks.trophies() == Unlocks.CUPS and "Trophy" not in " ".join(game.prizes), "the trophies stay, and none is won twice")
	await _press(KEY_ESCAPE)
	await _tabs()

	await _developer("Reset Progress")
	await _press(KEY_DOWN)
	await _press(KEY_SPACE)
	_check(_cups() == ["", "", ""] and Unlocks.trophies().is_empty() and Unlocks.won().is_empty(), "Reset Progress takes the cups and trophies too")
	await _press(KEY_ESCAPE, 2)
	await _maps()
	_check(_icons() == ["cup_none", "lock", "lock"], "then only the first map is open, without a cup")
	await _press(KEY_ESCAPE, 3)
	menu.multiplayer_race = true
	menu._choose_map()
	_check(_icons() == ["", "", ""], "races against each other show no cups")
	menu.main()
	await _developer("Unlock Everything")
	_check(_cups() == ["", "", ""] and Unlocks.trophies().is_empty() and Unlocks.won().size() == 3, "Unlock Everything gives no cups or trophies")
	await _press(KEY_ESCAPE, 2)
	await _collection([], "")
	Level.all.assign(Level.all.slice(0, 2))
	await _race("Hard", "Living Room")
	await _race("Hard", "Garage")
	_check(game.prizes == ["Bronze Trophy", "Silver Trophy", "Gold Trophy"], "a win on Hard can give all three at once")
	await _until(func() -> bool: return game.hud._prize.visible)
	_check(_shown() == ["Bronze"], "which come one by one")
	await _next_prize()
	_check(_shown() == ["Bronze", "Silver"] and game.showcase._trophies["Bronze"].position.y == 0 and _glow() == "Silver", "each with the last one behind it. Silver glows while gold is still to come")
	await _next_prize()
	_check(_shown() == Unlocks.CUPS and _glow() == "Gold", "and then only gold does")
	await _press(KEY_ESCAPE)
	await _developer("Unlock Everything")
	_check(_cups() == ["Gold", "Gold"] and Unlocks.trophies() == Unlocks.CUPS, "Unlock Everything takes none away either")
	game.free()
	DirAccess.remove_absolute(Menu.settings)
	print("FAILED" if failed else "All trophy checks passed")
	quit(1 if failed else 0)


func _odd_files() -> void:
	var id := Level.all[0].id
	for value: Variant in ["nonsense", 7, [3, null, {}, "Platinum"], {id: 7}, {id: "Platinum"}, {id: null}, {3: ["Gold"]}, true]:
		var file := ConfigFile.new()
		file.set_value("volume", "Music", 75)
		for key: String in ["cups", "trophies"]:
			file.set_value("unlocked", key, value)
		file.save(Menu.settings)
		var fresh: bool = Unlocks.cup(Level.all[0]) == "" and Unlocks.trophies().is_empty()
		Unlocks.win(Level.all[0], "Normal")
		file.load(Menu.settings)
		_check(fresh and Unlocks.cup(Level.all[0]) == "Silver" and Unlocks.trophies().is_empty() and file.get_value("volume", "Music") == 75, "%s in the file is worth nothing and breaks nothing" % [value])
	DirAccess.remove_absolute(Menu.settings)


func _tabs() -> void:
	await _choose("Collection")
	_check(menu.showing_car and menu._shelf == null and _words(menu._keys).has("Change Tab"), "the Collection opens on the cars, and says how to change tab")
	var lit := root.gui_get_focus_owner()
	await _press(KEY_DOWN)
	_check(root.gui_get_focus_owner() != lit and menu.showing_car, "up and down still move through them")
	await _press(KEY_RIGHT)
	_check(menu._shelf != null and not menu.showing_car and not menu.revs_car() and not game.showcase.visible, "right shows the abilities")
	await _press(KEY_RIGHT)
	_check(menu._shelf == null and menu.showing_car, "right again comes round to the cars")
	await _press(KEY_LEFT)
	_check(menu._shelf != null and menu.title == "Collection", "and left goes the other way")
	await _press(KEY_SPACE)
	_check(menu.title == "" and menu._shelf == null, "space on Back leaves from there too")


## What stands in the Collection.
func _collection(trophies: Array, glow: String) -> void:
	await _choose("Collection")
	await _ticks(3)
	_check(game.showcase.visible and _shown() == trophies and _glow() == glow and game.racer.visible, "the car stands on the turntable, with %d trophies and %s glowing" % [trophies.size(), glow if glow else "none"])
	await _press(KEY_ESCAPE)
	await _ticks(3)
	_check(not game.showcase.visible, "which goes away with the Collection")
	menu._choose_car()
	await _ticks(3)
	_check(game.showcase.visible and _standing() == [] and _glow() == "" and game.racer.visible, "and the car to race with stands alone")
	menu.main()
	await _ticks(3)


## How large each trophy is, and the turntable.
func _sizes() -> void:
	var boxes := Unlocks.CUPS.map(func(metal: String) -> Array:
		return game.showcase._trophies[metal].get_children().filter(func(part: Node) -> bool: return part is MeshInstance3D and part != game.showcase._glints).map(func(part: MeshInstance3D) -> AABB: return part.mesh.get_aabb()))
	for i in 2:
		var bigger := true
		for part in 2:   # the plinth and the cup
			bigger = bigger and boxes[i + 1][part].size.x > boxes[i][part].size.x * 1.1
		_check(bigger and boxes[i + 1][1].end.y > boxes[i][1].end.y * 1.15, "%s is clearly larger than %s, and so is its plinth" % [Unlocks.CUPS[i + 1], Unlocks.CUPS[i]])
	var wide: float = game.showcase._table.mesh.get_aabb().size.x
	_check(wide > 1.05 and wide <= 2.0 and Showcase.EDGE * 2 < wide, "the turntable is wider than the first one, 1.0, and no more than twice that")


## Which one glows with any of them won, and that it's always the same turntable.
func _glows() -> void:
	var looks := func() -> Array: return range(game.showcase._table.mesh.get_surface_count()).map(game.showcase._table.get_active_material)
	var wood: Array = looks.call()
	_check(wood.any(func(look: StandardMaterial3D) -> bool: return look.albedo_texture != null), "the turntable is made of wood")
	for want: Array in [[[], ""], [["Bronze"], "Bronze"], [["Silver"], "Silver"], [["Bronze", "Silver"], "Silver"], [["Gold"], "Gold"], [Unlocks.CUPS, "Gold"]]:
		for on_it: String in [""] + want[0]:
			game.showcase.set_out(game.level, want[0], on_it)
			_check(_glow() == want[1] and _shown() == want[0] and looks.call() == wood, "with %s won%s, %s glows, on the same turntable" % [want[0], ", and %s on it" % on_it if on_it else "", want[1] if want[1] else "none"])
	game.showcase.hide()


## The trophy that glows, if the light, the halo and the sparkles agree.
func _glow() -> String:
	var show: Showcase = game.showcase
	var lit := show.glowing != ""
	if show.light.visible != lit or show._halo.visible != lit or show._glints.visible != (show.glowing == "Gold"):
		return "something else"
	if lit and Vector2(show._halo.position.x, show._halo.position.z) != Vector2(show._trophies[show.glowing].position.x, show._trophies[show.glowing].position.z):
		return "the wrong place"
	return show.glowing


func _shown() -> Array:
	return Unlocks.CUPS.filter(func(metal: String) -> bool: return game.showcase._trophies[metal].get_child(1).visible)


## The trophies that are there at all, even as an empty plinth.
func _standing() -> Array:
	return Unlocks.CUPS.filter(func(metal: String) -> bool: return game.showcase._trophies[metal].is_visible_in_tree())


func _cups() -> Array:
	return Level.all.map(Unlocks.cup)


## The pictures before the maps, without Random.
func _icons() -> Array:
	return range(Level.all.size()).map(func(i: int) -> String:
		var icon: Texture2D = menu._list.get_child(1 + i).icon
		return icon.resource_path.get_file().get_basename() if icon else "")


func _maps() -> void:
	await _choose("Single Player")
	await _choose("Race")
	await _press(KEY_SPACE)   # the last difficulty


func _developer(what: String) -> void:
	game._to_menu()
	await _choose("Settings")
	await _choose("Developer")
	await _choose(what)


## From the main menu through a whole race, which is won.
func _race(difficulty: String, map: String) -> void:
	game._to_menu()
	await _choose("Single Player")
	await _choose("Race")
	await _choose(difficulty)
	await _choose(map)
	await _choose("3 Laps")
	await _choose("Green")
	_check(game.racing and game.level.title == map and menu.difficulty == difficulty, "a race on %s in the %s" % [difficulty, map])
	game.race.clock = 0
	await physics_frame
	game.racer.rules.put_at(game.track.length * 3 - 3)
	Input.action_press("ui_accept")
	await _until(func() -> bool: return game.race.winner == 0)
	Input.action_release("ui_accept")
	game.rival.rules.put_at(game.track.length * 3 - 3)
	await _until(func() -> bool: return game.race.stage == Race.Stage.FINISHED)


## Go to a line of the menu with the arrow keys, and press space.
func _choose(line: String) -> void:
	await _press(KEY_UP, root.gui_get_focus_owner().get_index())
	for i in menu._list.get_child_count():
		if root.gui_get_focus_owner().text == line:
			break
		await _press(KEY_DOWN)
	_check(root.gui_get_focus_owner().text == line, "%s can be reached with the keys" % line)
	await _press(KEY_SPACE)


## The results show the cup that was just won and what for, or none.
func _results(cup: String, difficulty: String) -> void:
	var results: Hud.Results = game.hud._results
	await _until(func() -> bool: return results.is_visible_in_tree())
	await _ticks(2)
	_check(results._cup == cup and results._medal.visible == (cup != "") and (not cup or results._against == difficulty and results._medal.texture == load("res://assets/cup_%s.svg" % cup.to_lower())),
		"the results show %s" % ("the %s cup, for beating the bot on %s" % [cup, difficulty] if cup else "no cup"))


func _next_prize() -> void:
	await _until(func() -> bool: return game.patience <= 0)
	await _press(KEY_SPACE)
	await _ticks(3)


func _words(part: Node = game.hud._prize) -> Array:
	return part.get_children().filter(func(each: Node) -> bool: return each is Label).map(func(l: Label) -> String: return l.text)


func _press(key: Key, times := 1) -> void:
	for i in times * 2:
		var e := InputEventKey.new()
		e.keycode = key
		e.physical_keycode = key
		e.pressed = i % 2 == 0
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
