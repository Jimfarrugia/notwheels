extends SceneTree
## Saves stills of cars with their own ghosts beside them, driving through light and dark places.
## Run: tools/offscreen.sh -s tools/ghost_shots.gd -- /absolute/existing/folder --graphics=High
##      tools/offscreen.sh --rendering-method gl_compatibility -s tools/ghost_shots.gd -- /absolute/existing/folder --graphics=Low
## With --perf it saves nothing, but times laps with and without the ghost, by turns. Use LIMIT=110.

const SPOTS := [   # level, how far along the lap, car
	["living_room", 12.0, "Blue"], ["living_room", 98.0, "Great Scoot"], ["laundry", 104.0, "Chomper"], ["attic", 60.0, "Ice Cream Van"],
]
const BEFORE := 60   # ticks it drives up to each spot

var cam := Camera3D.new()
var room: Node3D
var track: Track
var racer: Racer
var ghost: Ghost
var moments := []   # the real car's


func _initialize() -> void:
	physics_interpolation = true
	cam.near = 0.05
	cam.far = 250
	cam.attributes = CameraAttributesPractical.new()
	root.add_child(cam)
	await process_frame   # so that what follows is really in the room
	cam.make_current()
	var args := OS.get_cmdline_user_args()
	if "--perf" in args:
		await _perf()
		quit()
		return
	for spot: Array in SPOTS:
		_set_out(spot[0], spot[2])
		_drive(func() -> bool: return racer.rules.dist > spot[1])
		for view: String in ["chase", "close"]:
			for tick in range(maxi(0, moments.size() - BEFORE), moments.size()):
				await physics_frame
				_show(tick)
				_look(view)
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%s_%s.png" % [args[0], (spot[2] as String).to_snake_case(), Graphics.chosen.to_lower(), view])
	print("SHOTS done")
	quit()


func _set_out(id: String, car: String) -> void:
	var level: Level = Level.all.filter(func(each: Level) -> bool: return each.id == id)[0]
	for old: Node in [room, racer, ghost]:
		if old:
			old.free()
	room = level.room()
	root.add_child(room)
	Graphics.start(room)
	level.use_track(room, 2)
	track = level.track()
	racer = Racer.new(track, Track.lane_offset(2, 0))
	root.add_child(racer)
	racer.wear(ToyCar.PAINTS.keys().find(car))
	moments = []


## Drive there carefully from the start, without drawing anything, then bring out the ghost of it.
func _drive(done: Callable) -> void:
	var level: Level = Level.all.filter(func(each: Level) -> bool: return room.scene_file_path.ends_with("/%s.scn" % each.id))[0]
	var pilot := Autopilot.new(track)
	var run := Run.new(level, racer)
	racer.rules.put_at(Race.START)
	racer.appear()
	while not done.call() and moments.size() < 9999:
		moments.append([racer.snapshot(), racer.rules.dist])
		run.record(racer)
		racer.drive(1.0 / 60, pilot.gas(racer.rules))
	ghost = Ghost.new(run, track, Track.lane_offset(2, 1))
	root.add_child(ghost)


func _show(tick: int) -> void:
	racer.rules.dist = moments[tick][1]
	racer.show_snapshot(moments[tick][0], moments[tick - 1][0] if tick else [])
	ghost.show_at(tick / 60.0)


## As in game.gd, or from ahead on the ghost's side.
func _look(view: String) -> void:
	var s := racer.rules.dist
	var side := racer.rules.offset * 0.6
	var back := track.pose(s - 1.75, side)
	var look := track.pose(s + 1.1, side)
	cam.fov = 62
	if view == "close":
		back = track.pose(s)
		back.origin = back * Vector3(0.95, 0.15, -1.0)
		look = track.pose(s)
		cam.fov = 50
	cam.look_at_from_position(back.origin + back.basis.y * 0.62, look.origin + look.basis.y * 0.12, back.basis.y)
	var lens: CameraAttributesPractical = cam.attributes
	lens.dof_blur_far_enabled = Graphics.blurs()
	lens.dof_blur_amount = 0.055
	lens.dof_blur_far_distance = 1.9 * 1.7
	lens.dof_blur_far_transition = 1.9 * 5


## How long the graphics card and the processor are busy drawing each frame. The game stays at 60 FPS, which spares the card, so the time
## between frames says nothing. The slowest frame does: that's where it froze.
func _perf() -> void:
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	_set_out("living_room", "Great Scoot")
	_drive(func() -> bool: return racer.rules.dist > track.length)
	for turn in 5:   # the first is only to get everything ready
		ghost.car.visible = turn in [2, 4]
		var busy := Vector2.ZERO
		var slowest := 0
		var last := Time.get_ticks_usec()
		for tick in moments.size():
			await physics_frame
			_show(tick)
			_look("chase")
			await process_frame
			busy += Vector2(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()), RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()))
			slowest = maxi(slowest, Time.get_ticks_usec() - last)
			last = Time.get_ticks_usec()
		busy /= moments.size()
		print("PERF a lap %s the ghost: graphics card %.2f ms, processor %.2f ms, slowest frame %.1f ms" % ["with" if ghost.car.visible else "without", busy.x, busy.y, slowest / 1000.0])
