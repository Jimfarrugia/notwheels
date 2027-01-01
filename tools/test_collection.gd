extends SceneTree
## Checks what holding space in the Collection does: each car shows its effect with its sounds, and stops when it should. A car still to be won stays secret.
## Run: godot --headless --fixed-fps 60 --path . -s tools/test_collection.gd

var game: Node
var menu: Menu
var failed := false


func _initialize() -> void:
	Menu.settings = "user://test_collection.cfg"
	DirAccess.remove_absolute(Menu.settings)
	game = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	menu = game.menu
	var me: Racer = game.racer
	var cars := ToyCar.PAINTS.keys()
	menu._collection()
	menu._list.get_child(cars.find("Not Rod")).grab_focus()
	await _ticks(5)
	Input.action_press("ui_accept")
	await _ticks(60)
	_check(menu.hides_car() and me.rules.speed == 0 and not _heard(me), "a car still to be won does nothing")
	Input.action_release("ui_accept")

	menu._save("unlocked", "levels", Level.all.map(func(l: Level) -> String: return l.id))
	menu._collection()
	for i in cars.size():
		await _one_car(i)

	# Change car with space still held, then go to Back, then leave
	menu._list.get_child(cars.find("Great Scoot")).grab_focus()
	Input.action_press("ui_accept")
	await _ticks(120)
	menu._list.get_child(cars.find("007")).grab_focus()
	await _ticks(2)
	_check(me.rules.speed < 2 and not me.sound._lightning.playing, "the next car starts from a standstill, without the last one's sounds")
	await _ticks(100)
	_check(me.car._effect.strength > 0.9, "and shows its own effect")
	menu._list.get_child(cars.size()).grab_focus()
	await _ticks(120)
	_check(me.rules.speed == 0 and not _heard(me), "holding space on Back does nothing")
	menu._list.get_child(cars.find("Great Scoot")).grab_focus()
	await _ticks(120)
	menu._back.call()
	await _ticks(2)
	_check(me.rules.speed < 2 and me.car._effect.strength < 0.01 and not me.sound._lightning.volume_linear > 0.01, "it all stops on leaving")
	_check(me.sound.get_children().all(func(p: Node) -> bool: return p.bus == "Cars"), "and the cars behind the menu are silent again")
	_check(me.car._effect._trail.top_level and me.car._effect._trail.transform == Transform3D.IDENTITY and me.car._effect._trail.custom_aabb.position.is_equal_approx(Vector3(-90, -5, -90)) and me.car._effect._looks.all(func(look: ShaderMaterial) -> bool: return look.get_shader_parameter("platform") in [null, Vector4.ZERO]), "and on the track a trail stays where it was left, and is never clipped")

	menu._choose_car()
	menu._list.get_child(cars.find("Great Scoot")).grab_focus()
	await _ticks(60)
	_check(me.rules.speed == 0 and not _heard(me), "choosing a car for a race isn't the place for it")
	Input.action_release("ui_accept")
	DirAccess.remove_absolute(Menu.settings)
	print("FAILED" if failed else "All Collection checks passed")
	quit(1 if failed else 0)


func _one_car(i: int) -> void:
	var me: Racer = game.racer
	var who: String = ToyCar.PAINTS.keys()[i]
	menu._list.get_child(i).grab_focus()
	await _ticks(3)
	_check(me.rules.model == i and me.rules.speed == 0 and not _heard(me), "%s stands still at first" % who)
	var spot := me.position
	Input.action_press("ui_accept")
	await _ticks(150)
	var effect := me.car._effect
	var lets_go := effect is SpeedEffect.Backfire
	_check(_heard(me) and me.sound._engine[0].bus == "Sound" and me.position.is_equal_approx(spot), "holding space is heard, and it stays where it is")
	if effect:
		_check(effect.strength == 0 if lets_go else effect.strength > 0.9, "its flames wait until space is let go" if lets_go else "and shows its effect")
	if effect is SpeedEffect.TimeTravel or effect is SpeedEffect.Bubbles or effect is SpeedEffect.Confetti:
		_check(effect._idle < 0.1 and effect._trail.position.length() > 5, "and its trail slides away behind it")
		await _turns_along(effect)
	if effect and effect is not SpeedEffect.Dashboard:  # which is all on the car itself
		_within_edge(effect)
	if effect is SpeedEffect.TimeTravel:
		_check(me.sound._lightning.playing, "and crackles")
	if effect is SpeedEffect.SpinningCone:
		_check(me.sound._chimes.playing and me.sound._chimes.bus == "Sound" and effect._turning > 0.9, "and rings its chimes")
	Input.action_release("ui_accept")
	var most := 0.0
	var banged := false
	for tick in 20:
		await physics_frame
		most = maxf(most, effect.strength if effect else 0.0)
		banged = banged or me.sound._backfire.playing
	if lets_go:
		_check(most > 0.5 and banged, "then they come with a bang")
	await _ticks(160)
	_check(me.rules.speed == 0 and not _heard(me) and (not effect or effect.strength < 0.01 and effect._idle == INF), "letting go stops everything")


## Something just lit, as the car sees it: as the platform turns, it only moves straight back.
func _turns_along(effect: SpeedEffect) -> void:
	var table: MeshInstance3D = game.showcase._table
	var i := posmod(effect._next - 1, effect._lit.instance_count)
	var seen := func() -> Vector3: return table.global_transform.affine_inverse() * (effect._trail.global_transform * effect._lit.get_instance_transform(i).origin)
	var at: Vector3 = seen.call()
	var facing := table.global_rotation.y
	await _ticks(8)
	var now: Vector3 = seen.call()
	_check(absf(angle_difference(facing, table.global_rotation.y)) > 0.05 and absf(now.x - at.x) < 0.001 and absf(now.y - at.y) < 0.001 and now.z > at.z + 0.05, "and turns with the platform")


## All it burns or blows is clipped at the platform's edge.
func _within_edge(effect: SpeedEffect) -> void:
	var table: MeshInstance3D = game.showcase._table
	var edge := Vector4(table.global_position.x, table.global_position.y + Showcase.HIGH, table.global_position.z, Showcase.EDGE)
	_check(Showcase.EDGE <= table.mesh.get_aabb().size.x / 2 and effect._looks.all(func(look: ShaderMaterial) -> bool:
		return look.shader.code.contains("uniform vec4 platform") and edge.is_equal_approx(look.get_shader_parameter("platform"))), "and nothing of it reaches past the platform's edge")


func _heard(car: Racer) -> bool:
	return car.sound.get_children().any(func(p: Node) -> bool: return p.playing)


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	failed = failed or not ok
	print("ok    " if ok else "WRONG ", what)
