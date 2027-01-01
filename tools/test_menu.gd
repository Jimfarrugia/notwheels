extends SceneTree
## Checks the menus: a way back from every one, Escape closing the game from the first, how choices are written, and what the Collection shows of the abilities.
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
	for open: Callable in [menu._single, menu._multi, menu._choose_difficulty, menu._choose_map, menu._choose_laps, menu._choose_car, menu._collection, menu._settings]:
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
	for open: Callable in [menu.main, menu._single, menu._multi, menu._choose_map, menu._choose_laps, menu._choose_car, menu._collection, menu._settings, menu._choose_difficulty, menu.pause, menu.wait.bind("", "Player 2", menu.close)]:
		open.call()
		for text: String in [menu.title] + _choices(menu):
			small.append_array(Array(text.split(" ", false)).filter(func(word: String) -> bool: return word != "a" and word != "the" and word[0] != word[0].to_upper()))
	_check(small.is_empty(), "every title and choice is Capitalized, levels and cars too %s" % [small])
	menu.laps = 10
	menu._choose_laps()
	_check(root.gui_get_focus_owner().text == "3 Laps", "the choice of laps starts on 3, whatever was chosen last")

	_difficulty(menu)
	await _long_map_list(menu)
	await _pause_menu(game, menu)

	for open: Callable in [menu._choose_car, menu._collection]:
		open.call()
		await process_frame
		var list := menu._menu.get_global_rect()
		_check(list.position.y >= 0 and list.end.y < menu._keys.position.y, "all %d cars fit between the top and the prompt (%.0f to %.0f)" % [ToyCar.PAINTS.size(), list.position.y, list.end.y])

	for earned: Array in [[], ["Sticky Tyres"], Menu.ABILITIES.keys()]:
		menu._save("unlocked", "abilities", earned)
		menu._collection()
		await process_frame
		var words := menu._shelf.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
		var told := Menu.ABILITIES.keys().filter(func(a: String) -> bool: return a in words and Menu.ABILITIES[a] in words)
		_check(told == earned and words.count("?") == Menu.ABILITIES.size() - earned.size(), "with %d abilities earned, only those are explained" % earned.size())
		var column: Control = menu._shelf.get_child(0)
		_check(column.get_rect().end.y <= 1080, "and they all fit on the screen (down to %.0f)" % column.get_rect().end.y)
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


## "Difficulty" comes between "Race the Bot" and the map, and Back goes one step at a time.
func _difficulty(menu: Menu) -> void:
	menu._single()
	_press(menu, "Race the Bot")
	_check(menu.title == "Difficulty" and _choices(menu) == ["Easy", "Normal", "Hard", "Back"], "racing the bot asks how hard")
	_press(menu, "Hard")
	_check(menu.title == "Choose a Map" and menu.difficulty == "Hard", "then which map")
	_press(menu, "Back")
	_check(menu.title == "Difficulty" and root.gui_get_focus_owner().text == "Hard", "Back from the map goes to Difficulty, on the one chosen last")
	_press(menu, "Back")
	_check(menu.title == "Single Player", "and from there to Single Player")
	_press(menu, "Race Solo")
	_check(menu.title == "Choose a Map", "racing solo doesn't ask")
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
	_check(_still_parts(menu) == still, "and the heading, note and keys don't move %s %s" % [still, _still_parts(menu)])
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
	return [menu._menu.get_child(0).get_global_position(), menu._menu.get_child(2).get_global_position(), menu._keys.position]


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


func _press(menu: Menu, text: String) -> void:
	(menu._list.get_children().filter(func(b: Node) -> bool: return b is Button and b.text == text)[0] as Button).pressed.emit()


func _choices(menu: Menu) -> Array:
	return menu._list.get_children().filter(func(b: Node) -> bool: return b is Button).map(func(b: Button) -> String: return b.text)


func _check(ok: bool, what: String) -> void:
	failed = failed or not ok
	print("ok    " if ok else "WRONG ", what)
