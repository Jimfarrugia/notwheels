class_name SpeedEffect
extends Node3D
## What some of Jim's cars do near top speed, or when they slow down. It's worked out from the car's speed and place alone, so it also works for
## another PC's car and in the replay. Nothing moves unless follow() is called, so a pause stops it.

const FROM := 18.0          # the speed it starts at...
const FULL := 21.0          # ...and is at its strongest

var strength := 0.0
var clock := 0.0            # goes round every 8 seconds, because the graphics card keeps it with few digits
var _looks: Array[ShaderMaterial] = []
var _light := OmniLight3D.new()


## The effect a car has, or null.
static func of(look: String) -> SpeedEffect:
	match look:
		"not_rod": return Backfire.new()
		"great_scoot": return TimeTravel.new()
		"match_box": return BurningMatches.new()
	return null


func _init(glow: Color, light_at: Vector3) -> void:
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
	_light.visible = strength > 0.01 and Graphics.effects_shine()
	_light.light_energy = strength * randf_range(1.2, 2.6)
	for look in _looks:
		look.set_shader_parameter("clock", clock)
		look.set_shader_parameter("strength", strength)


## Put everything out at once, for a car that is being moved or shown standing still.
func stop() -> void:
	follow(0, 0)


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


## Two lines of blue flame left burning on the track behind the back wheels, and lightning round the car.
class TimeTravel extends SpeedEffect:
	const LASTS := 0.42
	const GAP := 0.075      # between flames
	const WHEELS := Vector3(0.1525, 0.0, 0.26)
	const COUNT := 288      # enough for both wheels at top speed

	var _trail: MultiMesh
	var _next := 0
	var _was: Transform3D   # where the car was last tick
	var _idle := INF        # seconds since the last flame was lit

	func _init() -> void:
		super(Color(0.35, 0.6, 1.0), Vector3(0, 0.12, 0.3))
		var swarm := _swarm("speed_flame", COUNT, Vector2.ONE, {"lasts": LASTS, "core": Vector3(0.45, 1.7, 4.2), "edge": Vector3(0.0, 0.16, 1.7), "cover": 0.9})
		swarm.top_level = true      # the flames stay where they were lit
		swarm.custom_aabb = AABB(Vector3(-40, -5, -40), Vector3(80, 40, 80))    # anywhere in the room
		_trail = swarm.multimesh
		_swarm("lightning", 14, Vector2(0.42, 0.21), {})

	func follow(speed: float, grip: float) -> void:
		super(speed, grip)
		var tick := 1.0 / Engine.physics_ticks_per_second
		var now := global_transform
		var moved := _was.origin.distance_to(now.origin)
		_idle += tick
		if strength > 0.01 and moved < 2:   # further is a jump, such as a return to the track
			_idle = 0
			for i in ceili(moved / GAP):
				var t := i / (moved / GAP)
				for side in [-1, 1]:
					_light_flame(_was.interpolate_with(now, t) * (WHEELS * Vector3(side, 1, 1)), now.basis, clock + t * tick)
		elif _idle > LASTS and _idle != INF:    # all burnt out. Put them away before the clock comes round again
			stop()
		_was = now

	func stop() -> void:
		_idle = INF
		for i in COUNT:
			_trail.set_instance_custom_data(i, Color(0, 0, 0, 0))
		super()

	## Lit a tick from now, when the car on the screen gets there.
	func _light_flame(at: Vector3, facing: Basis, when: float) -> void:
		var size := Vector3(randf_range(0.12, 0.18), randf_range(0.11, 0.22), 1)
		_trail.set_instance_transform(_next, Transform3D(facing.orthonormalized().scaled_local(size), at + facing.x * randf_range(-0.012, 0.012)))
		_trail.set_instance_custom_data(_next, Color(fposmod(when, 8.0), strength, randf()))
		_trail.reset_instance_physics_interpolation(_next)
		_next = (_next + 1) % COUNT


## Flames streaming back from the match heads.
class BurningMatches extends SpeedEffect:
	const HEADS := AABB(Vector3(-0.11, 0.095, 0.365), Vector3(0.22, 0.08, 0.0))

	func _init() -> void:
		super(Color(1.0, 0.55, 0.18), Vector3(0, 0.2, 0.5))
		var again := 0.24
		var fire := _swarm("speed_flame", 56, Vector2.ONE, {"lasts": again, "again": again, "drift": 0.34,
			"core": Vector3(5.0, 3.0, 0.9), "edge": Vector3(2.6, 0.55, 0.04)}).multimesh
		for i in fire.instance_count:
			var back := Basis(Quaternion(Vector3.UP, Vector3(randf_range(-0.12, 0.12), randf_range(0.05, 0.4), 1).normalized()))
			var at := HEADS.position + HEADS.size * Vector3(randf(), randf(), 0)
			fire.set_instance_transform(i, Transform3D(back.scaled_local(Vector3(randf_range(0.07, 0.13), randf_range(0.12, 0.22), 1)), at))
			fire.set_instance_custom_data(i, Color(0, randf_range(0.6, 1), randf()))


## Flames spat out of the exhaust when the driver lets go: a burst at first, then the odd crackle while the car slows down.
class Backfire extends SpeedEffect:
	const LASTS := 0.16
	const COUNT := 96       # more than can burn at once
	const SLOWEST := 5.0    # no flames below this speed
	const PIPES := [        # ends of the ones on the right, as in blender/not_rod.py, and how wide they are
		[Vector3(0.035, 0.054, 0.375), 0.030], [Vector3(0.100, 0.054, 0.368), 0.030], [Vector3(0.053, 0.126, 0.376), 0.047], [Vector3(0.146, 0.104, 0.372), 0.030],
		[Vector3(0.160, 0.044, 0.360), 0.024], [Vector3(0.138, 0.170, 0.350), 0.026], [Vector3(0.028, 0.202, 0.345), 0.026], [Vector3(0.084, 0.202, 0.340), 0.025]]

	var _fire: MultiMesh
	var _next := 0
	var _was := 0.0         # last tick's speed
	var _eased := 0.0       # 1 is coasting, 0 is pulling. Eased, because another PC's reports come unevenly
	var _spit := 0.0        # how hard it's spitting

	func _init() -> void:
		super(Color(1.0, 0.5, 0.16), Vector3(0, 0.12, 0.5))
		_fire = _swarm("speed_flame", COUNT, Vector2.ONE, {"lasts": LASTS, "drift": 0.16, "core": Vector3(5.0, 3.0, 0.9), "edge": Vector3(2.6, 0.55, 0.04)}).multimesh

	func follow(speed: float, grip: float) -> void:
		var coasting := grip > 0.5 and speed > SLOWEST and CarSound.is_coasting(speed, _was, global_basis)
		_was = speed
		var before := _eased
		_eased = lerpf(_eased, float(coasting), 0.3)
		if before < 0.5 and _eased >= 0.5:
			_spit = 1
		_spit = maxf(_spit * 0.93, 0.12) * grip if _eased >= 0.5 else 0.0
		_burn(_spit)
		for pipe: Array in PIPES:
			for side: int in [-1, 1]:
				if randf() < _spit * 0.35:
					_light_flame(pipe[0] * Vector3(side, 1, 1), pipe[1])

	func stop() -> void:
		_was = 0
		_eased = 0
		for i in COUNT:
			_fire.set_instance_custom_data(i, Color(0, 0, 0, 0))
		super()

	func _light_flame(at: Vector3, wide: float) -> void:
		var back := Basis(Quaternion(Vector3.UP, Vector3(randf_range(-0.15, 0.15), randf_range(-0.05, 0.25), 1).normalized()))
		_fire.set_instance_transform(_next, Transform3D(back.scaled_local(Vector3(wide * randf_range(2.6, 3.8), randf_range(0.14, 0.3), 1)), at))
		_fire.set_instance_custom_data(_next, Color(clock, randf_range(0.7, 1), randf()))
		_next = (_next + 1) % COUNT
