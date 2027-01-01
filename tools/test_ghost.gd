extends SceneTree
## Checks a run that's kept in a file, and the see-through car that drives it again. No GPU.
## Run: godot --headless --path . -s tools/test_ghost.gd

const FILE := "user://test_ghost/best.run"
const DT := 1.0 / 60
var failed := false


func _initialize() -> void:
	physics_interpolation = true
	await process_frame   # so that what follows is really in the room
	for level in Level.all:
		_follows(level)
	_every_car()
	_files()
	await _crash()
	for file: String in DirAccess.get_files_at(FILE.get_base_dir()):
		DirAccess.remove_absolute(FILE.get_base_dir() + "/" + file)
	DirAccess.remove_absolute(FILE.get_base_dir())
	print("FAILED" if failed else "All ghost checks passed")
	quit(1 if failed else 0)


## A careful driver's run, without the room. `beside` is the same car in the other lane: where the ghost should be.
func _drive(level: Level, laps: int, beside: Racer = null) -> Array:
	var track := level.track()
	var racer := Racer.new(track, Track.lane_offset(2, 0))
	root.add_child(racer)
	if beside:
		beside._landing = racer._landing   # it tilts as it comes down from a jump
	racer.rules.put_at(Race.START)
	racer.appear()
	var race := Race.new([racer.rules] as Array[RaceCar], laps)
	race.stage = Race.Stage.RACING
	var pilot := Autopilot.new(track)
	var run := Run.new(level, racer)
	var there: Array[Transform3D] = []
	while race.stage == Race.Stage.RACING and race.clock < 200:
		run.record(racer)
		if beside:
			for what: String in ["dist", "strain", "tip", "state", "speed"]:   # the last two for jumps
				beside.rules.set(what, racer.rules.get(what))
			there.append(beside._on_track())
		racer.drive(DT, pilot.gas(racer.rules))
		race.step(DT)
	run.crossings = PackedFloat64Array(race.crossings[0])
	_check(race.stage == Race.Stage.FINISHED and racer.rules.crashes == 0, "%s: %d lap%s in %.1f s" % [level.title, laps, "" if laps == 1 else "s", race.total_time(0)])
	racer.free()
	return [run, track, there]


func _follows(level: Level) -> void:
	var track := level.track()
	var beside := Racer.new(track, Track.lane_offset(2, 1))
	root.add_child(beside)
	var driven := _drive(level, 1, beside)
	beside.free()
	var run: Run = driven[0]
	var there: Array[Transform3D] = driven[2]
	_check(run.save(FILE) == OK, "its run is saved")
	run = Run.read(FILE, level, track)   # another copy of the track, as after a start of the game
	_check(run != null, "and read again")
	for other in Level.all:
		if other != level and Run.read(FILE, other, other.track()):
			_check(false, "but not on " + other.title)
	var ghost := Ghost.new(run, track, Track.lane_offset(2, 1))
	root.add_child(ghost)
	var off := 0.0
	var turned := 0.0
	var between := 0.0
	for tick in there.size() - 1:
		ghost.show_at(tick * DT)
		off = maxf(off, ghost.position.distance_to(there[tick].origin))
		turned = maxf(turned, (ghost.basis.inverse() * there[tick].basis).get_rotation_quaternion().get_angle())
		ghost.show_at((tick + 0.5) * DT)
		between = maxf(between, ghost.position.distance_to((there[tick].origin + there[tick + 1].origin) / 2))
	_check(off < 0.002 and turned < 0.005 and between < 0.01, "the ghost is where a car in the second lane would be, in every bend and loop: %.4f off, %.4f turned, %.4f between ticks" % [off, turned, between])
	ghost.show_at(-2)
	_check(ghost.visible and ghost.position.distance_to(there[0].origin) < 0.002, "and stands at the start before the race")
	var end := (there.size() - 1) * DT
	ghost.show_at(end + 0.5)
	var rolled := ghost.position.distance_to(there[-1].origin)
	ghost.show_at(end + Ghost.FADES + 0.1)
	_check(rolled > 2 and not ghost.visible and ghost.dist == INF, "it rolls on after the finish, and is gone a second later, its dot too")
	ghost.free()


func _every_car() -> void:
	var level := Level.all[0]
	var track := level.track()
	var racer := Racer.new(track, Track.lane_offset(2, 0))
	root.add_child(racer)
	for model in ToyCar.PAINTS.size():
		var called: String = ToyCar.PAINTS.keys()[model]
		racer.wear(model)
		racer.rules.put_at(20)
		racer.rules.speed = 23
		racer.appear()
		var run := Run.new(level, racer)
		for tick in 30:
			racer.rules.dist += racer.rules.speed * DT
			racer.transform = racer._on_track()
			run.record(racer)
		run.save(FILE)
		run = Run.read(FILE, level, track)
		if not run:
			_check(false, called + "'s run can be read")
			continue
		var ghost := Ghost.new(run, track, Track.lane_offset(2, 1))
		root.add_child(ghost)
		var tops := ghost.car._wheels.map(func(w: Node3D) -> Basis: return w.basis)
		for tick in 10:
			ghost.show_at(tick * DT)
		var turning := range(tops.size()).all(func(w: int) -> bool: return not ghost.car._wheels[w].basis.is_equal_approx(tops[w]))
		var held := ghost.car._wheels.map(func(w: Node3D) -> Basis: return w.basis)
		ghost.show_at(9 * DT)
		turning = turning and held == ghost.car._wheels.map(func(w: Node3D) -> Basis: return w.basis)
		var solid := ghost.find_children("*", "GeometryInstance3D", true, false).filter(func(part: GeometryInstance3D) -> bool:
			return part.is_visible_in_tree() and not (part.material_override is StandardMaterial3D and part.material_override.next_pass is ShaderMaterial and not part.material_overlay))
		var effect := ghost.car._effect
		_check(ghost.car.rotation == Vector3.ZERO and run.car == called and solid.is_empty() and turning and (not effect or effect.strength == 0 and not effect.visible),
			"%s is see-through all over, turns its wheels but not in a pause, and has no effect" % called)
		_check(ghost.find_children("*", "CollisionObject3D", true, false).is_empty() and ghost.find_children("*", "AudioStreamPlayer3D", true, false).is_empty(), "and can't be touched or heard")
		_check(racer.car.find_children("*", "MeshInstance3D", true, false).all(func(part: MeshInstance3D) -> bool: return not (part.material_override and part.material_override.next_pass)), "and the real one stays solid")
		ghost.free()
	racer.free()


func _files() -> void:
	var level := Level.all[0]
	var driven := _drive(level, 3)
	var run: Run = driven[0]
	var track: Track = driven[1]
	var before := Time.get_ticks_usec()
	run.save(FILE)
	var saved := Time.get_ticks_usec()
	var back := Run.read(FILE, level, track)
	var loaded := Time.get_ticks_usec()
	var ghost := Ghost.new(back, track, 0)
	var made := Time.get_ticks_usec()
	ghost.free()
	var good := FileAccess.get_file_as_bytes(FILE)
	print("      3 laps, %d ticks: %.1f KB, saved in %.1f ms, read in %.1f ms, ghost made in %.1f ms" % [run.states.size(), good.size() / 1024.0,
		(saved - before) / 1000.0, (loaded - saved) / 1000.0, (made - loaded) / 1000.0])
	_check(good.size() < 100 * 1024, "the file is small")
	_check(back and back.level == run.level and back.car == run.car and back.offset == run.offset and back.crossings == run.crossings and back.crossings.size() == 3
		and back.moves == run.moves and back.states == run.states, "what's read is what was saved")
	_check(not FileAccess.file_exists(FILE + ".new"), "nothing is left beside it")

	_write(FILE + ".new", good.slice(0, 500))   # the game died while saving
	_check(Run.read(FILE, level, track) != null, "a save that was cut short leaves the old run")
	_check(run.save(FILE) == OK and Run.read(FILE, level, track) != null, "and doesn't get in the way of the next")
	_check(run.save("user://test_ghost/best.run/no/such.run") != OK, "a save that can't be made says so")

	_check(Run.read("user://test_ghost/none.run", level, track) == null, "no file, no run")
	var wrong := 0
	for size: int in [0, 1, 31, 32, 36, 37, 500, good.size() - 1]:
		_write(FILE, good.slice(0, size))
		wrong += int(Run.read(FILE, level, track) != null)
	for i in 200:
		var bad := good.duplicate()
		bad[i * bad.size() / 200] ^= 1 << (i % 8)
		_write(FILE, bad)
		wrong += int(Run.read(FILE, level, track) != null)
	_check(wrong == 0, "a file that's cut off or has one bit changed gives no run")

	# Complete files, with a good checksum, but something wrong in them
	var parts := [Run.VERSION, level.id, "Blue", 0.0, run._path, run.crossings, run.moves, run.states]
	_check(_reads(parts, level, track), "a file made by hand can be read")
	var broken := run.moves.duplicate()
	broken[40] = NAN
	var states := run.states.duplicate()
	states[5] = 9
	for change: Array in [[0, Run.VERSION + 1], [0, "1"], [1, "garage"], [1, 5], [2, "No Such Car"], [3, INF], [4, PackedVector3Array()], [5, PackedFloat64Array([NAN])],
			[6, broken], [6, run.moves.slice(1)], [7, states], [7, PackedByteArray()], [7, null]]:
		var other := parts.duplicate()
		other[change[0]] = change[1]
		_check(not _reads(other, level, track), "not with %s as part %d" % [str(change[1]).left(20), change[0]])
	_check(not _reads([], level, track) and not _reads(5, level, track) and not _reads(parts.slice(1), level, track), "nor something else altogether")
	_check(not _reads(Node, level, track), "nor an object")

	run.save(FILE)
	var moved := level.track()
	for i in moved.pos.size():
		moved.pos[i] += Vector3.ONE * 0.0005 * sin(i)
	_check(Run.read(FILE, level, moved) != null, "a track that differs by a hair is the same")
	for i in range(700, 730):
		moved.pos[i].y += 0.05
	_check(Run.read(FILE, level, moved) == null, "one with a bump of 5 mm isn't")
	moved = level.track()
	for i in range(700, 740):
		moved.up[i] = moved.up[i].rotated(moved.fwd[i], deg_to_rad(5))
	_check(Run.read(FILE, level, moved) == null, "nor one that leans 5 degrees more somewhere")


## Write these parts to a file as Run.save() does. Can they be read?
func _reads(parts: Variant, level: Level, track: Track) -> bool:
	var all := var_to_bytes(parts)
	var size := PackedByteArray([0, 0, 0, 0])
	size.encode_u32(0, all.size())
	var data := size + all.compress(FileAccess.COMPRESSION_ZSTD)
	_write(FILE, Run._sum(data) + data)
	return Run.read(FILE, level, track) != null


func _write(path: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


## Held at full speed until it flies off in a bank, in the real room: the ghost flies beside it, comes down on the same floor, is gone while
## the car is, and comes back with it.
func _crash() -> void:
	var level := Level.all[0]
	var track := level.track()
	var room := level.room()
	root.add_child(room)
	level.use_track(room, 2)
	var racer := Racer.new(track, Track.lane_offset(2, 0))
	root.add_child(racer)
	racer.rules.put_at(Race.START)
	racer.appear()
	var run := Run.new(level, racer)
	while racer.rules.crashes == 0 or racer.rules.state != RaceCar.State.DRIVING:
		await physics_frame
		racer.drive(DT, true)
		run.record(racer)
	for i in 30:
		await physics_frame
		racer.drive(DT, true)
		run.record(racer)
	var real := run.places(track, run.offset)
	var beside := run.places(track, Track.lane_offset(2, 1))
	var flying := range(run.states.size()).filter(func(i: int) -> bool: return run.states[i] == RaceCar.State.FLYING)
	var apart := PackedFloat32Array()
	var steps := 0.0
	for i: int in flying:
		apart.append(real[i].origin.distance_to(beside[i].origin))
		steps = maxf(steps, ((beside[i].origin - beside[i - 1].origin) - (real[i].origin - real[i - 1].origin)).length())
	var down: int = flying[-1]
	var rises := track.pose(run.moves[down * Run.WIDTH]).basis.x.y * 0.57
	_check(absf(real[down].origin.y - beside[down].origin.y) < 0.002, "its ghost comes down on the same floor, not %.2f off it" % rises)
	_check(steps < 0.05, "without a jump on the way: %.3f at most in a tick" % steps)
	var ghost := Ghost.new(run, track, Track.lane_offset(2, 1))
	root.add_child(ghost)
	var right := true
	for i in run.states.size():
		ghost.show_at(i * DT)
		right = right and ghost.visible == (run.states[i] != RaceCar.State.WRECKED)
		right = right and (not ghost.visible or ghost.position.distance_to(beside[i].origin) < 0.01)
	_check(right, "it's gone while the car is, and comes back with it")
	ghost.free()
	racer.free()
	room.free()
	Explosion.clear_all(self)
	await process_frame


func _check(ok: bool, what: String) -> void:
	failed = failed or not ok
	print("ok    " if ok else "WRONG ", what)
