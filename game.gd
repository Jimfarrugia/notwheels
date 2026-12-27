extends Node3D
## One car to drive round the living room. Hold space to go, let go to coast, Escape quits.
## Dev flags after "--": --shots=<dir> saves stills of driving and crashing; --perf times a lap and a crash.

var track := LivingRoomLayout.track()
var racer := Racer.new(track, Track.lane_offset(2, 0))
var cam := Camera3D.new()
var lens := CameraAttributesPractical.new()
var hint := Label.new()
var shake := 0.0
var gas := false
var unseen := 0.0       # how long something has hidden a crashing car
var stalled := false    # rolled back down a loop with space still held
var driver: Callable    # dev flags put a robot at the wheel


func _ready() -> void:
	get_tree().physics_interpolation = true   # cars and camera move 60 times a second, whatever the frame rate
	add_child((load("res://environments/living_room.scn") as PackedScene).instantiate())
	add_child(racer)
	racer.exploded.connect(func() -> void: shake = 1.0)
	cam.attributes = lens
	cam.near = 0.05
	cam.far = 250
	add_child(cam)
	cam.make_current()
	hint.add_theme_font_size_override("font_size", 56)
	hint.add_theme_constant_override("outline_size", 14)
	hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 90)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	racer.rules.dist = 3   # past the banking of the last bend
	_chase(1000)
	cam.reset_physics_interpolation()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_shots(a.trim_prefix("--shots="))
		elif a == "--perf":
			_perf()


func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		get_tree().quit()


func _physics_process(delta: float) -> void:
	gas = driver.call() if driver else Input.is_action_pressed("ui_accept")
	var before := racer.rules.state
	racer.drive(delta, gas)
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
	_show_hint()


func _show_hint() -> void:
	var driving := racer.rules.state == RaceCar.State.DRIVING
	stalled = driving and gas and (stalled or (racer.rules.speed < 0 and racer.basis.y.y < 0.9))
	hint.text = "Let go to roll back" if stalled else "Hold SPACE to go"
	hint.visible = stalled or (driving and not gas and absf(racer.rules.speed) < 0.5)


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
	await get_tree().create_timer(1.0).timeout
	await snap.call("start")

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
	get_tree().quit()


## Wall-clock time of every frame over a lap, then over a crash at full speed.
func _perf() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	seed(1)
	var pilot := Autopilot.new(track)
	driver = func() -> bool: return pilot.gas(racer.rules)
	await get_tree().create_timer(1.0).timeout
	await _time_frames("a lap", func() -> bool: return racer.rules.dist > track.length + 10)
	for crash in 2:
		driver = func() -> bool: return true
		await _until(func() -> bool: return racer.rules.state == RaceCar.State.FLYING)
		await _time_frames("crash %d, until the car is back" % (crash + 1), func() -> bool: return racer.rules.state == RaceCar.State.DRIVING)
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
