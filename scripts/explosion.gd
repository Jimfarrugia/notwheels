class_name Explosion
extends Node3D
## A car blowing up: flash, fire, smoke, sparks, torn pieces and a scorch mark. Clears itself away.

const LASTS := 15.0

static var _effects: PackedScene    # kept, or every blast would stutter while its shaders compile again
static var clouds: Texture2D          # soft noise, for flames of every kind
static var _scorch: Texture2D
static var _blast: AudioStreamRandomizer

var _racer: Racer
var _speed: Vector3


func _init(racer: Racer, speed: Vector3) -> void:
	_racer = racer
	_speed = speed
	process_mode = PROCESS_MODE_PAUSABLE
	add_to_group("explosions")


static func clear_all(tree: SceneTree) -> void:
	tree.call_group("explosions", "queue_free")


func _ready() -> void:
	var from := _racer.global_position + Vector3.UP * 0.3
	var hit := get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 3, Racer.ROOM | Racer.TRACK))
	position = hit.position if hit else from
	reset_physics_interpolation()

	var effects: Node3D = _effects.instantiate()
	add_child(effects)
	for p in effects.get_children():
		if p is GPUParticles3D:
			p.emitting = true

	var flash := OmniLight3D.new()
	flash.position.y = 0.9
	flash.omni_range = 16
	flash.light_color = Color(1, 0.55, 0.2)
	flash.light_energy = 45
	add_child(flash)

	var blast := AudioStreamPlayer3D.new()
	blast.stream = _blast
	blast.position.y = 0.9
	blast.unit_size = 14   # loud right across the room
	blast.max_db = 0
	blast.bus = _racer.sound.home
	blast.autoplay = true
	add_child(blast)

	var glare := create_tween()
	glare.tween_property(flash, "light_energy", 0.0, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	glare.tween_callback(flash.queue_free)

	var tidy := create_tween().set_parallel()
	for piece in _racer.car.pieces():
		tidy.tween_property(_piece(piece[0], piece[1]), "scale", Vector3.ONE * 0.01, 1.5).set_delay(LASTS)
	if hit:
		var mark := Decal.new()
		mark.size = Vector3(4.2, 0.6, 4.2)
		mark.texture_albedo = _scorch
		mark.basis = Basis(Quaternion(Vector3.UP, hit.normal)) * Basis(Vector3.UP, randf() * TAU)
		mark.cull_mask = 1   # not the cars that drive over it
		add_child(mark)
		tidy.tween_property(mark, "modulate:a", 0.0, 1.5).set_delay(LASTS)
	tidy.chain().tween_callback(queue_free)


## A flying part. Returns its mesh.
func _piece(mesh: Mesh, middle: Vector3) -> MeshInstance3D:
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	shown.material_override = _racer.car.burnt
	shown.layers = ToyCar.VISUAL_LAYER
	shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	var box := BoxShape3D.new()
	box.size = mesh.get_aabb().size.maxf(0.04)
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position = mesh.get_aabb().get_center()
	var body := RigidBody3D.new()
	body.add_child(shown)
	body.add_child(shape)
	body.collision_layer = 0
	body.collision_mask = Racer.ROOM | Racer.TRACK | Racer.CARS
	body.gravity_scale = RaceCar.GRAVITY / 9.8
	body.continuous_cd = true
	body.physics_material_override = _racer.physics_material_override
	body.top_level = true
	body.transform = _racer.global_transform * Transform3D(Basis.IDENTITY, middle)
	body.position.y += 0.15
	var away := (body.position - position) * Vector3(1, 0, 1)
	away = (away.normalized() + Vector3(randf_range(-0.7, 0.7), 0, randf_range(-0.7, 0.7))) * randf_range(3, 10)
	body.linear_velocity = away + Vector3.UP * randf_range(7, 18) + _speed * Vector3(0.3, 0, 0.3)
	body.angular_velocity = Vector3(randf_range(-25, 25), randf_range(-25, 25), randf_range(-25, 25))
	add_child(body)
	return shown


## Builds everything a blast reuses. Call while loading.
static func prepare() -> void:
	if _effects:
		return
	_blast = CarSound.pick("blast")
	var rough := FastNoiseLite.new()
	rough.frequency = 0.018
	rough.fractal_octaves = 5
	var lumps := rough.get_seamless_image(256, 256)
	lumps.generate_mipmaps()
	clouds = ImageTexture.create_from_image(lumps)

	var ink := Image.create_empty(192, 192, true, Image.FORMAT_RGBA8)
	for y in 192:
		for x in 192:
			var p := Vector2(x - 95.5, y - 95.5) / 95.5
			var streak := lumps.get_pixel(int(p.angle() / TAU * 255) & 255, 40).r - 0.5   # rays thrown outwards
			var a := 1.0 - p.length() * 1.15 + streak * 1.1 * p.length() + (lumps.get_pixel(x, y).r - 0.5) * 0.5
			ink.set_pixel(x, y, Color(0.012, 0.01, 0.008, smoothstep(0.0, 0.55, a) * 0.93 * smoothstep(1.0, 0.8, p.length())))
	ink.generate_mipmaps()
	_scorch = ImageTexture.create_from_image(ink)

	var root := Node3D.new()
	_add(root, _puffs(1.0, Color(0.14, 0.12, 0.11), Color(0.5, 0.42, 0.35), 1.0), 28, 0.8, 2.3, Vector2(4, 17), 85, 38, 3)
	_add(root, _puffs(0.0, Color(0.16, 0.14, 0.13), Color(0.62, 0.54, 0.46), 0.85), 28, 3.2, 2.5, Vector2(2, 11), 65, 13, 2)
	var ring := _add(root, _puffs(0.0, Color(0.5, 0.45, 0.4), Color(0.85, 0.78, 0.68), 0.45), 24, 1.1, 1.5, Vector2(14, 20), 180, 30, 0.5)
	ring.process_material.direction = Vector3.RIGHT
	ring.process_material.flatness = 1.0

	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(9, 4.2, 1.2)
	var sparks := _add(root, glow, 150, 1.1, 0.17, Vector2(5, 21), 80, 1, -28)
	sparks.draw_pass_1.size.x = 0.014
	sparks.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	var fly: ParticleProcessMaterial = sparks.process_material
	fly.scale_curve = _curve([Vector2(0, 1), Vector2(0.5, 0.8), Vector2(1, 0)])
	fly.lifetime_randomness = 0.6
	fly.collision_mode = ParticleProcessMaterial.COLLISION_RIGID
	fly.collision_bounce = 0.45
	fly.collision_friction = 0.2
	var ground := GPUParticlesCollisionBox3D.new()
	ground.size = Vector3(24, 1, 24)
	ground.position.y = -0.5
	root.add_child(ground)
	for c in root.get_children():
		c.owner = root
	_effects = PackedScene.new()
	_effects.pack(root)
	root.free()


static func _puffs(heat: float, shade: Color, sunlit: Color, density: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://effects/puff.gdshader")
	m.set_shader_parameter("noise", clouds)
	m.set_shader_parameter("heat", heat)
	m.set_shader_parameter("shade", shade)
	m.set_shader_parameter("sunlit", sunlit)
	m.set_shader_parameter("density", density)
	return m


static func _add(root: Node3D, look: Material, count: int, life: float, size: float, speed: Vector2, spread: float, damping: float, rise: float) -> GPUParticles3D:
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	move.emission_sphere_radius = 0.3
	move.direction = Vector3.UP
	move.spread = spread
	move.initial_velocity_min = speed.x
	move.initial_velocity_max = speed.y
	move.damping_min = damping * 0.7
	move.damping_max = damping
	move.gravity = Vector3.UP * rise
	move.angle_min = -180
	move.angle_max = 180
	move.scale_min = 0.6
	move.scale_max = 1.1
	move.scale_curve = _curve([Vector2(0, 0.35), Vector2(0.1, 0.85), Vector2(1, 1.3)])
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	quad.material = look
	var p := GPUParticles3D.new()
	p.amount = count
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.95
	p.emitting = false
	p.position.y = 0.3
	p.visibility_aabb = AABB(Vector3(-9, -1, -9), Vector3(18, 14, 18))
	p.process_material = move
	p.draw_pass_1 = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(p)
	return p


static func _curve(points: Array[Vector2]) -> CurveTexture:
	var c := Curve.new()
	c.max_value = 2
	for p in points:
		c.add_point(p)
	var t := CurveTexture.new()
	t.curve = c
	return t
