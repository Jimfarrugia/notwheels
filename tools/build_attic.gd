extends "build_garage.gd"
## Assembles environments/attic.scn from what blender/attic.py makes, old furniture and the track. The garage's script has
## the helpers for setting things down.
## Run: godot --headless --path . -s tools/build_attic.gd      Takes "-- --bake=4" too, for tools/bake.sh

const SUN := Vector3(-0.36, -0.62, 0.70)   # the way it shines: in at the far window onto the hatch, and at the skylights onto the start


func _init() -> void:
	level = Level.all.filter(func(l: Level) -> bool: return l.layout == AtticLayout)[0]


func _materials() -> void:
	super()
	mats.floor = _pbr("wood_planks", 0.62, 1.0, Color(1.3, 1.3, 1.28), 1.2)
	mats.boards = _pbr("old_planks_02", 0.5, 1.0, Color(1.45, 1.33, 1.18), 1.2)
	mats.beam = _pbr("rough_wood", 0.8, 1.0, Color(1.35, 1.15, 0.92), 1.0)
	mats.wall = _pbr("painted_plaster_wall", 0.5, 1.0, Color(1.25, 1.12, 0.94), 0.8)
	mats.paper = _pbr("painted_plaster_wall", 0.5, 1.0, Color(1.45, 1.25, 0.90), 0.3)
	mats.brick = _pbr("red_brick", 0.75, 1.0, Color(1.05, 0.98, 0.92), 1.3)
	mats.carpet = _pbr("poly_wool_herringbone", 2.6, 1.0, Color(0.95, 0.20, 0.16), 1.6)
	mats.carpet.cull_mode = BaseMaterial3D.CULL_DISABLED
	mats.linen = _pbr("rough_linen", 2.0, 1.0, Color(1.15, 1.02, 0.84), 0.8)
	mats.ticking = _pbr("rough_linen", 1.0, 1.0, Color(1.25, 1.18, 1.02), 0.8)
	mats.ticking.albedo_texture = _stripes()
	mats.ticking.uv1_scale = Vector3(1, 9, 1)
	mats.ticking.normal_enabled = false
	mats.piping = _flat(Color(0.12, 0.17, 0.30), 0.9)
	mats.table = _flat(Color(0.04, 0.26, 0.17), 0.6)
	mats.white = _flat(Color(0.80, 0.80, 0.76), 0.7)
	mats.timber = _pbr("wood_planks", 1.2, 1.0, Color(1.1, 0.9, 0.7))


## One stripe of a mattress cover: a broad blue one between two thin ones.
func _stripes() -> ImageTexture:
	var one := Image.create_empty(4, 128, false, Image.FORMAT_RGB8)
	for y in 128:
		var blue := (y > 44 and y < 84) or (y > 30 and y < 36) or (y > 92 and y < 98)
		for x in 4:
			one.set_pixel(x, y, Color(0.20, 0.27, 0.42) if blue else Color(0.80, 0.76, 0.66))
	one.generate_mipmaps()
	return ImageTexture.create_from_image(one)


func _shell(_model := "") -> void:
	super("res://assets/attic/attic.glb")


func _furniture() -> void:
	# Between the two straights
	_put("treasure_chest", Vector3(-15.5, 0, 17.6), 14)
	_put("cardboard_box_01", Vector3(-6, 0, 18.4), -12, 1.0)
	_rest("vintage_suitcase", Vector3(2.4, 0, 15.6), Vector3(-90, 188, 0), 1.0, ["_01_"])
	_books(Vector3(17.6, 0, 18.4), 5, 20)
	_put("mousetrap", Vector3(8.6, 0, 19.6), 65, 1.0, false)

	# Holding up the table and the mattress
	_put("wooden_crate_02", Vector3(-35.6, 0, 21), 0)
	_put("cardboard_box_01", Vector3(-35.8, 0, 9), 84, 1.2)
	_put("cardboard_box_01", Vector3(35, 0, 4), 92, 1.35)
	_put("cardboard_box_01", Vector3(35, 0, -3), 86, 1.3)

	# Along the far end, under and beside the window
	_put("GothicCabinet_01", Vector3(-18, 0, -15.8), 0, 0.7)
	_put("vintage_grandfather_clock_01", Vector3(1.6, 0, -17.2), -4, 0.95)
	_put("wooden_crate_02", Vector3(11, 0, -16.2), 93)
	_put("Television_01", Vector3(9.4, 4.62, -16.6), 12, 0.85)
	_put("filmstrip_projector_8mm", Vector3(14.6, 4.62, -16.2), 100, 0.9, false)
	_rest("Ukulele_01", Vector3(17.7, 0, -15.6), Vector3(-14, 20, 0))
	_put("cardboard_box_01", Vector3(31.4, 0, -16.6), 10, 1.2)

	# By the chimney and along the walls
	_rest("fancy_picture_frame_02", Vector3(-6, 0, 0.75), Vector3(-10, 4, 0), 0.62)
	_rest("ornate_mirror_01", Vector3(-31.6, 0, -13.2), Vector3(-12, 55, 0), 1.3)
	_put("spinning_wheel_01", Vector3(-28, 0, -7.5), 130)

	# In front, where the menu and the replay look from
	_put("Rockingchair_01", Vector3(24.5, 0, 34), 215)
	_rest("vintage_suitcase", Vector3(-28.5, 0, 34.5), Vector3(0, 70, 0), 1.0, ["_02_"])
	_put("cardboard_box_01", Vector3(-32.5, 0, 38.5), 18, 1.5)
	_put("cardboard_box_01", Vector3(-32, 4.62, 38.3), 40, 1.0)
	_put("cardboard_box_01", Vector3(33.5, 0, 27.5), -14, 1.4)
	_books(Vector3(15.5, 0, 36.5), 3, 75)


## A pile of encyclopedias.
func _books(at: Vector3, high: int, yaw: float) -> void:
	var books := _flatten("res://assets/models/book_encyclopedia_set_01/book_encyclopedia_set_01.gltf")
	var box: AABB = books[0][1].get_aabb()
	var holder := Node3D.new()
	holder.name = "Books"
	room.add_child(holder, true)
	for i in high:
		var turn := Basis(Vector3.UP, deg_to_rad(yaw + [0, 14, -9, 21, 5][i])) * Basis(Vector3.BACK, PI / 2) * 1.4
		_mesh(books[i * 2 % books.size()][1], Transform3D(turn, at + Vector3.UP * box.size.x * 1.4 * (i + 0.5) - turn * box.get_center()), holder, "Book")


## Pillars, and through the hatch the track hangs from bars laid across it.
func _supports(lanes: int) -> void:
	super(lanes)
	var holder: Node3D = room.get_node("Supports%d" % lanes)
	for part in holder.get_children():
		if part.name.begins_with("Strut"):   # the garage's
			part.free()
	var track := level.track(lanes)
	var half := Track.half_width(lanes) + 0.06
	for x: float in [2, 5.7, 9.4, 13]:
		var s := 0.0
		while track.pose(s).origin.distance_to(Vector3(x, track.pose(s).origin.y, AtticLayout.MIDDLE)) > 0.06:
			s += 0.05
		var p := track.pose(s)
		var bar := BoxMesh.new()
		bar.size = Vector3(0.3, 0.16, AtticLayout.HATCH.size.y + 1.4)
		_mesh(bar, Transform3D(Basis.IDENTITY, Vector3(x, 0.22, AtticLayout.MIDDLE)), holder, "Bar", false, mats.clip)
		var under := BoxMesh.new()   # which the track lies on
		under.size = Vector3(2 * half + 0.2, 0.07, 0.3)
		_mesh(under, p * Transform3D(Basis.IDENTITY, Vector3(0, -Track.BASE - 0.09, 0)), holder, "Cradle", false, mats.clip)
		for side: float in [-half, half]:
			var foot := p * Vector3(side, -Track.BASE - 0.1, 0)
			var rod := CylinderMesh.new()
			rod.top_radius = 0.05
			rod.bottom_radius = 0.05
			rod.height = 0.22 - foot.y
			rod.radial_segments = 10
			rod.rings = 1
			_mesh(rod, Transform3D(Basis.IDENTITY, foot + Vector3.UP * rod.height / 2), holder, "Rod", false, mats.clip)


func _collisions() -> void:
	super()
	room.get_node("Shell/LandingFloor").get_child(-1).add_to_group("floor", true)


func _lights() -> void:
	super()
	var sun: DirectionalLight3D = room.get_node("Sun")
	sun.basis = Basis.looking_at(SUN.normalized())
	sun.light_energy = 5.5
	sun.set_meta("low", 4.5)
	sun.set_meta("low_reach", 65)
	sun.set_meta("low_bias", 4.5)   # or the rails get ragged shadows of themselves
	var lamp := OmniLight3D.new()   # on the landing, out of sight above the ceiling's edge
	lamp.name = "LandingLight"
	lamp.position = Vector3(24, -6, 14)
	lamp.light_color = Color(1.0, 0.80, 0.55)
	lamp.light_energy = 7
	lamp.omni_range = 46
	lamp.light_bake_mode = Light3D.BAKE_STATIC
	room.add_child(lamp)
	(room.get_node("LightmapGI") as LightmapGI).environment_custom_energy = 6.0
	var probe: ReflectionProbe = room.get_node("RoomReflection")
	probe.position = Vector3(0, 13, 13)
	probe.size = Vector3(79, 80, 68)
	probe.origin_offset = Vector3(0, 6, 6)
	var env: Environment = room.get_node("Environment").environment
	if not ResourceLoader.exists(level.light_data(2)):
		env.ambient_light_color = Color(0.98, 0.97, 0.95)
		env.ambient_light_energy = 1.3
	env.volumetric_fog_density = 0.004   # shafts of light
	env.set_meta("low_haze_density", 0.0013)
	var dust: GPUParticles3D = room.get_node("Dust")
	dust.position = Vector3(0, 12, 10)
