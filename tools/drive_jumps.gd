extends "build_living_room.gd"
## Play the game with one more map, Jump Test: the track of tools/jump_level.gd in a bare hall, put together as it starts.
## Run: godot --path . -s tools/drive_jumps.gd       Then choose Jump Test, in Race or Free Ride. Close every other copy first.
## It works on a copy of this PC's settings, so nothing done or won here counts in the real game.

const JumpLevel := preload("jump_level.gd")


class Hall extends Level:
	var built := PackedScene.new()

	func room() -> Node3D:
		return built.instantiate()


func _initialize() -> void:
	var hall := Hall.new("jumps", "Jump Test", JumpLevel)
	level = hall
	room.name = "Jumps"
	_materials()
	var floor := PlaneMesh.new()
	floor.size = Vector2(150, 90)
	mats.floor.uv1_triplanar = true   # a plain square of it would be stretched over the whole hall
	mats.floor.uv1_scale = Vector3.ONE * 0.12
	_mesh(floor, Transform3D.IDENTITY, room, "Floor", true, mats.floor)
	for lanes in [1, 2]:   # it isn't for more players
		_track(lanes)
		_supports(lanes)
	_lights()
	_collisions()
	_own(room)
	hall.built.pack(room)
	room.free()
	Level.all.append(level)

	var own := "user://jumps_settings.cfg"
	if FileAccess.file_exists(Menu.settings):
		DirAccess.copy_absolute(Menu.settings, own)
	Menu.settings = own
	var game: Node = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	while not game.is_physics_processing():   # Low gets the first level ready first
		await process_frame
	game.menu.level = Level.all.size() - 1


func _lights() -> void:
	super()
	var env: Environment = room.get_node("Environment").environment
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR   # nothing is baked here, so light the shade evenly
	env.ambient_light_color = Color(1.0, 0.96, 0.90)
	env.ambient_light_energy = 0.65
	var probe: ReflectionProbe = room.get_node("RoomReflection")
	probe.size = Vector3(150, 60, 90)
	probe.interior = false
	probe.ambient_mode = ReflectionProbe.AMBIENT_ENVIRONMENT
