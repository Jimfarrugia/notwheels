class_name AbilityEffect
extends Node3D
## What the special abilities look like on one car: the rocket's flame, green glue on sticky wheels, black oil on oily ones
## and white foam on those that ran through suds.
## And the spider's web on a car that ran into it.
## Which are at work is read from its RaceCar, so it's the same for another PC's car and in the replay.
## Also makes the puddles of oil on the track.

const GLUE := 0.012         # how thick it is on a tyre
const NO_WHEELS := [Vector3(0.148, 0.058, 0.21), Vector3(-0.148, 0.058, 0.21), Vector3(0.150, 0.058, -0.27), Vector3(-0.150, 0.058, -0.27)]   # where they are on cars made in one piece
const THEIR_SIZE := Vector3(0.026, 0.058, 0.058)
const SMEARS := 80          # two for each tick that they stay on the track

static var _ring: ArrayMesh
static var _green: StandardMaterial3D
static var _black: StandardMaterial3D
static var _white: StandardMaterial3D
static var _puddle: StandardMaterial3D
static var _any_puddle: ArrayMesh
static var _rag: ArrayMesh
static var _threads: ShaderMaterial
var _flame := RocketFlame.new()
var _web := MeshInstance3D.new()
var _coats: Array[MeshInstance3D] = []   # one round each wheel
var _wheels: Array[Node3D] = []          # what each goes round. Empty for a car made in one piece
var _turned := 0.0
var _smears: MultiMesh      # what the wheels leave on the track, which is what you see most of from behind
var _smear_look := MultiMeshInstance3D.new()
var _next := 0
var _was := [Vector3.INF, Vector3.INF]   # where the first two wheels touched the track last tick


func _init() -> void:
	if not _ring:
		_prepare()
	add_child(_flame)
	_web.mesh = _rag
	_web.material_override = _threads
	_web.layers = ToyCar.VISUAL_LAYER
	_web.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_web.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_web)
	var strip := PlaneMesh.new()
	strip.size = Vector2.ONE
	_smears = MultiMesh.new()
	_smears.transform_format = MultiMesh.TRANSFORM_3D
	_smears.mesh = strip
	_smears.instance_count = SMEARS
	_smear_look.multimesh = _smears
	_smear_look.material_override = _green
	_smear_look.top_level = true   # they stay where they were left
	_smear_look.layers = ToyCar.VISUAL_LAYER
	_smear_look.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_smear_look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_smear_look.custom_aabb = AABB(Vector3(-90, -5, -90), Vector3(180, 50, 180))   # anywhere in the room
	add_child(_smear_look)
	stop()
	# Never seen, but the graphics card gets ready for the first real puddle before the race, not during it
	var unseen := MeshInstance3D.new()
	unseen.mesh = _any_puddle
	unseen.material_override = _puddle
	unseen.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	unseen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	unseen.hide()
	add_child(unseen)


## Call whenever the car changes to another model.
func fit(car: ToyCar) -> void:
	for coat in _coats:
		coat.free()
	_coats.clear()
	_wheels = car._wheels.duplicate()
	for i in _wheels.size() if _wheels else NO_WHEELS.size():
		var coat := MeshInstance3D.new()
		coat.mesh = _ring
		coat.material_override = _green
		coat.layers = ToyCar.VISUAL_LAYER
		coat.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		coat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		coat.hide()
		add_child(coat)
		_coats.append(coat)
	_place()


## Call once per physics tick, after the car's own wheels have turned. `grip` falls to 0 as the car leaves the track.
func follow(rules: RaceCar, grip: float) -> void:
	_flame.follow(float(rules.boosted), grip)
	_web.visible = rules.webbed and grip > 0
	_web.rotation = Vector3(0.03 * sin(rules.dist * 5), 0.05 * sin(rules.dist * 3.1), 0)   # it flutters behind
	_turned = fposmod(_turned - clampf(rules.speed / 0.058 / Engine.physics_ticks_per_second, -ToyCar.TURN, ToyCar.TURN), TAU)
	var coating := _green if rules.sticky else _white if rules.sudsy else _black   # glue covers oil
	for coat in _coats:
		coat.visible = rules.sticky or rules.oily
		coat.material_override = coating
	var messy := rules.sticky or rules.oily
	if messy:
		_place()
		_smear_look.material_override = coating
		_smear_look.show()
	for i in 2:
		var wheel := _coats[i].position
		var now := global_transform * Vector3(wheel.x, 0.004, wheel.z)
		_smear(_was[i], now, messy and grip > 0)
		_was[i] = now


## A strip on the track from where a wheel was to where it is. Or nothing, so that the oldest go away.
func _smear(from: Vector3, to: Vector3, messy: bool) -> void:
	var up := global_basis.y.normalized()
	var along := to - from
	var strip := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
	if messy and along.length() > 0.01 and along.length() < 2:   # further is a jump, such as a return to the track
		var wide := 0.042 + 0.012 * sin(_next * 0.45)
		strip.basis = Basis(along.normalized().cross(up) * wide, up, -along * 1.15)
		strip.origin = (from + to) / 2
	_smears.set_instance_transform(_next, strip)
	_smears.reset_instance_physics_interpolation(_next)
	_next = (_next + 1) % SMEARS


## Everything off at once, for a car that has just been put somewhere.
func stop() -> void:
	_flame.stop()
	_web.hide()
	for coat in _coats:
		coat.hide()
	for i in SMEARS:
		_smears.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	_smear_look.hide()   # until the first one
	_was = [Vector3.INF, Vector3.INF]


func _place() -> void:
	for i in _coats.size():
		if not _wheels:
			_coats[i].transform = Transform3D(Basis(Vector3.RIGHT, _turned).scaled_local(THEIR_SIZE + Vector3.ONE * GLUE), NO_WHEELS[i])
			continue
		var size: Vector3 = (_wheels[i] as MeshInstance3D).mesh.get_aabb().size / 2 + Vector3.ONE * GLUE
		_coats[i].transform = _wheels[i].transform * Transform3D(Basis.from_scale(size), Vector3.ZERO)


## A puddle in one lane, `spot` along the track.
static func puddle(track: Track, spot: float, offset: float) -> MeshInstance3D:
	if not _ring:
		_prepare()
	var rows := 12
	var poses: Array[Transform3D] = []
	for i in rows + 1:
		poses.append(track.pose(spot + Race.PATCH * (float(i) / rows - 0.5), offset))
	var pool := MeshInstance3D.new()
	pool.mesh = _strip(poses)
	pool.material_override = _puddle
	pool.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return pool


static func _strip(poses: Array[Transform3D]) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in poses.size():
		var at := poses[i]
		for side: int in [-1, 1]:
			st.set_normal(at.basis.y)
			st.set_uv(Vector2((side + 1) / 2.0, i / (poses.size() - 1.0)))
			st.add_vertex(at * Vector3(side * (Track.LANE / 2 - 0.02), 0.004, 0))
	return st.commit()


static func _prepare() -> void:
	# A lumpy tyre of glue round the x axis, 1 in radius and half as wide as it is high
	var around := 28
	var profile := [Vector2(-1, 0.55), Vector2(-0.95, 0.85), Vector2(-0.6, 1), Vector2(0, 1.02), Vector2(0.6, 1), Vector2(0.95, 0.85), Vector2(1, 0.55)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in around:
		var a := TAU * i / around
		for p: Vector2 in profile:
			var lump := 1 + 0.07 * sin(a * 5 + p.x * 1.7) + 0.05 * sin(a * 11 - p.x * 2.9)
			st.set_smooth_group(0)
			st.add_vertex(Vector3(p.x * (1 + 0.1 * sin(a * 7)), cos(a) * p.y * lump, sin(a) * p.y * lump))
	var wide := profile.size()
	for i in around:
		var next := (i + 1) % around
		for j in wide - 1:
			for corner: int in [i * wide + j, i * wide + j + 1, next * wide + j, next * wide + j, i * wide + j + 1, next * wide + j + 1]:
				st.add_index(corner)
	st.generate_normals()
	_ring = st.commit()

	_green = StandardMaterial3D.new()
	_green.albedo_color = Color(0.33, 0.78, 0.06)
	_green.roughness = 0.12
	_green.emission_enabled = true   # as if light shone through it, or it's lost in the shade under the car
	_green.emission = Color(0.10, 0.30, 0.01)
	_green.cull_mode = BaseMaterial3D.CULL_DISABLED
	_black = StandardMaterial3D.new()
	_black.albedo_color = Color(0.012, 0.010, 0.014)
	_black.roughness = 0.08
	_black.emission_enabled = true   # none, but then both need only one shader
	_black.emission = Color.BLACK
	_black.cull_mode = BaseMaterial3D.CULL_DISABLED
	_white = _black.duplicate()
	_white.albedo_color = Color(0.74, 0.86, 0.93)
	_white.roughness = 0.15
	_white.emission = Color(0.16, 0.18, 0.20)

	_rag = _tear()
	_threads = Spider.threads()

	# The puddle: a blob with a ragged edge, black with a hint of rainbow
	Explosion.prepare()
	var lumps := Explosion.clouds.get_image()
	var oil := Image.create_empty(128, 256, true, Image.FORMAT_RGBA8)
	for y in 256:
		for x in 128:
			var p := Vector2(x / 63.5 - 1, y / 127.5 - 1)
			var edge := 0.86 - p.length() + (lumps.get_pixel(x, y).r - 0.5) * 0.7
			var film := Color.from_hsv(fposmod(lumps.get_pixel(y, x).r * 3.0, 1), 0.8, 0.035)
			oil.set_pixel(x, y, Color(film, smoothstep(0.0, 0.07, edge) * 0.96))
	oil.generate_mipmaps()
	_any_puddle = _strip([Transform3D.IDENTITY, Transform3D(Basis.IDENTITY, Vector3.FORWARD)])
	_puddle = StandardMaterial3D.new()
	_puddle.albedo_texture = ImageTexture.create_from_image(oil)
	_puddle.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_puddle.roughness = 0.22   # any smoother and it mirrors the sky, and looks like water
	_puddle.metallic_specular = 0.25
	_puddle.cull_mode = BaseMaterial3D.CULL_DISABLED
	_puddle.render_priority = -1   # under a car's soft shadow


## A strip torn out of the web, caught on the car's nose and trailing behind on both sides.
static func _tear() -> ArrayMesh:
	var side := [Vector3(0, 0.10, -0.43), Vector3(0.12, 0.10, -0.425), Vector3(0.20, 0.10, -0.38), Vector3(0.215, 0.10, -0.1), Vector3(0.21, 0.10, 0.3), Vector3(0.17, 0.09, 0.6), Vector3(0.13, 0.07, 0.95), Vector3(0.10, 0.05, 1.3)]
	var wide := [0.08, 0.08, 0.08, 0.075, 0.07, 0.055, 0.04, 0.015]   # half of it, less and less behind the car
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(1 - side.size(), side.size()):
		var at: Vector3 = side[absi(i)] * Vector3(signf(i), 1, 1)
		for edge: int in [-1, 1]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0.5 + i * 0.065, 0.5 + edge * 0.16))
			st.add_vertex(at + Vector3(0, edge * wide[absi(i)], 0))
	return st.commit()


## One big flame out of the back.
class RocketFlame extends SpeedEffect:
	func _init() -> void:
		_shine(Color(1.0, 0.6, 0.25), Vector3(0, 0.14, 0.62))
		var again := 0.2
		var fire := _swarm("speed_flame", 60, Vector2.ONE, {"lasts": again, "again": again, "drift": 0.55, "cover": 1.3, "jet": true,
			"core": Vector3(5.5, 3.4, 1.1), "edge": Vector3(3.4, 0.8, 0.05)}).multimesh
		for i in fire.instance_count:
			var back := Basis(Quaternion(Vector3.UP, Vector3(randf_range(-0.12, 0.12), randf_range(-0.02, 0.14), 1).normalized()))
			var at := Vector3(randf_range(-0.05, 0.05), randf_range(0.07, 0.15), 0.38)
			fire.set_instance_transform(i, Transform3D(back.scaled_local(Vector3(randf_range(0.22, 0.34), randf_range(0.4, 0.75), 1)), at))
			fire.set_instance_custom_data(i, Color(0, randf_range(0.7, 1), randf()))

	## On or off, whatever the speed.
	func follow(on: float, grip: float) -> void:
		_burn(move_toward(strength, on * grip, 0.2) if on * grip > 0 else 0.0)
