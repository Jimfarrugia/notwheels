class_name Showcase
extends Node3D
## Where one car stands to be looked at: a turntable made of the best trophy won, and the trophies behind it.
## Until the first one is won, it's plain black plastic. A trophy still to be won leaves its plinth empty.
## Made by blender/trophy.py.

const HIGH := 0.066   # the top of the turntable, where the car stands
const SPEED := 0.5    # radians a second
## By the names in Unlocks.CUPS. How smooth is last.
const METALS := {"Bronze": [Color(0.62, 0.35, 0.19), 0.24], "Silver": [Color(0.91, 0.92, 0.95), 0.14], "Gold": [Color(1.0, 0.70, 0.22), 0.14]}
const PLACES := {"Bronze": Vector3(0.62, 0, -0.95), "Silver": Vector3(-0.62, 0, -0.95), "Gold": Vector3(0, 0, -1.15)}

static var _looks := {}
var on_table := ""   # the trophy that stands there instead of a car
var _table: MeshInstance3D
var _trophies := {}   # by name, each with its plinth and its cup


func _init() -> void:
	var made: Node3D = (load("res://assets/models/trophy/trophy.glb") as PackedScene).instantiate()
	_table = _take(made, "Turntable")
	add_child(_table)
	for metal: String in METALS:
		var trophy := Node3D.new()
		trophy.add_child(_take(made, "Plinth"))
		trophy.add_child(_take(made, "Cup"))
		_trophies[metal] = trophy
		add_child(trophy)
	made.free()
	hide()


## Stand at a level's place for it, with these trophies won, and one of them on the turntable if there's no car.
func set_out(level: Level, won: Array, instead := "") -> void:
	on_table = instead
	position = level.layout.SHOW_CAR
	rotation.y = deg_to_rad(level.layout.SHOW_FROM)
	var best := "Plastic"
	for metal: String in METALS:
		var trophy: Node3D = _trophies[metal]
		var has := metal in won
		if has:
			best = metal
		trophy.position = Vector3.UP * HIGH if metal == on_table else PLACES[metal]
		trophy.rotation = Vector3.ZERO
		_wear(trophy.get_child(0), metal if has else "Lacquer", "Lacquer")
		_wear(trophy.get_child(1), metal, "Lacquer")
		trophy.get_child(1).visible = has
	_wear(_table, best, "Plastic")
	show()
	turn()
	for part: Node3D in [self, _table] + _trophies.values():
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


static func _wear(part: MeshInstance3D, metal: String, dark: String) -> void:
	for i in part.mesh.get_surface_count():
		part.set_surface_override_material(i, _look(metal if part.mesh.surface_get_material(i).resource_name == "Metal" else dark))


static func _look(of: String) -> StandardMaterial3D:
	if of not in _looks:
		var look := StandardMaterial3D.new()
		if of in METALS:
			look.metallic = 0.94   # with some colour of its own, or under a blue sky the gold turned grey
			look.albedo_color = METALS[of][0]
			look.roughness = METALS[of][1]
		else:
			look.albedo_color = Color(0.035, 0.035, 0.04)
			look.roughness = 0.2 if of == "Lacquer" else 0.45
		_looks[of] = look
	return _looks[of]
