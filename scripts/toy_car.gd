class_name ToyCar
extends Node3D
## The die-cast car, scaled to 7.8 cm and turned to face -Z, with its wheels on y = 0.

const LENGTH := 0.78
const VISUAL_LAYER := 2   # apart from the room, so scorch marks don't land on cars
const SIZE := Vector3(0.38, 0.236, LENGTH)
const PAINTS := {"Green": null, "Blue": preload("res://assets/models/toy_car/paint_blue.png")}   # in the order of Style.CARS

static var _pieces := []
var shadow: MeshInstance3D
var burnt: StandardMaterial3D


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
	car.shadow = _contact_shadow()
	car.add_child(car.shadow)
	return car


## Change to another of the PAINTS.
func wear(model: int) -> void:
	var body: MeshInstance3D = get_child(0)
	var paint: Texture2D = PAINTS.values()[model]
	if not paint:
		paint = (body.mesh.surface_get_material(0) as StandardMaterial3D).albedo_texture
	(body.material_override as StandardMaterial3D).albedo_texture = paint
	burnt.albedo_texture = paint


## The car torn into chunks, as [mesh, centre] pairs in the car's own space. Slow the first time, so call it while loading.
func pieces() -> Array:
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
	mi.position.y = 0.006
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
