extends SceneTree
## Checks every car there is: it fits the box the physics uses, stands on its wheels, turns them, and blows up into pieces. The same in a replay.
## Run: godot --headless --path . -s tools/test_cars.gd

const SLACK := 0.012   # 1.2 mm
## What Jim's odd cars may do differently: how many wheels, how far off the track, how high and how long.
const ODD := {"007": {wheels = 0, hovers = 0.018}, "Snub Nose": {wheels = 2, high = 0.265, long = 0.333}, "Chomper": {high = 0.473, long = 0.638},
	"Ice Cream Van": {high = 0.511, long = 0.692}, "Clown Car": {high = 0.483, long = 0.748}, "Tour Bus": {wheels = 6, high = 0.487, long = 0.837}}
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
	_effects()
	_backfire()
	_cables()
	_door()
	_cone()
	_clowns()
	_sign()
	_dashboard()
	print("FAILED" if failed else "All car checks passed")
	quit(1 if failed else 0)


## A replay stores only where a car was and its speed, so its wheels and effects must follow from that.
func _replay() -> void:
	var racer := Racer.new(Level.all[0].track(), 0)
	root.add_child(racer)
	for i in ToyCar.PAINTS.size():
		racer.wear(i)
		racer.rules.put_at(3)   # on the level
		racer.appear()
		if racer.car._effect is SpeedEffect.Wheelie:
			_wheelie(racer)
			continue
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


## Snub Nose does its trick pulling away instead: from a standstill up to speed, then 12 and coasting, then thrown off while it's up again.
func _wheelie(racer: Racer) -> void:
	var effect := racer.car._effect
	var before := racer.snapshot()
	var best := 0.0
	var lowest := INF
	var lights := []    # its brake lights at each tick
	for tick in 260:
		if tick == 150:
			_check(effect.strength < 0.01, "Snub Nose has its nose down at speed %.0f" % racer.rules.speed)
			racer.rules.speed = 12
		elif tick == 210:
			_check(effect.strength < 0.01, "and while it coasts")
			racer.rules.speed = 0
		racer.rules.step(1.0 / 60, tick < 150 or tick >= 210)
		racer.rules.dist = 3   # still on the level
		racer.transform = racer._on_track()
		var now := racer.snapshot()
		racer.show_snapshot(now, before)
		before = now
		lights.append(effect._lit_up)
		if tick < 150 and effect.strength > best:
			best = effect.strength
			lowest = _lowest(racer.car)
		elif tick == 230:
			_check(effect.strength > 0.8, "and lifts it again")
			racer.show_snapshot([before[0], true, 1.0, before[3]], before)
			_check(effect.strength == 0 and effect._lit_up == 0, "but not once it has left the track, and its brake lights are out too")
	_check(best > 0.85 and lowest > 0.003, "it lifts it %.0f%% of the way as it pulls away, with %.4f left under its tail" % [best * 100, lowest])
	_check(lights.slice(3, 150).max() == 0 and lights.slice(213, 230).max() == 0, "its brake lights are out while it pulls, 3 ticks after it begins")
	var slowing := lights.slice(151, 210)
	_check(slowing[0] > 0.25 and range(1, slowing.size()).all(func(i: int) -> bool: return slowing[i] > slowing[i - 1]), "they shine as it coasts, brighter the slower it goes (%.2f to %.2f)" % [slowing[0], slowing[-1]])
	for hill: float in [-0.4, 0.0, 0.4]:
		effect.stop()
		racer.basis = Basis(Vector3.RIGHT, hill)
		effect.follow(0, 1)
		_check(effect._lit_up == 1, "and fully while it stands, on a slope of %.1f" % hill)
	racer.transform = racer._on_track()
	_check(racer.car._wheels.all(func(w: Node3D) -> bool: return absf(w.basis.y.y) < 0.9999), "and turns its wheels in a replay")


## How far above the track the car's lowest point is, apart from its wheels.
func _lowest(car: ToyCar) -> float:
	var lowest := INF
	for part: MeshInstance3D in car._model.get_children():
		if not part.name.begins_with("Wheel"):
			for v: Vector3 in part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				lowest = minf(lowest, (car._model.transform * part.transform * v).y)
	return lowest


## What moves, moves as it should, also in a boost. Everything burns out, and settle() puts all of it back.
func _effects() -> void:
	var car := ToyCar.create()
	root.add_child(car)
	for i in ToyCar.PAINTS.size():
		car.wear(i)
		var effect := car._effect
		if not effect:
			continue
		var who: String = ToyCar.PAINTS.keys()[i]
		var parts := car._model.get_children().filter(func(p: Node) -> bool: return not p.name.begins_with("Wheel"))
		var rest := parts.map(func(p: Node3D) -> Transform3D: return p.transform)
		var moved := {}
		var gape := 0.0
		for tick in 60:   # let go for the last third of a second, for those that spit flames
			car.position.z -= 36.0 / 60
			car.roll(36.0 if tick < 40 else 36 - (tick - 40) / 3.0)
			for p in parts.size():
				if not parts[p].transform.is_equal_approx(rest[p]):
					moved[str(parts[p].name)] = true
			if effect is SpeedEffect.Jaws:
				var jaw: Node3D = car._model.get_node("Jaw")
				var teeth: Node3D = car._model.get_node("TeethBottom")
				gape = maxf(gape, jaw.basis.get_euler().x * -1)
				if not (jaw.transform.affine_inverse() * teeth.transform).is_equal_approx(rest[parts.find(jaw)].affine_inverse() * rest[parts.find(teeth)]):
					moved["loose teeth"] = true
		_check(effect.strength <= 1 and (effect.strength > 0.1 or effect is SpeedEffect.Wheelie), "%s's effect works in a boost" % who)
		if effect is SpeedEffect.Jaws:
			_check(moved.keys() == ["Jaw", "TeethBottom"] and gape > 0.2, "its jaw and teeth move together, and nothing else")
		elif effect is SpeedEffect.LooseDoor:
			_check(moved.keys() == ["DoorLeft"], "its left rear door moves, and nothing else")
		elif effect is SpeedEffect.SpinningCone:
			_check(moved.size() == 2 and moved.has("Cone") and moved.has("Speaker"), "its cone and loudspeaker turn, and nothing else")
		elif effect is SpeedEffect.Bubbles:
			_check(moved.size() == 4 and moved.keys().all(func(p: String) -> bool: return p.begins_with("Screw")), "its four propellers spin, and nothing else")
		elif effect is SpeedEffect.Confetti:
			_check(moved.size() == 4 and moved.keys().all(func(p: String) -> bool: return p in SpeedEffect.Confetti.NECKS), "its four clowns' heads wobble, and nothing else")
		else:
			_check(moved.is_empty(), "none of its parts come loose")
		if effect._lit:
			_check(effect._idle < effect._lasts, "it leaves things behind it to burn out or pop")
			for tick in 80:
				car.roll(0)
			_check(effect._idle == INF, "and puts them away once they have")
			car.roll(20)
			car.position.z -= 0.3
			car.roll(20)
		car.settle()
		_check(effect.strength == 0 and effect._idle == INF and car._model.transform == Transform3D.IDENTITY and
			range(parts.size()).all(func(p: int) -> bool: return parts[p].transform.is_equal_approx(rest[p])), "settle() puts %s back as it was" % who)
	car.free()


## One short burst each time the driver lets go, also when another PC's reports come late now and then.
func _backfire() -> void:
	var car := ToyCar.create()
	root.add_child(car)
	car.wear(ToyCar.PAINTS.keys().find("Not Rod"))
	var effect := car._effect
	var speed := 14.0
	for time in 2:
		for tick in 20:
			speed += 0.2
			car.roll(speed)
		var lit: Array[int] = []
		for tick in 60:
			if tick % 20 < 18:    # or nothing new has come, and the speed seems to hold
				speed -= 0.15
			car.roll(speed)
			if effect.strength > 0:
				lit.append(tick)
		_check(not lit.is_empty() and lit[-1] - lit[0] == lit.size() - 1 and lit[-1] < 34,
			"a backfire is one burst, over in %d ticks" % (lit[-1] if lit else 0))
	car.free()


## Each Great Scoot's cables light up by themselves, flicker near full speed, and go out when it's put somewhere.
func _cables() -> void:
	var cars := [ToyCar.create(), ToyCar.create()]
	for car: ToyCar in cars:
		root.add_child(car)
		car.wear(ToyCar.PAINTS.keys().find("Great Scoot"))
	var glow := func(car: ToyCar) -> float: return (car._model.get_node("Coils").material_overlay as ShaderMaterial).get_shader_parameter("lit")
	var seen := []
	for tick in 480:
		cars[0].roll(36)
		cars[1].roll(0)
		seen.append(glow.call(cars[0]))
	_check(glow.call(cars[1]) == 0 and seen.max() == 1, "one Great Scoot's cables glow and another's don't")
	var dips := seen.filter(func(lit: float) -> bool: return lit < 0.5).size()
	_check(dips > 20 and dips < 96, "they flicker, but are mostly on (%d of 480 ticks dark)" % dips)
	seen.clear()
	for tick in 480:
		cars[0].roll(19.5)
		seen.append(glow.call(cars[0]))
	_check(seen.min() == seen.max() and seen[0] > 0.3 and seen[0] < 0.7, "and glow steadily and fainter below that")
	cars[0].roll(36)
	cars[0].settle()
	_check(glow.call(cars[0]) == 0, "settle() puts them out")
	for car: ToyCar in cars:
		car.free()


## The Kind Man Van's door stays shut until it's near top speed, then flaps about without reaching past the van's side, and bangs shut again.
func _door() -> void:
	var cars := [ToyCar.create(), ToyCar.create()]
	for car: ToyCar in cars:
		root.add_child(car)
		car.wear(ToyCar.PAINTS.keys().find("Kind Man Van"))
	var door: MeshInstance3D = cars[0]._model.get_node("DoorLeft")
	var shut := door.transform
	var side: float = cars[0]._model.get_node("Body").get_aabb().size.x / 2
	# How far it was open in each of so many ticks at one speed, in degrees
	var drive := func(speed: float, ticks: int) -> Array:
		var angles := []
		for tick in ticks:
			for car: ToyCar in cars:
				car.roll(speed)
			angles.append(rad_to_deg(-door.basis.get_euler().y))
		return angles
	_check(drive.call(0, 30).max() == 0 and drive.call(17, 60).max() == 0 and door.transform.is_equal_approx(shut), "the van's door is shut at rest and at speed 17")
	var flaps: Array = drive.call(22, 300).slice(60)
	_check(flaps.min() > 40 and flaps.max() - flaps.min() > 5, "it's open near top speed, flapping between %.0f and %.0f degrees" % [flaps.min(), flaps.max()])
	var reach := INF
	for tick in 120:
		drive.call(36, 1)
		for v: Vector3 in door.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			reach = minf(reach, (door.transform * v).x)
	_check(-reach < side, "nor sticks out past the van's side, also in a boost: %.3f of %.3f" % [-reach, side])
	_check(door.transform == cars[1]._model.get_node("DoorLeft").transform, "two vans that drive the same flap the same")
	var closing: Array = drive.call(12, 90)
	_check(closing.slice(60).max() == 0, "it's shut again %d ticks after slowing down" % closing.find(0.0))
	drive.call(22, 60)
	cars[0].settle()
	_check(door.transform.is_equal_approx(shut), "and after a crash")
	for car: ToyCar in cars:
		car.free()


## The Ice Cream Van's cone starts and stops gently, and never touches the roof, whichever way its toppings point. Its loudspeaker stays on its post.
func _cone() -> void:
	var cars := [ToyCar.create(), ToyCar.create()]
	for car: ToyCar in cars:
		root.add_child(car)
		car.wear(ToyCar.PAINTS.keys().find("Ice Cream Van"))
	var cone: MeshInstance3D = cars[0]._model.get_node("Cone")
	var speaker: MeshInstance3D = cars[0]._model.get_node("Speaker")
	var rest := [cone.transform, speaker.transform]
	# How far the cone turned in each of so many ticks, as the speed goes evenly from one to another
	var drive := func(from: float, to: float, ticks: int) -> Array:
		var turned := []
		for tick in ticks:
			var before := cone.basis
			for car: ToyCar in cars:
				car.roll(lerpf(from, to, float(tick) / ticks))
			turned.append((before.inverse() * cone.basis).get_rotation_quaternion().get_angle())
		return turned
	_check(drive.call(0, 0, 30).max() < 0.001 and drive.call(17, 17, 60).max() < 0.001 and cone.transform.is_equal_approx(rest[0]), "the giant cone lies still at rest and at speed 17")
	var starting: Array = drive.call(17, 22, 60) + drive.call(22, 22, 120)
	var jerk: float = range(1, starting.size()).map(func(i: int) -> float: return absf(starting[i] - starting[i - 1])).max()
	_check(starting[-1] > 0.1 and starting.max() < 0.2 and jerk < 0.01, "it spins up gently, to %.1f turns a second near top speed" % [starting[-1] * 60 / TAU])
	var lowest := INF
	var highest := 0.0
	var aside := 0.0
	for tick in 60:
		drive.call(36, 36, 1)
		for v: Vector3 in cone.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var at := cone.transform * v
			lowest = minf(lowest, at.y)
			highest = maxf(highest, at.y)
			aside = maxf(aside, absf(at.x))
	_check(lowest > 0.297 and highest < 0.53 and aside < ToyCar.SIZE.x / 2, "spinning, it stays over the roof: %.3f to %.3f high, and %.3f to either side" % [lowest, highest, aside])
	var post := Vector2(SpeedEffect.SpinningCone.POST.x, SpeedEffect.SpinningCone.POST.z)
	_check(speaker.basis.y.is_equal_approx(Vector3.UP) and not speaker.transform.is_equal_approx(rest[1]) and
		absf(Vector2(speaker.position.x, speaker.position.z).distance_to(post) - Vector2(rest[1].origin.x, rest[1].origin.z).distance_to(post)) < 0.0001, "its loudspeaker turns round on its post")
	_check(cone.transform == cars[1]._model.get_node("Cone").transform and speaker.transform == cars[1]._model.get_node("Speaker").transform, "two vans that drive the same spin the same")
	var stopping: Array = drive.call(22, 0, 90) + drive.call(0, 0, 60)
	_check(stopping.max() < 0.2 and stopping.slice(90).max() < 0.001, "both stand still once the van has stopped")
	drive.call(22, 22, 60)
	cars[0].settle()
	_check(cone.transform.is_equal_approx(rest[0]) and speaker.transform.is_equal_approx(rest[1]), "and are back in place after a crash")
	for car: ToyCar in cars:
		car.free()


## The Clown Car's clowns keep still until it's near top speed. Then their heads lean, but stay on their necks, and its confetti comes in puffs.
func _clowns() -> void:
	var cars := [ToyCar.create(), ToyCar.create()]
	for car: ToyCar in cars:
		root.add_child(car)
		car.wear(ToyCar.PAINTS.keys().find("Clown Car"))
	var effect: SpeedEffect.Confetti = cars[0]._effect
	var necks := SpeedEffect.Confetti.NECKS
	var heads := necks.keys().map(func(head: String) -> Node3D: return cars[0]._model.get_node(head))
	var rest := heads.map(func(head: Node3D) -> Transform3D: return head.transform)
	# The furthest any head leaned in so many ticks at one speed, in degrees, how far off its neck it came, and the ticks in which a puff began
	var drive := func(speed: float, ticks: int) -> Array:
		var most := 0.0
		var off := 0.0
		var puffs := []
		for tick in ticks:
			var before := effect.puff
			for car: ToyCar in cars:
				car.roll(speed)
			for i in heads.size():
				most = maxf(most, rad_to_deg(heads[i].basis.y.angle_to(Vector3.UP)))
				var neck: Vector3 = necks.values()[i]
				off = maxf(off, (heads[i].transform * (rest[i].affine_inverse() * neck)).distance_to(neck))
			if effect.puff > before:
				puffs.append(tick)
		return [most, off, puffs]
	var slow: Array = drive.call(17, 60)
	_check(slow[0] < 0.01 and slow[2].is_empty() and effect._idle == INF, "the clowns keep still at speed 17, and there's no confetti")
	var fast: Array = drive.call(22, 300)
	_check(fast[0] > 8 and fast[0] < 25 and fast[1] < 0.0001, "near top speed their heads lean up to %.0f degrees, each about its neck" % fast[0])
	_check(fast[2].size() == 3 and fast[2][0] == 0 and absi(fast[2][1] - 132) <= 1, "and confetti comes in a puff every 2.2 seconds (%s)" % [fast[2]])
	_check(heads[0].transform == cars[1]._model.get_node("ClownTop").transform, "two that drive the same wobble the same")
	drive.call(17, 180)
	_check(heads[0].transform.is_equal_approx(rest[0]), "they come to rest when it slows down")
	for car: ToyCar in cars:
		car.free()


## The Tour Bus's sign is dark, flickers on, stays lit, and flickers off. A brief touch of high speed never gets it to stay lit.
func _sign() -> void:
	var car := ToyCar.create()
	root.add_child(car)
	car.wear(ToyCar.PAINTS.keys().find("Tour Bus"))
	var effect: SpeedEffect.NeonSign = car._effect
	# How brightly it's lit in each of so many ticks at one speed
	var drive := func(speed: float, ticks: int) -> Array:
		var seen := []
		for tick in ticks:
			car.roll(speed)
			seen.append(effect.lit)
		return seen
	var changes := func(seen: Array) -> int: return range(1, seen.size()).filter(func(i: int) -> bool: return seen[i] != seen[i - 1]).size()
	_check(drive.call(17, 60).max() == 0, "the neon sign is dark at speed 17")
	var starting: Array = drive.call(22, 60)
	_check(changes.call(starting) >= 6 and starting.slice(45).min() == 1, "it flickers on near top speed (%d changes)" % changes.call(starting))
	_check(drive.call(22, 300).min() == 1, "and stays lit")
	var stopping: Array = drive.call(17, 60)
	_check(changes.call(stopping) >= 6 and stopping.slice(45).max() == 0, "it flickers off again (%d changes)" % changes.call(stopping))
	var touch: Array = drive.call(22, 20) + drive.call(17, 60)
	_check(touch.max() > 0 and touch.count(1.0) < 15 and touch[-1] == 0, "a brief touch of it is only a flicker")
	drive.call(22, 60)
	car.settle()
	_check(effect.lit == 0, "and a crash puts it out")
	car.free()


## KITT's window and the light on its nose follow its speed, on that car alone.
func _dashboard() -> void:
	var cars := [ToyCar.create(), ToyCar.create()]
	for car: ToyCar in cars:
		root.add_child(car)
		car.wear(ToyCar.PAINTS.keys().find("KITT"))
	var shown := func(car: ToyCar, what: String) -> Array:
		return ["RearWindow", "Scanner"].map(func(part: String) -> float: return (car._model.get_node(part).material_overlay as ShaderMaterial).get_shader_parameter(what))
	cars[0].roll(22)
	cars[1].roll(17)
	_check(shown.call(cars[0], "strength") == [1.0, 1.0] and shown.call(cars[1], "strength") == [0.0, 0.0], "KITT's window and nose light up near top speed, and not another KITT's")
	var before: Array = shown.call(cars[0], "clock")
	cars[0].roll(22)
	_check(shown.call(cars[0], "clock") != before, "and they move")
	for car: ToyCar in cars:
		car.free()


func _check(ok: bool, what: String) -> void:
	failed = failed or not ok
	print("ok    " if ok else "WRONG ", what)
