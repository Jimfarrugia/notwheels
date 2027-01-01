class_name Ghost
extends Node3D
## A see-through car that drives a Run again. Nothing can touch or hear it, and it has no shadow and none of the cars' effects.

const FADES := 1.0         # seconds it takes to disappear after its run has ended
const LAST := 10           # drawn after all else that's see-through, or smoke behind it would have a hole in the shape of a car

var run: Run
var car := ToyCar.create()
var dist := INF            # how far it has gone, for the map. INF once it has faded away
var _track: Track
var _offset: float
var _places: Array[Transform3D]
var _sinks := PackedFloat32Array()   # how far its rear is down after a jump, for each tick
var _clock := -1.0
var _looks := {}           # by the paint each replaces


func _init(of: Run, track: Track, lane_offset: float) -> void:
	run = of
	_track = track
	_offset = lane_offset
	_places = run.places(track, lane_offset)
	var landing := Racer.Landing.new()
	for tick in run.states.size():
		landing.follow(track, run.states[maxi(tick - 1, 0)], run.states[tick], run.moves[tick * Run.WIDTH], run.speed(tick))
		_sinks.append(landing.sink())
	add_child(car)
	car.wear(ToyCar.PAINTS.keys().find(run.car))
	car.shadow.transparency = 1   # so that roll() never starts the car's effect
	for child: Node3D in car.get_children():
		if child is SpeedEffect or child == car.shadow:
			child.hide()
		elif child.visible:
			for part: MeshInstance3D in [child] if child is MeshInstance3D else child.get_children():
				_see_through(part)


func _ready() -> void:
	show_at(0)


## First all of the car is drawn with depth alone, then its paint. So only the nearest surface shows, and nothing inside it.
func _see_through(part: MeshInstance3D) -> void:
	var paint: BaseMaterial3D = part.material_override
	if paint not in _looks:
		var look := ShaderMaterial.new()
		look.shader = preload("res://effects/ghost.gdshader")
		look.render_priority = LAST + 1
		look.set_shader_parameter("paint", paint.albedo_texture)   # white for glass
		look.set_shader_parameter("tint", Color(paint.albedo_color, 1))
		var depth := StandardMaterial3D.new()
		depth.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		depth.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		depth.albedo_color = Color.TRANSPARENT
		depth.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
		depth.render_priority = LAST
		depth.next_pass = look
		_looks[paint] = depth
	part.material_override = _looks[paint]
	part.material_overlay = null
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Call once per physics tick with the race clock: seconds since GO. Before that it stands at the start. After its run it rolls on and fades.
func show_at(clock: float) -> void:
	if clock == _clock:   # a pause
		return
	var jumped := absf(clock - _clock) > 2.0 / Engine.physics_ticks_per_second
	_clock = clock
	var at := snappedf(maxf(clock, 0) * Engine.physics_ticks_per_second, 0.001)   # or a whole tick can come out a hair short, as the one before
	var end := _places.size() - 1
	var tick := mini(int(at), end)
	var late := (at - end) / Engine.physics_ticks_per_second   # above zero once the run is over
	var was := visible
	visible = run.states[tick] != RaceCar.State.WRECKED and late < FADES
	var gone := run.moves[tick * Run.WIDTH] + run.speed(end) * maxf(late, 0)
	dist = gone if late < FADES else INF
	if late > 0:
		var on_it := _track.pose(run.moves[end * Run.WIDTH], _offset).affine_inverse() * _places[end]
		transform = _track.pose(gone, _offset) * on_it
	elif tick < end and run.states[tick + 1] != RaceCar.State.WRECKED:
		transform = _places[tick].interpolate_with(_places[tick + 1], at - tick)
	else:
		transform = _places[tick]
	for depth: Material in _looks.values():
		(depth.next_pass as ShaderMaterial).set_shader_parameter("strength", clampf(1 - late / FADES, 0, 1))
	car.sink(_sinks[tick])
	car.roll(run.speed(tick))
	if jumped or visible != was:
		reset_physics_interpolation()
