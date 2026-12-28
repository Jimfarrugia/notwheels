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
	for open: Callable in [menu._single, menu._multi, menu._choose_map, menu._choose_laps, menu._choose_car, menu._collection, menu._settings]:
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
	for open: Callable in [menu.main, menu._single, menu._multi, menu._choose_map, menu._choose_laps, menu._choose_car, menu._collection, menu._settings, menu.pause, menu.wait.bind("", "Player 2", menu.close)]:
		open.call()
		for text: String in [menu.title] + _choices(menu):
			small.append_array(Array(text.split(" ", false)).filter(func(word: String) -> bool: return word != "a" and word != "the" and word[0] != word[0].to_upper()))
	_check(small.is_empty(), "every title and choice is Capitalized, levels and cars too %s" % [small])
	menu.laps = 10
	menu._choose_laps()
	_check(root.gui_get_focus_owner().text == "3 Laps", "the choice of laps starts on 3, whatever was chosen last")

	for open: Callable in [menu._choose_car, menu._collection]:
		open.call()
		await process_frame
		var list := menu._list.get_global_rect()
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


func _choices(menu: Menu) -> Array:
	return menu._list.get_children().filter(func(b: Node) -> bool: return b is Button).map(func(b: Button) -> String: return b.text)


func _check(ok: bool, what: String) -> void:
	failed = failed or not ok
	print("ok    " if ok else "WRONG ", what)
