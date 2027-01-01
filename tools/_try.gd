extends "drive_jumps.gd"
func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	await super()
	print("built in ", Time.get_ticks_msec()-t0)
	var game: Node = root.get_child(-1)
	for i in 5: await physics_frame
	print(game.level.title, " ", game.track.length, " open ", Unlocks.is_open(game.level), " ", Menu.settings)
	game.menu.mode = Menu.Mode.RACE; game.menu.laps = 1; game.menu.difficulty = "Hard"
	game._line_up()
	game.race.clock = 0
	var pilot := Autopilot.new(game.track)
	game.driver = func() -> bool: return pilot.gas(game.racer.rules)
	await game._to_replay()
	for i in 200: await physics_frame
	print("times ", game.race.crossings, " crashes ", game.racer.rules.crashes, game.rival.rules.crashes, " joints ", game.room.get_node("Track2").get_children().filter(func(c): return c.name.begins_with("Clip")).size(), " pillars ", game.room.get_node("Supports2").get_child_count())
	var high := 0.0
	quit()
