extends SceneTree
## Checks every car there is: it fits the box the physics uses, stands on its wheels, turns them, and blows up into pieces. The same in a replay.
## Run: godot --headless --path . -s tools/test_cars.gd

const SLACK := 0.012   # 1.2 mm
## What Jim's odd cars may do differently: how many wheels, how far off the track, how high and how long.
const ODD := {"007": {wheels = 0, hovers = 0.018}, "Snub Nose": {wheels = 2, high = 0.265, long = 0.333}, "Chomper": {high = 0.473, long = 0.638}}
var failed := false


func _initialize() -> void:
	var names := ToyCar.PAINTS.keys()
	_check(names.size() == Style.CARS.size(), "every car has a colour on the map")
	var car := ToyCar.create()
	root.add_child(car)
	await process_frame   # so it's really in the room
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
		var odd: Dictionary = ODD.get(names[i], {})
		var size := box.size - Vector3(ToyCar.SIZE.x, odd.get("high", ToyCar.SIZE.y), odd.get("long", ToyCar.LENGTH))
		_check(maxf(size.x, maxf(size.y, size.z)) < SLACK and absf(box.position.y - odd.get("hovers", 0.0)) < SLACK and absf(box.get_center().z) < SLACK * 2,
			"%s fits: %.3f wide, %.3f high, %.3f long" % [names[i], box.size.x, box.size.y, box.size.z])
		if ToyCar.PAINTS.values()[i] is String:
			var tops := wheels.map(func(w: MeshInstance3D) -> Vector3: return w.basis.inverse() * Vector3.UP)
			car.roll(1)
			var forwards := range(wheels.size()).all(func(w: int) -> bool: return (wheels[w].basis * tops[w]).z < 0)
			_check(wheels.size() == odd.get("wheels", 4) and forwards, "%s has %d wheels that turn forwards" % [names[i], wheels.size()])
			_check(car.height + 0.05 > box.end.y, "and leaves room for a name above it")
		var pieces := car.pieces()
		_check(pieces.size() >= 8 and pieces.all(func(p: Array) -> bool: return p[0].get_surface_count() == 1), "%s blows up into %d pieces" % [names[i], pieces.size()])
	car.free()
	_replay()
	print("FAILED" if failed else "All car checks passed")
	quit(1 if failed else 0)


## A replay stores only where a car was and its speed, so its wheels and effects must follow from that.
func _replay() -> void:
	var racer := Racer.new(LivingRoomLayout.track(), 0)
	root.add_child(racer)
	for i in ToyCar.PAINTS.size():
		racer.wear(i)
		racer.rules.put_at(3)   # on the level
		racer.appear()
		var lets_go: bool = racer.car._effect is SpeedEffect.Backfire
		racer.rules.speed = 22
		var before := racer.snapshot()
		for tick in 12:
			racer.rules.dist += 22.0 / 60
			if lets_go and tick >= 6:
				racer.rules.speed -= 14.0 / 60   # as fast as coasting slows it
			racer.transform = racer._on_track()
			var now := racer.snapshot()
			racer.show_snapshot(now, before)
			before = now
			if lets_go and tick == 5:
				_check(racer.car._effect.strength == 0, "%s spits no flames while it isn't slowing down" % ToyCar.PAINTS.keys()[i])
		var wheels := racer.car._wheels
		if wheels:
			_check(wheels.all(func(w: Node3D) -> bool: return absf(w.basis.y.y) < 0.99), "%s turns its wheels in a replay" % ToyCar.PAINTS.keys()[i])
		var effect := racer.car._effect
		if effect:
			_check(effect.strength > (0.5 if lets_go else 0.9), "and spits them once it does" if lets_go else "and shows what it does near top speed")
			racer.show_snapshot([before[0], true, 1.0, before[3]], before)
			_check(effect.strength == 0, "but not once it has left the track")
	racer.free()


func _check(ok: bool, what: String) -> void:
	failed = failed or not ok
	print("ok    " if ok else "WRONG ", what)
