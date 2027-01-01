extends SceneTree
## Saves stills of what each car shows in the Collection while space is held, or just after for those that spit flames then.
## Prints the longest frame from the moment each car is chosen, and from the moment space is first held.
## Run: LIMIT=110 tools/offscreen.sh -s tools/collection_shots.gd -- /absolute/existing/folder
## Add --level=garage for another level than the first.

var game: Node


func _initialize() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	Menu.settings = "user://collection_shots.cfg"
	game = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	while not game.is_physics_processing():   # Low gets ready first
		await process_frame
	await create_timer(1).timeout
	var menu: Menu = game.menu
	menu._save("unlocked", "levels", Level.all.map(func(l: Level) -> String: return l.id))
	menu._collection()
	for i in ToyCar.PAINTS.size():
		var who: String = ToyCar.PAINTS.keys()[i]
		menu._list.get_child(1 + i).grab_focus()
		var chosen: float = await _slowest(0.4)
		Input.action_press("ui_accept")
		var held: float = await _slowest(2.5)
		var effect: SpeedEffect = game.racer.car._effect
		if effect is SpeedEffect.Backfire:
			Input.action_release("ui_accept")
			for tick in 7:
				await physics_frame
		if effect:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s.png" % [folder, who.to_snake_case()])
		Input.action_release("ui_accept")
		var after: float = await _slowest(0.8)
		print("%s: longest frame %.0f ms when chosen, %.0f ms while held, %.0f ms after" % [who, chosen, held, after])
	DirAccess.remove_absolute(Menu.settings)
	quit()


func _slowest(seconds: float) -> float:
	var until := Time.get_ticks_usec() + int(seconds * 1e6)
	var was := Time.get_ticks_usec()
	var worst := 0
	while was < until:
		await process_frame
		var now := Time.get_ticks_usec()
		worst = maxi(worst, now - was)
		was = now
	return worst / 1000.0
