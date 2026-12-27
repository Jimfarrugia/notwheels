extends Node3D
## Look test: two cars lap the living room by themselves. Space changes view, Escape quits.
## Dev flags after "--": --shots=<dir> saves one still per view; --perf times a lap (about 15 seconds).

const GRIP := 62.0
const VIEWS := ["Chase", "Trackside", "Loop", "Table top", "Whole room"]
var track := LivingRoomLayout.track()
var cars: Array[ToyCar] = []
var dist := [0.0, -1.6]
var speed := [0.0, 0.0]
var limit := PackedFloat32Array()
var view := 0
var cam := Camera3D.new()
var lens := CameraAttributesPractical.new()
var label := Label.new()
var frozen := false


func _ready() -> void:
	add_child((load("res://environments/living_room.scn") as PackedScene).instantiate())
	for i in 2:
		cars.append(ToyCar.create(load("res://assets/models/toy_car/paint_blue.png") if i == 1 else null))
		add_child(cars[i])
	cam.attributes = lens
	cam.near = 0.05
	cam.far = 250
	add_child(cam)
	cam.make_current()
	label.position = Vector2(28, 20)
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	add_child(label)
	_plan_speed()
	_place()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_shots(a.trim_prefix("--shots="))
		elif a == "--perf":
			_perf()


## Fastest safe speed at each sample: limited by bends, with room to slow down beforehand.
func _plan_speed() -> void:
	var n := track.pos.size()
	limit.resize(n)
	for i in n:
		var bend := track.fwd[i].angle_to(track.fwd[(i + 5) % n]) / (5 * Track.STEP)
		var flat := absf(track.up[i].dot(Vector3.UP))
		limit[i] = 24.0 if flat < 0.9 or bend < 0.01 else minf(24.0, sqrt(GRIP / bend))
	for pass_n in 2:
		for i in range(n - 1, -1, -1):
			limit[i] = minf(limit[i], sqrt(limit[(i + 1) % n] ** 2 + 2 * 26.0 * Track.STEP))


func _process(delta: float) -> void:
	if not frozen:
		for i in 2:
			var ahead := int(fposmod(dist[i], track.length) / track.length * limit.size()) % limit.size()
			var goal := limit[ahead] * (1.0 - 0.025 * i)
			speed[i] = move_toward(speed[i], goal, (22.0 if goal > speed[i] else 40.0) * delta)
			dist[i] += speed[i] * delta
		_place()
		_aim(delta)
	label.text = "%d FPS    %s    [Space] change view    [Esc] quit" % [Engine.get_frames_per_second(), VIEWS[view]]


func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		get_tree().quit()
	elif e.is_action_pressed("ui_accept"):
		view = (view + 1) % VIEWS.size()
		_aim(1.0)


func _place() -> void:
	for i in 2:
		cars[i].transform = track.pose(dist[i], Track.lane_offset(2, i))


func _aim(delta: float) -> void:
	var car := cars[0].global_transform
	match view:
		0:
			var back := track.pose(dist[0] - 1.75, Track.lane_offset(2, 0) * 0.6)
			var eye := back.origin + back.basis.y * 0.62
			var look := track.pose(dist[0] + 1.1, Track.lane_offset(2, 0) * 0.6)
			var t := 1.0 - exp(-14.0 * delta)
			cam.position = cam.position.lerp(eye, t)
			var want := Basis.looking_at(look.origin + look.basis.y * 0.12 - cam.position, back.basis.y)
			cam.basis = cam.basis.orthonormalized().slerp(want, t)
			_lens(62, 1.9, 0.0, 0.055)
		1:
			_stand(Vector3(-6.2, 0.95, -10.9), car.origin + Vector3.UP * 0.1, 38, 0.10)
		2:
			_stand(Vector3(-4.6, 1.1, -9.0), Vector3(0.3, 2.3, -12.5), 58, 0.05)
		3:
			_stand(Vector3(-4.2, 5.1, 5.4), Vector3(4.5, 4.0, 2.6), 46, 0.06)
		4:
			_stand(Vector3(22, 12.5, 13.5), Vector3(-5, 1.0, -4.0), 62, 0.0)


func _stand(at: Vector3, target: Vector3, fov: float, blur: float) -> void:
	cam.look_at_from_position(at, target)
	_lens(fov, at.distance_to(target), 0.3, blur)


func _lens(fov: float, focus: float, near_share: float, blur: float) -> void:
	cam.fov = fov
	lens.dof_blur_amount = blur
	lens.dof_blur_far_enabled = blur > 0
	lens.dof_blur_far_distance = focus * 1.7
	lens.dof_blur_far_transition = focus * 5
	lens.dof_blur_near_enabled = blur > 0 and near_share > 0
	lens.dof_blur_near_distance = focus * 0.55
	lens.dof_blur_near_transition = focus * near_share


func _shots(dir: String) -> void:
	frozen = true
	label.hide()
	var where := [[13.0, 13.9], [14.4, 13.2], [22.0, 17.0], [74.0, 72.5], [30.0, 28.0]]
	for v in VIEWS.size():
		view = v
		dist = [where[v][0], where[v][1]]
		_place()
		_aim(100.0)
		for f in 45:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%d_%s.png" % [dir, v, VIEWS[v].to_snake_case().replace(" ", "_")])
	print("SHOTS done, video memory MB ", Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6, ", triangles ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()


func _perf() -> void:
	# Wall-clock time over a whole lap: the engine's own GPU timer and single spots both looked far too good.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await get_tree().create_timer(2.0).timeout
	var from: float = dist[0]
	var ms := PackedFloat32Array()
	var last := Time.get_ticks_usec()
	var began := last
	while dist[0] < from + track.length:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		ms.append((now - last) / 1000.0)
		last = now
	ms.sort()
	print("PERF lap at %d FPS cap: average %.1f FPS, worst 1%% %.1f ms, slowest %.1f ms" % [Engine.max_fps, ms.size() * 1e6 / (last - began), ms[int(ms.size() * 0.99)], ms[-1]])
	Engine.max_fps = 0
	frozen = true
	view = 0
	var spots := PackedStringArray()
	for i in 14:
		dist = [track.length * i / 14, track.length * i / 14 + 0.9]
		_place()
		_aim(100.0)
		for f in 5:
			await get_tree().process_frame
		var start := Time.get_ticks_usec()
		for f in 14:
			await get_tree().process_frame
		spots.append("%.1f" % ((Time.get_ticks_usec() - start) / 14000.0))
	print("PERF uncapped ms at 14 spots round the lap: ", " ".join(spots))
	get_tree().quit()
