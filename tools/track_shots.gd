extends SceneTree
## Saves stills of one of the tracks, with a car in every lane.
## Run: tools/offscreen.sh -s tools/track_shots.gd -- 4 /absolute/existing/folder     (1 to 4 lanes)

const VIEWS := {   # where the first car is, then the camera, what it looks at, and its angle. Without a camera, it chases the last car
	"whole_room": [30.0, LivingRoomLayout.WHOLE_ROOM_FROM, LivingRoomLayout.WHOLE_ROOM_AT, 62.0],
	"loop": [22.0, Vector3(-5.5, 1.6, -7.5), Vector3(0.3, 2.0, -12.8), 58.0],
	"loop_end_on": [31.0, Vector3(9.5, 2.4, -12.6), Vector3(0, 2.0, -12.7), 50.0],
	"climb": [52.0, Vector3(23.5, 4.5, -11.5), Vector3(16, 1.6, -3.0), 60.0],
	"table": [74.0, Vector3(-4.2, 5.4, 6.4), Vector3(4.5, 4.0, 2.4), 50.0],
	"left_bend": [92.0, Vector3(-15.5, 5.5, 14.5), Vector3(-9, 2.0, 8), 60.0],
	"hairpin": [184.0, Vector3(-14.5, 3.5, -4.0), Vector3(-21, 0.2, -10.0), 60.0],
	"chase_start": [3.0], "chase_loop": [21.0], "chase_climb": [52.0], "chase_table": [74.0], "chase_underpass": [133.0],
}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var lanes := int(args[0])
	var track := LivingRoomLayout.track(lanes)
	var room: Node3D = (load("res://environments/living_room.scn") as PackedScene).instantiate()
	root.add_child(room)
	await process_frame   # until the room is in the scene
	Graphics.start(room)
	LivingRoomLayout.use_track(room, lanes)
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
	for view: String in VIEWS:
		var v: Array = VIEWS[view]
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
