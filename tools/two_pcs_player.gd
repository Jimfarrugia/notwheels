extends SceneTree
## One player for tools/test_two_pcs.py: works the real menus by key press, races, and prints what it saw.

var game: Node
var opts := {"role": "host", "laps": 1, "care": 0.9, "races": 1, "crash": 0, "pause": 0, "quit": 0, "skip": 0, "cat": 20}
var seen := {}          # for each half second of the race: where I was, where I saw the other car, and how far apart our clocks were
var blasts := 0
var worst_hop := 0.0    # furthest the other car strayed in one tick from where its speed should take it
var frames := PackedFloat32Array()   # how long each took while racing, in ms
var overlay := ""
var said := ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var pair := arg.split("=")
		opts[pair[0]] = int(pair[1]) if pair[1].is_valid_int() else float(pair[1]) if pair[1].is_valid_float() else pair[1]
	game = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	create_timer(38).timeout.connect(func() -> void: _tell("TIMEOUT stage %d, menu '%s'" % [game.race.stage, game.menu.title]); quit(1))
	physics_frame.connect(_watch)
	process_frame.connect(_time)
	_play()


func _play() -> void:
	await create_timer(1).timeout
	await _press(KEY_DOWN)
	await _press(KEY_SPACE)                      # Multiplayer
	if opts.role == "join":
		await _press(KEY_DOWN)
	await _press(KEY_SPACE)                      # Host or Join
	if opts.role == "host":
		await _press(KEY_SPACE)                  # the only map
		await _press(KEY_UP)
		if opts.laps == 3:
			await _press(KEY_DOWN)
		await _press(KEY_SPACE)
	await _until(func() -> bool: return game.menu.showing_car or game.racing)
	if not game.racing:                          # or it went straight back into a race that was waiting
		if opts.role == "join":
			await _press(KEY_DOWN)               # the blue car
		await _press(KEY_SPACE)
		await _until(func() -> bool: return game.link.here())
	var pilot := Autopilot.new(game.track, opts.care)
	var crashed := [false]
	game.driver = func() -> bool:
		var car: RaceCar = game.racer.rules
		crashed[0] = crashed[0] or car.state != RaceCar.State.DRIVING
		return (opts.crash and not crashed[0] and car.dist > 35) or (pilot.gas(car) and not game._cat_ahead(car))
	for i: int in opts.races:
		if game.race.stage != Race.Stage.RACING and game.race.stage != Race.Stage.COUNTDOWN:
			await _until(func() -> bool: return game.race.stage == Race.Stage.READY or game.race.clock > 1.6)
			await _press(KEY_SPACE)
		await _until(func() -> bool: return game.race.stage == Race.Stage.RACING)
		game.cat_plan = [[opts.cat, 0]] if opts.cat else []   # early, so there's a crossing to forget for whoever quits later
		if opts.skip:                            # most of the lap
			game.racer.rules.dist += opts.skip
		if opts.pause and i == 0:
			await _until(func() -> bool: return game.racer.rules.dist > opts.pause)
			await _press(KEY_ESCAPE)
			await _ticks(60)
			await _press(KEY_ESCAPE)
		if opts.quit:
			await _until(func() -> bool: return game.racer.rules.dist > opts.quit)
			_tell("QUIT at %.0f" % game.racer.rules.dist)
			quit()
			return
		await _until(func() -> bool: return game.race.stage == Race.Stage.FINISHED)
		var race: Race = game.race
		_tell("RESULT " + JSON.stringify({"me": game.me, "won": race.winner == game.me, "models": race.cars.map(func(c: RaceCar) -> int: return c.model),
			"times": race.crossings, "blasts": blasts, "hop": worst_hop, "seen": seen,
			"cat": game.cat.crossings if game.cat else []}))
		var total := 0.0
		for ms in frames:
			total += ms
		frames.sort()
		_tell("FRAMES average %.1f FPS, worst 1%% %.1f ms, slowest %.1f ms" % [frames.size() * 1000 / total, frames[int(frames.size() * 0.99)], frames[-1]])
		await _until(func() -> bool: return race.stage == Race.Stage.FINISHED and race.clock > 1.6)
	await _ticks(20)
	quit()


var _last_frame := 0
func _time() -> void:
	var now := Time.get_ticks_usec()
	if game.race and game.race.stage == Race.Stage.RACING:
		frames.append((now - _last_frame) / 1000.0)
	_last_frame = now


## Every tick, compare the two cars with what they should be doing.
var _last_dist := 0.0
var _last_state := 0
func _watch() -> void:
	if not game or not game.race:
		return
	var race: Race = game.race
	var them: RaceCar = game.rival.rules
	if game.racing and game.hud.said != said:
		said = game.hud.said
		_tell("SAYS " + said)
	var now: String = game.menu.title if game.menu.visible else "count-in" if race.hold > 0 else ""
	if now != overlay:
		overlay = now
		_tell("SCREEN %s at %.2f, my car %.2f, theirs %.2f" % [now if now else "clear", race.clock, game.racer.rules.dist, them.dist])
	if not game.racing:
		return
	if seen.is_empty() and race.stage == Race.Stage.RACING and race.clock > 1:   # from the menu or from the start line
		seen[0] = [0, 0, -1, -1, 0]
		_tell("REJOINED at %.0f" % game.racer.rules.dist)
	if race.stage == Race.Stage.RACING and not now:
		var half := int(race.clock * 2)
		if not seen.has(half):
			seen[half] = [game.racer.rules.dist, them.dist, game.racer.rules.state, them.state, race.clock - game.link.theirs.clock]
			if half % 2 == 0:
				_tell("AT %.0f" % game.racer.rules.dist)
		if them.state == RaceCar.State.DRIVING and _last_state == RaceCar.State.DRIVING:
			worst_hop = maxf(worst_hop, absf(them.dist - _last_dist - them.speed / 60))
	if them.state == RaceCar.State.WRECKED and _last_state != RaceCar.State.WRECKED:
		blasts += get_nodes_in_group("explosions").size()
	_last_dist = them.dist
	_last_state = them.state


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
