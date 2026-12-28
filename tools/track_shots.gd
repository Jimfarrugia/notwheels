extends SceneTree
## Saves stills of one of the tracks, with a car in every lane.
## Run: tools/offscreen.sh -s tools/track_shots.gd -- 4 /absolute/existing/folder     (1 to 4 lanes)
## Add --level=garage for another level than the first. Its layout says where to look from, in STILLS.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var lanes := int(args[0])
	var level := Level.all[Level.asked()]
	var track := level.track(lanes)
	var room := level.room()
	root.add_child(room)
	await process_frame   # until the room is in the scene
	Graphics.start(room)
	level.use_track(room, lanes)
	var cars: Array[ToyCar] = []
	for lane in lanes:
		cars.append(ToyCar.create())
		cars[lane].wear(lane % ToyCar.PAINTS.size())
		root.add_child(cars[lane])
	var cam := Camera3D.new()
	cam.near = 0.05
	cam.far = 250
	root.add_child(cam)
	cam.make_current()
	for view: String in level.layout.STILLS:
		var v: Array = level.layout.STILLS[view]
		for lane in lanes:
			cars[lane].transform = track.pose(v[0] - lane * 0.35, Track.lane_offset(lanes, lane))
		if v.size() > 1:
			cam.fov = v[3]
			cam.look_at_from_position(v[1], v[2])
		else:   # as in game.gd
			var side := Track.lane_offset(lanes, lanes - 1) * 0.6
			var back := track.pose(v[0] - (lanes - 1) * 0.35 - 1.75, side)
			var look := track.pose(v[0] - (lanes - 1) * 0.35 + 1.1, side)
			cam.fov = 62
			cam.look_at_from_position(back.origin + back.basis.y * 0.62, look.origin + look.basis.y * 0.12, back.basis.y)
		for f in 40:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%d_%s.png" % [args[1], lanes, view])
	print("SHOTS done")
	quit()
