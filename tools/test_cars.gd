extends SceneTree
## Checks every car there is: it fits the box the physics uses, stands on its wheels, turns them, and blows up into pieces.
## Run: godot --headless --path . -s tools/test_cars.gd

const SLACK := 0.012   # 1.2 mm
var failed := false


func _initialize() -> void:
	var names := ToyCar.PAINTS.keys()
	_check(names.size() == Style.CARS.size(), "every car has a colour on the map")
	var car := ToyCar.create()
	root.add_child(car)
	for i in names.size():
		car.wear(i)
		var box := AABB()
		var wheels: Array[MeshInstance3D] = []
		for part: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
			if part == car.shadow or not part.visible:
				continue
			var at := part.transform   # every part sits straight under the car, or under its model, which is never moved
			box = at * part.get_aabb() if not box else box.merge(at * part.get_aabb())
			if part.name.begins_with("Wheel"):
				wheels.append(part)
		var size := box.size - ToyCar.SIZE
		_check(maxf(size.x, maxf(size.y, size.z)) < SLACK and absf(box.position.y) < SLACK and absf(box.get_center().z) < SLACK * 2,
			"%s fits: %.3f wide, %.3f high, %.3f long" % [names[i], box.size.x, box.size.y, box.size.z])
		if ToyCar.PAINTS.values()[i] is String:
			var tops := wheels.map(func(w: MeshInstance3D) -> Vector3: return w.basis.inverse() * Vector3.UP)
			car.roll(1)
			var forwards := range(wheels.size()).all(func(w: int) -> bool: return (wheels[w].basis * tops[w]).z < 0)
			_check(wheels.size() == 4 and forwards, "%s has four wheels that turn forwards" % names[i])
		var pieces := car.pieces()
		_check(pieces.size() >= 8 and pieces.all(func(p: Array) -> bool: return p[0].get_surface_count() == 1), "%s blows up into %d pieces" % [names[i], pieces.size()])
	car.free()
	print("FAILED" if failed else "All car checks passed")
	quit(1 if failed else 0)


func _check(ok: bool, what: String) -> void:
	failed = failed or not ok
	print("ok    " if ok else "WRONG ", what)
