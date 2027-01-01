extends "test_time_trial.gd"
## Saves stills of Time Trial: the menus, the three medals, and races against the ghost with their results.
## Run: LIMIT=170 tools/offscreen.sh -s tools/time_trial_shots.gd -- /absolute/existing/folder --graphics=High
##      LIMIT=170 tools/offscreen.sh --rendering-method gl_compatibility -s tools/time_trial_shots.gd -- /absolute/existing/folder --graphics=Low
## With --time it saves nothing, but names every slow frame of 3 laps without a ghost and 3 with one. Use LIMIT=170.

const MAPS := ["Gold", "Silver", "Gold", "", "Bronze"]   # medals won, by level
var folder := ""


func _initialize() -> void:
	Menu.settings = "user://time_trial_shots.cfg"
	DirAccess.remove_absolute(Menu.settings)
	home = Level.all[0]
	Unlocks.reset()
	Unlocks.unlock_all()
	seed(3)
	game = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	await _until(func() -> bool: return game.is_physics_processing())   # Low gets ready first
	menu = game.menu
	menu.car = 3
	folder = "%s/%s_" % [OS.get_cmdline_user_args()[0], Graphics.chosen.to_lower()]
	if "--time" in OS.get_cmdline_user_args():
		await _time()
	else:
		await _stills()
	game._to_menu()
	Unlocks.reset()
	DirAccess.remove_absolute(Unlocks.best_run(home).get_base_dir())
	DirAccess.remove_absolute(Menu.settings)
	print("SHOTS done")
	quit()


func _stills() -> void:
	menu._single()
	await _still("1_single_player")
	var won := {}
	for i in MAPS.size():
		won[Level.all[i].id] = MAPS[i]
	Menu._save("unlocked", "medals", won)
	menu._choose_mode(Menu.Mode.TIME_TRIAL)
	await _still("2_maps")
	Menu._save("unlocked", "medals", {})
	game._line_up()
	await _still("3_start_without_ghost")
	_drive_on(0.5, 0, INF)
	await _until(func() -> bool: return game.hud._prize.visible)
	for metal: String in Unlocks.CUPS:
		game.prizes = [metal + Unlocks.MEDAL]
		await _still("4_prize_" + metal.to_lower())
	game.prizes = []
	await _still("5_first_run")

	game._start_race()
	await _still("6_start_with_ghost")
	_drive_on(0.5, 0, 90)
	await _live(0.5)
	await _still_now("7_ghost_beside")
	_drive_on(0.65, 0, INF)
	await _to_results()
	await _still("8_new_best")
	game._start_race()
	_drive_on(0.65, 32, 84)   # lets it go ahead
	await _live(0.65)
	await _still_now("9_ghost_ahead")
	_drive_on(0.5, 0, 100)
	await _live(0.5)
	await _still_now("9_ghost_far_ahead")
	_drive_on(0.5, 600, INF)
	await _to_results()
	await _still("10_no_medal")


## Drive until this far round, without drawing it. The first ticks may pass at a standstill.
func _drive_on(grip: float, wait: int, until: float) -> void:
	var pilot := Autopilot.new(game.track, grip)
	if game.race.stage == Race.Stage.COUNTDOWN:
		game.race.clock = 0
	while game.race.stage != Race.Stage.FINISHED and game.racer.rules.dist < until:
		wait -= 1
		_hold(wait < 0 and pilot.gas(game.racer.rules))
		game._physics_process(1.0 / 60)
	_hold(false)


## Half a second as it's really played.
func _live(grip: float) -> void:
	var pilot := Autopilot.new(game.track, grip)
	for i in 30:
		_hold(pilot.gas(game.racer.rules))
		await physics_frame


func _hold(gas: bool) -> void:
	if gas:
		Input.action_press("ui_accept")
	else:
		Input.action_release("ui_accept")


func _still(shot: String) -> void:
	await _ticks(40)
	await _still_now(shot)


func _still_now(shot: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder + shot + ".png")


## The game stays at 60 FPS, so a frame that took longer froze.
func _time() -> void:
	menu._choose_mode(Menu.Mode.TIME_TRIAL)
	await _ticks(60)
	for turn: String in ["without a ghost", "with one", "with one again"]:
		var last := Time.get_ticks_usec()
		if turn == "without a ghost":
			game._line_up()
		else:
			game._start_race()
		var pilot := Autopilot.new(game.track)
		var all := PackedFloat32Array()
		var slow := []
		var set_up := 0.0
		while game.race.stage != Race.Stage.FINISHED:
			_hold(pilot.gas(game.racer.rules) and not game._cat_ahead(game.racer.rules))
			await process_frame
			var now := Time.get_ticks_usec()
			var ms := (now - last) / 1000.0
			last = now
			if game.race.stage == Race.Stage.COUNTDOWN and game.race.clock > 2.5:
				set_up = maxf(set_up, ms)
				continue
			all.append(ms)
			if ms > 22:
				slow.append("%.0f ms at %.1f s, %.0f round" % [ms, game.race.clock, game.racer.rules.dist])
		_hold(false)
		all.sort()
		print("PERF 3 laps %s: ghost %s, worst 1%% %.1f ms, slowest %.1f ms, while lining up %.1f ms, over 22 ms: %s" % [turn, game.ghost != null, all[int(all.size() * 0.99)], all[-1], set_up, slow])
		await _to_results()
