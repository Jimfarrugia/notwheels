extends SceneTree
## Saves stills of the abilities in a real race against the robot: the row of pictures, each one at work, oil in both lanes, and the replay.
## Run: tools/offscreen.sh -s tools/ability_shots.gd -- --abilities 0 /absolute/existing/folder     (the car's place in ToyCar.PAINTS)

var game: Node
var folder := ""


func _initialize() -> void:
	seed(1)
	var args := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return not a.begins_with("--"))
	game = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	await _until(func() -> bool: return game.is_physics_processing())   # Low gets ready first
	game.menu.car = int(args[0])
	folder = "%s/%s_" % [args[1], (ToyCar.PAINTS.keys()[int(args[0])] as String).to_snake_case()]
	game.menu.laps = 1
	var pilot := Autopilot.new(game.track, 0.7)
	game.driver = func() -> bool: return pilot.gas(game.racer.rules)
	game._line_up()
	game.cat_plan = []
	await _ticks(90)
	await _still("1_none_used")
	game.race.clock = 0
	await _ticks(2)
	await _states()
	await _past(8)
	game._use(RaceCar.Ability.BOOST)
	await _ticks(20)
	await _still("2_boost")
	await _ticks(30)
	await _still("2_boost_later")
	await _past(60)
	await _still("3_one_used")
	game._use(RaceCar.Ability.STICKY)
	await _ticks(50)
	await _still("4_sticky")
	await _close_up("4_sticky_wheels")
	# The robot never uses oil, so leave some in its name ahead of the player
	game.race.uses.append(Vector4(1, RaceCar.Ability.OIL, game.race.clock, 158))
	await _past(154.5)
	game.rival.rules.dist = 140   # so the player's own oil still lies there in the next still
	game._use(RaceCar.Ability.OIL)
	await _still("5_puddle_ahead")
	await _until(func() -> bool: return game.racer.rules.oily)
	await _ticks(20)
	await _still("6_oily_and_all_used")
	await _close_up("6_oily_wheels")
	await _until(func() -> bool: return game.rival.rules.oily)
	await _ticks(10)
	print("the robot ran over the oil at ", game.race.slips[1])
	Engine.time_scale = 6
	await _until(func() -> bool: return game.race.stage == Race.Stage.FINISHED)
	Engine.time_scale = 1
	await _until(func() -> bool: return game.race.clock > 1.7)
	for i in 3:
		var since: float = game.race.last_use(0, i)
		game.replay.at = game.replay.clocks.bsearch(since + 0.4)
		await _ticks(4)
		await _still("7_replay_%s" % ["boost", "sticky", "oil"][i])
	print("SHOTS done")
	quit()


## The row of pictures with each in another state, as if they had been used at other times.
func _states() -> void:
	game.set_physics_process(false)
	var was: float = game.race.clock
	game.race.clock = 100
	for state: Array in [["ready_filling_used", [0, 85, 99.9]], ["at_work_filling_nearly", [99, 80, 72]]]:
		game.race.uses = PackedVector4Array(range(3).map(func(i: int) -> Vector4: return Vector4(0, i, state[1][i], 0)))
		game.hud.show_race(game.race)
		await _still("0_" + state[0])
	game.race.uses.clear()
	game.race.clock = was
	game.set_physics_process(true)


## The race stops while the camera looks at the car from behind and beside.
func _close_up(shot: String) -> void:
	game.set_physics_process(false)
	var at: Transform3D = game.racer.transform
	var was: Transform3D = game.cam.transform
	game.cam.look_at_from_position(at * Vector3(0.75, 0.45, 0.95), at * Vector3(0, 0.08, 0.05), at.basis.y)
	game.cam.reset_physics_interpolation()
	await _still(shot)
	game.cam.transform = was
	game.set_physics_process(true)


func _past(dist: float) -> void:
	await _until(func() -> bool: return game.racer.rules.dist > dist)


func _still(shot: String) -> void:
	for f in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder + shot + ".png")


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _until(done: Callable) -> void:
	while not done.call():
		await physics_frame
