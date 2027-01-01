extends "build_garage.gd"
## Assembles environments/baggage_claim.scn from what blender/baggage_claim.py makes and the track. The garage's script has the
## helpers for setting things down.
## Run: godot --headless --path . -s tools/build_baggage_claim.gd      Takes "-- --bake=4" too, for tools/bake.sh

const SUN := Vector3(0.80, -0.50, -0.33)   # the way it shines: in at the left windows, across the hall
const COARSE := {"Floor": 0.6, "FloorBack": 0.9, "Ceiling": 2.0, "WallBack": 1.2, "WallFront": 2.0, "WallRight": 1.2, "WallLeft": 1.2}   # so big that they'd take most of the bake
const PROBES := ["GrabCase", "Flaps", "Trolley", "Seat", "Barrier", "Sign", "Beacon", "Hanging", "Exit", "Chute", "Cart", "Rails"]   # too thin or too many for a lightmap
const PROBES_TOO := ["Trim", "Ribs", "Words"]


func _init() -> void:
	level = Level.all.filter(func(l: Level) -> bool: return l.layout == BaggageClaimLayout)[0]
	grain = 0.065   # the longest track of all: this keeps the bakes as short as the others


func _materials() -> void:
	super()
	mats.floor = _pbr("terrazzo_tiles", 0.42, 0.42, Color(1.25, 1.42, 1.65), 0.4)
	mats.concrete = _pbr("garage_floor", 0.3, 1.0, Color(0.85, 0.87, 0.9), 0.6)
	mats.wall = _pbr("painted_plaster_wall", 0.3, 1.0, Color(0.80, 0.82, 0.82), 0.4)
	mats.wall.albedo_texture = null
	mats.backwall = _flat(Color(0.34, 0.37, 0.40), 0.8)
	mats.ceiling = _flat(Color(0.74, 0.75, 0.75), 0.95)
	mats.frame = _flat(Color(0.30, 0.32, 0.34), 0.45, 0.6)
	mats.frame.disable_specular_occlusion = true   # or metal is black in dim places, once baked
	mats.steel = _flat(Color(0.66, 0.68, 0.70), 0.34, 0.85)
	mats.steel.disable_specular_occlusion = true
	mats.chrome = _flat(Color(0.74, 0.75, 0.77), 0.25, 0.9)
	mats.belt = _pbr("rubber_tiles", 1.1, 0.9, Color(0.50, 0.51, 0.54), 0.7)
	mats.rubber = _flat(Color(0.035, 0.036, 0.04), 0.75)
	mats.black = _flat(Color(0.03, 0.03, 0.035), 0.5)
	mats.board = _flat(Color(0.018, 0.02, 0.026), 0.35)
	mats.yellow = _flat(Color(0.93, 0.62, 0.03), 0.5)
	mats.white = _flat(Color(0.92, 0.92, 0.90), 0.5)
	mats.exit = _flat(Color(0.02, 0.33, 0.14), 0.5)
	mats.door = _flat(Color(0.36, 0.44, 0.47), 0.2, 0.3)
	mats.seat = _flat(Color(0.03, 0.27, 0.32), 0.55)
	mats.glow = _glowing(Color(1.0, 0.66, 0.12), 2.2)
	mats.lamp = _glowing(Color(1.0, 0.97, 0.90), 8.0)
	for shell: Array in [["teal", Color(0.02, 0.28, 0.30)], ["red", Color(0.55, 0.035, 0.03)], ["navy", Color(0.03, 0.08, 0.24)], ["sand", Color(0.60, 0.47, 0.30)],
			["purple", Color(0.20, 0.06, 0.30)], ["green", Color(0.05, 0.25, 0.09)], ["sun", Color(0.95, 0.58, 0.02)]]:
		mats[shell[0]] = _flat(shell[1], 0.38)


func _glowing(colour: Color, strength: float) -> StandardMaterial3D:
	var look := _flat(colour * 0.4, 0.6)
	look.emission_enabled = true
	look.emission = colour
	look.emission_energy_multiplier = strength
	return look


func _shell(_model := "") -> void:
	super("res://assets/baggage_claim/baggage_claim.glb")
	for part: MeshInstance3D in room.get_node("Shell").get_children():
		var named := String(part.name)
		if PROBES.any(func(word: String) -> bool: return named.begins_with(word)) or PROBES_TOO.any(func(word: String) -> bool: return named.contains(word)):
			part.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		if named.begins_with("Blocker"):
			part.mesh = part.mesh.duplicate()
			part.mesh.lightmap_unwrap(Transform3D.IDENTITY, 4.0)
		if COARSE.has(named):
			part.mesh = part.mesh.duplicate()
			part.mesh.lightmap_unwrap(Transform3D.IDENTITY, COARSE[named])
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if named.begins_with("Floor") else GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED   # the sun would shine in through the backs of these
		if named.begins_with("GrabCase"):   # scripts/bag_grab.gd moves it
			part.set_meta("still", part.transform)
			part.add_to_group("moves", true)
			part.transform = BagGrab.bag_at(INF, false)


func _furniture() -> void:
	_put("security_camera_01", Vector3(48, 21, -15.6), 180, 1.3, false)
	_rest("korean_fire_extinguisher_01", Vector3(54.5, 0, 24), Vector3(0, -90, 0), 1.0)
	_rest("WetFloorSign_01", Vector3(-20, 0, 24), Vector3(0, 24, 0))
	_rest("cardboard_box_01", Vector3(-45, 0, -36), Vector3(0, 12, 0), 1.3)
	_rest("cardboard_box_01", Vector3(-51, 0, -38), Vector3(0, -20, 0), 1.5)
	_rest("vintage_suitcase", Vector3(-12, 0, 42), Vector3(0, 24, 0), 0.9)
	_put("potted_plant_01", Vector3(-51.5, 0, -9), 40, 2.0, false)
	_put("potted_plant_01", Vector3(-51, 0, 47), 160, 2.2, false)


func _struts(_lanes: int) -> void:
	pass


func _collisions() -> void:
	super()
	room.get_node("Shell/FloorBack").get_child(-1).add_to_group("floor", true)


func _lights() -> void:
	super()
	var sun: DirectionalLight3D = room.get_node("Sun")
	sun.basis = Basis.looking_at(SUN)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 3.6
	sun.directional_shadow_max_distance = 130
	sun.set_meta("low", 2.2)
	sun.set_meta("low_reach", 120.0)
	(room.get_node("LightmapGI") as LightmapGI).environment_custom_energy = 8.0
	var probe: ReflectionProbe = room.get_node("RoomReflection")
	probe.position = Vector3(0, 23, 17)
	probe.size = Vector3(114.5, 46.5, 122.5)
	probe.origin_offset = Vector3(0, -10, 0)
	var env: Environment = room.get_node("Environment").environment
	if not ResourceLoader.exists(level.light_data(2)):
		env.ambient_light_color = Color(0.94, 0.97, 1.0)
		env.ambient_light_energy = 1.0
	env.volumetric_fog_density = 0.0008   # you look much further than in a room
	env.set_meta("low_haze", Color(0.78, 0.82, 0.86))
	env.set_meta("low_haze_density", 0.0008)
	var dust: GPUParticles3D = room.get_node("Dust")
	dust.position = Vector3(-18, 12, 18)
	if Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--bake=")):
		_probes()


## Where a bake measures the light for cars and small things: along the track, and all over the hall. Left to itself, Godot would
## also measure it in the dark under the belts, right below the cars.
func _probes() -> void:
	(room.get_node("LightmapGI") as LightmapGI).generate_probes_subdiv = LightmapGI.GENERATE_PROBES_DISABLED
	var holder := Node3D.new()
	holder.name = "Probes"
	room.add_child(holder)
	var solid: Array[AABB] = [AABB(Vector3(9, 0, -35), Vector3(30, 6, 46)), AABB(Vector3(-36, 0, -32), Vector3(47, 5, 8)), AABB(Vector3(-44, 0, -16), Vector3(8, 5, 30)),
			AABB(Vector3(-7, 0, -40), Vector3(36, 9, 8)), AABB(Vector3(-16, 0, -27), Vector3(8, 9, 37))]   # the carousel, the belt behind the wall, the row of bags, the carts and the chute
	var track := level.track(showing)
	var spots: Array[Vector3] = []
	for i in roundi(track.length / 4):
		spots.append(track.pose(4.0 * i) * Vector3.UP)
	var on_track := spots.duplicate()
	for x in range(-52, 53, 8):
		for z in range(-40, 76, 8):
			for y: float in [1.0, 7.0, 15.0, 28.0, 42.0]:
				var spot := Vector3(x, y, z)
				if not solid.any(func(box: AABB) -> bool: return box.has_point(spot)) and on_track.all(func(p: Vector3) -> bool: return p.distance_to(spot) > 3.5) and absf(z - BaggageClaimLayout.WALL_Z) > 1.5:
					spots.append(spot)
	for spot in spots:
		var probe := LightmapProbe.new()
		probe.position = spot
		holder.add_child(probe, true)
