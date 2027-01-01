extends "build_garage.gd"
## Assembles environments/laundry.scn from what blender/laundry.py makes, bottles and the track. The garage's script has the
## helpers for setting things down.
## Run: godot --headless --path . -s tools/build_laundry.gd      Takes "-- --bake=4" too, for tools/bake.sh

const SUN := Vector3(0.84, -0.47, -0.27)   # the way it shines: in at the left windows, and along behind the machines

const PROBES := ["Washing", "Basket", "Sock", "Peg", "Hoses", "Cables", "Plugs", "Screws", "DialMarks", "WasherName", "DryerName", "DryerHose", "DoorGlass", "HandTowel", "Hook",
		"Copper", "Taps", "Handle", "Tap", "SinkHandles", "Drain"]


func _init() -> void:
	level = Level.all.filter(func(l: Level) -> bool: return l.layout == LaundryLayout)[0]


func _materials() -> void:
	super()
	mats.floor = _pbr("floor_tiles_06", 0.75, 0.55, Color.WHITE, 0.6)   # tiles of 33 cm
	mats.floor.albedo_texture = load("res://assets/laundry/tiles.jpg")
	mats.wall = _pbr("painted_plaster_wall", 0.5, 1.0, Color(0.70, 0.77, 0.78), 0.5)
	mats.wall.albedo_texture = null   # freshly painted: only its bumps show
	mats.tiles = _pbr("square_tiles_03", 0.8, 0.5, Color(0.86, 0.87, 0.85), 0.8)
	mats.tiles.albedo_texture = null
	mats.trim = _flat(Color(0.86, 0.86, 0.83), 0.4)
	mats.enamel = _flat(Color(0.86, 0.87, 0.88), 0.22)
	mats.gloss = _flat(Color(0.025, 0.027, 0.032), 0.12)
	mats.display = _flat(Color(0.02, 0.05, 0.06), 0.1)
	mats.display.emission_enabled = true
	mats.display.emission = Color(0.05, 0.30, 0.34)
	mats.rubber = _flat(Color(0.12, 0.125, 0.13), 0.65)
	mats.chrome = _flat(Color(0.78, 0.79, 0.81), 0.16, 1.0)
	mats.steel = _flat(Color(0.62, 0.63, 0.65), 0.38, 0.9)
	mats.drum = _flat(Color(0.74, 0.75, 0.77), 0.33, 0.85)
	mats.drum.albedo_texture = _holes()
	mats.drum.uv1_scale = Vector3.ONE * 34   # a hole every 3 cm
	mats.drum.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mats.drum.disable_specular_occlusion = true   # or, once baked, it's black: reflections are nearly all that metal shows, and Godot dims them wherever it's dark
	mats.tub = _flat(Color(0.72, 0.74, 0.75), 0.45)
	mats.glass = _flat(Color(0.10, 0.14, 0.17, 0.42), 0.04)
	mats.glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mats.glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	mats.foil = _flat(Color(0.75, 0.75, 0.76), 0.34, 1.0)
	mats.copper = _flat(Color(0.62, 0.40, 0.30), 0.36, 1.0)
	mats.pipe = _flat(Color(0.70, 0.71, 0.70), 0.5)
	mats.red = _flat(Color(0.62, 0.04, 0.03), 0.4)
	mats.blue = _flat(Color(0.04, 0.16, 0.50), 0.4)
	mats.cabinet = _flat(Color(0.47, 0.60, 0.56), 0.42)
	mats.ceramic = _flat(Color(0.90, 0.90, 0.87), 0.14)
	mats.wood = _pbr("plywood", 0.8, 0.9, Color(1.25, 1.02, 0.80))
	mats.basket = _flat(Color(0.88, 0.87, 0.82), 0.45)
	mats.lamp = _flat(Color(0.93, 0.92, 0.88), 0.3)
	mats.terry = _cloth("terry_cloth", 3.0, Color(1.1, 1.1, 1.1))
	mats.waffle = _cloth("waffle_pique_cotton", 3.0)
	mats.gingham = _cloth("gingham_check", 2.0)
	mats.denim = _cloth("denim_fabric", 1.6)
	mats.linen = _cloth("rough_linen", 2.0, Color(1.5, 1.45, 1.35))
	mats.rose = _cloth("waffle_pique_cotton", 3.0, Color(0.92, 0.32, 0.36))
	mats.rose.albedo_texture = null   # only its weave
	mats.stripes = _cloth("rough_linen", 1.0, Color(1.1, 1.1, 1.1))
	mats.stripes.albedo_texture = _bands()
	mats.stripes.uv1_scale = Vector3(4, 14, 1)


func _cloth(called: String, uv: float, tint := Color.WHITE) -> StandardMaterial3D:
	var look := _pbr(called, uv, 1.0, tint)
	look.metallic_specular = 0.2
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	return look


## The stripes of a sock.
func _bands() -> ImageTexture:
	var one := Image.create_empty(8, 32, false, Image.FORMAT_RGB8)
	for y in 32:
		for x in 8:
			one.set_pixel(x, y, Color(0.90, 0.89, 0.85) if y % 16 < 9 else Color(0.10, 0.22, 0.52))
	one.generate_mipmaps()
	return ImageTexture.create_from_image(one)


func _shell(_model := "") -> void:
	super("res://assets/laundry/laundry.glb")
	for wall: String in ["WallLeft", "WallRight"]:   # a sheet only throws a shadow from its front, so the sun shone straight through these. A bake doesn't
		room.get_node("Shell/" + wall).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	for part: MeshInstance3D in room.get_node("Shell").get_children():
		if PROBES.any(func(word: String) -> bool: return part.name.begins_with(word)):   # too thin or crumpled for a lightmap
			part.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		if part.name == "DoorGlass":
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if part.name.begins_with("Washer") or part.name in ["DoorGlass", "DoorRing", "DoorHinge"]:
			_shakes(part)


## scripts/suds.gd shakes the washer, and what stands on it. Its light stays as it was baked.
func _shakes(thing: Node3D) -> void:
	thing.set_meta("still", thing.transform)
	thing.add_to_group("moves", true)


func _furniture() -> void:
	const TOP := 9.6   # of the washer
	const SHELF := 15.55
	_shakes(_rest("multi_cleaner_5_litre", Vector3(-3.7, TOP, -4.6), Vector3(0, 24, 0)))
	_shakes(_rest("all_purpose_cleaner", Vector3(-1.1, TOP, -5.4), Vector3(0, -16, 0)))
	_shakes(_rest("rubber_duck_toy", Vector3(0.9, TOP, -2.6), Vector3(0, 35, 0), 0.8))
	_rest("bleach_bottle", Vector3(15.0, 8.5, -7.2), Vector3(0, -30, 0))
	_rest("plunger", Vector3(19.0, 0, -11.9), Vector3(0, 20, 0))
	for thing: Array in [   # on the shelf: what, where along it, turned and scaled
			["plastic_crate_02", -3.9, 4, 0.95], ["drain_cleaner", -0.1, 12, 1.15], ["bleach_bottle", 1.6, -14, 1.0], ["bleach_bottle", 2.8, 20, 1.0],
			["all_purpose_cleaner", 4.8, 8, 1.0], ["cardboard_box_01", 8.3, 87, 0.62], ["multi_cleaner_5_litre", 11.6, -9, 1.0]]:
		_rest(thing[0], Vector3(thing[1], SHELF, -12.45), Vector3(0, thing[2], 0), thing[3])
	_put("wall_clock", Vector3(-10.5, 17, -13.98), 0, 1.5, false)
	_rest("plastic_broom", Vector3(-22.9, 0, -12.6), Vector3(0, 60, 0))
	_rest("plastic_container", Vector3(-18.5, 0, -9.6), Vector3(0, 12, 0), 0.85)
	_rest("WetFloorSign_01", Vector3(9.4, 0, 9.4), Vector3(0, -30, 0), 0.75)
	_rest("cardboard_box_01", Vector3(17.4, 0, 14.6), Vector3(0, 28, 0), 1.1)
	_rest("wicker_basket_01", Vector3(6.5, 0, 15.5), Vector3(0, 8, 0), 1.3)


## Clips between the loops and the barrel.
func _struts(lanes: int) -> void:
	var track := level.track(lanes)
	var holder: Node3D = room.get_node("Supports%d" % lanes)
	var middle := Vector2(LaundryLayout.WASHER.x, LaundryLayout.WASHER.y)
	for s in range(0, int(track.length), 2):
		var p := track.pose(s)
		if p.origin.z < -1.3 and p.origin.z > -6.6 and absf(p.origin.x - middle.x) < 3:
			for side: float in ([0.0] if lanes < 3 else [-0.5, 0.5]):
				var from := p * Vector3(side, -0.08, 0)
				var out := (Vector2(from.x, from.y) - middle).normalized() * 3.5 + middle
				_strut(from, Vector3(out.x, out.y, from.z), holder)


func _lights() -> void:
	super()
	var sun: DirectionalLight3D = room.get_node("Sun")
	sun.basis = Basis.looking_at(SUN)
	sun.light_color = Color(1.0, 0.90, 0.74)
	sun.light_energy = 5.0
	sun.set_meta("low", 3.0)
	sun.set_meta("low_reach", 45.0)   # as far as the replay sees
	sun.set_meta("low_bias", 4.0)
	(room.get_node("LightmapGI") as LightmapGI).environment_custom_energy = 8.0   # through three windows smaller than the living room's. That has 7
	var probe: ReflectionProbe = room.get_node("RoomReflection")
	probe.position = Vector3(-1.75, 12, 2.25)
	probe.size = Vector3(45, 24.2, 33)
	probe.origin_offset = Vector3(4, -3, 5)
	var lamp := OmniLight3D.new()   # the washer's own, in the top of the barrel
	lamp.name = "DrumLight"
	lamp.position = Vector3(-1.5, 4.6, -3.6)
	lamp.omni_range = 5.0
	lamp.light_color = Color(0.90, 0.96, 1.0)
	lamp.light_energy = 1.2
	lamp.light_specular = 0.3
	lamp.light_bake_mode = Light3D.BAKE_DYNAMIC
	room.add_child(lamp)
	var dust: GPUParticles3D = room.get_node("Dust")
	dust.position = Vector3(-6, 10, 2)
	(dust.process_material as ParticleProcessMaterial).emission_box_extents = Vector3(17, 9, 15)
	dust.visibility_aabb = AABB(Vector3(-20, -12, -17), Vector3(40, 24, 34))
