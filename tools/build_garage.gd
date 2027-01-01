extends "build_living_room.gd"
## Assembles environments/garage.scn from the garage's shell, tools and track, the way the living room is built.
## Run: godot --headless --path . -s tools/build_garage.gd      Takes "-- --bake=4" too, for tools/bake.sh


func _init() -> void:
	level = Level.all.filter(func(l: Level) -> bool: return l.layout == GarageLayout)[0]


func _materials() -> void:
	super()
	mats.floor = _pbr("garage_floor", 0.53, 0.9, Color(1.1, 1.14, 1.22))
	mats.drive = _pbr("garage_floor", 0.3, 1.0, Color(1.25, 1.3, 1.4), 0.6)
	mats.wall = _pbr("concrete_block_wall", 0.5, 1.0, Color(0.74, 0.74, 0.72), 0.5)
	mats.wall.albedo_texture = null   # painted: only the shape of the blocks shows
	mats.wall.ao_light_affect = 0.6
	mats.ceiling = _flat(Color(0.72, 0.71, 0.68), 0.95)
	mats.trim = _flat(Color(0.75, 0.74, 0.70), 0.5)
	mats.lawn = _flat(Color(0.10, 0.17, 0.045), 1.0)
	mats.steel = _flat(Color(0.55, 0.56, 0.58), 0.4, 0.9)
	mats.door = _pbr("wooden_garage_door", 0.5, 1.0, Color(1.5, 1.4, 1.3))
	mats.plywood = _pbr("plywood", 0.9, 1.0, Color(1.35, 1.3, 1.2))
	mats.timber = _pbr("plywood", 0.7, 1.0, Color(1.45, 1.35, 1.2))
	mats.card = _model_look("cardboard_box_01")
	mats.card.cull_mode = BaseMaterial3D.CULL_DISABLED
	mats.pegboard = _flat(Color(0.62, 0.47, 0.32), 0.6)
	mats.pegboard.albedo_texture = _holes()
	mats.pegboard.uv1_scale = Vector3.ONE * 40   # a hole every 2.5 cm
	mats.pegboard.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


## The material of a downloaded model.
func _model_look(model: String) -> StandardMaterial3D:
	return _flatten("res://assets/models/%s/%s.gltf" % [model, model])[0][1].surface_get_material(0).duplicate()


func _holes() -> ImageTexture:
	var one := Image.create_empty(32, 32, false, Image.FORMAT_RGB8)
	for y in 32:
		for x in 32:
			one.set_pixel(x, y, Color.WHITE.lerp(Color(0.04, 0.03, 0.02), 1 - smoothstep(3.5, 5.0, Vector2(x - 15.5, y - 15.5).length())))
	one.generate_mipmaps()
	return ImageTexture.create_from_image(one)


func _shell(model := "res://assets/garage/garage.glb") -> void:
	super(model)


func _furniture() -> void:
	# What the track goes round
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 5:
		_tyre(Vector3(GarageLayout.TYRES.x + rng.randf_range(-0.2, 0.2), 1.8 * i, GarageLayout.TYRES.y + rng.randf_range(-0.2, 0.2)), 70.0 * i, 1.1)
	_put("barrel_03", Vector3(GarageLayout.DRUM.x, 0, GarageLayout.DRUM.y), 200, 0.96)   # four lanes only just fit round it

	# On the floor
	_put("metal_tool_chest", Vector3(-10, 0, 1), 25)
	_tyre(Vector3(5.5, 0, -7), 0)
	_tyre(Vector3(12, 0, -5), 40)
	_tyre(Vector3(8.4, 1.65, -6.2), 80)
	_put("cement_bag", Vector3(18.8, 0, 0.5), 70)
	_put("cement_bag", Vector3(18.5, 1.7, 0.7), 82)
	_put("metal_jerrycan_green", Vector3(4, 0, 1), -30, 1.0, false)
	_put("cardboard_box_01", Vector3(-20, 0, 5.5), 12, 1.3)
	_put("hand_truck", Vector3(29, 0, 24), 225, 0.9, false)
	_put("plastic_broom", Vector3(-27.6, 0, 23.3), 90, 1.0, false)

	_drop(0, [   # round the chest
			["cross_pein_hammer", -5.6, 4.0, Vector3(-90, 40, 0)], ["adjustable_wrench", -4.2, 1.6, Vector3(-90, 160, 0)], ["pliers", -7.4, 5.6, Vector3(-90, 200, 0)],
			["screwdrivers_02", -3.4, 4.6, Vector3(0, 75, 0), ["_a"]], ["combination_wrench", -9.2, 5.8, Vector3(0, 110, 0)], ["ratchet_wrench", -11.6, 6.2, Vector3(-90, 60, 0)],
			["measuring_tape_01", -6.8, 2.4, Vector3(0, 30, 0)], ["combination_wrench", 7.6, -1.8, Vector3(0, 20, 0)], ["adjustable_wrench", 9.0, -0.6, Vector3(-90, 80, 0)]])

	# Along the walls
	var shelves := _put("steel_frame_shelves_01", Vector3(-31.6, 0, 1), 90)
	shelves.scale.z *= 0.52   # shallow enough to leave room for the track
	var ladder := _put("ladder_sectioned_01", Vector3(31.7, 0, -5), -90, 1.0, false)
	ladder.rotate_z(deg_to_rad(-1.5))
	for x: float in [-13, 13]:
		_put("mounted_fluorescent_lights", Vector3(x, 26, -11), 0, 1.6, false, ["_b", "_d"])

	for thing: Array in [   # on the shelves: what, which board from the bottom, how far along, turned and scaled
			["metal_jerrycan_green", 0, -3.6, 85, 0.9], ["cement_bag", 0, 1.8, 0, 0.62], ["oil_tin", 1, -4.2, 10, 1.3], ["can_rusted", 1, -2.4, 40, 1.3],
			["cleaner_tin_01", 1, -0.9, 200, 1.3], ["cardboard_box_01", 1, 2.6, 4, 0.75], ["metal_toolbox", 2, -2.2, 90, 1.0], ["spray_paint_bottles", 2, 1.6, 95, 1.1],
			["can_rusted", 2, 3.6, 120, 1.3], ["cardboard_box_01", 3, -2.8, 184, 0.7], ["oil_tin", 3, 1.0, 5, 1.2], ["oil_tin", 3, 3.0, -8, 1.2], ["cardboard_box_01", 4, 1.0, 88, 0.8]]:
		_rest(thing[0], Vector3(-31.6, [1.34, 6.4, 11.46, 16.52, 21.4][thing[1]], 1 + thing[2]), Vector3(0, thing[3], 0), thing[4])

	_bench()
	_pegboard()


func _tyre(at: Vector3, yaw: float, size := 1.0) -> void:
	var tyre := _put("old_tyre", at, 0, size)
	tyre.basis = Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, PI / 2) * size
	tyre.position.y += 0.825 * size


## Turned any way, in degrees, and set down with its lowest point at that height.
func _rest(model: String, at: Vector3, turn := Vector3.ZERO, size := 1.0, only := []) -> Node3D:
	var thing := _put(model, at, 0, size, false, only)
	thing.basis = Basis.from_euler(turn * PI / 180) * size
	thing.position.y += at.y - _bounds(thing).position.y
	return thing


## Tools left lying: the model, where (x and z), how it's turned, and which part of it if not all.
func _drop(height: float, tools: Array) -> void:
	for tool: Array in tools:
		_rest(tool[0], Vector3(tool[1], height, tool[2]), tool[3], 1.0, tool[4] if tool.size() > 4 else [])


func _bounds(thing: Node3D) -> AABB:
	var parts := thing.get_children().map(func(part: MeshInstance3D) -> AABB: return thing.transform * part.transform * part.mesh.get_aabb())
	return parts.reduce(func(all: AABB, part: AABB) -> AABB: return all.merge(part))


func _bench() -> void:
	const TOP := GarageLayout.BENCH_Y
	# On the shelf underneath
	const LOW := 2.55
	_rest("metal_jerrycan_green", Vector3(-12.3, LOW, -22.3), Vector3(0, 65, 0))
	_rest("oil_tin", Vector3(-9.6, LOW, -21.4), Vector3(0, 100, 0), 1.3)
	_rest("cardboard_box_01", Vector3(-2, LOW, -22.6), Vector3(0, 82, 0), 1.1)
	_rest("can_rusted", Vector3(1.9, LOW, -21), Vector3(0, 200, 0), 1.2)
	_rest("cleaner_tin_01", Vector3(3.3, LOW, -21.6), Vector3(0, 250, 0), 1.3)
	_rest("metal_toolbox", Vector3(8.6, LOW, -21.8), Vector3(0, 10, 0), 1.1)
	_rest("spray_paint_bottles", Vector3(12.6, LOW, -21), Vector3(0, 40, 0), 1.1)

	_rest("handsaw_wood", Vector3(2.4, TOP + 2.25, -19.3), Vector3(0, 180, 90))
	_rest("metal_toolbox", Vector3(-12.9, TOP, -24.5), Vector3(0, 0, 0), 0.9)
	var press := _rest("old_drill_press", Vector3(-1.7, TOP, -24.6), Vector3(0, 90, 0), 0.85)
	press.get_node("old_drill_press_cable").free()   # it would hang through the wall
	_rest("bench_vice_01", Vector3(7.4, TOP, -18.6))
	_rest("hand_plane_no4", Vector3(10.4, TOP + 0.45, -24.7), Vector3(0, 190, 0))
	_rest("cardboard_box_01", Vector3(13.4, TOP, -24.4), Vector3(0, 84, 0), 0.55)
	_rest("oil_tin", Vector3(-4.6, TOP, -24.9), Vector3(0, 80, 0))
	_rest("spray_paint_bottles", Vector3(-3.6, TOP, -19.8), Vector3(0, 20, 0))
	_rest("can_rusted", Vector3(-1.3, TOP, -19.58), Vector3(0, 130, 0), 0.9)
	_rest("cleaner_tin_01", Vector3(0.2, TOP, -19.6), Vector3(0, 60, 0), 1.0)
	_rest("cleaner_tin_01", Vector3(4.4, TOP, -24.9), Vector3(0, 160, 0), 1.3)
	_rest("can_rusted", Vector3(5.9, TOP, -25), Vector3(0, 20, 0))
	_rest("small_oil_can_01", Vector3(4.6, TOP, -20.1), Vector3(0, 35, 0), 0.8)
	_rest("Drill_01", Vector3(10.2, TOP, -19.4), Vector3(0, 170, 0), 0.9)

	_rest("adjustable_wrench", Vector3(-9.4, TOP + 3.06, -22.9), Vector3(-90, 50, 0))   # on the box
	_rest("measuring_tape_01", Vector3(-7.6, TOP + 3.06, -21.6), Vector3(0, 60, 0))

	_rest("can_rusted", Vector3(7.4, TOP, -24.9), Vector3(0, 250, 0), 0.9)
	_rest("measuring_tape_01", Vector3(11.8, TOP, -23.3), Vector3(0, 85, 0))
	_drop(TOP, [
			["cross_pein_hammer", -12.8, -18.8, Vector3(-90, 80, 0)], ["pliers", -12.4, -19.6, Vector3(-90, 65, 0)], ["combination_wrench", -10.0, -18.6, Vector3(0, 95, 0)],
			["screwdrivers_02", -9.6, -19.4, Vector3(0, 82, 0), ["_a"]], ["adjustable_wrench", -7.4, -18.7, Vector3(-90, 100, 0)], ["ratchet_wrench", -6.2, -19.4, Vector3(-90, 262, 0)],
			["combination_wrench", -3.2, -18.6, Vector3(0, 86, 0)], ["screwdrivers_02", -0.4, -18.6, Vector3(0, 94, 0), ["_b"]], ["cross_pein_hammer", 2.2, -18.7, Vector3(-90, 278, 0)],
			["combination_wrench", 4.9, -18.8, Vector3(0, 70, 0)], ["ratchet_wrench", 9.9, -18.5, Vector3(-90, 85, 0)], ["pliers", 12.0, -19.4, Vector3(-90, 300, 0)],
			["combination_wrench", 12.6, -18.6, Vector3(0, 98, 0)]])


## Tools hanging in rows: the model, where, how it's turned to hang flat, and which part of it if not all.
func _pegboard() -> void:
	const FLAT := Vector3(90, 0, 0)   # for those modelled lying down
	for tool: Array in [
			["cross_pein_hammer", -12.5, 16.4, Vector3.ZERO], ["cross_pein_hammer", -10.6, 16.0, Vector3.ZERO], ["adjustable_wrench", -8.4, 15.9, Vector3.ZERO],
			["adjustable_wrench", -6.6, 15.7, Vector3.ZERO], ["pliers", -4.9, 16.6, Vector3.ZERO], ["handsaw_wood", 4.6, 17.5, Vector3(0, 90, 0)],
			["combination_wrench", 2.4, 16.0, FLAT], ["combination_wrench", Spanner.PLACE.x, 15.6, FLAT], ["ratchet_wrench", 5.2, 14.6, Vector3.ZERO],
			["pliers", 6.8, 14.6, Vector3.ZERO], ["screwdrivers_02", 9.2, 14.6, -FLAT], ["screwdrivers_02", 10.9, 14.5, -FLAT], ["cross_pein_hammer", 12.8, 16, Vector3.ZERO]]:
		var thing := _put(tool[0], Vector3(tool[1], tool[2], 0), 0, 1.0, false)
		thing.basis = Basis.from_euler(tool[3] * PI / 180)
		thing.position.z = -25.62 - _bounds(thing).position.z
		if tool[1] == Spanner.PLACE.x:   # this one falls: see scripts/spanner.gd
			thing.transform = Spanner.pose(0) * Transform3D(Basis.IDENTITY, -Spanner.MIDDLE)
			thing.add_to_group("moves", true)
			thing.set_meta("still", thing.transform)
			for part: MeshInstance3D in thing.get_children():
				part.layers = ToyCar.VISUAL_LAYER   # no scorch marks on it


## The spanner has nothing for a flying car to bounce off: it would move into the car it has just hit.
func _collisions() -> void:
	super()
	for thing: Node3D in room.get_children().filter(func(n: Node) -> bool: return n.is_in_group("moves")):
		for body in thing.find_children("*", "StaticBody3D", true, false):
			body.free()


func _book_stacks(_lanes: int) -> void:
	pass


func _loop_foot(_lanes: int) -> void:
	pass


func _supports(lanes: int) -> void:
	super(lanes)
	_struts(lanes)


## To the tyres or the drum, wherever there's more track underneath.
func _struts(lanes: int) -> void:
	var track := level.track(lanes)
	var holder: Node3D = room.get_node("Supports%d" % lanes)
	var n := roundi(track.length / Track.PIECE)
	for i in n:
		var p := track.pose(track.length * i / n)
		if not _blocked(track, p.origin, lanes):
			continue
		var over := Vector2(p.origin.x, p.origin.z)
		var column := GarageLayout.TYRES if over.x < 0 else GarageLayout.DRUM
		var foot := column + (over - column).normalized() * 3.1
		var from := p * Vector3(0, -0.14, 0)   # its slanted top stays inside the clip, under the plastic
		_strut(from, Vector3(foot.x, from.y - 1.0, foot.y), holder)


func _strut(from: Vector3, to: Vector3, holder: Node3D) -> void:
	var rod := CylinderMesh.new()
	rod.top_radius = 0.09
	rod.bottom_radius = 0.09
	rod.height = from.distance_to(to)
	rod.radial_segments = 12
	rod.rings = 1
	_mesh(rod, Transform3D(Basis(Quaternion(Vector3.UP, (from - to).normalized())), (from + to) / 2), holder, "Strut", false, mats.clip)


func _lights() -> void:
	super()
	var sun: DirectionalLight3D = room.get_node("Sun")
	sun.basis = Basis.looking_at(Vector3(-0.06, 0, -1).normalized() * cos(deg_to_rad(13)) + Vector3.DOWN * sin(deg_to_rad(13)))   # low enough to reach the bench
	sun.light_energy = 4.0   # it shines straight at the bench
	sun.set_meta("low", 2.6)   # its strength on Low
	(room.get_node("LightmapGI") as LightmapGI).environment_custom_energy = 4.5   # a wide open door lets in far more sky than the living room's windows
	var probe: ReflectionProbe = room.get_node("RoomReflection")
	probe.size = Vector3(66.5, 26.2, 52.5)
	probe.origin_offset = Vector3(0, -4, 0)
	probe.blend_distance = 0.1   # or it fades out before it reaches the floor and walls
	var env: Environment = room.get_node("Environment").environment
	if not ResourceLoader.exists(level.light_data(2)):   # nothing bounces until it's baked, so light the shade evenly
		probe.interior = false
		probe.ambient_mode = ReflectionProbe.AMBIENT_ENVIRONMENT
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(1.0, 0.96, 0.90)
		env.ambient_light_energy = 0.65
	env.sky.sky_material.set_shader_parameter("low_gamma", 1 / 2.2)   # the doorway shows a lot of sky
	var dust: GPUParticles3D = room.get_node("Dust")
	dust.position = Vector3(0, 10.5, 4)
