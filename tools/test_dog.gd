extends SceneTree
## Checks the back yard's dog and ball on every track: where its paws go, what the ball does to cars, that the swing never
## reaches one, and that nothing depends on anything but the race clock. No GPU.
## Run: godot --headless --path . -s tools/test_dog.gd      Needs the dog's model: see tools/fetch_assets.py

const TICK := 1.0 / 60
const SECOND := 14.0        # when it sets off again
var level: Level = Level.all.filter(func(l: Level) -> bool: return l.animal == Dog)[0]
var failed := false


func _initialize() -> void:
	var room := level.room()
	root.add_child(room)
	var dog := Dog.create()
	root.add_child(dog)
	await process_frame
	_swings(room, dog)
	if dog._ball:
		for lanes in [1, 2, 3, 4]:
			_walk(dog, lanes)
		_ball_and_cars(dog)
	else:
		print("No dog model on this PC, so only the swings and a race without it are checked")
	room.free()
	dog.free()
	await _race()
	print("FAILED" if failed else "All dog checks passed")
	quit(1 if failed else 0)


## Follow every paw and the ball through two crossings, there and back.
func _walk(dog: Dog, lanes: int) -> void:
	print("--- %d lane%s" % [lanes, "" if lanes == 1 else "s"])
	var track := level.track(lanes)
	dog.use_track(track, lanes)
	dog.crossings = [1.0, SECOND]
	var edge := Track.half_width(lanes)
	var before := dog._paws(dog._progress(0))
	var ball_before := dog._ball_at(dog._progress(0))
	var worst_step := 0.0
	var slid := 0.0
	var stood_on_it := 0
	var lowest := INF           # paw over the track
	var stretched := 0.0
	var when := ""
	var hop := 0.0
	var sunk := INF
	var spun := 0.0
	var close := INF            # the ball and a paw
	var crossed := 0
	var again := []
	for i in int(27 / TICK):
		var clock := i * TICK
		var p := dog._progress(clock)
		var paws := dog._paws(p)
		dog.show_at(clock, Vector3(30, 0.3, 32), TICK)
		var ball := dog._ball_at(p)
		hop = maxf(hop, ball.origin.distance_to(ball_before.origin))
		spun = maxf(spun, ball.basis.get_rotation_quaternion().angle_to(ball_before.basis.get_rotation_quaternion()))
		sunk = minf(sunk, ball.origin.y - Dog.BALL - (dog._track_y if absf(ball.origin.z - Dog.TRACK_Z) < edge else 0.0))
		crossed += int(signf(ball.origin.z - Dog.TRACK_Z) != signf(ball_before.origin.z - Dog.TRACK_Z))
		ball_before = ball
		for k in 4:
			var paw: Transform3D = paws[k][0]
			var step := paw.origin.distance_to(before[k][0].origin)
			worst_step = maxf(worst_step, step)
			if paws[k][1] == 0 and before[k][1] == 0:
				slid = maxf(slid, step)
			var middle := paw * Vector3(Dog.TOES, 0, 0)
			if absf(middle.z - Dog.TRACK_Z) < edge + 0.5:
				stood_on_it += int(paws[k][1] == 0)
				lowest = minf(lowest, paw.origin.y + paws[k][1] * Dog.LIFT - Dog.PAWS[k].at.y - dog._track_y)
			close = minf(close, Vector2(middle.x - ball.origin.x, middle.z - ball.origin.z).length())
			var leg: Array = Dog.PAWS[k].leg
			var chain: Array = leg + [Dog.PAWS[k].foot]
			for b in leg.size():   # does each bone end where the next begins?
				var bone := dog._skeleton.get_bone_global_pose(dog._skeleton.find_bone(chain[b]))
				var end: Vector3 = bone * ((dog._rest[chain[b]] as Transform3D).affine_inverse() * dog._rest[chain[b + 1]].origin)
				var gap: float = end.distance_to(dog._skeleton.get_bone_global_pose(dog._skeleton.find_bone(chain[b + 1])).origin)
				if gap > stretched:
					stretched = gap
					when = "%s at %.2f" % [chain[b], clock]
		before = paws
		if i % 60 == 0:
			again.append([clock, dog.transform, ball])
	_check(crossed == 2, "the ball crosses the track, and comes back")
	_check(hop < 0.13 and sunk > -0.001, "it rolls smoothly (at most %.2f a tick), and never through the track (%.3f)" % [hop, sunk])
	_check(spun < 0.4, "and turns only as it rolls (at most %.2f a tick)" % spun)
	_check(slid < 0.001 and worst_step < 0.7, "paws on the ground stay put (%.3f), and none jumps (%.2f a tick)" % [slid, worst_step])
	_check(stood_on_it == 0 and lowest > 0.6, "steps right over the track, with room for a car underneath (%.2f)" % lowest)
	_check(stretched < 0.4, "legs reach their paws (at worst %.2f short: %s)" % [stretched, when])
	_check(close > Dog.BALL + 0.5, "never treads on the ball (%.2f)" % close)
	again.reverse()
	_check(again.all(func(was: Array) -> bool:
		dog.show_at(was[0], Vector3.ZERO, TICK)
		return dog.transform.is_equal_approx(was[1]) and dog._ball.global_transform.is_equal_approx(was[2])), "is in the same place whenever it's asked about the same moment")
	dog.crossings = [0.0]
	dog.show_at(Dog.NUDGE, Vector3(60, 0, 32))
	var head := dog.global_transform * dog._skeleton.get_bone_global_pose(dog._skeleton.find_bone("ORG-spine.011")) * (dog._rest["ORG-spine.011"] as Transform3D).affine_inverse()
	var nose := head * Vector3(5.95, 6.05, 0)
	var gap := nose.distance_to(dog._ball.global_position) - Dog.BALL
	_check(gap > -0.35 and gap < 0.35 and nose.y > 0.15, "its nose touches the ball as it pushes (%.2f away, %.2f up)" % [gap, nose.y])


func _ball_and_cars(dog: Dog) -> void:
	print("--- the ball and cars")
	for lanes in [1, 2, 3, 4]:
		var track := level.track(lanes)
		dog.use_track(track, lanes)
		dog.crossings = [0.0]
		var place := Dog.place_on(track)
		var hit := range(lanes).map(func(lane: int) -> float:
			var ticks := 0
			for i in int(6 / TICK):
				ticks += int(range(-6, 7).any(func(k: int) -> bool: return dog.trips(i * TICK, track.pose(place + k * 0.5, Track.lane_offset(lanes, lane)))))
			return ticks * TICK)
		_check(hit.all(func(seconds: float) -> bool: return seconds > 0.2 and seconds < 1), "with %d, the ball blocks each lane for a moment %s s" % [lanes, hit.map(func(s: float) -> String: return "%.2f" % s)])
		var free := [-1.0, 0.5, 6.0, 30.0].all(func(clock: float) -> bool: return range(int(track.length)).all(func(s: int) -> bool: return not dog.trips(clock, track.pose(s))))
		_check(free, "and at other times it's in nobody's way")


## A whole swing, against the room a car needs.
func _swings(room: Node3D, dog: Dog) -> void:
	var lowest := INF
	var moved := {}
	var things := root.get_tree().get_nodes_in_group("moves")
	for i in 600:
		dog._stir(i * 0.05)
		for thing: Node3D in things:
			var was: Transform3D = thing.get_meta("still")
			moved[thing.name] = maxf(moved.get(thing.name, 0.0), 1.0 if not thing.transform.is_equal_approx(was) else 0.0)
			if thing.name.begins_with("Swing"):
				var box: AABB = thing.transform * (thing as MeshInstance3D).mesh.get_aabb()
				lowest = minf(lowest, box.position.y)
	_check(things.size() == 7 and moved.values().all(func(m: float) -> bool: return m > 0), "the swings and what floats in the pool all move (%d things)" % things.size())
	_check(lowest > 2, "no swing comes near a car (%.1f above the lawn)" % lowest)
	dog._stir(3)
	var there: Transform3D = room.get_node("Shell/SwingOverSeat").transform
	dog._stir(9)
	dog._stir(3)
	_check(room.get_node("Shell/SwingOverSeat").transform.is_equal_approx(there), "and they follow the race clock alone")


## Real races, with the ball sent across in front of a car.
func _race() -> void:
	print("--- in the game")
	var game: Node = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	Engine.time_scale = 4   # the same ticks, only sooner
	await _ticks(2)
	AudioServer.set_bus_mute(0, true)
	seed(2)
	game.menu.level = Level.all.find(level)
	game.menu.laps = 1
	game.menu.mode = Menu.Mode.FREE_RIDE
	game._line_up()
	await _ticks(2)
	if not game.cat._ball:
		game.cat.crossings = [0.0]   # another PC's dog
		await _ticks(300)
		_check(game.racer.rules.state == RaceCar.State.DRIVING, "without the model, a race runs without a dog")
		game.free()
		return
	var off := 0
	for try in 20:
		game._start_race()
		game.race.clock = 0
		game.driver = func() -> bool: return true
		await _ticks(2)
		game.cat_plan = []
		game.cat.crossings = [game.race.clock - Dog.NUDGE - 1.6 + try * 0.1]   # the ball reaches the track in up to 2 seconds
		game.racer.rules.dist = game.cat_place - 18
		game.racer.rules.speed = 18
		for i in 70:
			await physics_frame
			if game.racer.rules.state != RaceCar.State.DRIVING:
				off += 1
				break
			if game.racer.rules.dist > game.cat_place + 3:
				break
	_check(off >= 3 and off < 15, "holding space past the ball ends badly some of the time (%d of 20)" % off)

	game.menu.mode = Menu.Mode.RACE
	game._line_up()
	var crashed := 0
	var passed := 0
	for ahead: int in [60, 70, 80]:
		game._start_race()
		game.race.clock = 0
		game.driver = func() -> bool: return false
		await _ticks(2)
		game.rival.rules.dist = game.cat_place - 90
		game.rival.rules.speed = 18
		game.cat_plan = [[game.cat_place - ahead, 1]]
		for i in 60 * 14:
			await physics_frame
			if game.rival.rules.state != RaceCar.State.DRIVING:
				crashed += 1
				break
			if game.rival.rules.dist > game.cat_place + 5:
				passed += 1
				break
		_check(game.cat.crossings.size() == 1, "sets off when a car comes near")
	_check(passed == 3 and crashed == 0, "the robot lets the ball go by (%d of 3)" % passed)
	Engine.time_scale = 1   # sounds don't hurry along with the race
	for late: float in [0.0, 0.6]:   # the PC that joined hears of a crossing after it began
		game._start_race()
		game.race.clock = 0
		await _ticks(30)
		game.cat._voice.stop()
		game.cat_plan = []
		game.cat.crossings = [game.race.clock - late]
		await _ticks(2)
		_check(game.cat._voice.playing, "barks even if the news of it comes %.1f s late" % late)
		await _ticks(80)
		_check(not game.cat._voice.playing, "and only once")
	game.free()
	var laps := 0
	var track := level.track()
	for i in 3000:
		laps += Dog.think_ahead(track, 3).size()
	_check(laps > 2700 and laps < 3300, "crosses about once in three laps (%.2f)" % (laps / 3000.0))


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed = failed or not ok
