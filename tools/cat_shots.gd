extends SceneTree
## Saves stills of the cat: sitting, getting up, crossing the track and sitting down again.
## Run: tools/offscreen.sh -s tools/cat_shots.gd -- 2 /absolute/existing/folder     (1 to 4 lanes)
## Add --level=garage for the animal of another level than the first.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var lanes := int(args[0])
	var level := Level.all[Level.asked()]
	if not level.animal:
		print("There is no animal in the level: ", level.title)
		quit()
		return
	var track := level.track(lanes)
	var room := level.room()
	root.add_child(room)
	level.use_track(room, lanes)
	var cat: Node3D = level.animal.create()
	root.add_child(cat)
	cat.use_track(track, lanes)
	cat.crossings = [0.0]
	var car := ToyCar.create()
	root.add_child(car)
	var cam := Camera3D.new()
	cam.near = 0.05
	cam.far = 250
	root.add_child(cam)
	cam.make_current()
	var where: float = level.animal.place_on(track)
	var size: float = {Cat: 1.0, Dog: 3.0, Spider: 0.6}[level.animal]   # how much room it needs in the picture
	var walk: float = level.animal.crossing_time() - level.animal.NOTICE - level.animal.REST
	await process_frame
	var shots := []   # when, and where the camera is from the cat
	for from: Vector3 in [Vector3(5, 1.2, -1), Vector3(1.5, 1.5, -5), Vector3(-4, 3, 3.5), Vector3(-5, 0.8, -1.5)]:
		shots.append([-1.0, from])
	for t: float in [0.9, 1.3, 1.7]:
		shots.append([t, Vector3(5.5, 1.6, -0.5)])
	for i in 7:
		shots.append([level.animal.NOTICE + walk * (i + 0.5) / 7, Vector3(6, 2, 1.5)])
	shots.append([level.animal.NOTICE + walk + 0.8, Vector3(5.5, 1.6, 0.5)])
	shots.append([level.animal.crossing_time() + 1, Vector3(5.5, 1.6, 0.5)])
	for i in shots.size():
		car.transform = track.pose(where - 7 + i * 0.7, Track.lane_offset(lanes, 0))
		cat.show_at(shots[i][0], car.position)
		var middle := cat.position + Vector3(0, 1.2, 0) * size
		cam.fov = 40
		cam.look_at_from_position(middle + shots[i][1] * size, middle)
		for f in 20:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/cat_%02d.png" % [args[1], i])
	print("SHOTS done")
	quit()
