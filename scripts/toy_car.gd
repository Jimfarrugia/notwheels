class_name ToyCar
extends Node3D
## The die-cast car, scaled to 7.8 cm and turned to face -Z, with its wheels on y = 0.

const LENGTH := 0.78


static func create(paint: Texture2D = null) -> ToyCar:
	var car := ToyCar.new()
	var src: Node3D = (load("res://assets/models/toy_car/ToyCar.glb") as PackedScene).instantiate()
	for part in ["ToyCar", "Glass"]:
		var from: MeshInstance3D = src.find_child(part)
		var mi := MeshInstance3D.new()
		mi.mesh = from.mesh
		mi.transform = from.transform
		mi.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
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
	src.free()
	var body: MeshInstance3D = car.get_child(0)
	var box := body.transform * body.mesh.get_aabb()
	var k := LENGTH / box.size.z
	var c := box.get_center()
	var fit := Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * k), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -Vector3(c.x, box.position.y, c.z))
	for mi: Node3D in car.get_children():
		mi.transform = fit * mi.transform
	car.add_child(_contact_shadow())
	return car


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
