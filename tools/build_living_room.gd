extends SceneTree
## Assembles environments/living_room.scn from the room shell, furniture and track. tools/build_garage.gd builds on it.
## Run: godot --headless --path . -s tools/build_living_room.gd
## tools/bake.sh runs it with "-- --bake=4" (or 1 to 3) to show only the track whose light it's about to bake.

var level: Level = Level.all.filter(func(l: Level) -> bool: return l.layout == LivingRoomLayout)[0]
var room := Node3D.new()
var showing := 2             # which track is visible. Hidden ones are left out of a bake
var mats := {}
var grain := 0.05          # size of a light sample on the track. Nearly all of a bake is this


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bake="):
			showing = int(a.trim_prefix("--bake="))
			if not ResourceLoader.exists(level.light_data(showing)):
				ResourceSaver.save(LightmapGIData.new(), level.light_data(showing))
	room.name = level.id.to_pascal_case()
	_materials()
	_shell()
	_furniture()
	for lanes in [1, 2, 3, 4]:
		_track(lanes)
		_book_stacks(lanes)
		_supports(lanes)
		_loop_foot(lanes)
	_lights()
	_collisions()
	level.use_track(room, showing)
	_own(room)
	var packed := PackedScene.new()
	packed.pack(room)
	print("saved ", error_string(ResourceSaver.save(packed, "res://environments/%s.scn" % level.id, ResourceSaver.FLAG_COMPRESS)))
	room.free()
	quit()


func _own(n: Node) -> void:
	for c in n.get_children():
		c.owner = room
		_own(c)


func _tex(set_name: String, kind: String) -> Texture2D:
	return load("res://assets/textures/%s/%s_%s.jpg" % [set_name, set_name, kind])


func _pbr(set_name: String, uv: float, rough := 1.0, tint := Color.WHITE, bump := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex(set_name, "diff")
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = _tex(set_name, "nor")
	m.normal_scale = bump
	m.roughness_texture = _tex(set_name, "arm")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.roughness = rough
	m.ao_enabled = true
	m.ao_texture = m.roughness_texture
	m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.uv1_scale = Vector3.ONE * uv
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _flat(c: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _materials() -> void:
	mats.floor = _pbr("herringbone_parquet", 0.85, 0.62, Color(0.92, 0.86, 0.80), 0.8)
	mats.wall = _pbr("painted_plaster_wall", 0.5, 1.0, Color(1.42, 1.32, 1.18), 0.5)
	mats.ceiling = _flat(Color(0.86, 0.85, 0.83), 0.95)
	mats.trim = _flat(Color(0.84, 0.83, 0.80), 0.42)
	mats.metal = _flat(Color(0.42, 0.33, 0.22), 0.35, 1.0)
	mats.rug = _pbr("poly_wool_herringbone", 2.6, 1.0, Color(1.25, 1.18, 1.08), 1.6)
	mats.fringe = _flat(Color(0.62, 0.58, 0.51), 1.0)
	mats.fringe.cull_mode = BaseMaterial3D.CULL_DISABLED
	mats.curtain = _pbr("rough_linen", 1.6, 1.0, Color(1.35, 1.2, 0.98), 0.8)
	mats.curtain.cull_mode = BaseMaterial3D.CULL_DISABLED
	mats.curtain.backlight_enabled = true
	mats.curtain.backlight = Color(0.42, 0.36, 0.28)
	mats.orange = _flat(Color(0.98, 0.36, 0.035), 0.30)
	mats.orange.backlight_enabled = true
	mats.orange.backlight = Color(0.42, 0.12, 0.0)
	mats.orange.clearcoat_enabled = true
	mats.orange.clearcoat = 0.35
	mats.orange.clearcoat_roughness = 0.18
	mats.orange.roughness = 0.5
	mats.orange.roughness_texture = load("res://assets/textures/plastic/plastic_rough.png")
	mats.orange.normal_enabled = true
	mats.orange.normal_texture = load("res://assets/textures/plastic/plastic_nor.png")
	mats.orange.normal_scale = 0.35
	mats.orange.uv1_scale = Vector3(0.9, 0.14, 1)
	mats.orange.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mats.clip = _flat(Color(0.05, 0.17, 0.40), 0.35)


func _mesh(mesh: Mesh, xf: Transform3D, parent: Node3D, nm: String, lit := true, mat: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.transform = xf
	mi.name = nm
	mi.material_override = mat
	mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC if lit else GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(mi, true)   # a readable, steady name: the light bake finds meshes by name
	return mi


func _flatten(path: String) -> Array:
	var src: Node3D = (load(path) as PackedScene).instantiate()
	var out := []
	var walk := func(n: Node, xf: Transform3D, me: Callable) -> void:
		var x: Transform3D = xf * n.transform if n is Node3D else xf
		if n is MeshInstance3D:
			out.append([n.name, n.mesh, x])
		for c in n.get_children():
			me.call(c, x, me)
	walk.call(src, Transform3D.IDENTITY, walk)
	src.free()
	return out


func _shell(model := "res://assets/room/room.glb") -> void:
	var shell := Node3D.new()
	shell.name = "Shell"
	room.add_child(shell)
	for part in _flatten(model):
		var mat_name: String = part[1].surface_get_material(0).resource_name
		var mi := _mesh(part[1], part[2], shell, part[0], true, mats[mat_name])
		if String(part[0]).begins_with("Blocker"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		if mat_name == "fringe":
			mi.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Position in world units, yaw in degrees. Small or leafy things take light from probes instead of a lightmap.
## With only, places just the parts whose names contain one of those words, each centred on the position.
func _put(model: String, at: Vector3, yaw: float, size := 1.0, lit := true, only := []) -> Node3D:
	var holder := Node3D.new()
	holder.name = model
	holder.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * size), at)
	room.add_child(holder, true)
	var parts := _flatten("res://assets/models/%s/%s.gltf" % [model, model])
	if only.is_empty():
		for part in parts:
			_mesh(part[1], part[2], holder, part[0], lit)
	for word: String in only:
		var chosen := parts.filter(func(p: Array) -> bool: return String(p[0]).contains(word))
		var box := AABB(chosen[0][2] * chosen[0][1].get_aabb())
		var shift := Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
		for part in chosen:
			_mesh(part[1], Transform3D(Basis.IDENTITY, shift) * part[2], holder, part[0], lit)
	return holder


func _furniture() -> void:
	_put("modern_wooden_cabinet", Vector3(3, 0, -21.6), 0)
	_put("sofa_03", Vector3(3, 0, 20), 180)
	_put("modern_coffee_table_01", Vector3(4, 0, 3.1), 90)
	_put("wooden_bookshelf_worn", Vector3(26.6, 0.03, -15), -90)
	var shelf: MeshInstance3D = room.get_node("wooden_bookshelf_worn").get_child(0)
	shelf.mesh = shelf.mesh.duplicate()
	shelf.mesh.lightmap_unwrap(Transform3D.IDENTITY, 0.06)   # finer light samples, so none of them land under the floor
	_put("mid_century_lounge_chair", Vector3(24.6, 0, 5), -70)
	_put("side_table_01", Vector3(-15.5, 0, 21.5), 180)
	_put("Ottoman_01", Vector3(24, 0, 19.5), 12)
	_put("potted_plant_01", Vector3(-25.5, 0, -20.5), 40, 1.15, false)
	_put("potted_plant_02", Vector3(-15.5, 5.5, 21.5), 200, 0.8, false)
	_put("fancy_picture_frame_01", Vector3(3, 17, -24.95), 0, 1.7)
	_put("modern_ceiling_lamp_01", Vector3(4, 14.4, 3), 0, 1.0)
	_put("boombox", Vector3(-5, 6.8, -21.8), 12, 0.8, false)
	_put("mantel_clock_01", Vector3(5, 6.8, -22), -6, 1.0, false)
	_put("brass_vase_01", Vector3(11, 6.8, -22), 0, 0.8, false)
	_put("carved_wooden_elephant", Vector3(9, 6.8, -20.8), -30, 1.6, false)
	_put("tea_set_01", Vector3(5.6, 3.9, 4.95), 70, 0.9, false, ["teapot_01"])
	_put("tea_set_01", Vector3(8.3, 3.9, 4.7), 20, 0.9, false, ["cup_small_01", "saucer_circular_04"])
	_put("football", Vector3(-21, 0, 6.5), 30, 1.0, false, ["inflated"])
	_put("chess_set", Vector3(1.2, 3.9, 4.9), 6, 0.34, false)
	_put("gamepad", Vector3(6, 0.13, 9.3), 200, 0.55, false)
	_put("wicker_basket_01", Vector3(-25, 0, 20.5), 20, 1.3, false)
	_put("throw_pillows_01", Vector3(11, 5.5, 19.5), 165, 0.8, false, ["pillow01"])
	_put("throw_pillows_01", Vector3(-5.5, 5.5, 19.5), 200, 0.8, false, ["pillow02"])
	_put("ceramic_vase_02", Vector3(26.6, 20.6, -18), 0, 0.9, false)
	# Shelves of encyclopedias
	for row in [[4.2, -20.8, 11], [8.0, -18.0, 0], [11.6, -20.6, 0], [15.2, -17.2, 6]]:
		_put("book_encyclopedia_set_01", Vector3(26.4, row[0], row[1]), -90)


## Piles of encyclopedias holding up the climb, placed where the height fits a whole number of books.
func _book_stacks(lanes: int) -> void:
	var track := LivingRoomLayout.track(lanes)
	var books := _flatten("res://assets/models/book_encyclopedia_set_01/book_encyclopedia_set_01.gltf")
	var box: AABB = books[0][1].get_aabb()
	var thick := box.size.x
	var holder := _holder("BookStacks%d" % lanes, lanes)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var last := -99.0
	var s := 0.0
	while s < track.length:
		s += 0.05
		var p := track.pose(s)
		var g := LivingRoomLayout.ground(p.origin.x, p.origin.z)
		var under := p.origin.y - g - 0.16 - absf(p.basis.x.y) * 0.62
		if lanes > 2:   # wide enough to cover whole books, so their far corners mustn't come through it
			under -= absf(p.basis.x.y) * 0.58 + absf(p.basis.z.y) * 0.82
		if s - last < 6.5 or under < thick * 3 or p.basis.y.y < 0.85 or g > 1 or _blocked(track, p.origin, lanes) or p.origin.x < -7.5:
			continue
		if fmod(under, thick) > 0.02:
			continue
		last = s
		# The first pile under the dual track stands a little further up the climb, or its top book reaches into the plastic behind it.
		var on := Vector3(-p.basis.z.x, 0, -p.basis.z.z) * (0.2 if lanes == 2 and s < 60 else 0.0)
		for i in roundi(under / thick):
			# Lay the book flat: its thickness (X) becomes height.
			var flat := Basis(Vector3.BACK, PI / 2)
			var yaw := atan2(-p.basis.z.x, -p.basis.z.z) + rng.randf_range(-0.16, 0.16) + (PI if rng.randf() < 0.4 else 0.0)
			var b := Basis(Vector3.UP, yaw) * flat
			var c := box.get_center()
			var at := Vector3(p.origin.x, g + thick * (i + 0.5), p.origin.z) + Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12)) + on
			_mesh(books[rng.randi() % books.size()][1], Transform3D(b, at - b * c), holder, "Book", false)


## Something that belongs to only one of the tracks.
func _holder(nm: String, lanes: int) -> Node3D:
	var holder := Node3D.new()
	holder.name = nm
	holder.set_meta("lanes", lanes)
	room.add_child(holder)
	return holder


## True when another stretch of track passes underneath.
func _blocked(track: Track, p: Vector3, lanes: int) -> bool:
	for q in track.pos:
		if q.y < p.y - 0.6 and Vector2(q.x - p.x, q.z - p.z).length() < 1.33 + lanes * 0.285:
			return true
	return false


func _track(lanes: int) -> void:
	var track := level.track(lanes)
	var holder := _holder("Track%d" % lanes, lanes)
	var lit := lanes == showing or ResourceLoader.exists(level.light_data(lanes))
	for m in track.pieces(lanes):
		m.lightmap_unwrap(Transform3D.IDENTITY, grain)
		_mesh(m, Transform3D.IDENTITY, holder, "Piece", lit, mats.orange)
	var clips := track.joints(lanes)
	for i in clips.size():
		if track.has_joint(track.length * i / clips.size()):
			_mesh(clips[i], Transform3D.IDENTITY, holder, "Clip", false, mats.clip)
	var shade := _mesh(track.shade(lanes), Transform3D.IDENTITY, holder, "Shade", false)
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shade.hide()   # only for Low


func _supports(lanes: int) -> void:
	var track := level.track(lanes)
	var holder := _holder("Supports%d" % lanes, lanes)
	var n := roundi(track.length / Track.PIECE)
	for i in range(n).filter(func(at: int) -> bool: return track.has_joint(track.length * at / n)):
		for side: float in [[0.0], [0.0], [-0.43, 0.43], [-0.57, 0.57]][lanes - 1]:   # a wide track stands on pairs
			var p := track.pose(track.length * i / n, side)
			var g: float = level.layout.ground(p.origin.x, p.origin.z)
			var top := 0.26 if lanes == 1 else 0.36
			var h := p.origin.y - g - 0.10 - top * (absf(p.basis.x.y) + absf(p.basis.z.y))   # keep its rim under a sloping track
			if h < 0.5 or p.basis.y.y < 0.85 or _blocked(track, p.origin, lanes):
				continue
			_mesh(_pillar(h, top), Transform3D(Basis.IDENTITY, Vector3(p.origin.x, g, p.origin.z)), holder, "Pillar", false, mats.clip)


## Ties the loop's entry and exit together.
func _loop_foot(lanes: int) -> void:
	var foot := BoxMesh.new()
	foot.size = Vector3(2.4, 0.07, 2.2 + lanes * 0.85 if lanes > 2 else 3.3)
	_mesh(foot, Transform3D(Basis.IDENTITY, Vector3(0, 0.035, -12.6 if lanes > 2 else -12.5)), room.get_node("Supports%d" % lanes), "LoopFoot", false, mats.clip)


## A turned plastic column: wide foot, tapering stem, flared top.
func _pillar(h: float, top: float) -> ArrayMesh:
	var prof := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.62, 0.0), Vector2(0.62, 0.05), Vector2(0.56, 0.09), Vector2(0.24, 0.13),
		Vector2(0.13, 0.24), Vector2(0.11, 0.4), Vector2(0.09, h - 0.22), Vector2(0.13, h - 0.12), Vector2(top - 0.02, h - 0.04), Vector2(top, h), Vector2(0.0, h)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEG := 28
	for k in prof.size() - 1:
		var a := prof[k]
		var b := prof[k + 1]
		st.set_smooth_group(k if a.distance_to(b) > 0.2 or k < 3 else 40)
		for i in SEG:
			var c0 := Vector2.from_angle(TAU * i / SEG)
			var c1 := Vector2.from_angle(TAU * (i + 1) / SEG)
			var v := [Vector3(c0.x * a.x, a.y, c0.y * a.x), Vector3(c0.x * b.x, b.y, c0.y * b.x), Vector3(c1.x * b.x, b.y, c1.y * b.x), Vector3(c1.x * a.x, a.y, c1.y * a.x)]
			for q in [0, 2, 1, 0, 3, 2]:   # clockwise from outside, which is what Godot draws
				st.add_vertex(v[q])
	st.generate_normals()
	st.index()
	return st.commit()


## Shapes for a crashed car to bounce off. The floor and rug are in the group "floor", where cars explode.
func _collisions() -> void:
	for mi: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		var skip := false
		for word in ["Blocker", "RugFringe", "leaves"]:
			skip = skip or String(mi.name).contains(word)
		if skip or mi.name == "Shade":
			continue
		mi.create_trimesh_collision()
		var body: StaticBody3D = mi.get_child(-1)
		body.collision_layer = Racer.TRACK if mi.get_parent().name.begins_with("Track") else Racer.ROOM
		if mi.name in ["Floor", "Rug", "Driveway", "Lawn", "Road", "Sand", "Dune", "Plain"]:
			body.add_to_group("floor", true)


func _lights() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.basis = Basis.looking_at(Vector3(cos(deg_to_rad(4.0)) * cos(deg_to_rad(25.0)), -sin(deg_to_rad(25.0)), sin(deg_to_rad(4.0)) * cos(deg_to_rad(25.0))))
	sun.light_color = Color(1.0, 0.86, 0.68)
	sun.light_energy = 5.5
	sun.shadow_blur = 2.0  # fixed blur: distance-widening blur (light_angular_distance) cost up to 18 ms a frame and leaked light
	sun.light_specular = 0.35  # full strength whites out the track where it faces the window
	sun.light_bake_mode = Light3D.BAKE_DYNAMIC
	sun.shadow_enabled = true
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 2.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 80
	if level.id == "living_room":   # the other levels start from this sun too, and in the Attic less lets the light through
		sun.set_meta("low_reach", 60)
	sun.directional_shadow_split_1 = 0.07
	sun.directional_shadow_split_2 = 0.18
	sun.directional_shadow_split_3 = 0.42
	room.add_child(sun)

	var gi := LightmapGI.new()
	gi.name = "LightmapGI"
	gi.quality = LightmapGI.BAKE_QUALITY_MEDIUM  # HIGH ran 3 min flat out and the RX 580 dropped off the bus (2026-12-28)
	gi.bounces = 4
	gi.directional = true
	gi.interior = true
	gi.texel_scale = 1.0
	gi.environment_mode = LightmapGI.ENVIRONMENT_MODE_CUSTOM_COLOR
	gi.environment_custom_color = Color(0.80, 0.89, 1.0)
	gi.environment_custom_energy = 7.0
	gi.generate_probes_subdiv = LightmapGI.GENERATE_PROBES_SUBDIV_16
	room.add_child(gi)   # use_track gives it the light

	var probe := ReflectionProbe.new()
	probe.name = "RoomReflection"
	probe.position = Vector3(0, 13, 0)
	probe.size = Vector3(60.5, 26.2, 50.5)
	probe.origin_offset = Vector3(-4, -6, -4)
	probe.box_projection = true
	probe.interior = true
	probe.enable_shadows = true
	probe.max_distance = 200
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	room.add_child(probe)

	var env := Environment.new()
	var sky := Sky.new()
	var pano := ShaderMaterial.new()
	pano.shader = load("res://environments/window_sky.gdshader")
	pano.set_shader_parameter("panorama", load("res://assets/hdri/suburban_garden.hdr"))
	pano.set_shader_parameter("low_gamma", 0.65)   # the full correction washes it out beside High
	sky.sky_material = pano
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.sky_rotation = Vector3(0, deg_to_rad(100), 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.tonemap_white = 5.0
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 2.2
	env.ssao_light_affect = 0.08
	env.ssr_enabled = true
	env.ssr_max_steps = 24
	env.ssr_depth_tolerance = 0.3
	env.glow_enabled = true
	env.glow_intensity = 0.25
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.8
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.0022
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_length = 70
	env.volumetric_fog_gi_inject = 0.4
	env.volumetric_fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.08
	var we := WorldEnvironment.new()
	we.name = "Environment"
	we.environment = env
	room.add_child(we)
	room.add_child(_dust())


## Motes that only show where sunlight catches them.
func _dust() -> GPUParticles3D:
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = Vector3(26, 10, 20)
	move.gravity = Vector3(0, -0.02, 0)
	move.initial_velocity_max = 0.25
	move.spread = 180
	move.turbulence_enabled = true
	move.turbulence_noise_strength = 0.25
	move.turbulence_noise_scale = 3.0
	move.scale_min = 0.4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 0.97, 0.9, 0.4)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.metallic_specular = 0.0
	mat.backlight_enabled = true
	mat.backlight = Color(0.8, 0.75, 0.65)
	var mote := SphereMesh.new()
	mote.radius = 0.009
	mote.height = 0.018
	mote.radial_segments = 6
	mote.rings = 3
	mote.material = mat
	var dust := GPUParticles3D.new()
	dust.name = "Dust"
	dust.amount = 900
	dust.lifetime = 24
	dust.preprocess = 24
	dust.position = Vector3(-6, 10.5, 0)
	dust.visibility_aabb = AABB(Vector3(-32, -14, -26), Vector3(64, 28, 52))
	dust.process_material = move
	dust.draw_pass_1 = mote
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return dust
