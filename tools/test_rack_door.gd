extends SceneTree
## Checks the person in the server room and the rack door they open, on every track: the door crosses every lane without touching
## the plastic, its latch comes first, their hand keeps hold of it, they keep off the track, and the bot gets past. Also that
## neither they nor the cables hide a car from the racing camera. No GPU, well under a minute.
## Run after tools/build_server_room.gd: godot --headless --path . -s tools/test_rack_door.gd

var level: Level = Level.all.filter(func(l: Level) -> bool: return l.animal == RackDoor)[0]
var failed := false


func _initialize() -> void:
	var door := RackDoor.create()
	root.add_child(door)
	await process_frame   # until then, bones are read back as they were
	for lanes in [1, 2, 3, 4]:
		print("--- %d lane%s" % [lanes, "" if lanes == 1 else "s"])
		door.use_track(level.track(lanes), lanes)
		_crosses(door, lanes)
	_person(door)
	_sets_off(door)
	_bots(door)
	await _in_sight(door)
	door.free()
	await _in_the_game()
	print("FAILED" if failed else "All rack door checks passed")
	quit(1 if failed else 0)


func _crosses(door: RackDoor, lanes: int) -> void:
	const START := 5.0
	var track := level.track(lanes)
	var place := RackDoor.place_on(track)
	var highest := 0.0
	for rail in lanes + 1:
		for along in range(-5, 65):
			highest = maxf(highest, (track.pose(place + along * 0.1, (rail - lanes / 2.0) * (Track.LANE + Track.RAIL)) * Vector3(0, Track.RAIL_H, 0)).y)
	_check(RackDoor.LOW > highest and RackDoor.LOW - highest < 0.1, "the door passes %.3f above the rails" % (RackDoor.LOW - highest))
	door.crossings = [START]
	var jump := 0.0
	var hit := {}
	var first := INF
	var last := 0.0
	for tick in int((START + RackDoor.crossing_time() + 1) * 60):
		var clock := tick / 60.0
		jump = maxf(jump, absf(RackDoor._angle(clock - START) - RackDoor._angle(clock - START + 1.0 / 60)) * RackDoor.WIDE)
		for lane in lanes:
			if door.trips(clock, track.pose(place, Track.lane_offset(lanes, lane))):
				hit[lane] = hit.get(lane, 0) + 1
				first = minf(first, clock - START)
				last = maxf(last, clock - START)
	_check(hit.size() == lanes, "it's in the way in every lane, for this many ticks: %s" % hit)
	_check(first - RackDoor.LATCH > 1.4, "but not until %.1f s after the latch" % (first - RackDoor.LATCH))
	_check(last < RackDoor.CLEAR and door.in_the_way(START + first) and door.in_the_way(START + last) and not door.in_the_way(START + RackDoor.ARRIVES) and not door.in_the_way(START + RackDoor.CLEAR), "the bot watches it as long as it's dangerous (until %.1f s)" % last)
	_check(jump < 0.3 and RackDoor._angle(INF) == 0, "it never jumps (%.2f a tick), and ends up shut" % jump)
	door.crossings = []
	_check(range(600).all(func(i: int) -> bool: return not door.trips(i * 0.05, track.pose(place))), "and until they get up it's in nobody's way")


## Their hand on the handle, their feet on the floor and off the track, and no jerks.
func _person(door: RackDoor) -> void:
	print("--- the person")
	var track := level.track(4)
	var apart := 0.0
	var short := 0.0
	var near := INF
	var jump := [0.0, 0.0]
	var before := {}
	door.crossings = [0.0]
	for tick in range(-30, int(RackDoor.crossing_time() * 60) + 60):
		var since := tick / 60.0
		door.show_at(since, Vector3.ZERO)
		var at := {}
		for bone: String in ["hips", "chest", "head", "handL", "handR", "footL", "footR"]:
			at[bone] = (door.transform * door._skeleton.get_bone_global_pose(door._skeleton.find_bone(bone))).origin
			if before and at[bone].distance_to(before[bone]) > jump[0]:
				jump = [at[bone].distance_to(before[bone]), "%s at %.2f s" % [bone, since]]
		before = at
		if since > RackDoor.LATCH and since < RackDoor.SHUT:
			apart = maxf(apart, absf(at.handR.distance_to(RackDoor.grip_at(since)) - RackDoor.PALM))
		for side: String in ["L", "R"]:
			var shin := door._skeleton.get_bone_global_pose(door._skeleton.find_bone("shin" + side)).origin
			var foot := door._skeleton.get_bone_global_pose(door._skeleton.find_bone("foot" + side)).origin
			short = maxf(short, absf(foot.distance_to(shin) - (door._rest["foot" + side] as Transform3D).origin.distance_to((door._rest["shin" + side] as Transform3D).origin)))
			for p in track.pos:
				if p.y < 15:
					near = minf(near, Vector2(at["foot" + side].x - p.x, at["foot" + side].z - p.z).length() - Track.half_width(4))
	_check(apart < 0.3, "their hand keeps hold of the handle (%.2f off at most)" % apart)
	_check(short < 0.05, "their legs reach their feet (%.3f off)" % short)
	_check(near > 1.3, "no foot comes near the track: %.1f from four lanes at least" % near)
	_check(jump[0] < 0.95, "and nothing jerks (%.2f a tick, %s)" % jump)


func _sets_off(door: RackDoor) -> void:
	print("--- setting off")
	var track := level.track(2)
	var laps := {}
	var times := 0
	var fine := true
	for i in 600:
		var plan := RackDoor.think_ahead(track, 3)
		times += plan.size()
		fine = fine and plan.size() in [1, 2] and plan.all(func(lap: Array) -> bool: return lap[0] > Race.START)
		for lap: Array in plan:
			laps[int((lap[0] + 120) / track.length)] = true
	_check(fine and laps.size() == 3 and absf(times / 600.0 - 1.5) < 0.1, "in 3 laps it happens once or twice, %.2f times on average, in any lap" % (times / 600.0))
	_check(range(50).all(func(_i: int) -> bool: return RackDoor.think_ahead(track, 1).size() == 1 and RackDoor.think_ahead(track, 10).size() == 5), "always in a race of one lap, and 5 times in 10 laps")
	var cars: Array[Racer] = [Racer.new(track, Track.lane_offset(2, 0)), Racer.new(track, Track.lane_offset(2, 1))]
	door.crossings = []
	for i in 1000:
		cars[1].rules.dist = i
		door.decide(i / 20.0, [[10.0, 1], [530.0, 1]], cars)
	_check(door.crossings.size() == 2, "a car that comes near sets it off, once in each of those laps")
	for car in cars:
		car.free()


## Every bot, from wherever on the lap they get up.
func _bots(door: RackDoor) -> void:
	print("--- the bots")
	var hurt := 0
	var tries := 0
	var slowest := 0.0
	var reckless := 0
	var chances := 0
	for lanes: int in [2, 4]:
		var track := level.track(lanes)
		var place := RackDoor.place_on(track)
		door.use_track(track, lanes)
		for lap in 2:   # from the start, and at full speed
			for care: float in [0.5, 0.6, 0.65, INF]:   # the last never looks at the door
				var pilot := Autopilot.new(track, minf(care, 0.65))
				for ahead in range(138, 163):
					var took := []
					for opens: bool in [false, true]:
						var car := RaceCar.new(track, Track.lane_offset(lanes, ahead % lanes))
						car.put_at(Race.START)
						if lap:
							car.speed = 20
						door.crossings = []
						var clock := 0.0
						var off := false
						while car.dist < place + 10 and clock < 40 and not off:
							clock += 1.0 / 60
							if opens and not door.crossings and car.dist > maxf(place - ahead, Race.START + 1):
								door.crossings = [clock]
							var gap := place - car.dist
							var lets_go := care < 1 and door.in_the_way(clock) and gap > 1.2 and gap < RackDoor.SEEN_FROM
							car.step(1.0 / 60, pilot.gas(car) and not lets_go)
							off = door.trips(clock, track.pose(car.dist, car.offset))
						took.append(INF if off else clock)
					if care < 1:
						hurt += int(took[1] == INF)
						tries += 1
						if took[1] < INF:
							slowest = maxf(slowest, took[1] - took[0])
					else:
						reckless += int(took[1] == INF)
						chances += 1
	_check(hurt == 0, "it never hits the bots (%d of %d)" % [hurt, tries])
	_check(slowest < 4, "and holds them up for %.1f s at most" % slowest)
	_check(reckless >= chances / 5, "but a driver who doesn't look gets hit (%d of %d)" % [reckless, chances])


## The sketch's check, with the real models: from the racing camera in every lane of four, is a car in any lane in plain sight?
func _in_sight(door: RackDoor) -> void:
	print("--- what the racing camera sees")
	var room := level.room()
	root.add_child(room)
	level.use_track(room, 4)
	door.crossings = []
	door.show_at(0, Vector3.ZERO)
	var body: MeshInstance3D = door._skeleton.find_children("*", "MeshInstance3D", true, false)[0]
	var person := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = _as_posed(body, door._skeleton).create_trimesh_shape()
	person.name = "Person"
	person.add_child(shape)
	person.collision_layer = Racer.ROOM
	root.add_child(person)
	person.global_transform = door._skeleton.global_transform
	for i in 3:
		await physics_frame
	var space := room.get_world_3d().direct_space_state
	_check(space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(11, 13.5, 5), Vector3(11, 13.5, -14), Racer.ROOM)).get("collider") == person, "the person sits where they're looked for")
	var track := level.track(4)
	for what: Array in [["cables and cabinets", 108, 130, range(0, 10)], ["the person and their chair", 50, 128, range(0, 31, 3)], ["anything in the room", 0, 261, range(0, 7, 3)]]:
		var hidden := {}
		var looks := 0
		for ahead: int in what[3]:
			for s in range(what[1], what[2]):
				for mine in 4:
					var from := track.pose(s - 1.75, Track.lane_offset(4, mine) * 0.6)
					for lane in 4:
						looks += 1
						var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from * Vector3(0, 0.62, 0), track.pose(s + ahead, Track.lane_offset(4, lane)) * Vector3(0, 0.25, 0), Racer.ROOM))
						if hit and hit.collider.get_parent().name != "DeskTop":   # from up there, its edge hides the start of the way down
							var thing := String(hit.collider.name if hit.collider == person else hit.collider.get_parent().name)
							if what[1] != 50 or thing == "Person" or thing.begins_with("Chair"):
								hidden[thing] = hidden.get(thing, 0) + 1
		_check(hidden.is_empty(), "%s hide no car (%d looks)%s" % [what[0], looks, "" if hidden.is_empty() else ": " + str(hidden)])
	person.free()
	room.free()


## Their mesh as their bones hold it. Godot's own bake_mesh_from_current_skeleton_pose() doesn't work without a GPU.
func _as_posed(body: MeshInstance3D, skeleton: Skeleton3D) -> ArrayMesh:
	var parts := body.mesh.surface_get_arrays(0)
	var corners: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = parts[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = parts[Mesh.ARRAY_WEIGHTS]
	var each := bones.size() / corners.size()
	var moved: Array[Transform3D] = []
	for bind in body.skin.get_bind_count():
		var bone := skeleton.find_bone(body.skin.get_bind_name(bind)) if body.skin.get_bind_name(bind) else body.skin.get_bind_bone(bind)
		moved.append(skeleton.get_bone_global_pose(bone) * body.skin.get_bind_pose(bind))
	for i in corners.size():
		var at := Vector3.ZERO
		for k in range(i * each, (i + 1) * each):
			at += moved[bones[k]] * corners[i] * weights[k]
		corners[i] = at
	var posed := ArrayMesh.new()
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = corners
	out[Mesh.ARRAY_INDEX] = parts[Mesh.ARRAY_INDEX]
	posed.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	return posed


## In the real game: the door in the room moves, it can be heard, and it wrecks a fast car.
func _in_the_game() -> void:
	print("--- in the game")
	Menu.settings = "user://test_rack_door.cfg"
	DirAccess.remove_absolute(Menu.settings)
	var game: Node = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	AudioServer.set_bus_mute(0, true)
	await _ticks(2)
	game.menu.level = Level.all.find(level)
	game.menu.mode = Menu.Mode.FREE_RIDE
	game.menu.laps = 1
	game._line_up()
	game._start_race()
	game.race.clock = 0
	game.cat_plan = []
	game.driver = func() -> bool: return false
	await _ticks(30)
	var door: MeshInstance3D = game.room.get_node("Shell/RackDoorSteel")
	var chair: MeshInstance3D = game.room.get_node("Shell/ChairSeat")
	_check(door.global_transform.is_equal_approx(RackDoor.door_at(INF)) and chair.global_position.is_equal_approx(RackDoor.SEAT) and not game.cat._voice.playing, "the door is shut and the chair at the desk, without a sound")
	game.cat.crossings = [game.race.clock - RackDoor.LATCH - 0.5]   # the PC that joined hears of it a little late
	await _ticks(2)
	_check(game.cat._voice.playing and chair.global_position.z > RackDoor.SEAT.z + 2, "the latch sounds, even if the news of it comes late")
	Engine.time_scale = 4   # the same ticks, only sooner
	for how: Array in [["fast", 13.0, false], ["sticky", 13.0, true], ["slow", 11.0, false]]:
		var rules: RaceCar = game.racer.rules
		rules.put_at(game.cat_place)
		game.cat.crossings = [game.race.clock - RackDoor.LATCH]
		var crashes := rules.crashes
		var hit := 0.0
		var flew := false
		for i in 60 * 8:
			if not hit:   # always just driving past
				rules.put_at(game.cat_place)
				rules.speed = how[1]
				rules.sticky = how[2]
			await physics_frame
			flew = flew or rules.state == RaceCar.State.FLYING
			if not hit and (rules.state != RaceCar.State.DRIVING or rules.speed == 0):
				hit = game.race.clock - game.cat.crossings[0] - RackDoor.LATCH
				if how[0] == "slow":
					_check(rules.state == RaceCar.State.DRIVING and game.racer.visible, "a car under half of top speed only stops at the door")
				else:
					_check(rules.state == RaceCar.State.WRECKED and not game.racer.visible and get_node_count_in_group("explosions") > 0, "a %s car explodes as it hits the door" % how[0])
		_check(hit > 1.4 and hit < RackDoor.CLEAR - RackDoor.LATCH and not flew and rules.crashes == crashes + int(how[0] != "slow"), "%.1f s after the latch, without flying off" % hit)
		_check(rules.state == RaceCar.State.DRIVING and game.racer.visible, "and is on the track afterwards")
	_check(door.global_transform.is_equal_approx(RackDoor.door_at(INF)), "and the door is shut again")
	DirAccess.remove_absolute(Menu.settings)
	game.queue_free()
	await process_frame


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed = failed or not ok
