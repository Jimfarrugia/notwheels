class_name Showcase
extends Node3D
## Where one car stands to be looked at: a wooden lazy Susan, and the trophies behind it. A trophy still to be won leaves its plinth empty.
## Bronze has the faintest glow, paler than its metal, or it can't be told from a warm room. Silver has a faint cool one. Gold has a stronger, warm one of the same shape, which lights up what's round it and outshines the others, so only the best one won ever glows.
## Made by blender/trophy.py.

const HIGH := 0.066   # the top of the turntable, where the car stands
const EDGE := 0.68    # how far a car's trail may reach on it. The wood goes on to 0.70
const SPEED := 0.5    # radians a second
## By the names in Unlocks.CUPS. How smooth is last.
const METALS := {"Bronze": [Color(0.62, 0.35, 0.19), 0.24], "Silver": [Color(0.80, 0.82, 0.86), 0.10], "Gold": [Color(1.0, 0.70, 0.22), 0.14]}
const PLACES := {"Bronze": Vector3(-0.94, 0, -1.2), "Silver": Vector3(0.92, 0, -1.18), "Gold": Vector3(0, 0, -1.55)}   # bronze on the left, as the menu darkens that side
## The light they cast, how strong it is, the halo round the metal, how much of that is beams, how wide it is, and how high up.
const GLOWS := {
	"Bronze": [Color(1.0, 0.62, 0.38), 0.12, Vector3(0.62, 0.36, 0.19), 0.6, 1.3, 0.38],
	"Silver": [Color(0.62, 0.80, 1.0), 0.16, Vector3(0.20, 0.29, 0.41), 0.6, 1.5, 0.46],
	"Gold": [Color(1.0, 0.66, 0.26), 0.75, Vector3(0.72, 0.39, 0.10), 0.6, 1.9, 0.62],
}
## Where the gold one sparkles, on its front and its back alike: wing tips, flag poles (behind the car, so only there), rim, car, medal and the corners of its plinth.
const SPARKLES := [Vector3(0.34, 0.86, 0.03), Vector3(-0.34, 0.86, 0.03), Vector3(0.39, 0.74, 0.05), Vector3(-0.39, 0.74, 0.05), Vector3(0.10, 1.01, -0.118), Vector3(-0.10, 1.01, -0.118),
	Vector3(0.10, 0.71, 0.165), Vector3(-0.12, 0.71, 0.15), Vector3(0.03, 0.92, 0.02), Vector3(-0.04, 0.60, 0.17), Vector3(0.158, 0.20, 0.158), Vector3(-0.158, 0.20, 0.158)]
const SPECKS := 16    # of light that drift up round it

static var _looks := {}
var on_table := ""   # the trophy that stands there instead of a car
var _table: MeshInstance3D
var _trophies := {}   # by name, each with its plinth and its cup
var glowing := ""    # the trophy that glows, if any
var light := OmniLight3D.new()
var _halo := MeshInstance3D.new()
var _glints: MultiMeshInstance3D


func _init() -> void:
	var made: Node3D = (load("res://assets/models/trophy/trophy.glb") as PackedScene).instantiate()
	_table = _take(made, "Turntable")
	_wear(_table, "", "Lacquer")
	add_child(_table)
	for metal: String in METALS:
		var trophy := Node3D.new()
		trophy.add_child(_take(made, "Plinth" + metal))
		trophy.add_child(_take(made, "Cup" + metal))
		_trophies[metal] = trophy
		add_child(trophy)
	made.free()
	light.omni_range = 1.9
	light.light_specular = 0.15   # or its reflection is a hot spot on the metal
	add_child(light)
	_halo.mesh = _quad("halo")
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo.custom_aabb = AABB(Vector3.ONE * -1.5, Vector3.ONE * 3)
	add_child(_halo)
	_glints = _sparkle()
	_trophies["Gold"].add_child(_glints)
	hide()


## Stand at a level's place for it, with these trophies won, and one of them on the turntable if there's no car.
## `alone` leaves out all the others, with their plinths.
func set_out(level: Level, won: Array, instead := "", alone := false) -> void:
	on_table = instead
	position = level.layout.SHOW_CAR
	rotation.y = deg_to_rad(level.layout.SHOW_FROM)
	glowing = ""
	for metal: String in METALS:
		var trophy: Node3D = _trophies[metal]
		var has := metal in won
		if has and metal in GLOWS:
			glowing = metal   # the better one comes later
		trophy.position = Vector3.UP * HIGH if metal == on_table else PLACES[metal]
		trophy.rotation = Vector3.ZERO
		trophy.visible = metal == on_table or not alone
		_wear(trophy.get_child(0), metal if has else "Lacquer", "Lacquer")
		_wear(trophy.get_child(1), metal, "Lacquer")
		trophy.get_child(1).visible = has
	light.visible = glowing != ""
	_halo.visible = light.visible
	_glints.visible = glowing == "Gold"
	if glowing:
		var glow: Array = GLOWS[glowing]
		var at: Vector3 = _trophies[glowing].position
		light.light_color = glow[0]
		light.light_energy = glow[1]
		light.position = at + Vector3(0, glow[5], 0.1)
		_halo.position = at + Vector3.UP * glow[5]
		var look: ShaderMaterial = _halo.mesh.surface_get_material(0)
		look.set_shader_parameter("shine", glow[2])
		look.set_shader_parameter("rays", glow[3])
		look.set_shader_parameter("middle", glow[5])
		look.set_shader_parameter("behind", 2.0 if on_table else 0.35)   # the others are further back then
		(_halo.mesh as QuadMesh).size = Vector2.ONE * glow[4]
	show()
	turn()
	for part: Node3D in [self, _table, _halo, light] + _trophies.values():
		part.reset_physics_interpolation()


## Turn the table, and the trophy on it. Call once per physics tick. Gives back how a car on it stands.
func turn() -> Transform3D:
	_table.rotation.y = fmod(SPEED * Engine.get_physics_frames() / Engine.physics_ticks_per_second, TAU)   # the clock would be less even
	if on_table:
		_trophies[on_table].rotation.y = _table.rotation.y
	return Transform3D(Basis(Vector3.UP, rotation.y + _table.rotation.y), position + Vector3.UP * HIGH)


static func _take(from: Node3D, part: String) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = (from.find_child(part) as MeshInstance3D).mesh
	mesh.layers = ToyCar.VISUAL_LAYER   # on Low, only that one reflects the room
	mesh.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return mesh


static func _quad(shader: String) -> QuadMesh:
	var quad := QuadMesh.new()
	var look := ShaderMaterial.new()
	look.shader = load("res://effects/%s.gdshader" % shader)
	quad.material = look
	return quad


static func _sparkle() -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = _quad("glint")
	(many.mesh as QuadMesh).material.set_shader_parameter("shine", Vector3(1.7, 1.4, 0.8))
	many.instance_count = SPARKLES.size() * 2 + SPECKS
	for i in many.instance_count:
		var at: Vector3 = SPARKLES[i % SPARKLES.size()]
		var how := Color(fmod(i * 0.618, 1), 0, randf_range(0.10, 0.17))   # evenly spread in time
		if i >= SPARKLES.size() * 2:
			at = Vector3(randf_range(0.22, 0.42), randf_range(0.15, 0.7), 0).rotated(Vector3.UP, randf() * TAU)
			how = Color(randf(), randf_range(0.2, 0.4), randf_range(0.012, 0.024))
		elif i >= SPARKLES.size():
			at.z = -absf(at.z)
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
		many.set_instance_custom_data(i, how)
	var glints := MultiMeshInstance3D.new()
	glints.multimesh = many
	glints.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glints.custom_aabb = AABB(Vector3(-0.6, 0, -0.6), Vector3(1.2, 1.3, 1.2))
	return glints


static func _wear(part: MeshInstance3D, metal: String, dark: String) -> void:
	for i in part.mesh.get_surface_count():
		var of := part.mesh.surface_get_material(i).resource_name
		part.set_surface_override_material(i, _look({"Metal": metal, "Dark": dark}.get(of, of)))


static func _look(of: String) -> StandardMaterial3D:
	if of not in _looks:
		var look := StandardMaterial3D.new()
		if of in METALS:
			look.metallic = 0.94   # with some colour of its own, or under a blue sky the gold turned grey
			look.albedo_color = METALS[of][0]
			look.roughness = METALS[of][1]
		elif of == "Enamel":
			look.albedo_color = Color(0.50, 0.012, 0.02)
			look.roughness = 0.08
		elif of == "Wood":
			look.albedo_texture = load("res://assets/textures/plywood/plywood_diff.jpg")
			look.albedo_color = Color(0.90, 0.72, 0.47)
			look.normal_enabled = true
			look.normal_texture = load("res://assets/textures/plywood/plywood_nor.jpg")
			look.normal_scale = 0.3   # under the varnish
			look.roughness = 0.28
		else:
			look.albedo_color = Color(0.035, 0.035, 0.04)
			look.roughness = 0.2
		_looks[of] = look
	return _looks[of]
