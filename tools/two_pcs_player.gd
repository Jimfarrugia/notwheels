extends SceneTree
## One player for tools/test_two_pcs.py: works the real menus by key press, races, and prints what it saw.

const StandIn := preload("stand_in_level.gd")
const PATIENCE := 2   # times each "limit" it stops by itself, for a busy PC. test_two_pcs.py waits that much longer too
var game: Node
var opts := {"role": "host", "laps": 1, "care": 0.9, "races": 1, "crash": 0, "pause": 0, "quit": 0, "skip": 0, "players": 2, "carry": 0, "full": 0, "limit": 38, "shots": "", "drawn": 0, "cat": 20,
	"levels": 0, "level": "",   # 1 adds the stand-in to the levels. And which to host, by its name in the menu. Without one, the first
	"random": 0,               # 1 hosts on random levels
	"fly": 0,                  # 1 holds space up to the first ridge, and flies off it so straight that the car lands back on the track
	"boost": 0, "sticky": 0, "oil": 0,   # how far along to press each ability's key, or 0 for not having earned it
	"again": 0,                # 1 goes on pressing them four times a second for the rest of the race, instead of only once more
	"change": 0,               # after the first race, this many ticks in the list of cars before choosing the other of the first two
	"leave": 0,                # 1 closes the game from that list instead
	"stay": 0,                 # how many players there are from the second race on, if not the same
	"outstay": 0,   # 1 waits for the host to leave after the first race before pressing space again
	"watch": 0}     # after the first race, 1 watches the replay while the other, 2, says it's ready
var seen := {}          # for each half second of the race: where each car was, what it was doing, and how far apart our clocks were at most
var blasts := 0
var worst_hop := 0.0    # furthest another car strayed in one tick from where its speed should take it
var landings := {}      # for each car, where it landed back on the track after flying
var slips := {}         # for each car, when it ran over oil. Once for each time it came past some
var webs := {}          # the same for the spider's web
var worst_leap := 0.0   # the same as worst_hop for its place in the room, from one that takes off until it has settled again
var frames := PackedFloat32Array()   # how long each took while racing, in ms
var overlay := ""
var said := ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var pair := arg.split("=")
		opts[pair[0]] = int(pair[1]) if pair[1].is_valid_int() else float(pair[1]) if pair[1].is_valid_float() else pair[1]
	if opts.levels:
		StandIn.add()
	game = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	create_timer(opts.limit * PATIENCE).timeout.connect(func() -> void: _tell("TIMEOUT stage %d, menu '%s'" % [game.race.stage, game.menu.title]); quit(1))
	if opts.drawn:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)   # as --perf does
	physics_frame.connect(_watch)
	process_frame.connect(_time)
	_play()


func _play() -> void:
	await create_timer(1).timeout
	await _until(func() -> bool: return game.is_physics_processing())   # Low gets ready behind a dark screen first
	await _press(KEY_DOWN)
	await _press(KEY_SPACE)                      # Multiplayer
	if opts.role == "join":
		await _press(KEY_DOWN)
	await _press(KEY_SPACE)                      # Host or Join
	if opts.role == "host":
		for i in maxi(0, Level.all.map(func(level: Level) -> String: return level.title).find(opts.level)):
			await _press(KEY_DOWN)
		if opts.random:
			await _press(KEY_UP)                 # above the first level
		var real := Menu.settings                # the line with 1 lap needs the developer options, but not in the player's own file
		Menu.settings = "user://two_pcs_player.cfg"
		Menu._save("developer", "on", true)
		await _press(KEY_SPACE)                  # the map
		await _press(KEY_UP)
		for i in Menu.LAPS.find(opts.laps):      # from a single lap
			await _press(KEY_DOWN)
		await _press(KEY_SPACE)
		DirAccess.remove_absolute(Menu.settings)
		Menu.settings = real
	if opts.shots:
		await _ticks(30)
		await _snap("looking")
	await _until(func() -> bool: return game.menu.showing_car or game.racing)
	if not game.racing:                          # or it went straight back into a race that was waiting
		if opts.role == "join":
			await _press(KEY_DOWN)               # the blue car
		await _press(KEY_SPACE)
		await _ticks(10)
		await _snap("first_there")
	var pilots := {}                             # one for each track, which changes as players join
	var crashed := [false]
	var flown := [false]
	game.driver = func() -> bool:
		var car: RaceCar = game.racer.rules
		if not pilots.has(car.track):
			pilots[car.track] = Autopilot.new(car.track, opts.care)
		var pilot: Autopilot = pilots[car.track]
		crashed[0] = crashed[0] or car.state != RaceCar.State.DRIVING
		if opts.fly and car.flew and car.state == RaceCar.State.FLYING and not flown[0]:
			flown[0] = true
			var along := car.track.pose(car.dist).basis   # not the car's own: the ridge's random swerve and spin have turned that already
			game.racer.basis = along
			game.racer.linear_velocity = -along.z * car.speed + Vector3.UP * 0.5
			game.racer.angular_velocity = Vector3.ZERO
		if opts.fly and not flown[0] and car.dist > 85:
			return true
		return (opts.crash and not crashed[0] and car.dist > 35) or (pilot.gas(car) and not game._cat_ahead(car))
	var i := 0
	var left_out := false
	while i < opts.races:
		if opts.outstay and i == 1:
			await _until(func() -> bool: return game.lobby.size() < 2)
		if game.race.stage != Race.Stage.RACING and game.race.stage != Race.Stage.COUNTDOWN:
			await _until(func() -> bool:
				var waiting: bool = game.race.stage == Race.Stage.READY or game.race.clock > 1.6
				return waiting and (game.lobby.size() == opts.stay if opts.stay and i else game.lobby.size() >= opts.players) and game.link.id in game.lobby and not game._under_way())
			await _snap("joined_%d" % i)
			if (opts.change or opts.leave) and i == 1:
				if not await _change_car():
					return
			if opts.watch and i == 1:
				await _watch_replay()
			await _press(KEY_SPACE)
		await _until(func() -> bool: return game.race.stage == Race.Stage.RACING)
		game.cat_plan = [[opts.cat, game.me]] if opts.cat else []   # early, so there's a crossing to forget for whoever quits later
		if not game.racer.rules.dist > 50:       # not straight back into a race that was waiting
			seen.clear()
			slips.clear()
			webs.clear()
		if opts.skip and (i >= opts.full or left_out):        # most of the lap
			game.racer.rules.dist += opts.skip
		if opts.pause and i == 0:
			await _until(func() -> bool: return game.racer.rules.dist > opts.pause)
			await _press(KEY_ESCAPE)
			await _ticks(60)
			await _press(KEY_ESCAPE)
		if opts.quit:
			await _until(func() -> bool: return game.racer.rules.dist > opts.quit)
			_tell("QUIT at %.0f as Player %d" % [game.racer.rules.dist, game.me + 1])
			quit()
			return
		await _until(func() -> bool: return game.race.stage in [Race.Stage.FINISHED, Race.Stage.READY])
		if game.race.stage == Race.Stage.READY:  # the others carried on without us
			left_out = true
			continue
		i += 1
		var race: Race = game.race
		var uses := Array(race.uses).map(func(use: Vector4) -> Array: return [use.x, use.y, use.z, use.w])
		uses.sort()   # each PC heard of them in its own order
		var oil := []                            # where some lies in this PC's replay, every time that changes
		for clock in game.replay.clocks:
			var spots := race.oil(clock).map(func(each: int) -> Array: return [race.uses[each].x, race.uses[each].w])
			spots.sort()
			if not oil or oil[-1] != spots:
				oil.append(spots)
		_tell("RESULT " + JSON.stringify({"me": game.me, "level": game.level.title, "long": roundi(game.track.length), "won": race.winner == game.me, "models": race.cars.map(func(c: RaceCar) -> int: return c.model),
			"places": range(race.cars.size()).map(race.place), "out": race.out.filter(func(car: int) -> bool: return not race.finished(car)),
			"times": race.crossings, "crashes": race.cars.map(func(c: RaceCar) -> int: return c.crashes), "blasts": blasts, "slips": slips, "webs": webs, "hop": worst_hop, "landings": landings, "leap": worst_leap, "seen": seen, "uses": uses, "slipped": Array(race.slips).map(func(at: float) -> float: return maxf(at, -1)), "oil": oil, "puddles": game.puddles.values().filter(func(puddle: Node3D) -> bool: return puddle.visible).size(), "cat": game.cat.crossings if game.cat else []}))
		_tell_frames("a race")
		await _until(func() -> bool: return race.stage == Race.Stage.FINISHED and race.clock > 1.6)
		await _snap("results_%d" % (i - 1))
		if opts.drawn:
			await _ticks(900)
			_tell_frames("its replay")
		if opts.shots:
			for at in 3:
				await _ticks(180)
				await _snap("replay_%d_%d" % [i - 1, at])
	await _ticks(20)
	quit()


## Look at the cars between two races. False if the game was closed there.
func _change_car() -> bool:
	await _press(KEY_RIGHT)
	await _press(KEY_SPACE)
	await _ticks(opts.change)
	if opts.leave:
		await _ticks(60)
		_tell("LEFT")
		quit()
		return false
	await _press(KEY_UP if game.menu.car else KEY_DOWN)
	await _ticks(10)
	_tell("CHOSE at stage %d of race %d, menu '%s', ready for %d" % [game.race.stage, game.race_id, game.menu.title if game.menu.visible else "", game.ready_for])
	await _press(KEY_SPACE)
	await _until(func() -> bool: return game.patience <= 0)
	await _ticks(3)
	return true


func _watch_replay() -> void:
	if opts.watch == 2:
		await _ticks(180)   # by then the other is watching
		return
	await _press(KEY_LEFT)       # round to the last in the row
	await _press(KEY_SPACE)      # Watch Replay
	await _until(func() -> bool: return "ready" in game.hud.said and "Show Results" in game.hud.said)
	await _until(func() -> bool: return game.patience <= 0)
	await _press(KEY_SPACE)
	await _ticks(60)
	_tell("BACK at stage %d, ready for %d, lit %s" % [game.race.stage, game.ready_for, root.gui_get_focus_owner().text])
	await _press(KEY_RIGHT)      # and round to Race Again


func _tell_frames(what: String) -> void:
	var total := 0.0
	for ms in frames:
		total += ms
	frames.sort()
	_tell("FRAMES of %s: average %.1f FPS, worst 1%% %.1f ms, slowest %.1f ms" % [what, frames.size() * 1000 / total, frames[int(frames.size() * 0.99)], frames[-1]])
	frames.clear()


var _last_frame := 0
func _time() -> void:
	var now := Time.get_ticks_usec()
	if game.race and game.race.stage >= Race.Stage.RACING:
		frames.append((now - _last_frame) / 1000.0)
	_last_frame = now


## Every tick, compare the cars with what they should be doing.
var _last := []
func _watch() -> void:
	if not game or not game.race:
		return
	var race: Race = game.race
	var others := range(game.racers.size()).filter(func(lane: int) -> bool: return lane != game.me)
	if game.racing and game.hud.said != said:
		said = game.hud.said
		_tell("SAYS " + said)
	var now: String = game.menu.title if game.menu.visible else "count-in" if race.hold > 0 else ""
	if now != overlay:
		overlay = now
		_tell("SCREEN %s at %.2f, my car %.2f, theirs %s" % [now if now else "clear", race.clock, game.racer.rules.dist,
			" ".join(others.map(func(lane: int) -> String: return "%.2f" % race.cars[lane].dist))])
		if now.contains("reconnecting"):
			_snap("reconnecting")
		if opts.carry and now.contains("reconnecting") and game.menu._list.get_child_count() == 2:
			create_timer(opts.carry).timeout.connect(func() -> void:
				if game.menu.title.contains("reconnecting"):
					game.menu._list.get_child(0).pressed.emit())
	if not game.racing:
		return
	_use_abilities()
	for lane in race.cars.size():
		for each: Array in [[race.slips, slips], [race.webs, webs]]:
			var last: float = each[0][lane]
			var before: Array = each[1].get_or_add(lane, [])
			if last > -INF and (not before or last > before[-1] + 3):
				before.append(last)
			elif before:
				before[-1] = last
	if seen.is_empty() and race.stage == Race.Stage.RACING and race.clock > 1:   # from the menu or from the start line
		seen[0] = [[], [], 0]
		_tell("REJOINED at %.0f as Player %d" % [game.racer.rules.dist, game.me + 1])
	var states := race.cars.map(func(car: RaceCar) -> int: return car.state)
	var dists := race.cars.map(func(car: RaceCar) -> float: return car.dist)
	if race.stage == Race.Stage.RACING and not now:
		var half := int(race.clock * 2)
		if not seen.has(half):
			var gap := 0.0
			for lane: int in others:
				var them: Dictionary = game._from(lane)
				if them and them.stage == Race.Stage.RACING and lane not in race.out:
					gap = maxf(gap, absf(race.clock - them.clock))
			seen[half] = [dists, states, gap]
			if half % 2 == 0:
				_tell("AT %.0f" % game.racer.rules.dist)
			if opts.shots and half % 5 == 1:
				_snap("race_%02d" % half)
		if _last and _last[0].size() == dists.size():
			for lane: int in others:
				if states[lane] == RaceCar.State.DRIVING and _last[1][lane] == RaceCar.State.DRIVING and lane not in race.out:
					worst_hop = maxf(worst_hop, absf(dists[lane] - _last[0][lane] - race.cars[lane].speed / 60))
	if _last and _last[0].size() == dists.size():
		for lane: int in others:
			if states[lane] == RaceCar.State.WRECKED and _last[1][lane] != RaceCar.State.WRECKED:
				blasts += get_nodes_in_group("explosions").size()
		for lane in states.size():
			var car: Racer = game.racers[lane]
			if _last[1][lane] == RaceCar.State.FLYING and states[lane] == RaceCar.State.DRIVING:
				landings[lane] = landings.get(lane, []) + [dists[lane]]
			if lane != game.me and _last[1][lane] != RaceCar.State.WRECKED and states[lane] != RaceCar.State.WRECKED and (states[lane] == RaceCar.State.FLYING or landings.has(lane)):
				worst_leap = maxf(worst_leap, car.position.distance_to(_last[2][lane]) - absf(car.rules.speed) / 60)
	_last = [dists, states, game.racers.map(func(car: Racer) -> Vector3: return car.position)]


## Press each ability's key once its place is reached, and once more a little later, which must do nothing. Or over and over, with `again`.
var _pressed := {}
func _use_abilities() -> void:
	game.abilities = Menu.ABILITIES.keys().filter(func(a: String) -> bool: return opts[["boost", "sticky", "oil"][Menu.ABILITIES.keys().find(a)]] > 0)
	if game.race.stage != Race.Stage.RACING or game.race.hold > 0 or game.menu.visible:
		return
	for i in 3:
		var at: float = opts[["boost", "sticky", "oil"][i]]
		var times: int = _pressed.get(i, 0)
		var due: bool = Engine.get_physics_frames() % 15 == i * 5 if opts.again else times < 2 and game.racer.rules.dist > at + times * 15
		if at and game.racer.rules.dist > at and due and game.racer.rules.state == RaceCar.State.DRIVING:
			_pressed[i] = times + 1
			_press([KEY_KP_1, KEY_KP_2, KEY_KP_3][i])


## Save what's on the screen, in a run that draws.
func _snap(shot: String) -> void:
	if opts.shots:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [opts.shots, shot])


func _press(key: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.physical_keycode = key
		e.pressed = down
		Input.parse_input_event(e)
		await _ticks(2)
		await process_frame   # the menu has to be drawn before the next key makes sense
		await process_frame


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _until(done: Callable) -> void:
	while not done.call():
		await physics_frame


func _tell(what: String) -> void:
	print("> ", what)
