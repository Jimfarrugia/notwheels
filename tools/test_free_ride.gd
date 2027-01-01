extends SceneTree
## Checks that a Free Ride goes on past 10 laps: it never finishes, keeps nothing that grows, and every level's animal keeps
## turning up. The car is moved round by hand, so it takes seconds. No GPU.
## Run: godot --headless --path . -s tools/test_free_ride.gd

const LAPS := 40
var failed := false


func _initialize() -> void:
	Menu.settings = "user://test_free_ride.cfg"
	DirAccess.remove_absolute(Menu.settings)
	seed(1)
	var game: Node = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	for i in Level.all.size():
		game.menu.level = i
		game.menu.mode = Menu.Mode.FREE_RIDE
		game.menu.laps = 0
		game._line_up()
		game.race.clock = 0
		for tick in 10:
			await physics_frame
		game.set_physics_process(false)
		var race: Race = game.race
		var car: RaceCar = game.racer.rules
		var long: float = car.track.length
		var came := [0, 0, 0, 0]   # times the animal set off in each 10 laps
		var last := -1.0
		var most := 0
		while car.dist < LAPS * long:
			car.dist += 4
			race.clock += 0.2
			race.step(0)
			game._run_cat(0.2)
			if game.cat and game.cat.crossings:
				most = maxi(most, game.cat.crossings.size())
				if game.cat.crossings[-1] != last:
					last = game.cat.crossings[-1]
					came[mini(int(car.dist / long / 10), 3)] += 1
		var title: String = Level.all[i].title
		_check(race.stage == Race.Stage.RACING and not race.finished(0) and race.can_drive(0) and race.laps_done(0) >= LAPS - 1, "%s: still riding after %d laps" % [title, LAPS])
		_check(game.replay.frames.is_empty() and race.crossings[0].is_empty(), "%s: nothing is recorded" % title)
		if game.cat:
			_check(came.count(0) < 2 and most <= 12,   # by chance, one stretch of 10 can have none
				 "%s: the animal turns up to the end (%s)" % [title, came])
		for twice in 2:
			race.clock += Race.AGAIN
			car.state = RaceCar.State.DRIVING
			race.use(0, RaceCar.Ability.BOOST)
		_check(race.uses.size() == 1, "%s: only the last use of an ability is kept" % title)
		game.set_physics_process(true)
		game._to_menu()
	DirAccess.remove_absolute(Menu.settings)
	print("FAILED" if failed else "All Free Ride checks passed")
	game.free()
	quit(1 if failed else 0)


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed = failed or not ok
