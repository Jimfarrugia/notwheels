extends SceneTree
## Checks the person who pulls a bag off the belt, on every track: the bag crosses every lane without touching the plastic,
## their hands keep hold of it, the buzzer comes first, and the bot gets past it. No GPU, well under a minute.
## Run: godot --headless --path . -s tools/test_bag_grab.gd

var level: Level = Level.all.filter(func(l: Level) -> bool: return l.animal == BagGrab)[0]
var failed := false


func _initialize() -> void:
	var grab := BagGrab.create()
	root.add_child(grab)
	await process_frame   # until then, bones are read back as they were
	for lanes in [1, 2, 3, 4]:
		print("--- %d lane%s" % [lanes, "" if lanes == 1 else "s"])
		grab.use_track(level.track(lanes), lanes)
		for back: bool in [false, true]:
			_crosses(grab, lanes, back)
	_holds(grab)
	_sets_off(grab)
	_bots(grab)
	grab.free()
	await _in_the_game()
	print("FAILED" if failed else "All bag checks passed")
	quit(1 if failed else 0)


## How far the bag is above the rails at this moment. INF where it isn't over them.
func _clear(track: Track, place: float, lanes: int, since: float) -> float:
	var bag := BagGrab.bag_at(since).affine_inverse()
	var least := INF
	for rail in lanes + 1:
		for along in range(-8, 9):
			var side := (rail - lanes / 2.0) * (Track.LANE + Track.RAIL)
			var top := bag * (track.pose(place + along * 0.5, side) * Vector3(0, Track.RAIL_H, 0))
			if absf(top.x) < BagGrab.BAG.x / 2 and absf(top.z) < BagGrab.BAG.z / 2 and top.y < BagGrab.BAG.y:
				least = minf(least, -top.y)
	return least


func _crosses(grab: BagGrab, lanes: int, back: bool) -> void:
	print("- on its way back" if back else "- on its way off the belt")
	const START := 5.0
	var track := level.track(lanes)
	var place := BagGrab.place_on(track)
	grab.crossings = [START - 100, START] if back else [START]
	var clear := INF
	var jump := 0.0
	var hit := {}
	var first := INF
	var last := 0.0
	for tick in int((START + BagGrab.crossing_time() + 1) * 60):
		var clock := tick / 60.0
		clear = minf(clear, _clear(track, place, lanes, grab._moment(clock)))
		jump = maxf(jump, BagGrab.bag_at(grab._moment(clock)).origin.distance_to(BagGrab.bag_at(grab._moment(clock + 1.0 / 60)).origin))
		for lane in lanes:
			if grab.trips(clock, track.pose(place, Track.lane_offset(lanes, lane))):
				hit[lane] = hit.get(lane, 0) + 1
				first = minf(first, clock - START)
				last = maxf(last, clock - START)
	_check(clear > 0 and clear < 0.25, "the bag never touches the plastic (%.2f above it at least)" % clear)
	_check(hit.size() == lanes, "it's in the way in every lane, for this many ticks: %s" % hit)
	_check(first > 1.5, "but not until %.1f s after the buzzer" % first)
	var safe := BagGrab.crossing_time() - BagGrab.REACHES if back else BagGrab.CLEAR
	_check(last < safe and grab.in_the_way(START + first) and grab.in_the_way(START + last) and not grab.in_the_way(START - 1) and not grab.in_the_way(START + safe + 0.01), "the bot watches it as long as it's dangerous (until %.1f s)" % last)
	_check(jump < 0.3, "it never jumps (%.2f a tick)" % jump)
	var stays := BagGrab.bag_at(grab._moment(START + 50))
	if back:
		_check(stays.is_equal_approx(BagGrab.bag_at(0)), "it ends up on the belt, as at the start")
	else:
		_check(absf((stays * Vector3(-BagGrab.BAG.x / 2, 0, 0)).y - 0.43) < 0.05, "it ends up on the floor, on its wheels")
	grab.crossings = []
	_check(range(600).all(func(i: int) -> bool: return not grab.trips(i * 0.05, track.pose(place))), "and until the buzzer it's in nobody's way")


## Hands on the handle, feet on the floor.
func _holds(grab: BagGrab) -> void:
	print("--- the person")
	var apart := 0.0
	var when := 0.0
	var slid := 0.0
	grab.crossings = [0.0]
	for tick in int(BagGrab.crossing_time() * 30):
		var since := tick / 30.0
		grab.show_at(since, Vector3.ZERO)
		for side: String in ["L", "R"]:
			var hand := grab._skeleton.get_bone_global_pose(grab._skeleton.find_bone("hand" + side))
			if BagGrab.holding(side == "L", since) == 1.0:
				var off := absf((grab.transform * hand.origin).distance_to(BagGrab.grip_at(since, side == "L")) - BagGrab.PALM)
				if off > apart:
					apart = off
					when = since
			var foot := grab._skeleton.get_bone_global_pose(grab._skeleton.find_bone("foot" + side)).origin
			var shin := grab._skeleton.get_bone_global_pose(grab._skeleton.find_bone("shin" + side))
			slid = maxf(slid, absf(foot.distance_to(shin.origin) - (grab._rest["foot" + side] as Transform3D).origin.distance_to((grab._rest["shin" + side] as Transform3D).origin)))
	_check(apart < 0.3, "their hands keep hold of the handle (%.2f off at most, at %.1f s)" % [apart, when])
	_check(slid < 0.05, "and their legs reach the floor (%.3f off)" % slid)


func _sets_off(grab: BagGrab) -> void:
	print("--- setting off")
	var track := level.track(2)
	var laps := {}
	var times := 0
	var fine := true
	for i in 600:
		var plan := BagGrab.think_ahead(track, 3)
		times += plan.size()
		var which := plan.map(func(lap: Array) -> int: return int(lap[0] / track.length))
		fine = fine and plan.size() in [1, 2] and which[0] != which[-1] == (plan.size() == 2) and plan.all(func(lap: Array) -> bool: return lap[0] > 60)
		for lap: int in which:
			laps[lap] = true
	_check(fine and laps.size() == 3 and absf(times / 600.0 - 1.5) < 0.1, "in 3 laps it happens once or twice, %.2f times on average, in any lap" % (times / 600.0))
	_check(range(50).all(func(_i: int) -> bool: return BagGrab.think_ahead(track, 1).size() == 1 and BagGrab.think_ahead(track, 10).size() == 5), "always in a race of one lap, and 5 times in 10 laps")
	var cars: Array[Racer] = [Racer.new(track, Track.lane_offset(2, 0)), Racer.new(track, Track.lane_offset(2, 1))]
	grab.crossings = []
	for i in 1000:
		cars[1].rules.dist = i
		grab.decide(i / 20.0, [[400.0, 1], [800.0, 1]], cars)
	_check(grab.crossings.size() == 2, "a car that comes near sets it off, once in each of those laps")
	for car in cars:
		car.free()


## Every bot, sent past it at many moments.
func _bots(grab: BagGrab) -> void:
	print("--- the bots")
	var hurt := 0
	var tries := 0
	var slowest := 0.0
	var reckless := 0
	var chances := 0
	for lanes: int in [2, 4]:
		var track := level.track(lanes)
		var place := BagGrab.place_on(track)
		grab.use_track(track, lanes)
		for care: float in [0.5, 0.6, 0.65, INF]:   # the last never looks at the bag
			var pilot := Autopilot.new(track, minf(care, 0.65))
			for ahead in range(46, 67, 2):
				var lane: int = ahead / 2 % lanes
				var took := []
				var back: bool = ahead / 2 % 4 > 1
				for grabs: bool in [false, true]:
					var car := RaceCar.new(track, Track.lane_offset(lanes, lane))
					car.put_at(place - 75)
					car.speed = 17
					grab.crossings = []
					var clock := 0.0
					var off := false
					while car.dist < place + 10 and clock < 40 and not off:
						clock += 1.0 / 60
						if grabs and not grab.crossings and car.dist > place - ahead:
							grab.crossings = [-100.0, clock] if back else [clock]
						var gap := place - car.dist
						var lets_go := care < 1 and grab.in_the_way(clock) and gap > 1.2 and gap < BagGrab.SEEN_FROM
						car.step(1.0 / 60, pilot.gas(car) and not lets_go)
						off = grab.trips(clock, track.pose(car.dist, car.offset))
					took.append(clock)
				if care < 1:
					hurt += int(took[1] < took[0] - 0.05)
					tries += 1
					slowest = maxf(slowest, took[1] - took[0])
				else:
					reckless += int(took[1] < took[0] - 0.05)
					chances += 1
	_check(hurt == 0, "it never hits the bots (%d of %d)" % [hurt, tries])
	_check(slowest < 3, "and holds them up for %.1f s at most" % slowest)
	_check(reckless >= chances / 5, "but a driver who doesn't look gets hit (%d of %d)" % [reckless, chances])


## In the real game: the bag in the room moves, the buzzer sounds, and it throws a car off.
func _in_the_game() -> void:
	print("--- in the game")
	Menu.settings = "user://test_bag_grab.cfg"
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
	var bag: MeshInstance3D = game.room.get_node("Shell/GrabCase")
	_check(bag.global_position.distance_to(BagGrab.bag_at(0).origin) < 0.01 and not game.cat._voice.playing, "the bag lies on the belt, without a sound")
	game.cat.crossings = [game.race.clock - 0.5]   # the PC that joined hears of it a little late
	await _ticks(2)
	_check(game.cat._voice.playing, "the buzzer sounds, even if the news of it comes late")
	Engine.time_scale = 4   # the same ticks, only sooner
	for how: Array in [["fast", 13.0, false], ["sticky", 13.0, true], ["slow", 11.0, false]]:
		var rules: RaceCar = game.racer.rules
		rules.put_at(game.cat_place)
		game.cat.crossings = [game.race.clock]
		var crashes := rules.crashes
		var hit := 0.0
		var flew := false
		for i in 60 * 7:
			if not hit:   # always just driving past
				rules.put_at(game.cat_place)
				rules.speed = how[1]
				rules.sticky = how[2]
			await physics_frame
			flew = flew or rules.state == RaceCar.State.FLYING
			if not hit and (rules.state != RaceCar.State.DRIVING or rules.speed == 0):
				hit = game.race.clock - game.cat.crossings[0]
				if how[0] == "slow":
					_check(rules.state == RaceCar.State.DRIVING and game.racer.visible, "a car under half of top speed only stops at the bag")
				else:
					_check(rules.state == RaceCar.State.WRECKED and not game.racer.visible and get_node_count_in_group("explosions") > 0, "a %s car explodes as it hits the bag" % how[0])
		_check(hit > 1.5 and hit < BagGrab.CLEAR and not flew and rules.crashes == crashes + int(how[0] != "slow"), "%.1f s after the buzzer, without flying off" % hit)
		_check(rules.state == RaceCar.State.DRIVING and game.racer.visible, "and is on the track afterwards")
	_check(bag.global_position.distance_to(BagGrab.bag_at(INF).origin) < 0.01, "and the bag stays beside its owner")
	game.cat._voice.stop()
	game.cat.crossings = [game.race.clock - 20, game.race.clock]
	await _ticks(2)
	_check(game.cat._voice.playing, "the buzzer sounds the next time too")
	game.cat.crossings = [game.race.clock - 40, game.race.clock - 20]
	await _ticks(2)
	_check(bag.global_position.distance_to(BagGrab.bag_at(0).origin) < 0.01, "and then the bag is back on the belt")
	DirAccess.remove_absolute(Menu.settings)
	game.queue_free()
	await process_frame


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed = failed or not ok
