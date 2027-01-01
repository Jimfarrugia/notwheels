extends "build_living_room.gd"
## Assembles environments/roof.scn from the roof and garden of blender/roof.py, toys and track, the way the living room is built.
## Run: godot --headless --path . -s tools/build_roof.gd      Takes "-- --bake=4" too, for tools/bake.sh

const FAR := ["Road", "Neighbour", "Tree", "Trunks", "Hedge", "Hills", "Woods"]   # too big or leafy for baked light
const SHADE := Color(0.88, 0.94, 1.0)   # what fills the shade wherever there's no baked light, and how strongly
const SHADE_ENERGY := 0.75
const COARSE := {"Lawn": 1.0, "Walls": 0.5, "HousePanes": 0.5, "Trim": 0.4}   # light samples this far apart, instead of 0.2: nobody looks at these closely

var by_day := {}   # the materials of what is FAR, by the ones they're made from


func _init() -> void:
	level = Level.all.filter(func(l: Level) -> bool: return l.layout == RoofLayout)[0]


func _materials() -> void:
	super()
	mats.slate = _pbr("roof_slates_03", 1.0, 1.0, Color(0.69, 0.71, 0.76), 1.2)   # the grain darkens it again
	mats.slate.detail_enabled = true   # one picture covers a whole slope, so close up it needs a grain
	mats.slate.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	mats.slate.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	mats.slate.uv2_triplanar = true
	mats.slate.uv2_scale = Vector3.ONE * 0.45
	mats.slate.detail_albedo = _grain()
	mats.ridge = _flat(Color(0.24, 0.25, 0.27), 0.8)
	mats.lead = _flat(Color(0.24, 0.25, 0.27), 0.7)
	mats.gutter = _flat(Color(0.74, 0.74, 0.72), 0.45)
	mats.trim = _flat(Color(0.80, 0.79, 0.76), 0.6)
	mats.siding = _pbr("weathered_plank_siding", 0.6, 1.0, Color(1.35, 1.32, 1.25), 0.8)
	mats.brick = _pbr("red_brick", 1.0, 1.0, Color(1.1, 1.05, 1.0), 1.2)
	mats.stone = _flat(Color(0.45, 0.44, 0.42), 0.95)
	mats.clay = _flat(Color(0.52, 0.22, 0.11), 0.85)
	mats.steel = _flat(Color(0.62, 0.63, 0.65), 0.35, 0.9)
	mats.paint = _flat(Color(0.72, 0.72, 0.70), 0.4)
	mats.frame = _flat(Color(0.12, 0.12, 0.13), 0.5)
	mats.glass = _flat(Color(0.03, 0.05, 0.07), 0.06)
	mats.pane = _flat(Color(0.05, 0.07, 0.09), 0.1)
	mats.pink = _flat(Color(0.90, 0.10, 0.32), 0.35)
	mats.lawn = _pbr("leafy_grass", 0.5, 1.0, Color(0.50, 0.68, 0.42), 1.0)
	mats.fields = _flat(Color.WHITE, 1.0)
	mats.fields.albedo_texture = _fields()
	mats.render = _flat(Color(0.52, 0.48, 0.42), 0.95)
	mats.tiles = _pbr("roof_slates_03", 1.0, 1.0, Color(0.80, 0.40, 0.28), 1.0)
	mats.bark = _flat(Color(0.17, 0.12, 0.08), 1.0)
	mats.cells = _flat(Color.WHITE, 0.12)
	mats.cells.albedo_texture = _cells()
	mats.cells.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mats.leaves = _flat(Color.WHITE, 0.75)
	mats.leaves.albedo_texture = _sprig()
	mats.leaves.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mats.leaves.alpha_scissor_threshold = 0.4
	mats.leaves.specular_mode = BaseMaterial3D.SPECULAR_DISABLED   # their backs, lit like their fronts, would shine white
	mats.leaves.metallic_specular = 0.0
	mats.leaves.backlight_enabled = true
	mats.leaves.backlight = Color(0.16, 0.24, 0.04)


## Faint dark specks, as in split stone. See-through ones, because they flatten the slates' bumps by as much as they cover.
func _grain() -> NoiseTexture2D:
	var specks := NoiseTexture2D.new()
	specks.seamless = true
	specks.noise = FastNoiseLite.new()
	specks.noise.frequency = 0.05
	specks.noise.fractal_gain = 0.7
	specks.color_ramp = Gradient.new()
	specks.color_ramp.colors = [Color(0, 0, 0, 0.28), Color(0, 0, 0, 0)]
	return specks


## One cell of a solar panel.
func _cells() -> ImageTexture:
	var one := Image.create_empty(64, 64, false, Image.FORMAT_RGB8)
	for y in 64:
		for x in 64:
			var edge := mini(mini(x, 63 - x), mini(y, 63 - y))
			one.set_pixel(x, y, Color(0.35, 0.38, 0.42) if edge < 1 else Color(0.10, 0.13, 0.20) if x in [21, 42] else Color(0.012, 0.022, 0.065))
	one.generate_mipmaps()
	return ImageTexture.create_from_image(one)


## The hills: fields of different greens with hedges between them, and woods.
func _fields() -> ImageTexture:
	const SIZE := 512
	var plots := FastNoiseLite.new()
	plots.noise_type = FastNoiseLite.TYPE_CELLULAR
	plots.frequency = 0.035
	plots.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	var hedges: FastNoiseLite = plots.duplicate()
	hedges.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	var woods := FastNoiseLite.new()
	woods.frequency = 0.012
	var grain := RandomNumberGenerator.new()
	grain.seed = 2
	var map := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for y in SIZE:
		for x in SIZE:
			var plot := plots.get_noise_2d(x, y) * 0.5 + 0.5
			var green := Color(0.11, 0.19, 0.045).lerp(Color(0.27, 0.29, 0.09), fposmod(plot * 7, 1))
			if hedges.get_noise_2d(x, y) < -0.93 or woods.get_noise_2d(x, y) > 0.22:
				green = Color(0.045, 0.085, 0.022)
			map.set_pixel(x, y, green * grain.randf_range(0.8, 1.15))
	map.generate_mipmaps()
	return ImageTexture.create_from_image(map)


## A summer sky. The panorama of the other levels was taken standing in a garden, and its fences would tower over the house.
func _sky() -> ProceduralSkyMaterial:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.006
	noise.fractal_octaves = 6
	var clouds := noise.get_seamless_image(1024, 512)
	clouds.convert(Image.FORMAT_RGBA8)
	for y in 512:
		for x in 1024:
			var thick := smoothstep(0.52, 0.85, clouds.get_pixel(x, y).r) * smoothstep(256, 190, y)
			clouds.set_pixel(x, y, Color(1, 1, 1, thick * 0.8))
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color(0.13, 0.30, 0.62)
	sky.sky_horizon_color = Color(0.58, 0.70, 0.82)
	sky.energy_multiplier = 1.4
	sky.sky_curve = 0.12
	sky.ground_horizon_color = Color(0.58, 0.70, 0.82)
	sky.ground_bottom_color = Color(0.12, 0.17, 0.07)
	sky.ground_curve = 0.05
	sky.sun_angle_max = 6
	sky.sky_cover = ImageTexture.create_from_image(clouds)
	sky.sky_cover_modulate = Color(0.9, 0.9, 0.9)
	return sky


## A twig full of leaves, with nothing between them.
func _sprig() -> ImageTexture:
	const SIZE := 256
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var card := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	card.fill(Color(0.10, 0.17, 0.03, 0))
	for i in 170:
		var middle := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 98 + Vector2.ONE * SIZE / 2
		var along := Vector2.from_angle(rng.randf() * TAU)
		var long := rng.randf_range(10, 16)
		var shade := Color(0.13, 0.22, 0.035).lerp(Color(0.27, 0.36, 0.07), rng.randf()) * rng.randf_range(0.65, 1.0)
		for y in range(maxi(0, int(middle.y - long)), mini(SIZE, int(middle.y + long) + 1)):
			for x in range(maxi(0, int(middle.x - long)), mini(SIZE, int(middle.x + long) + 1)):
				var p := Vector2(x, y) - middle
				var t := p.dot(along) / long
				var side := p.dot(along.orthogonal()) / long
				if absf(t) < 1 and absf(side) < 0.42 * (1 - t * t):
					card.set_pixel(x, y, Color(shade * (0.8 if absf(side) < 0.04 else 1.0), 1))
	card.generate_mipmaps()
	return ImageTexture.create_from_image(card)


func _shell(_model := "") -> void:
	super("res://assets/roof/roof.glb")
	for part: MeshInstance3D in room.get_node("Shell").get_children():
		if FAR.any(func(word: String) -> bool: return String(part.name).begins_with(word)):
			part.gi_mode = GeometryInstance3D.GI_MODE_DISABLED   # or it would be as dark as the attic, where the middle of the hills is
			if _is_baked():
				part.material_override = _shaded(part.material_override)
		elif String(part.name) in COARSE:
			part.mesh = part.mesh.duplicate()
			part.mesh.lightmap_unwrap(Transform3D.IDENTITY, COARSE[String(part.name)])


func _is_baked() -> bool:
	return ResourceLoader.exists(level.light_data(2))


## The same material with the light of the shade in it, for what a bake leaves out.
func _shaded(mat: StandardMaterial3D) -> StandardMaterial3D:
	if mat not in by_day:
		var lit: StandardMaterial3D = mat.duplicate()
		lit.emission_enabled = true
		lit.emission = (mat.albedo_color.srgb_to_linear() * SHADE.srgb_to_linear()).linear_to_srgb()
		lit.emission_energy_multiplier = SHADE_ENERGY
		lit.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY if mat.albedo_texture else BaseMaterial3D.EMISSION_OP_ADD   # no picture counts as a black one
		lit.emission_texture = mat.albedo_texture
		by_day[mat] = lit
	return by_day[mat]


func _furniture() -> void:
	_football()
	_lean("rubber_duck_toy", 27, -35.1, 120, 0.72)
	_lean("baseball_01", 32.5, 6.2, 0)              # stopped by a skylight
	_lean("fishermans_hat", -31, 1.9, 60, 0.9)
	_lean("dry_branches_medium_01", -45.5, 35.2, 84, 0.42, ["_c"])
	_lean("dry_branches_medium_01", 38, -35.2, 95, 0.55, ["_b"])
	_lean("dry_branches_medium_01", -27.5, -35.1, 86, 0.5, ["_c"])
	_lean("dry_branches_medium_01", -36, -14.5, 70, 0.6, ["_a"])   # behind the chimney
	for x: float in [-46.9, 46.9]:                  # downpipes at the corners
		for side: int in [-1, 1]:
			for i in 6:
				_put("modular_metal_gutter", Vector3(x, -10.8 - 9.4 * i, 32.6 * side), 0, 0.94, false, ["_section"])


## For scripts/football.gd, which brings it down during a race. Until then it's nowhere to be seen.
func _football() -> void:
	var ball := _put("football", Vector3.ZERO, 0, 1.0, false, ["inflated"])
	ball.add_to_group("moves", true)
	ball.set_meta("still", Transform3D(Basis.IDENTITY, Vector3.DOWN * Football.BALL))   # it turns about its middle
	ball.hide()
	for part: MeshInstance3D in ball.get_children():
		part.layers = ToyCar.VISUAL_LAYER   # no scorch marks on it


## Something lying on the slates, or in a gutter: where, how it's turned, and which part of it if not all.
func _lean(model: String, x: float, z: float, yaw: float, size := 1.0, only := []) -> Node3D:
	var slope := Basis(Vector3.RIGHT, signf(z) * atan(RoofLayout.PITCH)) if absf(z) < RoofLayout.EAVES else Basis.IDENTITY
	var thing := _put(model, Vector3.ZERO, yaw, size, false, only)
	var lowest := INF
	for part: MeshInstance3D in thing.get_children():
		lowest = minf(lowest, (thing.transform * part.transform * part.mesh.get_aabb()).position.y)
	thing.basis = slope * thing.basis
	thing.position = Vector3(x, RoofLayout.ground(x, z), z) - slope.y * (lowest + 0.02)
	return thing


func _book_stacks(_lanes: int) -> void:
	pass


func _loop_foot(_lanes: int) -> void:
	pass


## Pairs of short posts under each joint, or one under a single lane. A stretch of them is one mesh.
func _supports(lanes: int) -> void:
	var track := level.track(lanes)
	var holder := _holder("Supports%d" % lanes, lanes)
	var n := roundi(track.length / Track.PIECE)
	for first in range(0, n, 6):
		var posts := SurfaceTool.new()
		posts.begin(Mesh.PRIMITIVE_TRIANGLES)
		var any := false
		for i in range(first, mini(first + 6, n)):
			for side: float in [-0.5, 0.5]:
				var p := track.pose(track.length * i / n, side * (0.4 + 0.45 * lanes))
				if _blocked(track, p.origin, lanes):
					continue
				var head := p * Vector3(0, -0.08, 0)
				var foot := RoofLayout.ground(head.x, head.z) - 0.1
				if head.y - foot < 0.14:
					continue
				var post := CylinderMesh.new()
				post.top_radius = 0.09
				post.bottom_radius = 0.09
				post.height = head.y - foot
				post.radial_segments = 10
				post.rings = 1
				posts.append_from(post, 0, Transform3D(Basis.IDENTITY, Vector3(head.x, (head.y + foot) / 2, head.z)))
				any = true
		if any:
			_mesh(posts.commit(), Transform3D.IDENTITY, holder, "Posts", false, mats.clip)


func _collisions() -> void:
	super()
	room.get_node("Shell/Road").get_child(-1).add_to_group("floor", true)


func _lights() -> void:
	super()
	var sun: DirectionalLight3D = room.get_node("Sun")
	sun.basis = Basis.looking_at(Vector3(0.62, -0.72, -0.58))   # from the front left, over the driver's shoulder
	sun.light_color = Color(1.0, 0.92, 0.80)
	sun.light_energy = 3.9
	sun.set_meta("low", 2.2)
	sun.set_meta("low_reach", 60)
	sun.set_meta("low_bias", 6.0)   # or the rails get ragged shadows of themselves, with the sun from the side
	sun.directional_shadow_max_distance = 150
	var gi: LightmapGI = room.get_node("LightmapGI")
	gi.interior = false
	gi.environment_custom_energy = 0.9   # the whole sky, not a window's worth. Chosen from stills with an even light: 1.2 washed the shade out
	var probe: ReflectionProbe = room.get_node("RoomReflection")
	probe.position = Vector3(0, 10, 0)
	probe.size = Vector3(110, 60, 90)
	probe.origin_offset = Vector3(0, 12, 20)
	probe.box_projection = false
	probe.interior = false
	probe.max_distance = 250
	var env: Environment = room.get_node("Environment").environment
	env.sky.sky_material = _sky()
	env.volumetric_fog_enabled = false   # clear air, but for a haze over the hills
	env.fog_enabled = true
	env.fog_light_color = Color(0.74, 0.86, 0.98)
	env.fog_density = 0.0011
	env.fog_sky_affect = 0
	env.set_meta("low_haze", env.fog_light_color)
	env.set_meta("low_haze_density", env.fog_density)
	gi.generate_probes_subdiv = LightmapGI.GENERATE_PROBES_DISABLED
	if Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--bake=")):
		_probes()
	if not _is_baked():   # nothing bounces yet, so light the shade evenly
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = SHADE
		env.ambient_light_energy = SHADE_ENERGY
		probe.ambient_mode = ReflectionProbe.AMBIENT_ENVIRONMENT
	var dust: GPUParticles3D = room.get_node("Dust")   # none out here, but every level has to have it
	dust.emitting = false
	dust.amount = 1
	dust.hide()


## Where a bake measures the light for cars and small things: along the track, all over the roof, and round the house.
## Left to itself, Godot would also measure it in the dark attic, right under the wheels.
func _probes() -> void:
	var holder := Node3D.new()
	holder.name = "Probes"
	room.add_child(holder)
	var spots: Array[Vector3] = []
	var track := level.track(showing)
	for i in roundi(track.length / 4):
		spots.append(track.pose(4.0 * i) * Vector3.UP)
	var on_track := spots.duplicate()
	for x in range(-48, 49, 8):
		for z in range(-35, 36, 7):
			for up: float in [1.2, 8.0]:
				var spot := Vector3(x, RoofLayout.ground(x, z) + up, z)
				var chimney := absf(x + 35) < 6 and absf(z + 7) < 5
				if not chimney and on_track.all(func(p: Vector3) -> bool: return p.distance_to(spot) > 3.5):
					spots.append(spot)
	for x: float in [-130, -70, 0, 70, 130]:
		for z: float in [-130, -70, 0, 70, 130]:
			for y: float in [RoofLayout.EARTH + 2, -20, 30]:
				if x != 0 or z != 0:
					spots.append(Vector3(x, y, z))
	for spot in spots:
		var probe := LightmapProbe.new()
		probe.position = spot
		holder.add_child(probe, true)
