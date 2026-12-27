extends Node3D
## A 3-lap race round the living room against a robot. Hold space to go, let go to coast, Escape quits.
## Dev flags after "--": --shots=<dir> saves stills of racing and crashing; --perf times a lap and crashes.

var track := LivingRoomLayout.track()
var racer := Racer.new(track, Track.lane_offset(2, 0))   # the player at this PC
var rival := Racer.new(track, Track.lane_offset(2, 1), load("res://assets/models/toy_car/paint_blue.png"))
var race := Race.new([racer.rules, rival.rules])
var robot := Autopilot.new(track, 0.5)   # stands in for the other player until there's networking
var cam := Camera3D.new()
var lens := CameraAttributesPractical.new()
var hud := Hud.new(track)
var racers: Array[Racer] = [racer, rival]
var replay: Replay
var shake := 0.0
var gas := false
var unseen := 0.0       # how long something has hidden a crashing car
var stalled := false    # rolled back down a loop with space still held
var driver: Callable    # dev flags put a robot at the player's wheel


func _ready() -> void:
	get_tree().physics_interpolation = true   # cars and camera move 60 times a second, whatever the frame rate
	add_child((load("res://environments/living_room.scn") as PackedScene).instantiate())
	add_child(_start_line())
	racer.exploded.connect(func() -> void: shake = 1.0)
	cam.attributes = lens
	cam.near = 0.05
	cam.far = 250
	add_child(cam)
	cam.make_current()
	add_child(hud)
	for car in racers:
		add_child(car)
		car.rules.put_at(Race.START)
	_chase(1000)
	cam.reset_physics_interpolation()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_shots(a.trim_prefix("--shots="))
		elif a == "--perf":
			_perf()


## Chequered strip painted on the track, a little ahead of the waiting cars.
func _start_line() -> Decal:
	var checks := Image.create_empty(96, 24, true, Image.FORMAT_RGB8)
	for y in 24:
		for x in 96:
			checks.set_pixel(x, y, Color(0.9, 0.9, 0.88) if (x / 8 + y / 8) % 2 else Color(0.02, 0.02, 0.02))
	checks.generate_mipmaps()
	var line := Decal.new()
	line.size = Vector3(1.3, 0.4, 0.32)
	line.texture_albedo = ImageTexture.create_from_image(checks)
	line.transform = track.pose(Race.LINE + (ToyCar.LENGTH + 0.32) / 2)
	line.cull_mask = 1   # not the cars
	return line


func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		get_tree().quit()


func _physics_process(delta: float) -> void:
	var replaying := race.stage == Race.Stage.FINISHED and race.clock > 1.5   # after seeing the finish
	if Input.is_action_just_pressed("ui_accept") and (race.stage == Race.Stage.READY or replaying):
		_start_race()
	elif replaying:
		race.step(delta)
		_replay()
	else:
		_race(delta)
	_show_messages()


func _start_race() -> void:
	race.start()
	replay = Replay.new()
	Explosion.clear_all(get_tree())
	for car in racers:
		car.appear()
	_chase(1000)
	cam.reset_physics_interpolation()


func _race(delta: float) -> void:
	gas = race.can_drive(0) and (driver.call() if driver else Input.is_action_pressed("ui_accept"))
	var before := racer.rules.state
	racer.drive(delta, gas)
	rival.drive(delta, race.can_drive(1) and robot.gas(rival.rules))
	race.step(delta)
	if race.stage >= Race.Stage.RACING:
		replay.record(racers)
	if racer.rules.state != RaceCar.State.DRIVING:
		_watch_crash(delta)
	elif before == RaceCar.State.WRECKED:
		_chase(1000)
		cam.reset_physics_interpolation()
	else:
		_chase(delta)
	shake = move_toward(shake, 0, delta * 1.4)
	var t := Time.get_ticks_msec() / 1000.0
	cam.h_offset = shake * shake * 0.22 * sin(t * 71)
	cam.v_offset = shake * shake * 0.22 * sin(t * 83 + 1)


## The whole race again from up in a corner of the room, over and over until the next one.
func _replay() -> void:
	replay.play(racers)
	cam.look_at_from_position(LivingRoomLayout.WHOLE_ROOM_FROM, LivingRoomLayout.WHOLE_ROOM_AT)
	cam.reset_physics_interpolation()
	cam.h_offset = 0
	cam.v_offset = 0
	shake = 0
	lens.dof_blur_far_enabled = false


func _show_messages() -> void:
	var driving := racer.rules.state == RaceCar.State.DRIVING
	stalled = driving and gas and (stalled or (racer.rules.speed < 0 and racer.basis.y.y < 0.9))
	match race.stage:
		Race.Stage.READY:
			hud.hide_panels()
			hud.say("Press SPACE to race")
		Race.Stage.COUNTDOWN:
			hud.show_race(race, 0)
			hud.say("Hold SPACE to go", str(ceili(race.clock)))
		Race.Stage.RACING:
			hud.show_race(race, 0)
			var stopped := driving and not gas and absf(racer.rules.speed) < 0.5
			var text := ""
			if race.winner == 0:
				text = "You win!  Waiting for Blue to finish"
			elif stalled:
				text = "Let go to roll back"
			elif stopped and race.clock > 0.8:
				text = "Hold SPACE to go"
			elif race.winner == 1 and race.clock < race.total_time(1) + 3:
				text = "Blue wins!  Finish your race"
			hud.say(text, "GO!" if race.clock < 0.8 else "")
		Race.Stage.FINISHED:
			var result := "You win!" if race.winner == 0 else "Blue wins!"
			if race.clock > 1.5:
				hud.show_results(race)
				result += "  Press SPACE to race again"
			hud.say(result)


func _chase(delta: float) -> void:
	var side := racer.rules.offset * 0.6
	var back := track.pose(racer.rules.dist - 1.75, side)
	var look := track.pose(racer.rules.dist + 1.1, side)
	var t := 1.0 - exp(-14.0 * delta)
	cam.position = cam.position.lerp(back.origin + back.basis.y * 0.62, t)
	cam.basis = cam.basis.orthonormalized().slerp(Basis.looking_at(look.origin + look.basis.y * 0.12 - cam.position, back.basis.y), t)
	_focus(1.9, 0.055)


## Follow the tumbling car from a little above, moving round to wherever nothing hides it.
func _watch_crash(delta: float) -> void:
	var car := racer.global_position
	var away := ((cam.position - car) * Vector3(1, 0, 1)).normalized()
	var eye := cam.position
	var best := 0
	for rise: float in [1.6, 3.5]:
		for turn: float in [0, 35, -35, 70, -70, 105, -105, 140, -140, 180]:
			var spot := car + away.rotated(Vector3.UP, deg_to_rad(turn)) * 4.2 + Vector3.UP * rise
			# Best is a clear view of the car and of the floor below, where it's about to land. Stay put if the car is clear.
			var score := (2 if _sees(spot, car) else 0) + (1 if _sees(spot, car * Vector3(1, 0, 1)) else 0)
			if score == 2 and turn == 0:
				score = 3
			if score > best:
				best = score
				eye = spot
			if best == 3:
				break
		if best == 3:
			break
	unseen = 0.0 if _sees(cam.position, car) else unseen + delta
	if unseen > 0.04:   # gliding would take too long, so cut
		unseen = 0
		cam.position = eye
		cam.look_at(car)
		cam.reset_physics_interpolation()
	var look := car + Vector3.UP * 0.4
	cam.position = cam.position.lerp(eye, 1.0 - exp(-4.0 * delta))
	cam.basis = cam.basis.orthonormalized().slerp(Basis.looking_at(look - cam.position), 1.0 - exp(-14.0 * delta))
	_focus(cam.position.distance_to(look), 0.055)


func _sees(eye: Vector3, car: Vector3) -> bool:
	for height: float in [0.15, 0.5]:
		var ray := PhysicsRayQueryParameters3D.create(car + Vector3.UP * height, eye, Racer.ROOM | Racer.TRACK)
		if get_world_3d().direct_space_state.intersect_ray(ray):
			return false
	return true


func _focus(distance: float, blur: float) -> void:
	cam.fov = 62
	lens.dof_blur_amount = blur
	lens.dof_blur_far_enabled = true
	lens.dof_blur_far_distance = distance * 1.7
	lens.dof_blur_far_transition = distance * 5


func _until(done: Callable) -> void:
	while not done.call():
		await get_tree().physics_frame


func _shots(dir: String) -> void:
	seed(1)
	var snap := func(shot: String) -> void:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, shot])
	var crash := func(shot: String) -> void:
		await _until(func() -> bool: return racer.rules.state == RaceCar.State.FLYING)
		await get_tree().create_timer(0.2).timeout
		await snap.call(shot + "_1_flying")
		await racer.exploded
		var waited := 0.0
		for at: float in [0.05, 0.12, 0.3, 0.8, 1.8]:
			await get_tree().create_timer(at - waited).timeout
			waited = at
			await snap.call("%s_2_blast_%03d" % [shot, at * 100])
		await _until(func() -> bool: return racer.rules.state == RaceCar.State.DRIVING)
		await get_tree().create_timer(0.3).timeout
		await snap.call(shot + "_3_back")
	var pilot := Autopilot.new(track)
	await get_tree().create_timer(0.7).timeout
	await snap.call("ready")
	_start_race()
	await get_tree().create_timer(1.2).timeout
	await snap.call("countdown")
	race.clock = 0

	# Stall in the loop, then run out of speed at the top of it
	driver = func() -> bool: return true
	racer.rules.dist = 17.5
	racer.rules.speed = 5
	await get_tree().create_timer(1.5).timeout
	await snap.call("stall")
	racer.rules.dist = 17.5
	racer.rules.speed = 14
	await crash.call("loop")
	# Drive on to the table, then never let go
	driver = func() -> bool: return pilot.gas(racer.rules)
	await _until(func() -> bool: return racer.rules.dist > 74)
	await snap.call("driving")
	driver = func() -> bool: return true
	await _until(func() -> bool: return racer.rules.tip > 0.5)
	await snap.call("tipping")
	await crash.call("bend")
	driver = func() -> bool: return pilot.gas(racer.rules)
	await _to_replay()
	for second: int in [3, 6, 9]:
		await get_tree().create_timer(3).timeout
		await snap.call("replay_%d" % second)
	get_tree().quit()


## Hurry through the rest of the race.
func _to_replay() -> void:
	Engine.time_scale = 8
	await _until(func() -> bool: return race.stage == Race.Stage.FINISHED)
	Engine.time_scale = 1
	await _until(func() -> bool: return race.clock > 1.6)


## Wall-clock time of every frame over a lap, then over a crash at full speed.
func _perf() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	seed(1)
	var pilot := Autopilot.new(track)
	driver = func() -> bool: return pilot.gas(racer.rules)
	await get_tree().create_timer(1.0).timeout
	_start_race()
	race.clock = 0
	await _time_frames("a lap", func() -> bool: return racer.rules.dist > track.length + 10)
	robot.limit.fill(RaceCar.TOP_SPEED)   # the rival crashes too
	var first := replay.frames.size()
	for crash in 2:
		driver = func() -> bool: return true
		await _until(func() -> bool: return racer.rules.state == RaceCar.State.FLYING)
		await _time_frames("crash %d, until the car is back" % (crash + 1), func() -> bool: return racer.rules.state == RaceCar.State.DRIVING)
	robot = pilot
	driver = func() -> bool: return pilot.gas(racer.rules)
	await _to_replay()
	replay.at = first
	await _time_frames("the replay, both crashes", func() -> bool: return replay.at > first + 600)
	get_tree().quit()


func _time_frames(what: String, done: Callable) -> void:
	var ms := PackedFloat32Array()
	var last := Time.get_ticks_usec()
	while not done.call():
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		ms.append((now - last) / 1000.0)
		last = now
	var total := 0.0
	for m in ms:
		total += m
	ms.sort()
	print("PERF %s: average %.1f FPS, worst 1%% %.1f ms, slowest %.1f ms" % [what, ms.size() * 1000 / total, ms[int(ms.size() * 0.99)], ms[-1]])
