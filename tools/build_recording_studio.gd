extends "build_garage.gd"
## Assembles environments/recording_studio.scn from what blender/recording_studio.py makes and the track. The garage's script has the
## helpers for setting things down.
## Run: godot --headless --path . -s tools/build_recording_studio.gd      Takes "-- --bake=4" too, for tools/bake.sh

const PRINTS := "res://assets/recording_studio/"
const SUN := Vector3(0.35, -0.80, -0.45)   # the way the lamps at the front shine. The walls and ceiling are sheets that only block light from inside
const COARSE := {"Floor": 0.5, "Ceiling": 2.0, "WallBack": 1.0, "WallFront": 2.0, "WallRight": 1.0, "WallLeft": 1.5}   # so big that they'd take most of the bake
const BAKED := ["Floor", "Ceiling", "Wall", "Rug", "Skirting", "ControlRoom", "Frame", "Door_door", "Door_wood", "Foam", "Hung_sail", "tolex", "Cases_black", "Cases_navy"]   # the rest is too thin or too many for a lightmap


func _init() -> void:
	level = Level.all.filter(func(l: Level) -> bool: return l.layout == RecordingStudioLayout)[0]


func _materials() -> void:
	super()
	mats.floor = _pbr("wood_floor", 0.28, 0.75, Color(0.92, 0.90, 0.92), 0.7)
	mats.wall = _pbr("painted_plaster_wall", 0.3, 1.0, Color(0.44, 0.40, 0.41), 0.4)
	mats.wall.albedo_texture = null
	mats.felt = _flat(Color(0.035, 0.03, 0.03), 1.0)
	mats.slat = _pbr("wood_floor", 0.6, 0.8, Color(1.10, 1.25, 1.45), 0.6)
	mats.wood = _pbr("wood_floor", 0.6, 0.7, Color(1.0, 0.80, 0.60), 0.6)
	mats.door = _flat(Color(0.16, 0.19, 0.22), 0.45)
	mats.trim = _flat(Color(0.10, 0.09, 0.09), 0.5)
	mats.ceiling = _flat(Color(0.30, 0.29, 0.30), 0.95)
	mats.sail = _flat(Color(0.62, 0.58, 0.52), 0.95)
	mats.foam = _flat(Color(0.075, 0.08, 0.095), 1.0)
	mats.control = _glowing(Color(1.0, 0.72, 0.44), 0.35)
	mats.control.albedo_color = Color(0.62, 0.5, 0.38)
	mats.screen = _glowing(Color(0.25, 0.55, 0.75), 0.8)
	mats.lamp = _glowing(Color(1.0, 0.88, 0.70), 6.0)
	mats.glow = _glowing(Color(1.0, 0.62, 0.15), 2.0)
	mats.led = _glowing(Color(1.0, 0.06, 0.02), 3.0)
	mats.green_led = _glowing(Color(0.15, 1.0, 0.2), 1.6)
	mats.shade = _flat(Color(0.05, 0.05, 0.055), 0.4, 0.3)
	# What is printed
	mats.posters = _printed("posters.jpg", 0.75)
	mats.pedals = _printed("pedals.jpg", 0.42)
	mats.rug = _printed("rugs.jpg", 1.0)
	mats.fringe = _flat(Color(0.72, 0.64, 0.50), 1.0)
	mats.cloth = _printed("cloth.png", 0.95)
	mats.cloth_dark = _printed("cloth.png", 0.95)
	mats.cloth_dark.albedo_color = Color(0.42, 0.42, 0.42)
	# The drums
	mats.brass = _printed("grooves.png", 0.3)
	mats.brass.albedo_color = Color(0.98, 0.72, 0.30)
	mats.brass.metallic = 0.75
	mats.brass.disable_specular_occlusion = true   # or metal is black in dim places, once baked
	mats.brass.cull_mode = BaseMaterial3D.CULL_DISABLED
	mats.chrome = _metal(Color(0.78, 0.79, 0.81), 0.2)
	mats.steel = _metal(Color(0.58, 0.59, 0.61), 0.38)
	mats.corner = _metal(Color(0.50, 0.50, 0.51), 0.35)
	mats.shell = _lacquer(Color(0.015, 0.24, 0.29))
	mats.shell_dark = _lacquer(Color(0.010, 0.12, 0.15))
	mats.head = _flat(Color(0.86, 0.84, 0.79), 0.55)
	# Amplifiers and instruments
	mats.tolex = _pbr("fabric_leather_01", 2.6, 0.8, Color(0.10, 0.10, 0.108), 1.0)
	mats.tolex.albedo_texture = null
	mats.gold = _metal(Color(0.80, 0.60, 0.27), 0.35)
	mats.cone = _flat(Color(0.075, 0.075, 0.08), 0.7)
	mats.maple = _flat(Color(0.74, 0.50, 0.25), 0.35)
	mats.rosewood = _flat(Color(0.10, 0.05, 0.03), 0.6)
	mats.black = _flat(Color(0.06, 0.06, 0.066), 0.42)
	mats.rubber = _flat(Color(0.05, 0.05, 0.054), 0.8)
	mats.white = _flat(Color(0.88, 0.87, 0.82), 0.4)
	for paint: Array in [["orange_paint", Color(0.85, 0.24, 0.02)], ["green", Color(0.03, 0.30, 0.13)], ["white_paint", Color(0.86, 0.83, 0.74)], ["blue", Color(0.04, 0.16, 0.48)],
			["sunburst", Color(0.62, 0.20, 0.03)], ["cream", Color(0.85, 0.74, 0.50)], ["red", Color(0.62, 0.03, 0.03)], ["navy", Color(0.05, 0.08, 0.17)], ["orange", Color(0.9, 0.35, 0.03)]]:
		if paint[0] != "orange":   # that is the track's. The few knobs in the control room share it
			mats[paint[0]] = _lacquer(paint[1])


func _printed(file: String, rough: float) -> StandardMaterial3D:
	var look := _flat(Color.WHITE, rough)
	look.albedo_texture = load(PRINTS + file)
	look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return look


func _metal(colour: Color, rough: float) -> StandardMaterial3D:
	var look := _flat(colour, rough, 0.85)
	look.disable_specular_occlusion = true
	return look


func _lacquer(colour: Color) -> StandardMaterial3D:
	var look := _flat(colour, 0.3)
	look.clearcoat_enabled = true
	look.clearcoat = 0.6
	look.clearcoat_roughness = 0.1
	return look


func _glowing(colour: Color, strength: float) -> StandardMaterial3D:
	var look := _flat(colour * 0.4, 0.6)
	look.emission_enabled = true
	look.emission = colour
	look.emission_energy_multiplier = strength
	return look


func _shell(_model := "") -> void:
	super(PRINTS + "recording_studio.glb")
	for part: MeshInstance3D in room.get_node("Shell").get_children():
		var named := String(part.name)
		if named.begins_with("RugFringe") or not BAKED.any(func(word: String) -> bool: return named.contains(word)):
			part.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		if COARSE.has(named):
			part.mesh = part.mesh.duplicate()
			part.mesh.lightmap_unwrap(Transform3D.IDENTITY, COARSE[named])
		if COARSE.has(named) or ["Slats", "Skirting", "Hung", "RugFringe", "Control", "Foam", "Posters", "Door"].any(func(word: String) -> bool: return named.begins_with(word)):
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # the lamps' light comes from beyond these
		if named.begins_with("Crash"):   # scripts/crash_cymbal.gd moves it
			part.set_meta("still", part.transform)
			part.add_to_group("moves", true)
			part.layers = ToyCar.VISUAL_LAYER   # no scorch marks on it


func _furniture() -> void:
	_put("sofa_03", Vector3(-8, 0, 59), 180)
	_put("modern_coffee_table_01", Vector3(-8, 0, 49), 0)
	_rest("Ukulele_01", Vector3(-4, 5.6, 58), Vector3(-70, 0, 0), 1.0)
	_rest("boombox", Vector3(-10, 3.9, 49), Vector3(0, 160, 0), 0.8)
	_put("potted_plant_01", Vector3(8, 0, 61), 40, 1.5, false)
	_put("potted_plant_01", Vector3(-35.5, 0, -27.5), 130, 1.5, false)


func _struts(_lanes: int) -> void:
	pass


func _collisions() -> void:
	super()
	(room.get_node("Shell/RugGuitars").get_child(-1) as StaticBody3D).add_to_group("floor", true)
	for thing: Node in room.get_node("Shell").get_children().filter(func(n: Node) -> bool: return n.is_in_group("moves")):
		for body in thing.find_children("*", "StaticBody3D", true, false):   # it would move into the car it has just hit
			body.free()


func _lights() -> void:
	super()
	var sun: DirectionalLight3D = room.get_node("Sun")
	sun.basis = Basis.looking_at(SUN)
	sun.light_color = Color(1.0, 0.88, 0.73)
	sun.light_energy = 2.6
	sun.directional_shadow_max_distance = 110
	sun.shadow_contact_shadows_allow = false   # they're drawn from the picture, so the sails and lamps threw them on the walls although they cast none
	sun.set_meta("low", 1.9)
	sun.set_meta("low_reach", 100.0)
	(room.get_node("LightmapGI") as LightmapGI).environment_custom_energy = 1.0   # no sky gets in
	var probe: ReflectionProbe = room.get_node("RoomReflection")
	probe.position = Vector3(1, 21, 17.5)
	probe.size = Vector3(80.5, 42.5, 97.5)
	probe.origin_offset = Vector3(0, -9, -8)
	var env: Environment = room.get_node("Environment").environment
	if not ResourceLoader.exists(level.light_data(2)):
		env.ambient_light_color = Color(1.0, 0.95, 0.93)
		env.ambient_light_energy = 0.8
	env.volumetric_fog_density = 0.0008   # you look much further than in a room
	env.set_meta("low_haze", Color(0.62, 0.55, 0.50))
	env.set_meta("low_haze_density", 0.0006)
	var dust: GPUParticles3D = room.get_node("Dust")
	dust.position = Vector3(0, 11, 4)
	if Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--bake=")):
		_probes()


## Where a bake measures the light for cars and small things: along the track, and all over the open floor. Left to itself, Godot would
## also measure it in the dark inside the amplifiers and the drums.
func _probes() -> void:
	(room.get_node("LightmapGI") as LightmapGI).generate_probes_subdiv = LightmapGI.GENERATE_PROBES_DISABLED
	var holder := Node3D.new()
	holder.name = "Probes"
	room.add_child(holder)
	var track := level.track(showing)
	var spots: Array[Vector3] = []
	for i in roundi(track.length / 4):
		spots.append(track.pose(4.0 * i) * Vector3.UP)
	var on_track := spots.duplicate()
	for x in range(-38, 41, 7):
		for z in range(-30, 65, 7):
			for y: float in [1.0, 7.0, 14.0, 24.0, 36.0]:
				var spot := Vector3(x, y, z)
				var behind := y < 20 and (x < -33 or x > 35 or z < -23)   # inside or behind the amplifiers
				if not behind and on_track.all(func(p: Vector3) -> bool: return p.distance_to(spot) > 3.5):
					spots.append(spot)
	for spot in spots:
		var probe := LightmapProbe.new()
		probe.position = spot
		holder.add_child(probe, true)
