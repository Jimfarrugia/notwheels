extends SceneTree
## Checks the ring of seats on the theme park's drop tower: on every track it comes down to just above the rails on all lanes alike,
## it touches nothing in the room, the bots get past it, it stays up in the first lap, and it depends on nothing but the race clock. No GPU.
## Run: godot --headless --path . -s tools/test_drop_ring.gd

var level: Level = Level.all.filter(func(l: Level) -> bool: return l.animal == DropRing)[0]
var failed := false


func _initialize() -> void:
	var ring := DropRing.create()
	root.add_child(ring)
	var left := (load(DropRing.DROPS) as AudioStream).get_length() - 1.0
	var down := DropRing.LETS_GO + left
	_check(is_equal_approx(DropRing.height(down), DropRing.DOWN) and DropRing.height(down - 0.05) > DropRing.DOWN + 0.01, "it's down with 1 s of the drop's sound left (%.2f s after it sets off)" % down)
	await _touches_nothing()
	for lanes in [1, 2, 3, 4]:
		print("--- %d lane%s" % [lanes, "" if lanes == 1 else "s"])
		ring.use_track(level.track(lanes), lanes)
		_drops(ring, lanes)
	_sets_off(ring)
	_bots(ring)
	ring.free()
	await _in_the_game()
	print("FAILED" if failed else "All drop ring checks passed")
	quit(1 if failed else 0)


## All the way down and up, against everything in the room but the plastic under it.
func _touches_nothing() -> void:
	var room := level.room()
	root.add_child(room)
	level.use_track(room, 4)
	await physics_frame
	await physics_frame
	var space := room.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 0.03
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.collision_mask = Racer.ROOM | Racer.TRACK
	var through := {}
	for step in 20:
		var up := lerpf(DropRing.DOWN + 0.02, DropRing.TOP, step / 19.0)   # the ball is not to touch the rails it stops just above
		for out: Array in [[DropRing.R - DropRing.TUBE, 0.0], [DropRing.R, 0.0], [DropRing.R + DropRing.TUBE, 0.3], [DropRing.R, 2.0], [1.9, 1.9]]:
			for k in 96:
				var at: Vector2 = Vector2.from_angle(TAU * k / 96) * out[0] + ThemeParkLayout.TOWER
				query.transform.origin = Vector3(at.x, up + out[1], at.y)
				for hit: Dictionary in space.intersect_shape(query):
					through[str((hit.collider as Node).get_parent().name)] = up
	_check(through.is_empty(), "it touches nothing in the room, nor four lanes %s" % [through])
	room.free()


func _drops(ring: DropRing, lanes: int) -> void:
	const START := 5.0
	var track := level.track(lanes)
	ring.crossings = [START]
	var first := INF
	var last := 0.0
	var jump := 0.0
	var before := DropRing.REST
	var blocked := []   # seconds that each lane is, on the way in and on the way out
	for lane in lanes:
		blocked.append([0.0, 0.0])
	# Where each lane passes under the tube: [distance, lane, which side]
	var under := []
	for lane in lanes:
		for i in int(40 * 10):
			var s := DropRing.place_on(track) - 5 + i * 0.1
			if DropRing._hits(0, track.pose(s, Track.lane_offset(lanes, lane)) * Vector3(0, 0.3, 0)):
				under.append([s, lane, int(s > DropRing.place_on(track) + DropRing.R)])
	for tick in int((START + DropRing.crossing_time() + 2) * 60):
		var clock := tick / 60.0
		var now := DropRing.height(ring._progress(clock).since)
		jump = maxf(jump, absf(now - before))
		before = now
		var hit := {}
		for at: Array in under:
			if not hit.has([at[1], at[2]]) and ring.trips(clock, track.pose(at[0], Track.lane_offset(lanes, at[1]))):
				hit[[at[1], at[2]]] = true
				blocked[at[1]][at[2]] += 1 / 60.0
				first = minf(first, clock)
				last = clock
	_check(blocked.all(func(lane: Array) -> bool: return lane[0] > 1.4 and lane[1] > 1.4 and absf(lane[0] - blocked[0][0]) < 0.05), "it blocks every lane alike, on the way in and out: %s s" % [blocked.map(func(l: Array) -> float: return snappedf(l[0], 0.01))])
	_check(first - START > 3.0, "but not until %.1f s after it sets off" % (first - START))
	_check(DropRing.DOWN > ThemeParkLayout.LO + Track.RAIL_H and DropRing.DOWN < ThemeParkLayout.LO + ToyCar.SIZE.y, "it comes down just above the rails, lower than a car's roof")
	_check(jump < 1.0, "it drops fast but never jumps (%.2f a tick at most)" % jump)
	_check(ring.in_the_way(first) and ring.in_the_way(last) and not ring.in_the_way(START - 1) and not ring.in_the_way(START + DropRing.crossing_time()), "the bot watches it as long as it's dangerous")
	ring.crossings = []
	_check(range(int(track.length * 2)).all(func(i: int) -> bool: return not ring.trips(3.0, track.pose(i * 0.5))), "and it hangs well clear at other times")


## When it sets off.
func _sets_off(ring: DropRing) -> void:
	print("--- setting off")
	var track := level.track(2)
	var cars: Array[Racer] = [Racer.new(track, Track.lane_offset(2, 0)), Racer.new(track, Track.lane_offset(2, 1))]
	var count := 0
	var fine := true
	for i in 3000:
		var plan := DropRing.think_ahead(track, 3)
		count += plan.size()
		fine = fine and plan.size() in [1, 2] and DropRing.think_ahead(track, 1).is_empty() and plan.all(func(lap: Array) -> bool: return lap[0] > track.length - 125 + DropRing.place_on(track))
	_check(fine and count > 4200 and count < 4800, "once or twice in a race of three laps, never in the first or in a race of one (%.2f)" % (count / 3000.0))
	ring.crossings = []
	for i in 1000:
		cars[1].rules.dist = i
		ring.decide(i / 200.0, [[400.0, 1], [410.0, 1]], cars)
	_check(ring.crossings.size() == 1, "a car that comes near sends it, and not again while it's busy")
	for car in cars:
		car.free()


## Every bot, sent at it from many distances.
func _bots(ring: DropRing) -> void:
	print("--- the bots")
	var hurt := 0
	var tries := 0
	var slowest := 0.0
	var reckless := 0
	for lanes: int in [2, 4]:
		var track := level.track(lanes)
		var place := DropRing.place_on(track) + track.length
		ring.use_track(track, lanes)
		place = DropRing.place_on(track)
		for care: float in [0.5, 0.6, 0.65, 0.9, INF]:   # the last never looks at the ring
			var pilot := Autopilot.new(track, minf(care, 0.9))
			for ahead in range(70, 150, 4):
				var lane: int = ahead / 4 % lanes
				var took := []
				for counts: bool in [false, true]:
					var car := RaceCar.new(track, Track.lane_offset(lanes, lane))
					car.put_at(track.length + place - 155)
					car.speed = 14
					ring.crossings = []
					var clock := 0.0
					var off := false
					while car.dist < track.length + place + 13 and clock < 40 and not off:
						clock += 1.0 / 60
						var gap := fposmod(place - car.dist, track.length)
						if counts and not ring.crossings and car.dist > track.length + place - ahead:
							ring.crossings = [clock]
						var lets_go := care < 1 and ring.in_the_way(clock) and gap > 1.2 and gap < DropRing.SEEN_FROM and ring.catches(clock, gap, car.speed)   # as game.gd's _cat_ahead()
						car.step(1.0 / 60, pilot.gas(car) and not lets_go)
						off = ring.trips(clock, track.pose(car.dist, car.offset)) and absf(car.speed) >= RaceCar.TOP_SPEED / 2
					took.append(clock)
					if care < 1:
						hurt += int(off)
					else:
						reckless += int(off)
				if care < 1:
					tries += 1
					slowest = maxf(slowest, took[1] - took[0])
	_check(hurt <= tries * 0.02, "it hits the bots hardly ever (%d of %d)" % [hurt, tries])
	_check(slowest < 5, "and holds them up for %.1f s at most" % slowest)
	_check(reckless >= 4, "but a driver who doesn't look gets hit (%d of 40)" % reckless)


## In the real game: the seats in the room move, and it wrecks a fast car.
func _in_the_game() -> void:
	print("--- in the game")
	Menu.settings = "user://test_drop_ring.cfg"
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
	var things := root.get_tree().get_nodes_in_group("moves")
	_check(things.size() >= 2, "the seats and their bulbs move (%d)" % things.size())
	var seats: Node3D = things[0]
	_check(is_equal_approx(seats.position.y, DropRing.REST), "they wait up above the cars")
	Engine.time_scale = 4   # the same ticks, only sooner
	game.cat.crossings = [game.race.clock]
	var off := 0.0
	var flew := false
	var apart := 0.0
	await _ticks(2)
	_check(game.cat._voice.playing == ResourceLoader.exists(DropRing.CLIMBS), "the climb is heard, if its sound is here")
	var crackles: Array = game.room.find_children("Crackle*", "AudioStreamPlayer3D", true, false)
	_check(crackles.size() == (2 if ResourceLoader.exists("res://assets/sounds/sparks.ogg") else 0) and crackles.all(func(p: AudioStreamPlayer3D) -> bool: return p.playing and p.bus == "Cars"), "and the sparks crackle at both gaps (%d)" % crackles.size())
	for i in 60 * 6:
		if not off:   # always just driving up to it
			game.racer.rules.put_at(game.cat_place - 0.1)
			game.racer.rules.speed = 15
		await physics_frame
		apart = maxf(apart, absf(seats.position.y - game.cat.position.y))
		flew = flew or game.racer.rules.state == RaceCar.State.FLYING
		if not off and game.racer.rules.state != RaceCar.State.DRIVING:
			_check(game.racer.rules.state == RaceCar.State.WRECKED and not game.racer.visible, "it explodes on the spot")
			off = game.race.clock - game.cat.crossings[0]
	_check(apart < 0.01, "what you see is where it hits (%.3f off)" % apart)
	_check(off > DropRing.CLIMB + DropRing.HANG and off < DropRing.CLIMB + DropRing.HANG + DropRing.DROP + 0.2 and not flew, "one that drives into it explodes without flying off, %.2f s after it sets off" % off)
	DirAccess.remove_absolute(Menu.settings)
	game.queue_free()
	await process_frame


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed = failed or not ok
