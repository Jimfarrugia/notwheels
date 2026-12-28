extends SceneTree
## Saves stills of one of the cars: standing on the sunny floor from all round, then from the chase camera and beside the track at speed, then blowing up.
## Run: tools/offscreen.sh -s tools/car_shots.gd -- 2 /absolute/existing/folder     (its place in ToyCar.PAINTS, from 0)
## Add --level=garage for another level than the first. The spots along the lap were chosen for the living room.

const STANDING := {   # where the camera is and its angle, from the car's middle: right, up and back
	"front": [Vector3(0.75, 0.5, -1.15), 32.0], "side": [Vector3(1.4, 0.25, 0), 34.0], "rear": [Vector3(0.75, 0.6, 1.1), 32.0],
	"back": [Vector3(0, 0.4, 1.4), 22.0],
}
const SUNNY := Vector3(1.6, 0, 0.6)   # on the floor, from 12 along the lap: right, up and back
var cam := Camera3D.new()
var folder := ""


func _initialize() -> void:
	physics_interpolation = true
	var args := OS.get_cmdline_user_args()
	folder = "%s/%s_" % [args[1], (ToyCar.PAINTS.keys()[int(args[0])] as String).to_snake_case()]
	var level := Level.all[Level.asked()]
	var track := level.track()
	var room := level.room()
	root.add_child(room)
	level.use_track(room, 2)
	var racer := Racer.new(track, Track.lane_offset(2, 0))
	root.add_child(racer)
	racer.wear(int(args[0]))
	cam.near = 0.05
	cam.far = 250
	root.add_child(cam)
	cam.make_current()

	racer.transform = Transform3D(track.pose(12).basis, track.pose(12) * SUNNY * Vector3(1, 0, 1))
	racer.reset_physics_interpolation()
	for view: String in STANDING:
		var at := racer.transform
		cam.fov = STANDING[view][1]
		cam.look_at_from_position(at * STANDING[view][0], at * Vector3(0, racer.car.height * 0.42, 0), at.basis.y)
		cam.reset_physics_interpolation()
		await _still(view)

	# As in game.gd, held at top speed on the way to each spot
	var side := racer.rules.offset * 0.6
	for spot: float in [74.0, 98.0]:
		racer.rules.put_at(spot - 9)
		racer.appear()
		while racer.rules.dist < spot:
			await physics_frame
			racer.rules.speed = RaceCar.TOP_SPEED * 0.97
			racer.rules.tip = 0
			racer.drive(1.0 / 60, true)
			var back := track.pose(racer.rules.dist - 1.75, side)
			var look := track.pose(racer.rules.dist + 1.1, side)
			cam.fov = 62
			cam.look_at_from_position(back.origin + back.basis.y * 0.62, look.origin + look.basis.y * 0.12, back.basis.y)
		await _still("chase_%d" % spot, 1)
	racer.rules.put_at(62)
	racer.appear()
	while racer.rules.dist < 74:
		await physics_frame
		racer.rules.speed = RaceCar.TOP_SPEED * 0.97
		racer.rules.tip = 0
		racer.drive(1.0 / 60, true)
		var at := racer.transform
		cam.fov = 45
		cam.look_at_from_position(at * Vector3(1.4, 0.45, 1.5), at * Vector3(0, 0.1, 0.35), at.basis.y)
	await _still("beside", 1)
	racer.rules.put_at(12)
	racer.appear()
	cam.look_at_from_position(racer.position + Vector3(-2, 1.8, 3), racer.position + Vector3.UP * 0.6)
	for tick in 3:
		await physics_frame
		racer.drive(1.0 / 60, false)
	racer._explode()
	for at: int in [2, 5]:
		await create_timer(0.3).timeout
		await _still("blast_%d" % at, 1)
	print("SHOTS done")
	quit()


func _still(view: String, settle := 30) -> void:
	for f in settle:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder + view + ".png")
