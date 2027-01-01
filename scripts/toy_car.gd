class_name ToyCar
extends Node3D
## A toy car 7.8 cm long, facing -Z, with its wheels on y = 0: the die-cast one in either paint, or one of Jim's own.

const LENGTH := 0.78
const VISUAL_LAYER := 2   # apart from the room, so scorch marks don't land on cars
const SIZE := Vector3(0.38, 0.236, LENGTH)
## Every car there is, in the order of Style.CARS: a paint for the die-cast car, or the name of a model of its own.
const PAINTS := {"Green": null, "Blue": preload("res://assets/models/toy_car/paint_blue.png"), "Not Rod": "not_rod",
	"Great Scoot": "great_scoot", "Kind Man Van": "kind_man_van", "Match Box": "match_box",
	"Batmobile": "batmobile", "007": "double_o_seven", "Snub Nose": "snub_nose", "Firebird": "firebird", "Chomper": "chomper",
	"Ice Cream Van": "ice_cream_van", "Clown Car": "clown_car", "Tour Bus": "tour_bus", "KITT": "kitt"}
const SHADOW := 0.006      # how high above the track its soft shadow lies
const RISE := 3.0          # degrees a rear may bounce above its usual place
const TURN := 0.55         # most a wheel turns in a tick. Any more and its spokes would seem to stand still or run backwards
## What differs for cars of an unusual shape: how high they are, their soft shadow's share of the usual length, and TURN for wheels with more spokes.
const ODD := {"snub_nose": [0.265, 0.5, 0.3], "chomper": [0.473, 0.85, 0.3], "ice_cream_van": [0.511, 0.9, TURN], "clown_car": [0.483, 0.95, 0.3], "tour_bus": [0.487, 1.07, TURN]}
## How each comes down from a jump: where along it the front touches the track first, how many degrees forward it may tilt until then with
## nothing in the track, and how many its rear can sink on its springs until it touches the track. tools/test_jumps.gd measures the models for this.
## It's the front wheels that touch, but the Batmobile's wings are lower. The cars without wheels of their own have no springs and hardly sink.
const LANDS := {"not_rod": [-0.318, 18, 2.6], "great_scoot": [-0.243, 15, 4.3], "kind_man_van": [-0.252, 16, 2.9], "match_box": [-0.262, 18, 6],
	"batmobile": [-0.39, 14, 2.9], "double_o_seven": [-0.25, 18, 4], "snub_nose": [0.0, 12, 10], "firebird": [-0.186, 15, 3.7],
	"chomper": [-0.17, 18, 6], "ice_cream_van": [-0.226, 18, 4.1], "clown_car": [-0.2, 11, 4.5], "tour_bus": [-0.222, 17, 4.0], "kitt": [-0.212, 12, 5]}
const ONE_PIECE := [-0.285, 15, 1]   # the same for the die-cast car

static var _pieces := []   # of the die-cast car
static var _models := {}   # Jim's cars that have been worn, as [scene, paint, burnt paint]. Kept, so they load only once
var shadow: MeshInstance3D
var burnt: BaseMaterial3D
var height := SIZE.y
var _diecast_burnt: BaseMaterial3D
var _model: Node3D         # one of Jim's cars, instead of the die-cast one
var _wheels: Array[Node3D] = []
var _on_ground := {}       # where the wheels and axles are, which stay there while the body sinks
var _axle := Vector3.ZERO  # the front one, which the body turns about
var _sunk := 0.0
var _lands := ONE_PIECE
var _turn := TURN
var _effect: SpeedEffect


static func create(paint: Texture2D = null) -> ToyCar:
	var car := ToyCar.new()
	var src: Node3D = (load("res://assets/models/toy_car/ToyCar.glb") as PackedScene).instantiate()
	for part in ["ToyCar", "Glass"]:
		var from: MeshInstance3D = src.find_child(part)
		var mi := MeshInstance3D.new()
		mi.mesh = from.mesh
		mi.transform = from.transform
		mi.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		mi.layers = VISUAL_LAYER
		car.add_child(mi)
		if part == "Glass":
			var glass := StandardMaterial3D.new()
			glass.albedo_color = Color(0.03, 0.05, 0.045, 0.45)
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glass.roughness = 0.03
			glass.metallic_specular = 0.8
			mi.material_override = glass
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			var mat: StandardMaterial3D = from.mesh.surface_get_material(0).duplicate()
			if paint:
				mat.albedo_texture = paint
			mat.clearcoat_roughness = 0.04
			mi.material_override = mat
			car.burnt = mat.duplicate()
			car.burnt.albedo_color = Color(0.6, 0.54, 0.5)
			car.burnt.cull_mode = BaseMaterial3D.CULL_DISABLED
	src.free()
	var body: MeshInstance3D = car.get_child(0)
	var box := body.transform * body.mesh.get_aabb()
	var k := LENGTH / box.size.z
	var c := box.get_center()
	var fit := Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * k), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -Vector3(c.x, box.position.y, c.z))
	for mi: Node3D in car.get_children():
		mi.transform = fit * mi.transform
	car._diecast_burnt = car.burnt
	car.shadow = _contact_shadow()
	car.add_child(car.shadow)
	return car


## Change to another of the PAINTS.
func wear(model: int) -> void:
	var look: Variant = PAINTS.values()[model]
	sink(0)
	if _model:
		_model.free()
		_model = null
	if _effect:
		_effect.free()
		_effect = null
	_wheels.clear()
	_on_ground.clear()
	var odd: Array = ODD.get(look, [SIZE.y, 1.0, TURN])
	height = odd[0]
	shadow.scale.z = odd[1]
	_turn = odd[2]
	_lands = LANDS.get(look, ONE_PIECE)
	_axle = Vector3(0, 0.05, _lands[0])
	for i in 2:   # the die-cast body and its glass
		get_child(i).visible = look is not String
	if look is String:
		_wear_model(look)
		return
	burnt = _diecast_burnt
	var body: MeshInstance3D = get_child(0)
	var paint: Texture2D = look
	if not paint:
		paint = (body.mesh.surface_get_material(0) as StandardMaterial3D).albedo_texture
	(body.material_override as StandardMaterial3D).albedo_texture = paint
	burnt.albedo_texture = paint


## One of the cars made by the scripts in blender/: separate parts that share one set of textures.
func _wear_model(look: String) -> void:
	if look not in _models:
		var file := "res://assets/models/%s/%s" % [look, look]
		var paint := ORMMaterial3D.new()
		paint.albedo_texture = load(file + "_color.png")
		paint.orm_texture = load(file + "_orm.png")
		paint.normal_enabled = true
		paint.normal_texture = load(file + "_normal.png")
		var charred: ORMMaterial3D = paint.duplicate()
		charred.albedo_color = Color(0.6, 0.54, 0.5)
		charred.cull_mode = BaseMaterial3D.CULL_DISABLED
		_models[look] = [load(file + ".glb"), paint, charred]
	_model = _models[look][0].instantiate()
	burnt = _models[look][2]
	for part: MeshInstance3D in _model.get_children():
		part.material_override = _models[look][1]
		part.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		part.layers = VISUAL_LAYER
		if part.name.begins_with("Wheel"):
			_wheels.append(part)
			if part.position.z < _axle.z or _wheels.size() == 1:
				_axle = part.position * Vector3(0, 1, 1)
		if part.name.begins_with("Wheel") or part.name.begins_with("Axle"):
			_on_ground[part] = part.position
	add_child(_model)
	_effect = SpeedEffect.of(look, _model)
	if _effect:
		add_child(_effect)


## Turn the wheels, if they're separate, and show the car's effect. Call once per physics tick. A car on show does it on the turntable.
func roll(speed: float, on_show := false) -> void:
	for wheel in _wheels:
		wheel.rotate_x(-clampf(speed / _on_ground[wheel].y / Engine.physics_ticks_per_second, -_turn, _turn))
	if _effect:
		_effect.stand(Showcase.EDGE if on_show else 0.0, speed)
		_effect.follow(speed, 1 - shadow.transparency)


## Where the car is, next to where it would stand, when it's turned this far back. Forward (below zero) it stands on its front wheels.
func lean(angle: float) -> Transform3D:
	return _about(Vector3(0, 0, _lands[0]) if angle < 0 else Vector3.ZERO, angle)


## How far forward it may be tilted as it lands, in radians.
func most_tilt() -> float:
	return deg_to_rad(_lands[1])


## Let the body down on its rear springs, as a share of the most they can take. Below zero it's up above its usual place.
func sink(share: float) -> void:
	if share == _sunk:
		return
	_sunk = share
	var angle := deg_to_rad((_lands[2] if share > 0 else RISE) * share)
	transform = _about(_axle, angle)
	var back := transform.affine_inverse()
	for part: Node3D in _on_ground:
		part.position = back * _on_ground[part]
	shadow.position = back * Vector3(0, SHADOW, 0)
	shadow.rotation.x = -angle


func sunk() -> float:
	return _sunk


static func _about(point: Vector3, angle: float) -> Transform3D:
	var turn := Basis(Vector3.RIGHT, angle)
	return Transform3D(turn, point - turn * point)


## Standing still, with nothing burning and every part in its place. For a car that has just been put somewhere.
func settle() -> void:
	if _effect:
		_effect.stop()


## The car torn into chunks, as [mesh, centre] pairs in the car's own space. Slow the first time, so call it while loading.
func pieces() -> Array:
	if _model:
		return _model.get_children().map(func(part: MeshInstance3D) -> Array: return [part.mesh, part.position])
	if _pieces:
		return _pieces
	var body: MeshInstance3D = get_child(0)
	var from := body.mesh.surface_get_arrays(0)
	var xf := body.transform
	var verts: PackedVector3Array = xf * (from[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var normals: PackedVector3Array = Transform3D(xf.basis.orthonormalized()) * (from[Mesh.ARRAY_NORMAL] as PackedVector3Array)
	var uvs: PackedVector2Array = from[Mesh.ARRAY_TEX_UV]
	var index: PackedInt32Array = from[Mesh.ARRAY_INDEX]
	# Roof, bonnet, boot, then the wheels and doors along each side
	var middles := PackedVector3Array([Vector3(0, 0.2, 0.03), Vector3(0, 0.15, -0.26), Vector3(0, 0.15, 0.28)])
	for z in [-0.27, 0.0, 0.27]:
		middles.append_array([Vector3(-0.15, 0.07, z), Vector3(0.15, 0.07, z)])
	var tools: Array[SurfaceTool] = []
	for i in middles.size():
		tools.append(SurfaceTool.new())
		tools[i].begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in range(0, index.size(), 3):
		var at := verts[index[t]]
		if maxf(at.distance_to(verts[index[t + 1]]), at.distance_to(verts[index[t + 2]])) > 0.12:
			continue   # long slivers would stick out of a piece as spikes
		var near := 0
		for i in middles.size():
			if at.distance_squared_to(middles[i]) < at.distance_squared_to(middles[near]):
				near = i
		for k in 3:
			var v := index[t + k]
			tools[near].set_normal(normals[v])
			tools[near].set_uv(uvs[v])
			tools[near].add_vertex(verts[v] - middles[near])
	for i in middles.size():
		tools[i].index()
		tools[i].generate_tangents()
		_pieces.append([tools[i].commit(), middles[i]])
	return _pieces


## Soft dark patch between the wheels, finer than screen-space shading can manage at this size.
static func _contact_shadow() -> MeshInstance3D:
	var fade := GradientTexture2D.new()
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(0.5, 0.5)
	fade.fill_to = Vector2(1.0, 0.5)
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	fade.gradient.colors = PackedColorArray([Color(0, 0, 0, 0.85), Color(0, 0, 0, 0.6), Color(0, 0, 0, 0)])
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = fade
	var quad := PlaneMesh.new()
	quad.size = Vector2(0.52, LENGTH * 1.3)
	quad.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.position.y = SHADOW
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
