extends "build_garage.gd"
## Assembles environments/server_room.scn from what blender/server_room.py makes and the track. The garage's script has the
## helpers for setting things down.
## Run: godot --headless --path . -s tools/build_server_room.gd      Takes "-- --bake=4" too, for tools/bake.sh

const SUN := Vector3(-0.30, -0.85, -0.42)   # the lamps in the ceiling, as one light that throws shadows. It comes in through the ceiling
const COARSE := {"Floor": 0.6, "WallBack": 1.2, "WallFront": 2.0, "WallRight": 1.2, "WallLeft": 1.2}   # so big that they'd take most of the bake
const PROBES := ["RackDoor", "Chair", "Doors", "RackHinges", "RackRims", "Cabinet", "Plugs", "Cable", "Plates", "Sockets", "Bays", "Pulls", "Blink", "Tray", "Ink", "Whiteboard",
	"Room", "Door", "AirCon", "PC", "FanGlow", "Key", "Mouse", "Mug", "Coffee", "Monitor", "Screen", "Drawer", "DeskFrame", "DrumBolts", "DrumCable", "Ceiling", "Lamps"]   # too thin or too many for a lightmap. And the ceiling, or no light comes in


func _init() -> void:
	level = Level.all.filter(func(l: Level) -> bool: return l.layout == ServerRoomLayout)[0]


func _materials() -> void:
	super()
	mats.floor = _flat(Color(0.60, 0.63, 0.66), 0.42)
	mats.floor.albedo_texture = _tiles()
	mats.floor.uv1_scale = Vector3.ONE / 0.6   # a tile every 60 cm
	mats.floor.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mats.wall = _pbr("painted_plaster_wall", 0.3, 1.0, Color(0.66, 0.70, 0.73), 0.4)
	mats.wall.albedo_texture = null
	mats.ceiling = _flat(Color(0.70, 0.72, 0.74), 0.95)
	mats.band = _flat(Color(0.03, 0.16, 0.34), 0.5)
	mats.trim = _flat(Color(0.33, 0.35, 0.37), 0.5)
	mats.oak = _pbr("oak_veneer_01", 0.9, 0.7, Color(1.0, 0.94, 0.86), 0.6)
	mats.ply = _pbr("plywood", 0.9, 1.0, Color(1.35, 1.25, 1.1))
	mats.rack = _flat(Color(0.042, 0.045, 0.050), 0.5)
	mats.rim = _flat(Color(0.16, 0.17, 0.18), 0.45, 0.4)
	mats.unit = _flat(Color(0.085, 0.09, 0.10), 0.45)
	mats.bay = _flat(Color(0.045, 0.047, 0.052), 0.4)
	mats.board = _flat(Color(0.015, 0.05, 0.035), 0.5)
	mats.black = _flat(Color(0.032, 0.033, 0.037), 0.45)
	mats.keys = _flat(Color(0.10, 0.105, 0.115), 0.6)
	mats.door = _flat(Color(0.50, 0.53, 0.56), 0.38, 0.55)
	mats.steel = _flat(Color(0.60, 0.62, 0.64), 0.36, 0.8)
	mats.chrome = _flat(Color(0.74, 0.75, 0.77), 0.25, 0.9)
	mats.frame = _flat(Color(0.74, 0.75, 0.76), 0.4)
	mats.drawer = _flat(Color(0.68, 0.70, 0.71), 0.45)
	for metal: String in ["door", "steel", "chrome", "rim"]:
		mats[metal].disable_specular_occlusion = true   # or metal is black in dim places, once baked
	mats.white = _flat(Color(0.88, 0.89, 0.90), 0.4)
	mats.seat = _flat(Color(0.025, 0.15, 0.17), 0.85)
	mats.mug = _flat(Color(0.62, 0.05, 0.03), 0.25)
	mats.coffee = _flat(Color(0.05, 0.02, 0.008), 0.15)
	mats.glass = _flat(Color(0.03, 0.05, 0.06, 0.22), 0.06)
	mats.glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mats.lamp = _flat(Color(0.9, 0.95, 1.0), 0.6)
	mats.lamp.emission_enabled = true
	mats.lamp.emission = Color(0.92, 0.97, 1.0)
	mats.lamp.emission_energy_multiplier = 3.0
	for cable: Array in [["cableb", Color(0.02, 0.16, 0.60)], ["cabley", Color(0.90, 0.58, 0.02)], ["cabler", Color(0.62, 0.03, 0.02)], ["cableg", Color(0.03, 0.38, 0.10)]]:
		mats[cable[0]] = _flat(cable[1], 0.42)
	mats.blink = ShaderMaterial.new()
	mats.blink.shader = load("res://effects/blink.gdshader")
	mats.code = ShaderMaterial.new()
	mats.code.shader = load("res://effects/typing_code.gdshader")
	for named in ["code", "lengths"]:
		mats.code.set_shader_parameter(named, load("res://assets/server_room/code.png"))


## One tile of a raised floor: fine specks, and a dark gap round it.
func _tiles() -> ImageTexture:
	const SIZE := 512
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var one := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for y in SIZE:
		for x in SIZE:
			var edge := mini(mini(x, SIZE - 1 - x), mini(y, SIZE - 1 - y))
			var speck := rng.randf()
			var tone := 0.80 + 0.07 * rng.randf() + (0.13 if speck > 0.985 else -0.20 if speck < 0.02 else 0.0)
			one.set_pixel(x, y, Color.WHITE * (tone * (0.25 if edge < 3 else 1.08 if edge < 6 else 1.0)))
	one.generate_mipmaps()
	return ImageTexture.create_from_image(one)


func _shell(_model := "") -> void:
	super("res://assets/server_room/server_room.glb")
	for part: MeshInstance3D in room.get_node("Shell").get_children():
		var named := String(part.name)
		if PROBES.any(func(word: String) -> bool: return named.begins_with(word)):
			part.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		if named.begins_with("Blocker"):
			part.mesh = part.mesh.duplicate()
			part.mesh.lightmap_unwrap(Transform3D.IDENTITY, 4.0)
		if COARSE.has(named):
			part.mesh = part.mesh.duplicate()
			part.mesh.lightmap_unwrap(Transform3D.IDENTITY, COARSE[named])
		for word in ["Floor", "Ceiling", "Wall", "Blocker", "Lamps", "Blink", "Screen", "FanGlow", "Ink", "Room", "RackDoorGlass", "DoorsGlass", "PCGlass", "Tray"]:   # the light comes from above the ceiling
			if named.begins_with(word):
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if named == "TrayShade":   # a plain shadow, over the streaks that the contact shadows make of the rungs on High
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		if named in ["Blink", "Screen", "FanGlow", "InkWords", "RoomWords"]:
			part.lod_bias = 128   # or small lamps go out far away
		if named.begins_with("RackDoor") or named.begins_with("Chair"):   # scripts/rack_door.gd moves them
			part.set_meta("still", part.transform)
			part.add_to_group("moves", true)
			part.transform = RackDoor.door_at(INF) if named.begins_with("RackDoor") else RackDoor.chair_at(INF)


func _furniture() -> void:
	_put("security_camera_01", Vector3(40, 31, -35.6), 180, 1.3, false)
	_put("fire_alarm", Vector3(48.9, 16, 2), -90, 1.6, false)
	_put("utility_box_01", Vector3(48.9, 9, -6), -90, 1.0, false)
	_put("wall_clock", Vector3(-20, 30, -35.9), 0, 2.2, false)
	_rest("korean_fire_extinguisher_01", Vector3(46.8, 0, 4), Vector3(0, -90, 0), 1.0)
	_rest("hand_truck", Vector3(45, 0, 53), Vector3(0, -115, 0), 0.9)
	_rest("cardboard_box_01", Vector3(43, 0, 47), Vector3(0, 12, 0), 1.5)
	_rest("cardboard_box_01", Vector3(-44, 0, -29), Vector3(0, -14, 0), 1.3)
	_rest("cardboard_box_01", Vector3(-43.6, 3.9, -29.4), Vector3(0, 20, 0), 1.0)
	_rest("office_notepads", Vector3(18, ServerRoomLayout.DESK, -28.4), Vector3(0, 14, 0), 1.0)
	_rest("rubber_duck_toy", Vector3(18.4, ServerRoomLayout.DESK, -24.8), Vector3(0, -35, 0), 0.6)   # every programmer explains their code to one


func _struts(_lanes: int) -> void:
	pass


func _lights() -> void:
	super()
	var sun: DirectionalLight3D = room.get_node("Sun")
	sun.basis = Basis.looking_at(SUN)
	sun.light_color = Color(0.93, 0.97, 1.0)
	sun.light_energy = 1.9
	sun.directional_shadow_max_distance = 130
	sun.set_meta("low", 0.95)
	sun.set_meta("low_reach", 120.0)
	var gi: LightmapGI = room.get_node("LightmapGI")
	gi.environment_custom_energy = 1.1   # the whole ceiling is open to it
	gi.environment_custom_color = Color(0.92, 0.97, 1.0)
	var probe: ReflectionProbe = room.get_node("RoomReflection")
	probe.position = Vector3(0, 23, 18)
	probe.size = Vector3(98.5, 46.5, 108.5)
	probe.origin_offset = Vector3(0, -10, 0)
	var env: Environment = room.get_node("Environment").environment
	if not ResourceLoader.exists(level.light_data(2)):
		env.ambient_light_color = Color(0.90, 0.95, 1.0)
		env.ambient_light_energy = 0.75
	env.volumetric_fog_density = 0.0006
	env.set_meta("low_haze", Color(0.66, 0.72, 0.78))
	env.set_meta("low_haze_density", 0.0006)
	(room.get_node("Dust") as GPUParticles3D).position = Vector3(0, 12, 0)
	if Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--bake=")):
		_probes()


## Where a bake measures the light for cars and small things: along the track, and all over the room. Left to itself, Godot would
## also measure it inside the racks.
func _probes() -> void:
	(room.get_node("LightmapGI") as LightmapGI).generate_probes_subdiv = LightmapGI.GENERATE_PROBES_DISABLED
	var holder := Node3D.new()
	holder.name = "Probes"
	room.add_child(holder)
	var solid: Array[AABB] = [AABB(Vector3(-38, 0, -14), Vector3(10, 22, 26)), AABB(Vector3(-38, 0, 61), Vector3(44, 22, 11)), AABB(Vector3(-17, 0, -23), Vector3(14, 22, 10)),
			AABB(Vector3(-40, 0, 20), Vector3(12, 7, 12)), AABB(Vector3(27, 7, -25), Vector3(6, 12, 11))]   # the racks, the cabinets, the drum and the PC
	var track := level.track(showing)
	var spots: Array[Vector3] = []
	for i in roundi(track.length / 4):
		spots.append(track.pose(4.0 * i) * Vector3.UP)
	var on_track := spots.duplicate()
	for x in range(-45, 46, 9):
		for z in range(-32, 70, 9):
			for y: float in [1.0, 5.0, 10.0, 18.0, 30.0, 43.0]:
				var spot := Vector3(x, y, z)
				if not solid.any(func(box: AABB) -> bool: return box.has_point(spot)) and on_track.all(func(p: Vector3) -> bool: return p.distance_to(spot) > 3.5):
					spots.append(spot)
	for spot in spots:
		var probe := LightmapProbe.new()
		probe.position = spot
		holder.add_child(probe, true)
