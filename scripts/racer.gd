class_name Racer
extends RigidBody3D
## One player's car in the room. RaceCar decides what happens on the track; off it, the physics engine tumbles the car.

signal exploded

const ROOM := 1    # collision layers
const TRACK := 2
const CARS := 4
const SPIN := 3.0            # how fast a car may tumble when it flies off a ridge, about each of its axes
const LONGEST_FLIGHT := 2.5  # a car that comes to rest on furniture explodes there

var rules: RaceCar
var car: ToyCar
var sound: CarSound
var abilities := AbilityEffect.new()
var _air := 0.0
var _askew := Transform3D.IDENTITY   # how far a car that has just landed still is from where it should be on the track


func _init(track: Track, lane_offset: float, voice := 1.0) -> void:
	rules = RaceCar.new(track, lane_offset)
	car = ToyCar.create()
	add_child(car)
	abilities.fit(car)
	add_child(abilities)
	sound = CarSound.new(voice)
	add_child(sound)
	car.pieces()
	Explosion.prepare()
	var box := BoxShape3D.new()
	box.size = ToyCar.SIZE * 0.92
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = ToyCar.SIZE.y / 2
	add_child(shape)
	center_of_mass_mode = CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = shape.position
	gravity_scale = RaceCar.GRAVITY / 9.8
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.bounce = 0.35
	physics_material_override.friction = 0.5
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 8
	freeze_mode = FREEZE_MODE_KINEMATIC
	freeze = true
	collision_layer = CARS
	collision_mask = ROOM
	transform = _on_track()


## Call once per physics tick.
func drive(delta: float, gas: bool) -> void:
	var before := rules.state
	rules.step(delta, gas)
	match rules.state:
		RaceCar.State.DRIVING, RaceCar.State.JUMPING:
			_straighten()
			transform = _on_track()
			if before == RaceCar.State.WRECKED:
				appear()
		RaceCar.State.FLYING:
			if before == RaceCar.State.DRIVING:
				_take_off()
			_air += delta
			# Tipping over a rail would snag on it. Dropping out of a loop should hit the track straight away.
			collision_mask = ROOM | TRACK if rules.fell or _air > 0.25 else ROOM
			var landed := get_colliding_bodies().any(func(b: Node) -> bool: return b.is_in_group("floor"))
			if landed or _air > LONGEST_FLIGHT:
				_explode()
			elif rules.touch_down(transform, linear_velocity, angular_velocity, delta):
				freeze = true
				_askew = _on_track().affine_inverse() * transform
				linear_velocity = -rules.track.pose(rules.dist).basis.z * rules.speed   # for the sound of it, here and on the other PCs
	car.roll(rules.speed)
	abilities.follow(rules, 1 - car.shadow.transparency)
	sound.follow(rules, linear_velocity)


## Something on the track is in the way.
func trip() -> void:
	if rules.trip():
		_take_off()


## Run into something heavy: explode on the spot, with any ability, or from under half of top speed just stop at it.
func crash() -> void:
	if absf(rules.speed) < RaceCar.TOP_SPEED / 2:
		rules.speed = 0
		return
	linear_velocity = -global_basis.z * rules.speed * 0.45   # what's left of it throws the pieces
	_explode()


func wear(model: int) -> void:
	rules.model = model
	car.wear(model)
	abilities.fit(car)


## Follow a car driven on another PC. Its report is `age` seconds old, so show the car that much further on,
## or further back if that PC's race is slightly ahead of ours.
func mirror(report: Dictionary, age: float) -> void:
	var before := snapshot()
	var flying := rules.state == RaceCar.State.FLYING
	rules.state = report.state
	rules.speed = report.speed
	rules.strain = report.strain
	rules.tip = report.tip
	rules.dist = report.dist
	var at: Transform3D = report.at
	if rules.state in [RaceCar.State.DRIVING, RaceCar.State.JUMPING]:
		rules.dist += rules.speed * age
		_straighten()
		if flying:
			_askew = _on_track().affine_inverse() * transform
			if _askew.origin.length() > 1:   # so many reports were lost that it must have been back on the track for a while
				_askew = Transform3D.IDENTITY
		at = _on_track()
	elif rules.state == RaceCar.State.FLYING:
		at.origin += report.velocity * age
		car.shadow.transparency = 1
	sound.follow(rules, report.velocity)
	show_snapshot([at, rules.state != RaceCar.State.WRECKED, car.shadow.transparency, rules.speed], before)


## Show the car standing on the track, after a wreck or for a new race.
func appear() -> void:
	freeze = true
	collision_layer = CARS
	_askew = Transform3D.IDENTITY
	transform = _on_track()
	car.settle()
	abilities.stop()
	sound.hush()
	show()
	reset_physics_interpolation()


## How the car looks right now, for a replay.
func snapshot() -> Array:
	return [transform, visible, car.shadow.transparency, rules.speed]


## Show a recorded moment. Needs the moment before it too, to see an explosion or a return to the track.
func show_snapshot(now: Array, before: Array) -> void:
	freeze = true
	transform = now[0]
	visible = now[1]
	car.shadow.transparency = now[2]
	var moved: Vector3 = (now[0].origin - before[0].origin) * Engine.physics_ticks_per_second if before and before[1] else Vector3.ZERO
	if not get_tree().paused:   # the other PC's car is still followed then, but its flames should hold still
		car.roll(now[3])
		abilities.follow(rules, 1 - car.shadow.transparency)
	if before and before[1] and not visible:
		get_parent().add_child(Explosion.new(self, moved.limit_length(30)))
	if not before or visible != before[1]:
		reset_physics_interpolation()


## On its lane, sliding and leaning outwards as the bend gets too much for it.
func _on_track() -> Transform3D:
	var out := -signf(rules.strain)
	var slide := smoothstep(0.65, 1.0, absf(rules.strain))
	var shiver := sin(rules.dist * 9.0) * 0.02 * slide
	var lean := Basis(Vector3.BACK, -out * (slide * 0.07 + rules.tip * 0.6))
	var wheel := Vector3(out * ToyCar.SIZE.x / 2, 0, 0)   # the outer wheels stay down
	var turn := Basis(Vector3.UP, out * slide * 0.09 + shiver)
	car.shadow.transparency = clampf(rules.tip * 4, 0, 1)
	var lane := rules.track.pose(rules.dist, rules.offset + out * slide * 0.06)
	if rules.state == RaceCar.State.JUMPING:   # over a gap, nose along its flight until it's about to land
		var flight := rules.track.flight(rules.dist, rules.speed)
		var nose := atan(flight.y) - atan2(-lane.basis.z.y, lane.basis.y.y)
		lane = Transform3D(lane.basis * Basis(Vector3.RIGHT, nose * smoothstep(0, 1.2, flight.x)), lane.origin + Vector3.UP * maxf(flight.x, 0))
		car.shadow.transparency = 1
	return lane * Transform3D(turn * lean, turn * (wheel - lean * wheel)) * _askew


## A car that has just landed settles onto its wheels in about a quarter of a second.
func _straighten() -> void:
	if _askew != Transform3D.IDENTITY:
		_askew = _askew.interpolate_with(Transform3D.IDENTITY, 0.25)
		if _askew.is_equal_approx(Transform3D.IDENTITY):
			_askew = Transform3D.IDENTITY


func _take_off() -> void:
	_air = 0
	car.shadow.transparency = 1
	freeze = false
	linear_velocity = rules.launch()
	if rules.flew:
		angular_velocity = global_basis * Vector3(randf_range(-SPIN, SPIN) - rules.track.ridge_at(rules.dist).dive, randf_range(-SPIN, SPIN), randf_range(-SPIN, SPIN))
		return
	var roll := randf_range(-2, 2) if rules.fell else signf(rules.strain) * randf_range(9, 14)
	angular_velocity = global_basis * Vector3(randf_range(-5, 2), randf_range(-4, 4), roll)


func _explode() -> void:
	rules.land()
	get_parent().add_child(Explosion.new(self, linear_velocity))
	freeze = true
	collision_layer = 0
	hide()
	exploded.emit()
