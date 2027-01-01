extends "build_living_room.gd"
## Assembles environments/back_yard.scn from what blender/back_yard.py makes, garden things and the track.
## Run: godot --headless --path . -s tools/build_back_yard.gd      Takes "-- --bake=4" too, for tools/bake.sh

const SUN := Vector3(0.62, -0.78, -0.62)   # the way it shines: from the front left, so the fence behind the track is lit
const MOVES := ["Swing", "Float"]
# tools/build_park.gd has its own of these
var model := "res://assets/back_yard/back_yard.glb"
var coarse := ["FenceBack", "FenceLeft", "FenceFront"]   # so much plain wood would take a quarter of the bake
var flat := ["Lawn", "Beyond", "Water"]                  # throws no shadow


func _init() -> void:
	level = Level.all.filter(func(l: Level) -> bool: return l.layout == BackYardLayout)[0]


func _materials() -> void:
	super()
	mats.lawn = _shader("lawn", {"grass": _tex("leafy_grass", "diff"), "bumps": _tex("leafy_grass", "nor")})
	mats.beyond = mats.lawn
	mats.water = _shader("water", {"tiles": _tex("square_tiles_03", "diff"), "ripples": _ripples()})
	mats.patio = _pbr("patio_tiles", 0.42, 1.0, Color(1.12, 1.08, 1.02))
	mats.stone = _pbr("painted_plaster_wall", 0.8, 1.0, Color(1.05, 1.0, 0.92))
	mats.fence = _pbr("plywood", 0.8, 1.0, Color(1.35, 1.22, 1.08))
	mats.timber = _pbr("plywood", 0.7, 1.0, Color(1.75, 1.58, 1.32))
	mats.red_wood = _pbr("plywood", 0.7, 0.85, Color(1.5, 0.22, 0.14))
	mats.dark_wood = _pbr("plywood", 0.7, 1.0, Color(0.34, 0.34, 0.36))
	mats.bark = _pbr("plywood", 0.9, 1.0, Color(0.72, 0.62, 0.52), 2.0)
	mats.siding = _pbr("weathered_plank_siding", 0.42, 0.8, Color(0.80, 0.78, 0.70), 0.8)
	mats.siding.albedo_texture = null   # painted: only the shape of the boards shows
	mats.slates = _pbr("roof_slates_03", 0.4)
	mats.trim = _flat(Color(0.86, 0.85, 0.82), 0.45)
	mats.glass = _flat(Color(0.03, 0.05, 0.07), 0.05)
	mats.steel = _flat(Color(0.62, 0.63, 0.65), 0.3, 0.9)
	mats.red = _flat(Color(0.72, 0.05, 0.03), 0.35)
	mats.blue = _flat(Color(0.04, 0.18, 0.52), 0.42)
	mats.slide = _flat(Color(0.95, 0.68, 0.03), 0.32)
	mats.yellow = _flat(Color(0.95, 0.72, 0.10), 0.5)
	mats.pink = _flat(Color(0.93, 0.22, 0.42), 0.5)
	mats.green = _flat(Color(0.12, 0.55, 0.22), 0.6)
	mats.leaves = _flat(Color.WHITE, 0.75)
	mats.leaves.albedo_texture = load("res://assets/back_yard/leaves.png")
	mats.leaves.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mats.leaves.alpha_scissor_threshold = 0.4
	mats.leaves.cull_mode = BaseMaterial3D.CULL_DISABLED
	mats.leaves.backlight_enabled = true
	mats.leaves.backlight = Color(0.22, 0.32, 0.06)
	mats.leaves.metallic_specular = 0.15
	for look: String in ["stone", "fence", "timber", "red_wood", "dark_wood", "leaves"]:
		mats[look].vertex_color_use_as_albedo = true   # some boards are darker than others


func _shader(called: String, settings: Dictionary) -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = load("res://effects/%s.gdshader" % called)
	for setting: String in settings:
		look.set_shader_parameter(setting, settings[setting])
	return look


func _ripples() -> NoiseTexture2D:
	var rough := FastNoiseLite.new()
	rough.seed = 3
	rough.frequency = 0.012
	rough.fractal_octaves = 3
	var bumps := NoiseTexture2D.new()
	bumps.width = 256
	bumps.height = 256
	bumps.seamless = true
	bumps.as_normal_map = true
	bumps.bump_strength = 6.0
	bumps.noise = rough
	return bumps


func _shell(_model := "") -> void:
	super(model)
	for part: MeshInstance3D in room.get_node("Shell").get_children():
		var moves := MOVES.any(func(word: String) -> bool: return part.name.begins_with(word) and part.name != "SwingFrame")
		if moves:
			_let_move(part)
		if moves or part.name.begins_with("Leaves") or part.name.ends_with("Beyond") or part.name == "Water":
			part.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		if part.name.begins_with("Leaves") or part.name == "Water":
			part.layers = ToyCar.VISUAL_LAYER   # no scorch marks on these
	for fence: String in coarse:
		var boards: MeshInstance3D = room.get_node("Shell/" + fence)
		boards.mesh = boards.mesh.duplicate()
		boards.mesh.lightmap_unwrap(Transform3D.IDENTITY, 0.45)
	for part: String in flat:
		room.get_node("Shell/" + part).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## For scripts/dog.gd, which moves these round where they are now.
func _let_move(thing: Node3D) -> void:
	thing.add_to_group("moves", true)
	thing.set_meta("still", thing.transform)


func _furniture() -> void:
	_put("wooden_picnic_table", Vector3(32, 0, 5), 86)
	_put("plastic_monobloc_chair_01", Vector3(41, 0, -9.5), 200)
	_put("plastic_monobloc_chair_01", Vector3(50.5, 0, -8.5), 165)
	_put("plastic_monobloc_chair_01", Vector3(74.5, 0.03, -6), -70)
	for pot: Array in [[69.7, -9.5, 0], [64.4, 1, 80], [69.7, 11.5, 150], [64.4, 21.5, 230]]:   # as in blender/back_yard.py
		_put("planter_pot_clay", Vector3(pot[0], 0.03, pot[1]), pot[2], 1.25)
	_put("planter_box_01", Vector3(77, 0.03, -26), 90)
	_put("planter_box_01", Vector3(77, 0.03, -14), 90)
	_put("planter_box_03", Vector3(75.6, 0.03, 27.5), 90, 0.9)
	_put("potted_plant_04", Vector3(77.5, 0.03, 22), 30, 1.3, false)
	_put("garden_hose_wall_mounted_01", Vector3(79.9, 9, -6), -90, 1.0, false)
	_put("compost_bags", Vector3(70.5, 0.03, -29.5), 0, 1.0, false, ["_standing"])
	_put("compost_bags", Vector3(76, 0.03, -37), 80, 1.0, false, ["_floorstacked"])
	_put("watering_can_metal_01", Vector3(72.8, 0.03, 16.5), 130, 1.0, false)
	_put("garden_gnome", Vector3(9, 0, -40), 20, 1.0, false)
	_put("garden_sprinkler_01", Vector3(47, 0, 21), 25, 1.0, false)
	var trowel := _put("trowel_01", Vector3(77, 0.5, -20), 60, 1.0, false)
	trowel.position.y = 0.505   # its blade just clear of the paving, which is at 0.03
	var duck := _put("rubber_duck_toy", Vector3(33, BackYardLayout.WATER - 0.5, -20), 130, 1.0, false)
	duck.name = "FloatDuck"
	_let_move(duck)


func _book_stacks(_lanes: int) -> void:
	pass


func _loop_foot(_lanes: int) -> void:
	pass


func _track(lanes: int) -> void:
	super(lanes)
	_grass(lanes)


## Blades close to the track, thinning out into the plain lawn. In patches, so that those out of sight aren't drawn.
func _grass(lanes: int) -> void:
	const PATCH := 12.0
	const REACH := 3.4
	var track := level.track(lanes)
	var holder := _holder("Grass%d" % lanes, lanes)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var tuft := _tuft(rng)
	var edge := Track.half_width(lanes) + 0.1
	for i in int(track.length / PATCH):
		var spots: Array[Transform3D] = []
		for n in int(PATCH * REACH * 2 * 22):
			var at := track.pose((i + rng.randf()) * PATCH, 0)
			var out := rng.randf() ** 1.6 * REACH
			var p := at * Vector3((edge + out) * (1 if n % 2 else -1), 0, 0)
			if at.origin.y > 0.5 or not _is_lawn(p):
				continue
			var tall := rng.randf_range(0.75, 1.25) * lerpf(1, 0.12, (out / REACH) ** 1.5)
			spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1, tall, 1)), Vector3(p.x, 0, p.z)))
		if _bends(track, i * PATCH, PATCH):   # only there can a blade beside one bit of the track stand on another
			var middle := PackedVector2Array()
			for s in range(-4, int(PATCH) + 5):
				var p := track.pose(i * PATCH + s).origin
				middle.append(Vector2(p.x, p.z))
			spots = spots.filter(func(spot: Transform3D) -> bool:
				var at := Vector2(spot.origin.x, spot.origin.z)
				for q in middle.size() - 1:
					if Geometry2D.get_closest_point_to_segment(at, middle[q], middle[q + 1]).distance_to(at) < edge:
						return false
				return true)
		if spots.is_empty():
			continue
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = tuft
		many.instance_count = spots.size()
		var patch := Grass.new()
		patch.multimesh = many
		for spot in spots:
			for row in 3:
				patch.tufts.append_array([spot.basis.x[row], spot.basis.y[row], spot.basis.z[row], spot.origin[row]])
			patch.tufts.append_array([rng.randf(), 0, 0, 0])
		patch.name = "Patch"
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		patch.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		patch.layers = ToyCar.VISUAL_LAYER
		patch.visibility_range_end = 55
		holder.add_child(patch, true)


func _bends(track: Track, from: float, long: float) -> bool:
	return range(0, int(long)).any(func(s: int) -> bool: return track.bend_at(from + s).length() > 0.02)


func _is_lawn(p: Vector3) -> bool:
	var at := Vector2(p.x, p.z)
	return BackYardLayout.FENCES.has_point(at) and not BackYardLayout.POOL.grow(2.1).has_point(at) and not Rect2(61.1, -34.4, 20, 64.8).has_point(at)


func _tuft(rng: RandomNumberGenerator) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var foot := Vector3(rng.randf_range(-0.13, 0.13), -0.01, rng.randf_range(-0.13, 0.13))
		var side := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU) * 0.016
		var tip := foot + Vector3(rng.randf_range(-0.09, 0.09), rng.randf_range(0.15, 0.25), rng.randf_range(-0.09, 0.09))
		for corner: Array in [[foot - side, 0.0], [tip, 1.0], [foot + side, 0.0]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0, corner[1]))
			st.add_vertex(corner[0])
	st.set_material(_shader("grass", {}))
	return st.commit()


func _collisions() -> void:
	super()
	for part: Node3D in room.get_node("Shell").get_children():
		var body: Node = part.get_child(-1) if part.get_child_count() else null
		if part.name.begins_with("Leaves") or part.name.ends_with("Chains"):
			body.free()
		elif part.name in ["Beyond", "Patio", "Water", "Coping", "PatioEdge"]:   # a car that lands in the pool explodes on the water
			body.add_to_group("floor", true)


func _lights() -> void:
	super()
	var sun: DirectionalLight3D = room.get_node("Sun")
	sun.basis = Basis.looking_at(SUN)
	sun.light_color = Color(1.0, 0.93, 0.80)
	sun.light_energy = 3.4
	sun.light_specular = 0.5
	sun.directional_shadow_max_distance = 170
	sun.directional_shadow_split_1 = 0.05
	sun.directional_shadow_split_2 = 0.14
	sun.directional_shadow_split_3 = 0.4
	sun.set_meta("low", 2.0)
	var gi: LightmapGI = room.get_node("LightmapGI")
	gi.interior = false
	gi.environment_custom_energy = 1.1   # out in the open the whole sky lights everything. A room needs more, through its windows
	var probe: ReflectionProbe = room.get_node("RoomReflection")
	probe.position = Vector3(11, 20, 2)
	probe.size = Vector3(140, 41, 106)
	probe.origin_offset = Vector3(25, -14, -8)
	probe.interior = false
	probe.blend_distance = 0.1
	var env: Environment = room.get_node("Environment").environment
	env.volumetric_fog_enabled = false   # there are no sunbeams out here
	env.sky_rotation = Vector3(0, deg_to_rad(9), 0)   # the sun in the picture is where the light comes from
	var sky := env.sky.sky_material as ShaderMaterial
	sky.set_shader_parameter("energy", 1.6)
	sky.set_shader_parameter("grey", 0.12)
	sky.set_shader_parameter("low_gamma", 1 / 2.2)
	if not ResourceLoader.exists(level.light_data(2)):   # nothing bounces until it's baked, so light the shade evenly
		probe.ambient_mode = ReflectionProbe.AMBIENT_ENVIRONMENT
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.86, 0.93, 1.0)
		env.ambient_light_energy = 0.8
	room.get_node("Environment").environment.set_meta("low_haze_density", 0.0002)   # out here you look much further
	var dust: GPUParticles3D = room.get_node("Dust")
	dust.position = Vector3(11, 10.5, 2)
	(dust.process_material as ParticleProcessMaterial).emission_box_extents = Vector3(66, 10, 48)
	dust.visibility_aabb = AABB(Vector3(-70, -14, -54), Vector3(140, 30, 108))
