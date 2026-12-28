extends SceneTree
## Checks the spider in the attic on every track: it walks without sliding or stepping into the plastic, its legs hold
## together, its web lies behind it, and it sets off once in every race. No GPU, a few seconds.
## Run: godot --headless --path . -s tools/test_spider.gd

var level: Level = Level.all.filter(func(l: Level) -> bool: return l.animal == Spider)[0]
var failed := false


func _initialize() -> void:
	var spider := Spider.create()
	root.add_child(spider)
	await process_frame   # until then, bones are read back as they were
	for lanes in [1, 2, 3, 4]:
		spider.use_track(level.track(lanes), lanes)
		print("--- %d lane%s" % [lanes, "" if lanes == 1 else "s"])
		_walk(spider, lanes)
	_sets_off(spider)
	spider.free()
	print("FAILED" if failed else "All spider checks passed")
	quit(1 if failed else 0)


func _walk(spider: Spider, lanes: int) -> void:
	const START := 5.0
	spider.crossings = [START]
	var slid := 0.0
	var loose := 0.0
	var short := 0.0
	var early := false
	var before := []
	var down := 0
	var fewest := 8
	var clock := START - 0.5
	while clock < START + Spider.crossing_time() + 0.5:
		spider.show_at(clock, Vector3.ZERO)
		var p := spider._progress(clock)
		var paws := spider._paws(p)
		down = 0
		for i in 8:
			var at: Vector3 = paws[i][0].origin
			if paws[i][1] == 0.0:
				down += 1
				if before and before[i][1] == 0.0:
					slid = maxf(slid, at.distance_to(before[i][0].origin))
			# Its bones, from the hip to the toe
			var names := ["thigh%d%s", "shin%d%s", "foot%d%s"].map(func(part: String) -> String: return part % [i / 2, "R" if i % 2 == 0 else "L"])
			var joints := names.map(func(part: String) -> Vector3: return spider._skeleton.get_bone_global_pose(spider._skeleton.find_bone(part)).origin)
			var rests := names.map(func(part: String) -> Vector3: return (spider._rest[part] as Transform3D).origin)
			for k in 2:
				loose = maxf(loose, absf(joints[k].distance_to(joints[k + 1]) - rests[k].distance_to(rests[k + 1])))
			var toe: Vector3 = spider.transform.affine_inverse() * at + Vector3.UP * paws[i][1] * Spider.LIFT
			var long: float = rests[2].distance_to(Spider._toe(i))
			if paws[i][1] == 0.0:
				short = maxf(short, absf(joints[2].distance_to(toe) - long))
		fewest = mini(fewest, down)
		for lane in lanes:   # never in front of it
			early = early or (spider.web_lies(clock, lane) and spider.position.z < Spider.TRACK_Z - Track.lane_offset(lanes, lane))
		before = paws
		clock += 1.0 / 60
	_check(slid < 0.001, "feet on the ground stay where they are (%.4f)" % slid)
	_check(fewest >= 3, "at least three feet are down at any time (%d)" % fewest)
	_check(loose < 0.005 and short < 0.06, "its legs hold together, and reach the ground (%.3f and %.3f off)" % [loose, short])
	_check(not early and range(lanes).all(func(lane: int) -> bool: return spider.web_lies(clock, lane)), "its web ends up in every lane, and never in front of it")
	_check(absf(spider.position.z - Spider.TO_Z) < 0.01, "it ends up on the other side")
	spider.crossings = []
	spider.show_at(clock, Vector3.ZERO)
	_check(spider._veil.get_shader_parameter("laid") < -100 and not range(lanes).any(func(lane: int) -> bool: return spider.web_lies(clock, lane)), "without a crossing there's no web")
	# A car in the middle of the track, as the spider stands on it
	spider.crossings = [0.0]
	var on := Spider.NOTICE + (Spider.TRACK_Z - Spider.FROM_Z) / Spider.SPEED + Animal.EASE / 2
	var track := level.track(lanes)
	var place := Spider.place_on(track)
	_check(spider.trips(on, track.pose(place)) and not spider.trips(on, track.pose(place - 3)) and not spider.trips(on + 3, track.pose(place)), "a car runs into it only where it is")
	_check(spider.in_the_way(on) and not spider.in_the_way(on + 3), "the bot lets go for it only while it's there")


## The first car to come near sends it, once.
func _sets_off(spider: Spider) -> void:
	print("--- setting off")
	var track := level.track(2)
	var cars: Array[Racer] = []
	for lane in 2:
		cars.append(Racer.new(track, Track.lane_offset(2, lane)))
	var late := true
	for i in 50:
		var plan := Spider.think_ahead(track, 3)
		late = late and plan.size() == 1 and plan[0][0] > 150 and plan[0][0] < track.length - 40
	_check(late, "it plans to set off once, late in the first lap")
	var sent := []
	spider.crossings = []
	for i in 600:   # one car stays behind, the other does more than two laps
		cars[1].rules.dist = i
		spider.decide(i / 20.0, [[190.0]], cars)
		sent.append(spider.crossings.size())
	_check(sent[190] == 0 and sent[191] == 1 and sent[-1] == 1, "the first car to come near sends it, and nobody does again")
	for car in cars:
		car.free()


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed = failed or not ok
