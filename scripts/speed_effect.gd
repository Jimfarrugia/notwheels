class_name SpeedEffect
extends Node3D
## What some of Jim's cars do near top speed, or when they slow down or pull away. It's worked out from the car's speed and place alone, so it also works for
## another PC's car and in the replay. Nothing moves unless follow() is called, so a pause stops it.

const FROM := 18.0          # the speed it starts at...
const FULL := 21.0          # ...and is at its strongest
const TRAIL := 0.15         # how fast a trail slides away behind a car on show, next to the car's speed

var shows_at := RaceCar.TOP_SPEED   # the speed that shows it best
var strength := 0.0
var clock := 0.0            # goes round every 8 seconds, because the graphics card keeps it with few digits
var _looks: Array[ShaderMaterial] = []
var _light: OmniLight3D     # for those that glow
var _lit: MultiMesh         # for those that leave things to burn out by themselves
var _lasts := 0.0           # how long those take, in seconds...
var _idle := INF            # ...and how long ago the last one was lit
var _next := 0
var _trail: MultiMeshInstance3D   # what is left behind in the room, if anything
var _edge := 0.0            # for a car on a platform: how far it reaches. 0 on the track


## The effect a car has, or null. `model` holds the car's parts, for those that move them.
static func of(look: String, model: Node3D) -> SpeedEffect:
	match look:
		"not_rod": return Backfire.new()
		"great_scoot": return TimeTravel.new(model)
		"match_box": return BurningMatches.new()
		"batmobile": return Backfire.new(Backfire.NOZZLE, 1.5)
		"double_o_seven": return Bubbles.new(model)
		"snub_nose": return Wheelie.new(model)
		"firebird": return JetFlame.new()
		"chomper": return Jaws.new(model)
		"kind_man_van": return LooseDoor.new(model)
		"ice_cream_van": return SpinningCone.new(model)
		"clown_car": return Confetti.new(model)
		"tour_bus": return NeonSign.new(model)
		"kitt": return Dashboard.new(model)
	return null


func _shine(glow: Color, light_at: Vector3) -> void:
	_light = OmniLight3D.new()
	_light.light_color = glow
	_light.omni_range = 1.6
	_light.position = light_at
	_light.light_energy = 0
	_light.light_specular = 0.15    # or its reflection is a hot spot on the plastic
	add_child(_light)


## Call once per physics tick. `grip` falls to 0 as the car leaves the track.
func follow(speed: float, grip: float) -> void:
	_burn(smoothstep(FROM, FULL, speed) * grip)


func _burn(how_strongly: float) -> void:
	strength = how_strongly
	clock = fposmod(clock + 1.0 / Engine.physics_ticks_per_second, 8.0)
	_idle += 1.0 / Engine.physics_ticks_per_second
	if _idle > _lasts and _idle != INF:   # all burnt out. Put them away before the clock comes round again
		_put_away()
	if _light:
		_light.visible = strength > 0.01 and Graphics.effects_shine()
		_light.light_energy = strength * randf_range(1.2, 2.6)
	for look in _looks:
		look.set_shader_parameter("clock", clock)
		look.set_shader_parameter("strength", strength)


## Put everything out and back at once, for a car that is being moved or shown standing still.
func stop() -> void:
	_put_away()
	if _trail:
		_slide(-_trail.position)
		_trail.reset_physics_interpolation()
	follow(0, 0)


## For a car on a platform that turns with it: move what it has left behind, instead of the car. That lies on the platform too, and all it
## burns or blows is clipped at the edge. Call before follow(), or with 0 back on the track.
func stand(edge: float, speed := 0.0) -> void:
	if edge != _edge:
		_put_away()
		_edge = edge
		if _trail:
			_slide(-_trail.position)
			_trail.top_level = edge == 0    # which changes where it is
			_trail.transform = Transform3D.IDENTITY
		for look in _looks:
			look.set_shader_parameter("platform", Vector4.ZERO)
		stop()
	if edge > 0:
		for look in _looks:   # every tick, as the platform isn't in the same place on every level
			look.set_shader_parameter("platform", Vector4(global_position.x, global_position.y, global_position.z, edge))
		_slide(Vector3(0, 0, speed * TRAIL / Engine.physics_ticks_per_second))


func _slide(by: Vector3) -> void:
	if _trail:
		_trail.position += by
		_trail.custom_aabb.position -= by   # still round the room


## Where the car is, as its trail sees it.
func _from_trail() -> Transform3D:
	return Transform3D(global_basis, global_position - _trail.position) if _trail.top_level else Transform3D(Basis.IDENTITY, -_trail.position)


## Leave one of a swarm to burn out by itself, in place of the oldest.
func _leave(at: Transform3D, when: float, how: float) -> void:
	_lit.set_instance_transform(_next, at)
	_lit.set_instance_custom_data(_next, Color(fposmod(when, 8.0), how, randf()))
	_lit.reset_instance_physics_interpolation(_next)
	_next = (_next + 1) % _lit.instance_count
	_idle = 0


func _put_away() -> void:
	_idle = INF
	if _lit:
		for i in _lit.instance_count:
			_lit.set_instance_custom_data(i, Color(0, 0, 0, 0))


## Let a swarm stay where it was lit, anywhere in the room, instead of moving with the car.
func _stay(swarm: MultiMeshInstance3D) -> void:
	_trail = swarm
	swarm.top_level = true
	swarm.custom_aabb = AABB(Vector3(-90, -5, -90), Vector3(180, 50, 180))


## A lot of quads drawn at once by one of the shaders in effects/.
func _swarm(shader: String, count: int, size: Vector2, settings: Dictionary) -> MultiMeshInstance3D:
	Explosion.prepare()
	var look := ShaderMaterial.new()
	look.shader = load("res://effects/%s.gdshader" % shader)
	look.set_shader_parameter("noise", Explosion.clouds)
	for setting: String in settings:
		look.set_shader_parameter(setting, settings[setting])
	_looks.append(look)
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = look
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = quad
	many.instance_count = count
	for i in count:
		many.set_instance_transform(i, Transform3D.IDENTITY)
	var swarm := MultiMeshInstance3D.new()
	swarm.multimesh = many
	swarm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	swarm.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2))
	add_child(swarm)
	return swarm


## What a glowing tube is made of.
func _glow(settings: Dictionary) -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = load("res://effects/glowing_cable.gdshader")
	for setting: String in settings:
		look.set_shader_parameter(setting, settings[setting])
	return look


## Two lines of fire left burning on the track behind the back wheels, blue at the foot and yellow at the tips, lightning round the car, and
## cables that glow.
class TimeTravel extends SpeedEffect:
	const LASTS := 0.42
	const GAP := 0.075      # between flames
	const WHEELS := Vector3(0.1525, 0.0, 0.26)
	const COUNT := 288      # enough for both wheels at top speed
	const BLINKS := [       # when the cables dip in the clock's 8 seconds, and for how long: uneven, and often two or three together
		Vector2(0.45, 0.05), Vector2(0.56, 0.08), Vector2(1.70, 0.05), Vector2(2.35, 0.07), Vector2(2.47, 0.04), Vector2(2.58, 0.10), Vector2(3.80, 0.04),
		Vector2(4.75, 0.08), Vector2(4.88, 0.05), Vector2(5.60, 0.05), Vector2(6.42, 0.05), Vector2(6.52, 0.05), Vector2(6.64, 0.08), Vector2(7.40, 0.06)]

	var _was: Transform3D   # where the car was last tick
	var _cables: ShaderMaterial
	var _halo: ShaderMaterial

	func _init(model: Node3D) -> void:
		_shine(Color(0.35, 0.6, 1.0), Vector3(0, 0.12, 0.3))
		var swarm := _swarm("speed_flame", COUNT, Vector2.ONE, {"lasts": LASTS, "shape": Vector2(1.2, 0.6), "calm": 1.0,
			"core": Vector3(0.3, 0.24, 2.4), "edge": Vector3(0.2, 0.12, 1.9), "cover": 1.0})
		# The same flames again, drawn over their own blue feet
		var fire: ShaderMaterial = _looks[0].duplicate()
		fire.render_priority = 1
		fire.set_shader_parameter("shape", Vector2(1.15, 1.2))
		fire.set_shader_parameter("shift", Vector2(0.32, 0.2))     # as in the film, with the blue beside them on the left
		fire.set_shader_parameter("calm", 0.0)
		fire.set_shader_parameter("core", Vector3(5.0, 4.2, 2.6))
		fire.set_shader_parameter("edge", Vector3(3.0, 1.1, 0.06))
		_looks[0].next_pass = fire
		_looks.append(fire)
		_stay(swarm)
		_lit = swarm.multimesh
		_lasts = LASTS
		_swarm("lightning", 14, Vector2(0.42, 0.21), {})
		_cables = _glow({"core": Vector3(3.2, 5.0, 6.5), "edge": Vector3(0.3, 1.6, 4.5)})
		_halo = _glow({"grow": 0.016, "cover": 0.0, "core": Vector3(0.12, 0.5, 1.1), "edge": Vector3(0.0, 0.1, 0.4)})
		_cables.next_pass = _halo
		for part in ["WiresL", "WiresR", "Coils"]:
			(model.find_child(part, true, false) as MeshInstance3D).material_overlay = _cables   # on this car only: its paint is shared
		clock = randf() * 8     # or two of these cars would blink together

	func follow(speed: float, grip: float) -> void:
		super(speed, grip)
		var lit := strength
		if strength > 0.85 and BLINKS.any(func(b: Vector2) -> bool: return clock >= b.x and clock < b.x + b.y):
			lit *= 0.2
		_cables.set_shader_parameter("lit", lit)
		_halo.set_shader_parameter("lit", lit)
		var tick := 1.0 / Engine.physics_ticks_per_second
		var now := _from_trail()
		var moved := _was.origin.distance_to(now.origin)
		var gap := GAP * maxf(1, speed / RaceCar.TOP_SPEED)     # or a boost would need more flames than there are
		if strength > 0.01 and moved < 2:   # further is a jump, such as a return to the track
			for i in ceili(moved / gap):
				var t := i / (moved / gap)
				for side in [-1, 1]:
					_light_flame(_was.interpolate_with(now, t) * (WHEELS * Vector3(side, 1, 1)), now.basis, clock + t * tick)
		_was = now

	## Lit a tick from now, when the car on the screen gets there.
	func _light_flame(at: Vector3, facing: Basis, when: float) -> void:
		var size := Vector3(randf_range(0.12, 0.18), randf_range(0.11, 0.22), 1)
		_leave(Transform3D(facing.orthonormalized().scaled_local(size), at + facing.x * randf_range(-0.012, 0.012)), when, strength)


## Flames streaming back from the match heads.
class BurningMatches extends SpeedEffect:
	const HEADS := AABB(Vector3(-0.11, 0.095, 0.365), Vector3(0.22, 0.08, 0.0))

	func _init() -> void:
		_shine(Color(1.0, 0.55, 0.18), Vector3(0, 0.2, 0.5))
		var again := 0.24
		var fire := _swarm("speed_flame", 56, Vector2.ONE, {"lasts": again, "again": again, "drift": 0.34,
			"core": Vector3(5.0, 3.0, 0.9), "edge": Vector3(2.6, 0.55, 0.04)}).multimesh
		for i in fire.instance_count:
			var back := Basis(Quaternion(Vector3.UP, Vector3(randf_range(-0.12, 0.12), randf_range(0.05, 0.4), 1).normalized()))
			var at := HEADS.position + HEADS.size * Vector3(randf(), randf(), 0)
			fire.set_instance_transform(i, Transform3D(back.scaled_local(Vector3(randf_range(0.07, 0.13), randf_range(0.12, 0.22), 1)), at))
			fire.set_instance_custom_data(i, Color(0, randf_range(0.6, 1), randf()))


## Small flames spat out of the exhaust when the driver lets go: one burst, which dies away in under a second.
class Backfire extends SpeedEffect:
	const LASTS := 0.16
	const COUNT := 96       # more than can burn at once
	const SIZE := 0.6       # how big its flames are
	const SLOWEST := 5.0    # no flames below this speed
	const PIPES := [        # ends of the Not Rod's on the right, as in blender/not_rod.py, and how wide they are
		[Vector3(0.035, 0.054, 0.375), 0.030], [Vector3(0.100, 0.054, 0.368), 0.030], [Vector3(0.053, 0.126, 0.376), 0.047], [Vector3(0.146, 0.104, 0.372), 0.030],
		[Vector3(0.160, 0.044, 0.360), 0.024], [Vector3(0.138, 0.170, 0.350), 0.026], [Vector3(0.028, 0.202, 0.345), 0.026], [Vector3(0.084, 0.202, 0.340), 0.025]]
	const NOZZLE := [       # the Batmobile's single big one, as in blender/batmobile.py: flames from all over its mouth make one big gout
		[Vector3(0.0, 0.073, 0.378), 0.056], [Vector3(0.013, 0.082, 0.378), 0.044], [Vector3(0.012, 0.062, 0.378), 0.044]]

	var _pipes: Array
	var _long: float        # how long its flames are, next to the Not Rod's
	var _was := 0.0         # last tick's speed
	var _eased := 0.0       # 1 is coasting, 0 is pulling. Eased, because another PC's reports come unevenly
	var _spit := 0.0        # how hard it's spitting
	var _pulled := false    # since the last burst, so there can be another

	func _init(pipes := PIPES, long := 1.0) -> void:
		_pipes = pipes
		_long = long
		_lasts = LASTS
		_shine(Color(1.0, 0.5, 0.16), Vector3(0, 0.12, 0.5))
		_lit = _swarm("speed_flame", COUNT, Vector2.ONE, {"lasts": LASTS, "drift": 0.16 * long * SIZE, "jet": true, "core": Vector3(5.0, 3.0, 0.9), "edge": Vector3(2.6, 0.55, 0.04)}).multimesh

	func follow(speed: float, grip: float) -> void:
		var coasting := CarSound.is_coasting(speed, _was, global_basis)
		_was = speed
		_eased = lerpf(_eased, float(coasting), 0.3)
		if _eased < 0.2:    # really pulling. A late report or two from another PC doesn't bring it this low
			_pulled = true
			_spit = 0
		elif _pulled and _eased >= 0.5:
			_pulled = false
			_spit = 1
		_spit = _spit * 0.93 * grip if _spit > 0.12 and grip > 0.5 and speed > SLOWEST else 0.0
		_burn(_spit)
		for pipe: Array in _pipes:
			for side: int in [-1, 1]:
				if randf() < _spit * 0.35:
					_light_flame(pipe[0] * Vector3(side, 1, 1), pipe[1])

	func stop() -> void:
		_was = 0
		_eased = 0
		super()

	func _light_flame(at: Vector3, wide: float) -> void:
		var back := Basis(Quaternion(Vector3.UP, Vector3(randf_range(-0.15, 0.15), randf_range(-0.05, 0.25), 1).normalized()))
		_leave(Transform3D(back.scaled_local(Vector3(wide * randf_range(2.6, 3.8), randf_range(0.14, 0.3) * _long, 1) * SIZE), at), clock, randf_range(0.7, 1))


## A steady flame out of the Firebird's jet pipe: blue, with a short, nearly white one inside it.
class JetFlame extends SpeedEffect:
	const MOUTH := Vector3(0, 0.061, 0.355)     # as in blender/firebird.py
	const AGAIN := 0.2

	func _init() -> void:
		_shine(Color(0.35, 0.6, 1.0), Vector3(0, 0.12, 0.55))
		# Low's renderer shows the deep blue darker and heavier, so there it's lighter, and shorter round the same pale core
		var simple := RenderingServer.get_current_rendering_method() == Graphics.SIMPLE
		var long := 0.7 if simple else 1.0
		var deep := Vector3(0.0, 0.9, 3.0) if simple else Vector3(0.0, 0.3, 2.4)
		_stream(56, 0.26 * long, 0.085, 0.4 * long, {"core": Vector3(0.4, 1.9, 4.6), "edge": deep})
		_stream(24, 0.09, 0.048, 0.28, {"core": Vector3(4.6, 5.2, 5.8), "edge": Vector3(0.9, 2.2, 4.8)})
		_looks[1].render_priority = 1   # or the blue hides the pale core

	func _stream(count: int, drift: float, wide: float, tall: float, colors: Dictionary) -> void:
		# thin blue over the orange track looks pink unless it hides more
		var fire := _swarm("speed_flame", count, Vector2.ONE, colors.merged({"lasts": AGAIN, "again": AGAIN, "drift": drift, "cover": 1.5, "jet": true})).multimesh
		for i in count:
			var back := Basis(Quaternion(Vector3.UP, Vector3(randf_range(-0.05, 0.05), randf_range(-0.03, 0.08), 1).normalized()))
			var at := MOUTH + Vector3(randf_range(-0.016, 0.016), randf_range(-0.016, 0.016), 0)
			fire.set_instance_transform(i, Transform3D(back.scaled_local(Vector3(wide, tall, 1) * randf_range(0.75, 1.15)), at))
			fire.set_instance_custom_data(i, Color(0, randf_range(0.6, 1), randf()))


## 007's propellers, spinning as it moves, and the bubbles they leave hanging over the track. More of them the faster it goes.
class Bubbles extends SpeedEffect:
	const SLOWEST := 3.0    # no bubbles below this speed...
	const MOST := 18.0      # ...and no more of them above this one
	const SPIN := 0.35      # most the propellers turn in a tick. They look the same every quarter turn, so faster would seem slower
	const LASTS := 1.1
	const COUNT := 160      # more than are left before they pop

	var _screws: Array[Node]
	var _bubbles: ShaderMaterial
	var _was: Transform3D   # where the car was last tick
	var _followed := 0      # the last tick it moved in

	func _init(model: Node3D) -> void:
		_screws = model.find_children("Screw*", "", true, false)
		var swarm := _swarm("bubble", COUNT, Vector2.ONE, {"lasts": LASTS})
		_stay(swarm)
		_lit = swarm.multimesh
		_lasts = LASTS
		_bubbles = _looks[0]

	func follow(speed: float, grip: float) -> void:
		_burn(smoothstep(SLOWEST, MOST, speed) * grip)
		var tick := 1.0 / Engine.physics_ticks_per_second
		var now := _from_trail()
		var moved := now.origin - _was.origin
		for screw: Node3D in _screws:
			screw.rotate_z(-SPIN * clampf(speed / 10, -1, 1))
			if randf() < strength * 0.6 and moved.length() < 2:   # further is a jump, such as a return to the track
				var t := randf()
				var stray := Vector3(randf_range(-1, 1), randf_range(-0.3, 1), randf_range(-1, 1)) * 0.9
				var at := _was.interpolate_with(now, t) * (screw.position + Vector3(0, 0, 0.03))
				_leave(Transform3D(Vector3.RIGHT, Vector3.UP, moved / tick + stray, at), clock + t * tick, randf_range(0.016, 0.042))
		_was = now
		_followed = Engine.get_physics_frames()

	## Fresh bubbles move as fast as the car, so they need the clock between ticks too, or they'd shake against it.
	func _process(_delta: float) -> void:
		var part := Engine.get_physics_interpolation_fraction() if _followed == Engine.get_physics_frames() else 1.0
		_bubbles.set_shader_parameter("clock", clock + part / Engine.physics_ticks_per_second)

	func stop() -> void:
		super()
		for screw: Node3D in _screws:
			screw.rotation = Vector3.ZERO


## Snub Nose lifts its nose while it's pulling hard from a standstill or a crawl. Its brake lights shine as it slows down, brighter the slower
## it goes, and fully while it stands. They go out at once when it pulls away.
class Wheelie extends SpeedEffect:
	const AXLE := Vector3(0, 0.084, 0)          # as in blender/snub_nose.py
	const HIGHEST := deg_to_rad(18)             # any more and its floor is in the track
	const LAMP := Vector3(0.117, 0.139, 0.152)  # the outer two, just clear of the glass
	const DIMMEST := 0.25   # at top speed
	const SURE := 3         # ticks without slowing down before they go out. Another PC's car can seem to stop slowing for one

	var _model: Node3D
	var _was := 0.0         # last tick's speed
	var _up := 0.0
	var _lamps := Node3D.new()
	var _brakes := ShaderMaterial.new()
	var _lit_up := 0.0      # the brake lights, from 0 to 1
	var _steady := SURE     # ticks since it last slowed down or stood

	func _init(model: Node3D) -> void:
		_model = model
		shows_at = 8    # where its nose stays up
		_brakes.shader = preload("res://effects/brake_light.gdshader")
		var glass := QuadMesh.new()
		glass.size = Vector2.ONE * 0.1
		for side: float in [-1, 1]:
			var lamp := MeshInstance3D.new()
			lamp.mesh = glass
			lamp.material_override = _brakes
			lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lamp.position = LAMP * Vector3(side, 1, 1)
			_lamps.add_child(lamp)
		add_child(_lamps)

	func follow(speed: float, grip: float) -> void:
		var coasting := CarSound.is_coasting(speed, _was, global_basis)
		var pulling := speed > 0.5 and not coasting
		_steady = 0 if coasting or maxf(absf(speed), absf(_was)) < 0.05 else _steady + 1
		_was = speed
		_lit_up = lerpf(1, DIMMEST, minf(absf(speed) / RaceCar.TOP_SPEED, 1)) * grip if _steady < SURE else 0.0
		_brakes.set_shader_parameter("lit", _lit_up)
		_up = lerpf(_up, 1 - smoothstep(8, 17, speed) if pulling else 0.0, 0.15)
		_burn(_up * grip)
		var turn := Basis(Vector3.RIGHT, HIGHEST * strength)
		_model.transform = Transform3D(turn, AXLE - turn * AXLE)
		_lamps.transform = _model.transform

	func stop() -> void:
		_was = 0
		_up = 0
		super()


## Chomper's lower jaw drops open and snaps shut, again and again.
class Jaws extends SpeedEffect:
	const HINGE := Vector3(0, 0.291, -0.028)    # as in blender/chomper.py
	const WIDEST := deg_to_rad(12)
	const BITE := 0.4       # seconds from one to the next. It must go into 8, where the clock comes round

	var _parts := {}        # the jaw and its teeth, and where they belong

	func _init(model: Node3D) -> void:
		for part in ["Jaw", "TeethBottom"]:
			var one: Node3D = model.find_child(part, true, false)
			_parts[one] = one.position

	func follow(speed: float, grip: float) -> void:
		super(speed, grip)
		var t := fmod(clock, BITE) / BITE
		var turn := Basis(Vector3.RIGHT, -WIDEST * strength * smoothstep(0, 0.6, t) * (1 - smoothstep(0.7, 0.9, t)))
		for part: Node3D in _parts:
			part.transform = Transform3D(turn, HINGE + turn * (_parts[part] - HINGE))


## The Kind Man Van's left rear door has a bad latch: it flies open, flaps in the wind, and bangs shut as the van slows down.
class LooseDoor extends SpeedEffect:
	const HINGE := Vector3(-0.140, 0, 0.374)    # as in blender/kind_man_van.py
	const WIDEST := deg_to_rad(82)      # any wider and its edge cuts into the barrier in a hard right bend, further than the van itself does
	const RESTS := deg_to_rad(72)       # where the wind holds it, more or less
	const WIND := 100.0                 # how hard it's blown open...
	const LATCH := 35.0                 # ...and falls shut
	const DRAG := 3.5
	const BOUNCE := 0.45                # how much of its speed is left when it hits something

	var _door: Node3D
	var _place: Vector3     # where it belongs
	var _open := 0.0        # how far, as an angle...
	var _swing := 0.0       # ...and how fast that grows, each second
	var _gone := 0.0        # how far the van has driven, for the gusts

	func _init(model: Node3D) -> void:
		_door = model.find_child("DoorLeft", true, false)
		_place = _door.position

	func follow(speed: float, grip: float) -> void:
		super(speed, grip)
		var tick := 1.0 / Engine.physics_ticks_per_second
		_gone += speed * tick
		var gust := 0.10 * sin(_gone * 0.37) + 0.14 * sin(_gone * 0.91)
		var push := (RESTS + gust - _open) * WIND if strength > 0.5 else (-0.2 - _open) * LATCH   # past shut, so it stays shut
		_swing += (push - _swing * DRAG) * tick
		_open += _swing * tick
		if _open < 0 or _open > WIDEST:
			_open = clampf(_open, 0, WIDEST)
			_swing *= -BOUNCE if absf(_swing) > 1 else 0.0      # or it would rattle for ever
		var turn := Basis(Vector3.UP, -_open)
		_door.transform = Transform3D(turn, HINGE + turn * (_place - HINGE))

	func stop() -> void:
		_open = 0
		_swing = 0
		_gone = 0
		super()


## The Ice Cream Van's giant cone spins like a drill, and its loudspeaker turns round on its post. CarSound plays the chimes.
class SpinningCone extends SpeedEffect:
	const TIP := Vector3(0, 0.330, 0.302)       # of the cone, as in blender/ice_cream_van.py...
	const TILT := deg_to_rad(17)                # ...and how far it's raised
	const POST := Vector3(0, 0.344, -0.158)     # the loudspeaker's
	const CONE := 0.36      # how far each turns for every 10 cm driven, at full strength: over a turn a second near top speed...
	const SPEAKER := 0.13   # ...and nearly half a turn
	const EASE := 0.06      # how soon they follow the car. Lower is slower

	var _cone: Node3D
	var _speaker: Node3D
	var _places: Array[Vector3]     # where they belong
	var _turning := 0.0
	var _cone_at := 0.0
	var _speaker_at := 0.0

	func _init(model: Node3D) -> void:
		_cone = model.find_child("Cone", true, false)
		_speaker = model.find_child("Speaker", true, false)
		_places = [_cone.position, _speaker.position]

	func follow(speed: float, grip: float) -> void:
		super(speed, grip)
		_turning = lerpf(_turning, strength, EASE) if strength > 0 or _turning > 0.001 else 0.0
		var driven := speed / Engine.physics_ticks_per_second
		_cone_at = fposmod(_cone_at + driven * CONE * _turning, TAU)
		_speaker_at = fposmod(_speaker_at + driven * SPEAKER * _turning, TAU)
		_turn(_cone, _places[0], TIP, Basis(Vector3(0, sin(TILT), -cos(TILT)), _cone_at))
		_turn(_speaker, _places[1], POST, Basis(Vector3.UP, _speaker_at))

	func _turn(part: Node3D, place: Vector3, about: Vector3, turn: Basis) -> void:
		part.transform = Transform3D(turn, about + turn * (place - about))

	func stop() -> void:
		_turning = 0
		_cone_at = 0
		_speaker_at = 0
		super()


## The Clown Car's two horns blow confetti out behind it, in puffs with a little in between, and its four clowns wobble their heads.
## CarSound sounds a party horn with each puff.
class Confetti extends SpeedEffect:
	const HORN := Vector3(0.060, 0.069, 0.365)      # the mouth of the right one, as in blender/clown_car.py
	const NECKS := {"ClownTop": Vector3(0.004, 0.351, 0.027), "ClownBack": Vector3(0.004, 0.244, 0.242),
		"ClownLeft": Vector3(-0.120, 0.255, -0.012), "ClownRight": Vector3(0.120, 0.254, 0.046)}
	const WIDEST := deg_to_rad(16)      # how far a head leans
	const EASE := 0.08      # how soon the heads follow the car. Lower is slower
	const LASTS := 1.2
	const COUNT := 560      # more than are in the air at once
	const AGAIN := 2.2      # seconds from one puff to the next, at least: longer than CarSound's horn
	const BLOWS := 0.5      # how long one lasts

	var puff := 0.0         # how hard it's blowing: 1 as it starts, and down to 0
	var _since := AGAIN     # the last puff began
	var _wobble := 0.0
	var _heads := {}        # and where they belong
	var _was: Transform3D   # where the car was last tick

	func _init(model: Node3D) -> void:
		for head: String in NECKS:
			var one: Node3D = model.find_child(head, true, false)
			_heads[one] = one.position
		var swarm := _swarm("confetti", COUNT, Vector2.ONE, {"lasts": LASTS})
		_stay(swarm)
		_lit = swarm.multimesh
		_lasts = LASTS

	func follow(speed: float, grip: float) -> void:
		super(speed, grip)
		var tick := 1.0 / Engine.physics_ticks_per_second
		_since += tick
		if strength > 0.3 and _since >= AGAIN:
			_since = 0
		puff = maxf(1 - _since / BLOWS, 0) if strength > 0 else 0.0
		var now := _from_trail()
		var moved := now.origin - _was.origin
		if moved.length() < 2:      # further is a jump, such as a return to the track
			for side: int in [-1, 1]:
				for i in floori(strength * (0.7 + 7 * puff) + randf()):
					var t := randf()
					var at := _was.interpolate_with(now, t) * (HORN * Vector3(side, 1, 1))
					var blown := now.basis * Vector3(randf_range(-2.2, 2.2) + side * 0.5, randf_range(0.5, 4.2), randf_range(0.5, 4.0))
					_leave(Transform3D(Vector3.RIGHT, Vector3.UP, moved / tick + blown, at), clock + t * tick, randf_range(0.010, 0.019))
		_was = now
		_wobble = lerpf(_wobble, strength, EASE) if strength > 0 or _wobble > 0.001 else 0.0
		var beat := clock * TAU / 8     # only whole turns of this fit the clock
		for i in _heads.size():
			var head: Node3D = _heads.keys()[i]
			var neck: Vector3 = NECKS[str(head.name)]
			var turn := Basis.from_euler(Vector3(sin(beat * (19 + i) + i * 2) * 0.7, sin(beat * 11 + i) * 0.8, sin(beat * (25 - i) + i * 1.7)) * WIDEST * _wobble)
			head.transform = Transform3D(turn, neck + turn * (_heads[head] - neck))

	func stop() -> void:
		_since = AGAIN
		_wobble = 0
		super()


## The neon sign on the back of the Tour Bus flickers on, stays lit near top speed, and goes out the same way backwards. So a brief touch of it
## is only a flicker. CarSound makes it buzz.
class NeonSign extends SpeedEffect:
	const TAKES := 0.7      # seconds from dark to steady
	const BLINKS := [       # how far along that is, and how bright it gets from there on
		Vector2(0, 0), Vector2(0.06, 0.8), Vector2(0.13, 0), Vector2(0.28, 0.5), Vector2(0.33, 0), Vector2(0.40, 1), Vector2(0.52, 0.1), Vector2(0.62, 0.9),
		Vector2(0.70, 0.25), Vector2(0.80, 1)]

	var lit := 0.0
	var _along := 0.0
	var _tubes: ShaderMaterial
	var _halo: ShaderMaterial

	func _init(model: Node3D) -> void:
		_shine(Color(1.0, 0.22, 0.55), Vector3(0, 0.25, 0.56))
		_light.light_specular = 0       # or it's a purple spot on the track
		_tubes = _glow({"clamped": false, "core": Vector3(3.6, 0.95, 2.2), "edge": Vector3(2.6, 0.06, 1.0)})
		var bright := 1.0 if RenderingServer.get_current_rendering_method() == Graphics.SIMPLE else 0.15     # the others have a glow of their own
		_halo = _glow({"clamped": false, "grow": 0.004, "cover": 0.0, "core": Vector3(0.55, 0.03, 0.24) * bright, "edge": Vector3(0.2, 0.0, 0.08) * bright})
		_tubes.next_pass = _halo
		var letters: MeshInstance3D = model.find_child("Neon", true, false)
		letters.material_overlay = _tubes     # on this bus only: its paint is shared
		# The tubes are so thin that some of their paint came out as black, shiny specks. They're one colour, so they need none
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color("5c4047")
		glass.roughness = 0.1
		letters.material_override = glass

	func follow(speed: float, grip: float) -> void:
		super(speed, grip)
		_along = move_toward(_along, float(strength > 0), 1 / TAKES / Engine.physics_ticks_per_second)
		for blink: Vector2 in BLINKS:
			if _along >= blink.x:
				lit = blink.y
		_tubes.set_shader_parameter("lit", lit)
		_halo.set_shader_parameter("lit", lit)
		_light.visible = lit > 0 and Graphics.effects_shine()
		_light.light_energy = lit * 0.35

	func stop() -> void:
		_along = 0
		super()


## KITT's rear window shows its dashboard: voice bars that talk, and panels that light up in turn as it gets faster. The red light on its nose sweeps
## from side to side. CarSound lets it chatter in bleeps meanwhile.
class Dashboard extends SpeedEffect:
	func _init(model: Node3D) -> void:
		for part: String in ["RearWindow", "Scanner"]:
			var look := ShaderMaterial.new()
			look.shader = load("res://effects/kitt_%s.gdshader" % part.to_snake_case())
			(model.find_child(part, true, false) as MeshInstance3D).material_overlay = look     # on this car only: its paint is shared
			_looks.append(look)
		_looks[0].set_shader_parameter("words", load("res://effects/kitt_words.png"))
		clock = randf() * 8     # or two of these cars would say the same
