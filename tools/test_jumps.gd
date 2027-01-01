extends SceneTree
## Checks the jumps of tools/jump_level.gd and of every level that has any, and prints what each one needs. No GPU.
## Run: godot --headless --path . -s tools/test_jumps.gd

const DT := 1.0 / 60
const REACTS := 6        # how many ticks late a player does everything, as in test_bot.gd
const JumpLevel := preload("jump_level.gd")
var track: Track
var failed := false


func _initialize() -> void:
	var tested := Level.all.filter(func(level: Level) -> bool: return not level.track().gaps.is_empty())
	tested.push_front(Level.new("jumps", "Jump Test", JumpLevel))
	for level: Level in tested:
		for lanes in [1, 2, 3, 4]:
			track = level.track(lanes)
			print("--- %s, %d lane%s" % [level.title, lanes, "" if lanes == 1 else "s"])
			_plastic(lanes)
			for gap in track.gaps:
				_numbers(gap)
				for lane in lanes:
					_jump(gap, Track.lane_offset(lanes, lane))
			_drivers(Track.lane_offset(lanes, lanes - 1))
			_after_the_finish()
		track = level.track(2)
		_hard()
		_oil()
	track = JumpLevel.track(4)
	await _in_the_air()
	await _slam()
	await _through_the_gap()
	print("FAILED" if failed else "All jump checks passed")
	quit(1 if failed else 0)


## Plastic, clips and shade everywhere but in the gaps.
func _plastic(lanes: int) -> void:
	var bare := track.gaps.map(func(gap: Track.Gap) -> float: return gap.to - gap.from)
	var covered := 0.0
	var pieces := track.pieces(lanes)
	for piece in pieces:
		var ends: Array = piece.get_meta("ends")
		covered += ends[0].origin.distance_to(ends[1].origin)
	_check(track.gaps.size() > 0 and bare.min() > 1, "it has %d gaps, %s long" % [bare.size(), bare.map(func(long: float) -> String: return "%.1f" % long)])
	var inside := 0
	for mesh: ArrayMesh in pieces + [track.shade(lanes)]:
		for at in mesh.get_faces():
			for gap in track.gaps:
				var middle := track.pose((gap.from + gap.to) / 2)
				inside += int(absf((middle.affine_inverse() * at).z) < (gap.to - gap.from) / 2 - 0.3 and middle.origin.distance_to(at) < 3)
	_check(inside == 0, "with no plastic in them")
	var n := roundi(track.length / Track.PIECE)
	var joints := range(n).map(func(i: int) -> float: return track.length * i / n).filter(track.has_joint)
	_check(joints.all(func(s: float) -> bool: return track.is_whole(s, 0.9)) and joints.size() >= n - 2 * bare.size(), "and %d of %d clips, none of them near an edge" % [joints.size(), n])


## What whoever designs a level has to know of a jump, and whether there's room for it.
func _numbers(gap: Track.Gap) -> void:
	var start := gap.from
	while not RaceCar.new(track, 0)._can_start_at(start):
		start -= 0.1
	var usual := RaceCar.new(track, 0)
	usual.put_at(Race.START)
	var pilot := Autopilot.new(track)
	while usual.dist < gap.from + track.length - 0.5:
		usual.step(DT, pilot.gas(usual))
	var lands := [gap.slowest + 0.3, usual.speed, RaceCar.TOP_SPEED, RaceCar.BOOST_SPEED].map(func(speed: float) -> float: return _fly(gap, 0, speed).dist - gap.from)
	print("      Gap at %.0f: %.1f long, its edge climbs %.2f. Slowest %.1f, a careful driver has %.1f. From a standstill it takes %.1f up to the edge." % [
		gap.from, gap.to - gap.from, gap.steep, gap.slowest, usual.speed, gap.from - start])
	print("      From the edge it lands after %.1f at the slowest, %.1f for a careful driver, %.1f at top speed and %.1f with the rocket" % lands)
	_check(gap.slowest < usual.speed - 1, "a careful driver has speed to spare")
	_check(gap.from - start < 30 and RaceCar.new(track, 0)._can_start_at(start - 1), "there's room for a run-up")
	var bent := 0.0
	var way := track.pose(gap.from).basis.x
	for i in int(lands[-1] * 10):
		bent = maxf(bent, 1 - way.dot(track.pose(gap.from + i * 0.1).basis.x))
	_check(bent < 0.001 and track.pose(gap.from + lands[-1]).basis.y.y > 0.9, "and for the longest flight, straight ahead")


## Let a car run over the edge at this speed, until it has landed or is off the track.
func _fly(gap: Track.Gap, offset: float, speed: float, gas := true) -> RaceCar:
	var car := RaceCar.new(track, offset)
	car.put_at(gap.from + 0.01)
	car.speed = speed
	car._reach(gap)
	while car.state == RaceCar.State.JUMPING:
		car.step(DT, gas)
	return car


func _jump(gap: Track.Gap, offset: float) -> void:
	var right := true
	var back := true
	var speed := 0.25
	while speed <= RaceCar.BOOST_SPEED:
		for gas: bool in [true, false]:   # which makes no difference in the air
			var car := _fly(gap, offset, speed, gas)
			if speed >= gap.slowest:
				right = right and car.state == RaceCar.State.DRIVING and car.dist >= gap.to and car.dist < gap.from + Track.LONGEST_JUMP and car.speed > speed * 0.85
			else:
				right = right and car.state == RaceCar.State.FLYING and car.fell
				back = back and (gas or fmod(speed, 2) > 0 or _comes_back(car, gap))
		speed += 0.25
	_check(right, "from %.1f on every car lands, and every slower one falls in" % gap.slowest)
	_check(back, "one that fell comes back before the ramp, and holding space from there clears the gap")

	var car := RaceCar.new(track, offset)   # stalled in what comes next
	car.put_at(gap.to + 3)
	car.speed = -12
	while car.state == RaceCar.State.DRIVING and car.speed < 0:
		car.step(DT, false)
	_check(car.state == RaceCar.State.DRIVING and car.dist > gap.to, "one that rolls back stops at the far edge")
	car.put_at(gap.to + ToyCar.LENGTH / 2)
	_check(_goes_on(car), "and gets on from there")

	var stuck := []
	for i in 11:   # stopped anywhere on the ramp, then left alone
		car = RaceCar.new(track, offset)
		car.put_at(gap.from - 0.2 - i * 0.5)
		for tick in 600:
			car.step(DT, false)
		if car.state != RaceCar.State.DRIVING or not _goes_on(car):
			stuck.append(snappedf(gap.from - i * 0.5, 0.1))
	_check(stuck.is_empty(), "one that stops on the ramp rolls back far enough by itself %s" % [stuck])


func _comes_back(car: RaceCar, gap: Track.Gap) -> bool:
	car.land()
	while car.state == RaceCar.State.WRECKED:
		car.step(DT, false)
	return car.speed == 0 and car.dist < gap.from - 6 and car.dist > gap.from - 30 and _goes_on(car, gap)


## With space held, does it get past this gap, or up to the next bend, without falling?
func _goes_on(car: RaceCar, gap: Track.Gap = null) -> bool:
	var from := car.dist
	while car.state in [RaceCar.State.DRIVING, RaceCar.State.JUMPING] and car.speed >= 0 and car.dist < from + 40:
		car.step(DT, true)
	return not car.fell and car.speed > 0 and (not gap or car.dist > gap.to)


func _drivers(offset: float) -> void:
	for care: float in [0.5, 0.6, 0.65, 0.9]:
		for late: int in [0, REACTS] if care > 0.5 else [0]:   # 0.5 is only for the bot, which reacts at once
			var car := RaceCar.new(track, offset)
			var pilot := Autopilot.new(track, care)
			car.put_at(Race.START)
			var asked := []
			var time := 0.0
			while not car.state in [RaceCar.State.FLYING, RaceCar.State.WRECKED] and car.dist < 3 * track.length and time < 200:
				asked.append(pilot.gas(car))
				car.step(DT, asked.pop_front() if asked.size() > late else true)
				time += DT
			_check(car.dist >= 3 * track.length, "a driver who uses %.2f of the grip, %d ticks late, gets round 3 times (%.1f s, got to %.0f)" % [care, late, time, car.dist])
	var lost := []
	for s in range(0, int(track.length), 3):   # wherever it stopped, such as for the cat
		var car := RaceCar.new(track, offset)
		if car._can_start_at(s):
			var pilot := Autopilot.new(track, 0.5)
			car.put_at(s)
			while car.state in [RaceCar.State.DRIVING, RaceCar.State.JUMPING] and car.dist < s + track.length and car.speed >= 0:
				car.step(DT, pilot.gas(car))
			if car.dist < s + track.length:
				lost.append(s)
	_check(lost.is_empty(), "and the bot gets round from a standstill anywhere a car may be put back %s" % [lost])


## Nobody can hold space any more once they're home, so the first gap has to be far enough from the line.
func _after_the_finish() -> void:
	var fell := []
	for speed in range(4, int(RaceCar.BOOST_SPEED) + 1, 2):
		var car := RaceCar.new(track, 0)
		car.put_at(Race.LINE)
		car.speed = speed
		for tick in 1200:
			if car.state in [RaceCar.State.DRIVING, RaceCar.State.JUMPING]:
				car.step(DT, false)
		if car.fell:
			fell.append(speed)
	_check(fell.is_empty(), "a car that rolls on after the finish doesn't end in a gap %s" % [fell])


## The Hard bot with all its abilities, and the Easy one that means to crash.
func _hard() -> void:
	var offset := Track.lane_offset(2, 1)
	var crashes := 0
	var used := 0
	for n in 24:
		seed(n)
		var cars: Array[RaceCar] = [RaceCar.new(track, -offset), RaceCar.new(track, offset)]
		var race := Race.new(cars, 3)
		var bot := Autopilot.new(track, Autopilot.ARMED)
		bot.plan_abilities(track, offset, 3, [0, 1, 2])
		race.start()
		race.stage = Race.Stage.RACING
		race.clock = 0
		while cars[1].dist < 3 * track.length and cars[1].state != RaceCar.State.FLYING and race.clock < 200:
			bot.use_abilities(race, 1)
			cars[1].step(DT, bot.gas(cars[1]))
			race.step(DT)
			race.apply_abilities(race.clock)
		crashes += int(cars[1].dist < 3 * track.length)
		used += race.uses.size()
	_check(crashes == 0 and used == 72, "Hard uses its abilities (%d) in 24 races and crashes in %d" % [used, crashes])
	var blown := 0
	for n in 10:
		seed(n)
		var bot := Autopilot.new(track, 0.5)
		bot.plan_blunders(track, offset, 3)
		blown += int(bot.blunders.size() > 0)
	_check(blown == 10, "Easy finds somewhere to crash")


## Oil doesn't hang over a gap, and a car that flies over some stays dry.
func _oil() -> void:
	var gap := track.gaps[0]
	var race := Race.new([RaceCar.new(track, 0), RaceCar.new(track, 0)])
	race.start()
	race.stage = Race.Stage.RACING
	var spilt := []
	for at: float in [gap.from - 2, gap.from - 0.5, gap.to + 0.5, gap.to + 2]:
		race._clear_abilities()
		race.cars[0].put_at(at)
		spilt.append(race.use(0, RaceCar.Ability.OIL))
	_check(spilt == [true, false, false, true], "oil can't be left half over the edge")
	race.cars[1].put_at(gap.to + 2)
	race.cars[1].state = RaceCar.State.JUMPING
	race.step(DT)
	var dry := race.slips[1] == -INF
	race.cars[1].state = RaceCar.State.DRIVING
	race.step(DT)
	_check(dry and race.slips[1] > 0, "and only a car on the track runs over it")


## What's drawn: an even flight, the same on another PC and in a saved run.
func _in_the_air() -> void:
	var offset := Track.lane_offset(4, 3)
	var gap := track.gaps[0]
	var here := Racer.new(track, offset)
	var there := Racer.new(track, offset)
	root.add_child(here)
	root.add_child(there)
	await physics_frame
	for speed: float in [gap.slowest + 0.5, 22.0, 33.0]:
		var run := Run.new(Level.all[0], here)
		here.rules.put_at(gap.from - 1)
		here.rules.speed = speed
		here.appear()
		var hop := 0.0
		var turn := 0.0
		var apart := 0.0
		var high := 0.0
		var low := INF
		var states := {}
		var was: Array[Transform3D] = []
		while here.rules.dist < gap.from + 23:
			here.drive(DT, true)
			was.append(here.transform)
			run.record(here)
			states[here.rules.state] = true
			if was.size() > 2:
				hop = maxf(hop, (was[-1].origin - 2 * was[-2].origin + was[-3].origin).length())
				turn = maxf(turn, was[-1].basis.get_rotation_quaternion().angle_to(was[-2].basis.get_rotation_quaternion()))
			if here.rules.state == RaceCar.State.JUMPING:
				high = maxf(high, here.position.y)
				for z: float in [-ToyCar.LENGTH / 2, ToyCar.LENGTH / 2]:   # either end of it, over the plastic on both sides
					var end := here.transform * Vector3(0, 0, z)
					var s := here.rules.dist - z
					if not track.gap_at(s):
						low = minf(low, (track.pose(s, offset).affine_inverse() * end).y)
			for age: float in [0.0, 0.03]:
				there.mirror({"state": here.rules.state, "speed": here.rules.speed, "strain": here.rules.strain, "tip": here.rules.tip, "dist": here.rules.dist - here.rules.speed * age,
					"at": here.transform, "velocity": Vector3.ZERO}, age)
				if here.rules.state == RaceCar.State.JUMPING and here.rules.dist > gap.from + speed * 0.05:
					apart = maxf(apart, there.position.distance_to(here.position))
		_check(states.keys() == [RaceCar.State.DRIVING, RaceCar.State.JUMPING] and here.visible and here.freeze, "at %.1f it flies %.1f high and lands" % [speed, high])
		_check(hop < 0.25 and turn < 0.15, "without a jolt (%.3f, and %.2f radians a tick)" % [hop, turn])
		_check(low > -0.03, "and neither end goes through the plastic (%.3f)" % low)
		_check(apart < 0.02, "another PC shows it in the same place, from a late report too (%.3f)" % apart)
		var shown := run.places(track, offset)
		_check(run._makes_sense() and range(was.size()).all(func(i: int) -> bool: return shown[i].origin.distance_to(was[i].origin) < 0.01), "and a saved run does too")
	here.free()
	there.free()


## Every car comes down on its front, then its rear slams down, sinks and comes back up, and none of it is ever in the plastic.
func _slam() -> void:
	var gap := track.gaps[0]
	var here := Racer.new(track, 0)
	var there := Racer.new(track, 0)
	root.add_child(here)
	root.add_child(there)
	await physics_frame
	for model in ToyCar.PAINTS.size():
		here.wear(model)
		there.wear(model)
		var low := _underside(here.car)
		var steady := true
		var front := true
		var in_air := INF    # the lowest any of it gets above the plastic until its rear is down...
		var sunk := INF      # ...and after that
		var sinks := []
		var same := true
		var shown := true
		for speed: float in [gap.slowest + 0.5, 19.0, 21.5, RaceCar.TOP_SPEED, RaceCar.BOOST_SPEED]:
			var run := Run.new(Level.all[0], here)
			var alone := RaceCar.new(track, 0)   # the rules, with nothing drawn
			for rules: RaceCar in [here.rules, alone]:
				rules.put_at(gap.from - 1)
				rules.speed = speed
			here.appear()
			there.appear()
			var tilt := INF
			var was := here.rules.state
			var deepest := 0.0
			var looks := []
			while here.rules.dist < gap.from + 40:
				here.drive(DT, true)
				alone.step(DT, true)
				same = same and alone.dist == here.rules.dist and alone.speed == here.rules.speed and alone.state == here.rules.state
				run.record(here)
				looks.append(here.snapshot())
				there.mirror({"state": here.rules.state, "speed": here.rules.speed, "strain": here.rules.strain, "tip": here.rules.tip, "dist": here.rules.dist, "at": here.transform, "velocity": Vector3.ZERO}, 0)
				shown = shown and there.transform.is_equal_approx(here.transform) and there.car.transform.is_equal_approx(here.car.transform)
				var down := here.rules.state == RaceCar.State.DRIVING and here._landing.tilt() == 0
				if here.rules.state == RaceCar.State.JUMPING:
					steady = steady and Racer.slope(here.transform) < tilt
					tilt = Racer.slope(here.transform)
				elif was == RaceCar.State.JUMPING:
					var wheel := here.car._axle.z if here.car._wheels.size() != 2 else 0.0
					front = front and _above(here, Vector3(0, 0, 0.3)) > 0.06 and absf(_above(here, Vector3(0, 0, wheel))) < 0.05
				was = here.rules.state
				for at: Vector3 in low:
					if down:
						sunk = minf(sunk, (here.car.transform * at).y)   # as on a straight, because any car touches at the bottom of a loop
					else:
						in_air = minf(in_air, _above(here, at))
				deepest = maxf(deepest, here.car.sunk())
			sinks.append(snappedf(deepest, 0.01))
			var ghost := Ghost.new(run, track, 0)
			root.add_child(ghost)
			for tick in looks.size():
				ghost.show_at(tick * DT)
				shown = shown and ghost.transform.origin.distance_to(looks[tick][0].origin) < 0.01 and absf(ghost.car.sunk() - looks[tick][4]) < 0.02
			ghost.free()
			var rest: bool = here.car.transform == Transform3D.IDENTITY and here.transform == track.pose(here.rules.dist, 0)
			for part: Node3D in here.car._on_ground:
				rest = rest and part.position == here.car._on_ground[part]
			_check(rest and here.car.sunk() == 0, "")
		print("      %s: lowest %.3f in the air, %.3f when it sinks, by %s of what it can" % [ToyCar.PAINTS.keys()[model], in_air, sunk, sinks])
		_check(steady and front, "it tilts forward all the way and lands on its front")
		_check(in_air > -0.005 and sunk > -0.012, "with nothing in the plastic")
		_check(sinks[0] > 0.4 and sinks[0] < sinks[2] and sinks[2] < sinks[3], "its rear sinks, further after a harder landing")
		_check(same, "the rules don't notice")
		_check(shown, "and another PC and the ghost show the same")
	here.free()
	there.free()


## The lowest points of a car's body, 1 mm apart from front to back. Its wheels stay on the ground, so they don't count, unless they're part of it.
func _underside(car: ToyCar) -> Array:
	var low := {}
	for part: MeshInstance3D in car._model.get_children() if car._model else [car.get_child(0)]:
		if part in car._on_ground:
			continue
		for v: Vector3 in part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var at := part.transform * v
			var slot := roundi(at.z * 100)
			if slot not in low or at.y < low[slot].y:
				low[slot] = at
	return low.values()


## How high a point of the car is above the plastic there.
func _above(racer: Racer, point: Vector3) -> float:
	var at := racer.transform * point
	var s := racer.rules.dist - point.z
	for i in 2:
		s -= (track.pose(s).affine_inverse() * at).z
	return INF if track.gap_at(s) else (track.pose(s).affine_inverse() * at).y


## With the physics engine: a car that's too slow drops through and explodes on the floor, in every lane.
func _through_the_gap() -> void:
	var floor := StaticBody3D.new()
	floor.collision_layer = Racer.ROOM
	floor.add_to_group("floor")
	var flat := CollisionShape3D.new()
	flat.shape = WorldBoundaryShape3D.new()
	floor.add_child(flat)
	root.add_child(floor)
	var plastic := StaticBody3D.new()
	plastic.collision_layer = Racer.TRACK
	for piece in track.pieces(4):
		var shape := CollisionShape3D.new()
		shape.shape = piece.create_trimesh_shape()
		plastic.add_child(shape)
	root.add_child(plastic)
	Engine.time_scale = 8
	Engine.physics_ticks_per_second = 480   # so that every tick is still a 60th of a second of the race
	for gap in track.gaps:
		var bad := []
		var longest := 0.0
		for lane in 4:
			for share: float in [0.03, 0.15, 0.3, 0.5, 0.7, 0.85, 0.95, 0.995]:
				var racer := Racer.new(track, Track.lane_offset(4, lane))
				root.add_child(racer)
				racer.rules.put_at(gap.from - 0.05 - gap.slowest * share * DT)
				racer.rules.speed = gap.slowest * share
				racer.appear()
				await physics_frame
				var time := 0.0
				var where := Vector3.ZERO
				while racer.rules.state != RaceCar.State.WRECKED and time < 4:
					where = racer.position
					racer.drive(DT, true)
					await physics_frame
					time += DT
				longest = maxf(longest, time)
				var s := gap.from + (where - gap.edge.origin).dot(Vector3.RIGHT)
				if where.y > 0.7 or s > gap.to + 1 or s < gap.from - 0.5:
					bad.append([lane, share, where.snappedf(0.1), snappedf(time, 0.01)])
				racer.free()
		_check(bad.is_empty() and longest < 2, "32 cars too slow for the gap at %.0f explode on the floor below it, after %.1f s at most %s" % [gap.from, longest, bad])
	Engine.time_scale = 1
	Engine.physics_ticks_per_second = 60
	floor.free()
	plastic.free()


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed = failed or not ok
