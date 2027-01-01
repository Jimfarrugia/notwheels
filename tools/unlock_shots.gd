extends SceneTree
## Saves stills of the menus, of what is locked in them, of what winning each of the first two levels shows, and of what can be done then.
## Starts with nothing won.
## Run: tools/offscreen.sh -s tools/unlock_shots.gd -- /absolute/existing/folder

var game: Node
var folder := ""


func _initialize() -> void:
	seed(1)
	folder = OS.get_cmdline_user_args()[0] + "/"
	Menu.settings = "user://unlock_shots.cfg"
	DirAccess.remove_absolute(Menu.settings)
	game = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	await _until(func() -> bool: return game.is_physics_processing())   # Low gets ready first
	var menu: Menu = game.menu
	menu.mode = Menu.Mode.RACE
	menu._settings(3)
	await _still("0_settings")
	menu._single()
	await _still("0_single_player")
	menu._multi()
	await _still("0_multiplayer")
	menu.multiplayer_race = false
	menu._choose_map()
	await _still("1_map")
	menu._choose_laps()
	await _still("2_laps")
	menu._choose_car()
	menu._list.get_child(2).grab_focus()
	await _still("3_choose_locked_car")
	menu._collection()
	menu._list.get_child(4).grab_focus()
	await _still("4_collection_locked_car")
	for level: int in [0, 1]:
		menu.level = level
		game._line_up()
		game.race.clock = 0
		await _ticks(30)
		await _still("%d_race" % (5 + level))
		menu.pause()
		await _still("%d_paused" % (5 + level))
		menu.close()
		game.race.hold = 0
		for car: Racer in game.racers:
			car.rules.put_at(game.track.length * 3 - (2 if car == game.racer else 12))
			car.rules.crashes = 2 if car == game.racer else 0
		Input.action_press("ui_accept")
		await _until(func() -> bool: return game.race.finished(0))
		Input.action_release("ui_accept")
		await _until(func() -> bool: return game.hud._prize.visible)
		while game.prizes:
			await _still("%d_prize_%s" % [5 + level, game.prizes[0].to_snake_case()])
			await _until(func() -> bool: return game.patience <= 0)
			Input.action_press("ui_accept")
			await _ticks(2)
			Input.action_release("ui_accept")
		await _still("%d_replay" % (5 + level))   # faint, while it's too early to choose
		await _until(func() -> bool: return game.patience <= 0)
		await _still("%d_choices" % (5 + level))
		game._carry_out("Watch Replay")
		await _still("%d_watching" % (5 + level))
		game._stop_watching()
		await _until(func() -> bool: return game.patience <= 0)
		game._carry_out("Change Car")
		await _still("%d_change_car" % (5 + level))
		menu.car_changed.emit()
		game._to_menu()
	menu._collection()
	menu._list.get_child(3).grab_focus()
	await _still("7_collection_won")
	DirAccess.remove_absolute(Menu.settings)
	print("SHOTS done")
	quit()


func _still(shot: String) -> void:
	await _ticks(40)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder + shot + ".png")


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _until(done: Callable) -> void:
	while not done.call():
		await physics_frame
