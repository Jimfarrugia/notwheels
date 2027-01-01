extends SceneTree
## Checks the menus: a way back from every one, Escape closing the game from the first, how choices are written, and what the Collection shows of the abilities,
## and the hidden developer options.
## Run: godot --headless --path . -s tools/test_menu.gd

var failed := false


func _initialize() -> void:
	Menu.settings = "user://test_menu.cfg"
	DirAccess.remove_absolute(Menu.settings)
	var game: Node = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	var menu: Menu = game.menu
	_check("Quit" in _choices(menu) and "Back" not in _choices(menu), "the main menu has Quit and no Back")
	for open: Callable in [menu._single, menu._multi, menu._choose_difficulty, menu._choose_map, menu._choose_laps, menu._choose_car, menu._collection, menu._settings, menu._developer]:
		open.call()
		var here := menu.title
		menu._back.call()
		var escape := menu.title
		open.call()
		var back := menu._list.get_children().filter(func(b: Node) -> bool: return b is Button and b.text == "Back")
		if back.size() == 1:
			back[0].pressed.emit()
		_check(back.size() == 1 and menu.title == escape and escape != here, "%s has one Back, which goes where Escape does" % here)

	var small := []
	for open: Callable in [menu.main, menu._single, menu._multi, menu._choose_map, menu._choose_laps, menu._choose_car, menu._collection, menu._settings, menu._choose_difficulty, menu._developer, menu._ask_reset, menu.pause, menu.wait.bind("", "Player 2", menu.close)]:
		open.call()
		for text: String in [menu.title] + _choices(menu):
			small.append_array(Array(text.split(" ", false)).filter(func(word: String) -> bool: return word != "a" and word != "the" and word[0] != word[0].to_upper()))
	_check(small.is_empty(), "every title and choice is Capitalized, levels and cars too %s" % [small])
	menu.laps = 10
	menu._choose_laps()
	_check(root.gui_get_focus_owner().text == "3 Laps", "the choice of laps starts on 3, whatever was chosen last")
	menu.laps = 3

	_difficulty(menu)
	await _long_map_list(menu)
	await _pause_menu(game, menu)
	await _developer_options(game, menu)

	for open: Callable in [menu._choose_car, menu._collection]:
		open.call()
		await process_frame
		var list := menu._menu.get_global_rect()
		_check(list.position.y >= 0 and list.end.y < menu._keys.position.y, "all %d cars fit between the top and the prompt (%.0f to %.0f)" % [ToyCar.PAINTS.size(), list.position.y, list.end.y])

	for earned: Array in [[], ["Sticky Tyres"], Menu.ABILITIES.keys()]:
		menu._save("unlocked", "abilities", earned)
		menu._collection(1)
		await process_frame
		var words := menu._shelf.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
		var told := Menu.ABILITIES.keys().filter(func(a: String) -> bool: return a in words and Menu.ABILITIES[a] in words)
		_check(told == earned and words.count("?") == Menu.ABILITIES.size() - earned.size(), "with %d abilities earned, only those are explained" % earned.size())
		var row: Control = menu._shelf.get_child(0)
		_check(row.get_rect().end.x <= 1920 and row.get_rect().end.y < menu._keys.position.y and row.position.x > menu._menu.get_global_rect().end.x, "and they all fit on the screen, beside the menu (%s)" % row.get_rect())
	menu.main()
	_check(menu._shelf == null, "they go away with the Collection")
	DirAccess.remove_absolute(Menu.settings)
	print("FAILED" if failed else "All menu checks passed, if Escape now closes the game")
	if failed:
		quit(1)
		return
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	Input.parse_input_event(escape)
	await create_timer(2).timeout
	_check(false, "Escape closes the game")
	quit(1)


## "Difficulty" comes between "Race" and the map, and Back goes one step at a time.
func _difficulty(menu: Menu) -> void:
	menu._single()
	_check(_choices(menu) == ["Race", "Time Trial", "Free Ride", "Back"], "Single Player offers a race, a Time Trial and a Free Ride")
	_press(menu, "Race")
	_check(menu.title == "Difficulty" and _choices(menu) == ["Easy", "Normal", "Hard", "Back"], "racing the bot asks how hard")
	_press(menu, "Hard")
	_check(menu.title == "Choose a Map" and menu.difficulty == "Hard", "then which map")
	_press(menu, "Back")
	_check(menu.title == "Difficulty" and root.gui_get_focus_owner().text == "Hard", "Back from the map goes to Difficulty, on the one chosen last")
	_press(menu, "Back")
	_check(menu.title == "Single Player", "and from there to Single Player")
	_press(menu, "Free Ride")
	_check(menu.title == "Choose a Map", "a Free Ride doesn't ask")
	_press(menu, Level.all[0].title)
	_check(menu.title == "Choose a Vehicle" and menu.laps == 0, "and goes from the map to the car, with no laps to choose")
	_press(menu, "Back")
	_check(menu.title == "Choose a Map", "Back from the cars goes to the map")
	menu.pause()
	_check(_choices(menu) == ["Continue", "Restart Ride", "Next Song", "Settings", "Quit Ride"], "its pause menu speaks of a ride")
	menu._single()
	_press(menu, "Free Ride")
	_press(menu, "Back")
	_check(menu.title == "Single Player", "and goes back to Single Player")
	menu._settings()
	_check(_choices(menu).any(func(c: String) -> bool: return c.begins_with("Graphics")) and not _choices(menu).any(func(c: String) -> bool: return "Difficulty" in c), "Settings has Graphics and no difficulty")


## Up to eight maps the list is whole. With more, ten lines show and the rest scroll, and nothing else moves.
func _long_map_list(menu: Menu) -> void:
	var real := Level.all.duplicate()
	Level.all.resize(8)
	menu.random = false
	menu.level = 0
	menu._choose_map()
	await process_frame
	var still := _still_parts(menu)
	var bar := menu._scroll.get_v_scroll_bar()
	_check(_in_sight(menu).size() == menu._list.get_child_count(), "with eight maps nothing scrolls")
	while Level.all.size() < 14:
		Level.all.append(Level.all[Level.all.size() % 8])
	menu._choose_map()
	await process_frame
	_check(not bar.visible and _in_sight(menu).size() == 10, "with fourteen, ten lines show, without a scroll bar")
	_check(_still_parts(menu) == still, "and the heading, list and keys don't move %s %s" % [still, _still_parts(menu)])
	var lines := menu._list.get_child_count()
	var seen := true
	for action: String in ["ui_down", "ui_up"]:
		for i in lines - (2 if action == "ui_down" else 1):   # it opens on the second line
			await _tap(action)
			seen = seen and root.gui_get_focus_owner().get_index() in _in_sight(menu) and not _cut(menu)
		_check(seen and root.gui_get_focus_owner() == menu._list.get_child(lines - 1 if action == "ui_down" else 0), "%s reaches the end, with the lit line in sight and none cut off" % action)
	for i in 3:
		await _wheel(menu, MOUSE_BUTTON_WHEEL_DOWN)
	_check(_in_sight(menu)[0] == 3 and not _cut(menu) and root.gui_get_focus_owner().get_index() in _in_sight(menu), "the wheel scrolls by whole lines, and the lit line stays in sight (%s)" % [_in_sight(menu)])
	menu.level = 13
	menu.multiplayer_race = true   # or it would be locked
	menu._choose_map()
	await process_frame
	_check(root.gui_get_focus_owner() == menu._list.get_child(14) and 14 in _in_sight(menu) and not _cut(menu), "it opens on the last map with it in sight %s" % [_in_sight(menu)])
	menu._choose_laps()
	await process_frame
	_check(_in_sight(menu).size() == menu._list.get_child_count(), "and other lists don't scroll")
	menu.multiplayer_race = false
	menu.level = 0
	Level.all.assign(real)


func _still_parts(menu: Menu) -> Array:
	return [menu._menu.get_child(0).get_global_position(), menu._scroll.get_global_position(), menu._keys.position]


## The lines that are wholly in the list's window.
func _in_sight(menu: Menu) -> Array:
	var window := menu._scroll.get_global_rect().grow(1)
	return range(menu._list.get_child_count()).filter(func(i: int) -> bool: return window.encloses(menu._list.get_child(i).get_global_rect()))


## Is any line partly in the window?
func _cut(menu: Menu) -> bool:
	var window := menu._scroll.get_global_rect()
	return menu._list.get_children().any(func(line: Button) -> bool:
		return window.grow(-1).intersects(line.get_global_rect()) and not window.grow(1).encloses(line.get_global_rect()))


func _tap(action: String) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)
		await process_frame


func _wheel(menu: Menu, button: MouseButton) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.position = menu._scroll.get_global_rect().get_center()
	e.pressed = true
	e.factor = 1
	root.push_input(e, true)
	await process_frame


func _pause_menu(game: Node, menu: Menu) -> void:
	menu.laps = 3   # not a Free Ride
	for players: int in [1, 2]:
		menu.multiplayer_race = players == 2
		menu.pause()
		_check(_choices(menu) == (["Continue", "Restart Race"] if players == 1 else ["Continue"]) + ["Next Song", "Settings", "Quit Race"], "the pause menu for %d" % players)
		_press(menu, "Settings")
		_check(_choices(menu).size() == 4 and _choices(menu)[0].begins_with("Full Screen") and _choices(menu)[1].begins_with("Sound") and _choices(menu)[2].begins_with("Music") and menu.pausing, "its Settings has no Graphics, and the race stays paused")
		for i in 3:
			var line: Button = menu._list.get_child(i)
			line.pressed.emit()
			_check(menu.title == "Settings" and menu.pausing and _choices(menu).size() == 4 and root.gui_get_focus_owner() == menu._list.get_child(i), "changing line %d stays in it" % i)
		_press(menu, "Back")
		_check(menu.title == "Paused" and menu.pausing, "and Back goes to the pause menu")
		_press(menu, "Settings")
		menu._back.call()
		_check(menu.title == "Paused" and menu.pausing, "as Escape does")
		menu.close()
	menu.multiplayer_race = false

	_check(Music.title_of({"TITLE": "Teapot Blues", "artist": "The Saucers"}, "a.ogg") == "Teapot Blues - The Saucers", "a song with both shows both")
	_check(Music.title_of({"title": "Teapot Blues"}, "a.ogg") == "Teapot Blues", "without an artist, only the title")
	_check(Music.title_of({"artist": "The Saucers"}, "great_scoot/03 - teapot_blues.mp3") == "teapot blues", "without a title, the file's name, tidied")

	var song := AudioStreamWAV.load_from_file("res://assets/sounds/wheels.wav")
	song.loop_mode = AudioStreamWAV.LOOP_FORWARD
	song.loop_end = roundi(song.get_length() * song.mix_rate)
	song.tags = {"title": "Teapot Blues"}
	game.music._songs.clear()
	game.music.stop()
	menu.pause()
	await process_frame
	_check(not menu._playing.visible, "with no song, nothing is shown")
	game.music._now = "x.wav"
	game.music._start("x.wav", song)
	await process_frame
	_check(menu._playing.visible and menu._song.text == "Now Playing: Teapot Blues" and menu._playing.get_rect().end.x == 1920, "paused, the song is named top right")
	_press(menu, "Settings")
	await process_frame
	_check(menu._playing.visible, "in Settings too")
	song = song.duplicate()
	song.tags = {"title": "Kettle Rag"}
	game.music._start("x.wav", song)   # as Next Song does
	await process_frame
	_check(menu._song.text == "Now Playing: Kettle Rag", "and it changes with the song")
	menu.close()
	menu.wait("Opponent has paused")
	await process_frame
	_check(menu._playing.visible, "the others see their own song")
	menu.main()
	await process_frame
	_check(not menu._playing.visible, "and not in the main menu")
	game.music.stop()


## Typing the word, the menu it adds to Settings, and what is in there. All by key press.
func _developer_options(game: Node, menu: Menu) -> void:
	Level.all.sort_custom(func(a: Level, b: Level) -> bool: return Unlocks.PRIZES.keys().find(a.id) < Unlocks.PRIZES.keys().find(b.id))
	menu.main()
	menu._choose_laps()
	_check(_choices(menu) == ["3 Laps", "5 Laps", "10 Laps", "Back"] and root.gui_get_focus_owner().text == "3 Laps", "without developer options there's no 1 lap")
	menu.main()
	await _type("garbage")
	await _type("garaxge")
	await _type("g")
	await _key(KEY_A, true)
	await _type("rage")
	_check(menu.title == "" and not Menu.developer(), "wrong letters and key repeats don't switch them on")
	for open: Callable in [menu._single, menu._settings, menu._collection]:
		open.call()
		await _type("garage")
		_check(menu.title != "" and not Menu.developer(), "nor does the word in %s" % menu.title)
	menu.main()
	await _type("gar")
	menu._single()
	menu.main()
	await _type("age")
	_check(menu.title == "" and not Menu.developer(), "nor half of it before leaving the main menu and half after")
	await _type("gaga")   # the second g starts a new try
	await _key(KEY_SHIFT)
	await _type("rage")
	var file := ConfigFile.new()
	file.load(Menu.settings)
	_check(menu.title == "Settings" and root.gui_get_focus_owner().text == "Developer" and _choices(menu)[-2] == "Developer" and file.get_value("developer", "on") == true,
		"the word opens Settings on Developer, and is kept in the file")
	menu.main()
	await _type("garage")
	_check(menu.title == "Settings" and root.gui_get_focus_owner().text == "Developer", "typing it again does the same")
	menu.pause()
	_press(menu, "Settings")
	_check("Developer" not in _choices(menu), "the pause menu's Settings never has it")
	menu.close()
	menu._choose_laps()
	_check(_choices(menu) == ["1 Lap", "3 Laps", "5 Laps", "10 Laps", "Back"] and root.gui_get_focus_owner().text == "3 Laps", "with it there's 1 lap, and 3 still starts lit")

	var graphics := Graphics.chosen
	Graphics.chosen = "Low"   # so "Restart Now" is in the list too
	menu._settings(-1)
	await _key(KEY_SPACE)
	_check(menu.title == "Developer" and _choices(menu) == ["Reset Progress", "Unlock Everything", "Hide This Menu", "Back"], "Developer has its three choices")
	await _key(KEY_ESCAPE)
	_check("Restart Now" in _choices(menu) and root.gui_get_focus_owner().text == "Developer", "and Back goes to Settings, on Developer")
	Graphics.chosen = graphics

	var kept := {"volume": ["Music", 25], "bot": ["difficulty", "Hard"], "screen": ["full", false], "graphics": ["level", "High"]}
	for section: String in kept:
		menu._save(section, kept[section][0], kept[section][1])
	await _key(KEY_SPACE)
	await _key(KEY_DOWN)
	await _key(KEY_SPACE)
	file.load(Menu.settings)
	_check(Level.all.all(Unlocks.is_open) and ToyCar.PAINTS.keys().all(Unlocks.has_car) and Unlocks.abilities() == Menu.ABILITIES.keys(), "Unlock Everything opens every map, car and ability")
	_check(menu.title == "Developer" and "Everything unlocked" in _words(menu), "and says so")

	menu.car = ToyCar.PAINTS.keys().find("Ice Cream Van")
	menu.level = Level.all.size() - 1
	await _key(KEY_UP)
	await _key(KEY_SPACE)
	_check(menu.title == "Reset Progress?" and _choices(menu) == ["No", "Yes"] and root.gui_get_focus_owner().text == "No", "Reset Progress asks first, on No")
	await _key(KEY_SPACE)
	_check(menu.title == "Developer" and not Unlocks.won().is_empty(), "No changes nothing")
	await _key(KEY_SPACE)
	await _key(KEY_ESCAPE)
	_check(menu.title == "Developer" and not Unlocks.won().is_empty(), "nor does Escape")
	await _key(KEY_SPACE)
	await _key(KEY_DOWN)
	await _key(KEY_SPACE)
	file = ConfigFile.new()   # load() would keep what it had
	file.load(Menu.settings)
	_check(not file.has_section("unlocked") and kept.keys().all(func(section: String) -> bool: return file.get_value(section, kept[section][0]) == kept[section][1]) and Menu.developer(),
		"Yes locks it all again, and leaves the other settings alone")
	_check(menu.title == "Developer" and "Progress reset" in _words(menu), "and says so")
	for i in 5:
		await physics_frame
	_check(menu.car == 0 and menu.level == 0 and game.level == Level.all[0] and game.racer.rules.model == 0, "no locked car or map stays picked, behind the menu either")
	menu._choose_laps()
	menu.mode = Menu.Mode.RACE
	menu.multiplayer_race = false
	menu._choose_laps()
	_check("Win over 3 laps or more to earn something new" in _words(menu), "with 1 lap, the note says how many laps it takes")

	menu._developer()
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	await _key(KEY_SPACE)
	_check(menu.title == "Settings" and "Developer" not in _choices(menu) and not Menu.developer(), "Hide This Menu switches them off")
	menu._choose_laps()
	_check("Win to earn something new" in _words(menu), "and without 1 lap it only says to win")


func _words(menu: Menu) -> Array:
	return menu._menu.get_children().filter(func(b: Node) -> bool: return b is Label).map(func(l: Label) -> String: return l.text)


func _type(word: String) -> void:
	for letter in word:
		await _key(letter.to_upper().unicode_at(0) as Key)


func _key(key: Key, echo := false) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.physical_keycode = key
		e.pressed = down
		e.echo = echo and down
		Input.parse_input_event(e)
		await process_frame


func _press(menu: Menu, text: String) -> void:
	(menu._list.get_children().filter(func(b: Node) -> bool: return b is Button and b.text == text)[0] as Button).pressed.emit()


func _choices(menu: Menu) -> Array:
	return menu._list.get_children().filter(func(b: Node) -> bool: return b is Button).map(func(b: Button) -> String: return b.text)


func _check(ok: bool, what: String) -> void:
	failed = failed or not ok
	print("ok    " if ok else "WRONG ", what)
