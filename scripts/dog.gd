class_name Dog
extends Animal
## The German Shepherd in the back yard, and its tennis ball. It lies beside the track watching the cars. Now and then it
## nudges the ball across with its nose, gets up, steps over the track after it and lies down behind it on the other side.
## Like the cat, all of it depends only on the race clock and when each crossing began. The dog also moves whatever else
## stirs in the yard, because it's what the game tells the time. The model isn't in git (see docs/project.md): without it
## there is no dog and no ball, but the swings still swing.

const MODEL := "res://assets/models/dog/dog.glb"
const BARK := "res://assets/sounds/bark.ogg"
const NUDGE := 1.8         # from pricking up its ears until it pushes the ball...
const NOTICE := 3.1        # ...and until its first step
const SEEN_FROM := 30.0    # how far off a careful driver lets go: enough to stop from top speed
const SPEED := 6.0
const REST := 2.0          # lying down again
const STRIDE := 6.0
const DOWN := 0.62
const FIRST := 0.19
const LIFT := 2.1          # paws pass well above the cars
const AT_X := 9.0          # its first way across. The way back is 2 * TURN further right
const TURN := 3.8
const NEAR_Z := 22.4       # where the straights begin and end, with the track in the middle
const FAR_Z := 41.6
const TRACK_Z := 32.0
const MIDDLE := Vector3(AT_X + TURN, 0, TRACK_Z)
const BALL := 0.335        # radius
const BALL_AHEAD := 4.5   # the ball from the dog, just past the end of its nose
const PUSH := 4.6          # how fast the ball sets off

# The model stands facing +X. Paws in the order a dog walks: left hind, left front, right hind, right front
const PAWS := [
	{"foot": "ORG-cont-RL", "leg": ["ORG-thigh.L", "ORG-shin.L", "ORG-foot.L"], "at": Vector3(-2.9, 0.21, -1.03)},
	{"foot": "ORG-cont-FL", "leg": ["ORG-front_thigh.L", "ORG-front_shin.L"], "at": Vector3(1.75, 0.24, -1.03)},
	{"foot": "ORG-cont-RR", "leg": ["ORG-thigh.R", "ORG-shin.R", "ORG-foot.R"], "at": Vector3(-2.9, 0.21, 1.18)},
	{"foot": "ORG-cont-FR", "leg": ["ORG-front_thigh.R", "ORG-front_shin.R"], "at": Vector3(1.75, 0.24, 1.18)},
]
const TOES := 0.6          # from a foot to the middle of its paw
const PAW := 0.75          # and how far the paw reaches round that
const TAIL := ["ORG-spine.003", "ORG-spine.002", "ORG-spine.001", "ORG-spine"]

var crossings: Array = []      # race clock at the start of each. Set these before showing the dog
var lanes := 2                 # which track it steps over
var _track_y := 0.1
var _ball: MeshInstance3D
var _body: AnimatableBody3D
var _voice := AudioStreamPlayer3D.new()
var _barked := 0               # for how many of the crossings
var _look := Vector2.ZERO      # yaw and pitch of the head, following its target smoothly


static func create() -> Dog:
	return Dog.new()


func _init() -> void:
	walk = {"half": _half_way_round(), "speed": SPEED, "stride": STRIDE, "down": DOWN, "first": FIRST}
	if not ResourceLoader.exists(MODEL):
		position.y = -1000   # nowhere near a camera
		return
	var model: Node3D = (load(MODEL) as PackedScene).instantiate()
	add_child(model)
	_learn_bones(model)
	# Something for a flying car to bounce off. Cars on the track pass underneath
	_body = AnimatableBody3D.new()
	_body.sync_to_physics = false
	_body.collision_layer = Racer.ROOM
	var trunk := CapsuleShape3D.new()
	trunk.radius = 1.4
	trunk.height = 6.4
	_add_shape(trunk, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-0.4, 4.5, 0)))
	var skull := SphereShape3D.new()
	skull.radius = 1.0
	_add_shape(skull, Transform3D(Basis.IDENTITY, Vector3(4.3, 6.6, 0)))
	add_child(_body)
	_voice.bus = "Cars"
	_voice.unit_size = 25   # heard right across the yard, or it wouldn't be a warning
	_voice.max_db = 0
	_voice.position = Vector3(5, 4, 0)
	_voice.process_mode = PROCESS_MODE_PAUSABLE
	if ResourceLoader.exists(BARK):
		_voice.stream = load(BARK)
	add_child(_voice)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		mesh.layers = ToyCar.VISUAL_LAYER   # no scorch marks on the dog
		for surface in mesh.mesh.get_surface_count():
			_paint(mesh.mesh.surface_get_material(surface) as BaseMaterial3D)
	_ball = MeshInstance3D.new()
	var round_ := SphereMesh.new()
	round_.radius = BALL
	round_.height = 2 * BALL
	round_.radial_segments = 32
	round_.rings = 16
	round_.material = ShaderMaterial.new()
	round_.material.shader = load("res://effects/tennis_ball.gdshader")
	_ball.mesh = round_
	_ball.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_ball.layers = ToyCar.VISUAL_LAYER
	_ball.top_level = true   # it stays where it is when the dog turns
	add_child(_ball)


func _add_shape(form: Shape3D, at: Transform3D) -> void:
	var shape := CollisionShape3D.new()
	shape.shape = form
	shape.transform = at
	_body.add_child(shape)


func _paint(skin: BaseMaterial3D) -> void:
	skin.vertex_color_use_as_albedo = false   # that says how long the fur is
	var looks := {"tongue": [Color(0.72, 0.25, 0.26), 0.35], "teeth": [Color(0.85, 0.82, 0.72), 0.35], "gums": [Color(0.25, 0.08, 0.08), 0.4],
		"nose": [Color(0.02, 0.02, 0.022), 0.35], "eye": [Color(0.03, 0.02, 0.015), 0.1], "iris": [Color(0.16, 0.07, 0.02), 0.1], "cornea": [Color(0.03, 0.018, 0.01), 0.05]}
	if skin.resource_name == "coat":
		skin.roughness = 0.95
		skin.metallic_specular = 0.2
		_skin = skin
	else:
		skin.albedo_texture = null
		skin.albedo_color = looks[skin.resource_name][0]
		skin.roughness = looks[skin.resource_name][1]


func use_track(track: Track, lane_count: int) -> void:
	lanes = lane_count
	_track_y = track.pose(place_on(track)).origin.y


## How far round the track the ball crosses it.
static func place_on(track: Track) -> float:
	var best := 0.0
	var near := INF
	for i in track.pos.size():
		var off := track.pos[i].distance_to(MIDDLE)
		if off < near:
			near = off
			best = track.length * i / track.pos.size()
	return best


# --- where it is ---

static func _half_way_round() -> float:
	return FAR_Z - NEAR_Z + PI * TURN


static func crossing_time() -> float:
	return NOTICE + _half_way_round() / SPEED + EASE + REST


## Is the ball crossing, or about to? A careful driver slows down for that.
func in_the_way(clock: float) -> bool:
	if crossings.is_empty() or not _ball:
		return false
	var since: float = clock - crossings[-1]
	return since > 0.8 and since < NUDGE + 2.5


## Call on the PC that decides, every tick of a race. It pushes the ball when a car is some four seconds away, so the ball
## is likely to be on the track as the car arrives. `plan` comes from think_ahead().
func decide(clock: float, plan: Array, racers: Array[Racer]) -> void:
	if not _ball:
		return
	for lap: Array in plan:
		var car := racers[int(lap[1]) % racers.size()].rules
		var gone: float = car.dist - lap[0]
		if gone > 0 and gone < 6 and (crossings.is_empty() or clock > crossings[-1] + crossing_time()):
			crossings.append(clock)


## Where in the race it will set off: each lap has a one in three chance. Gives how far a car has gone by then, and which car.
static func think_ahead(track: Track, laps: int) -> Array:
	var plan := []
	for lap in laps:
		if randf() < 1.0 / 3:
			plan.append([place_on(track) + lap * track.length - randf_range(58, 82), randi() % 4])
	return plan


## How far along its oval it is, how much it is lying down (0 to 1), which crossing this is and how long ago it began.
func _progress(clock: float) -> Dictionary:
	var done := crossings.filter(func(began: float) -> bool: return began <= clock).size()
	if done == 0:
		return {"walked": 0.0, "from": 0.0, "lie": 1.0, "since": INF, "number": 0}
	var since: float = clock - crossings[done - 1]
	var half := _half_way_round()
	var up := smoothstep(NUDGE + 0.1, NOTICE, since)
	var down := smoothstep(0, 1, (since - NOTICE - half / SPEED - EASE) / REST)
	return {"walked": _walked(since - NOTICE), "from": half * (done - 1), "lie": 1 - up + down, "since": since, "number": done}


## A place on the oval, and the way it leads.
static func _on_path(s: float) -> Transform3D:
	var half := _half_way_round()
	var long := FAR_Z - NEAR_Z
	var second := fposmod(s, 2 * half) >= half
	var u := fposmod(s, half)
	var at: Vector3
	var ahead: Vector3
	if u < long:
		at = Vector3(AT_X, 0, NEAR_Z + u)
		ahead = Vector3.BACK
	else:
		var a := (u - long) / TURN
		at = Vector3(AT_X + TURN * (1 - cos(a)), 0, FAR_Z + TURN * sin(a))
		ahead = Vector3(sin(a), 0, cos(a))
	if second:   # the same again, turned round the middle
		at = 2 * MIDDLE - at
		ahead = -ahead
	return Transform3D(Basis(ahead, Vector3.UP, ahead.cross(Vector3.UP)), at)


## The dog itself, when it has walked that far: front and hind paws both follow the oval, so it lies a little askew.
static func _stands(s: float) -> Transform3D:
	var front := _on_path(s + 1.75).origin
	var ahead := (front - _on_path(s - 2.9).origin).normalized()
	return Transform3D(Basis(ahead, Vector3.UP, ahead.cross(Vector3.UP)), front - ahead * 1.75)


## Where paw i stands when the dog has walked that far. Its paws are too big for a lane, so it steps right over the track.
func _foothold(i: int, s: float) -> Transform3D:
	var paw: Dictionary = PAWS[i]
	var on := _on_path(s + paw.at.x)
	on.origin += on.basis.z * paw.at.z
	var toes: Vector3 = on.basis.x * TOES
	var off := on.origin.z + toes.z - TRACK_Z
	var clear := Track.half_width(lanes) + PAW
	if absf(off) < clear:
		on.origin.z += clear * (1 if off > 0 else -1) - off
	on.origin.y = paw.at.y
	return on


# --- the ball ---

## Where the ball is, and how it has rolled. It bumps over the rails, because it's wider than a lane.
func _ball_at(p: Dictionary) -> Transform3D:
	var from := _stands(0) * Vector3(BALL_AHEAD, 0, 0)
	var to := 2 * MIDDLE - from
	var long := from.distance_to(to)
	var spin := Basis.IDENTITY
	for before in p.number - 1:
		spin = _spin(to - from, long) * spin
		var there := to
		to = from
		from = there
	var going := clampf(p.since - NUDGE, 0, 2 * long / PUSH)
	var gone := PUSH * going - PUSH * PUSH / (4 * long) * going * going
	if p.number == 0:
		gone = 0
	var at := from.move_toward(to, gone)
	at.y = _ball_height(at.z - TRACK_Z)
	return Transform3D(_spin(to - from, gone) * spin, at)


static func _spin(way: Vector3, gone: float) -> Basis:
	return Basis(Vector3.UP.cross(way).normalized(), gone / BALL)


## How high its middle is, this far from the middle of the track.
func _ball_height(off: float) -> float:
	var edge := Track.half_width(lanes)
	var high := BALL + (_track_y if absf(off) < edge else 0.0)
	for rail in lanes + 1:
		var across := absf(off - (rail - lanes / 2.0) * (Track.LANE + Track.RAIL))
		if across < BALL:
			high = maxf(high, _track_y + Track.RAIL_H + sqrt(BALL * BALL - across * across))
	return high


## Is a car here about to run into the ball? The dog itself is never in the way: cars fit under it.
func trips(clock: float, car: Transform3D) -> bool:
	if not _ball:
		return false
	var from_car := car.affine_inverse() * _ball_at(_progress(clock)).origin
	return absf(from_car.x) < ToyCar.SIZE.x / 2 + BALL * 0.75 and absf(from_car.z) < ToyCar.LENGTH / 2 + BALL * 0.75 and absf(from_car.y) < 0.8


# --- how it looks ---

## Move everything to where it is at this moment of the race, with the dog watching something. Without a delta, it looks there at once.
func show_at(clock: float, watching: Vector3, delta := INF) -> void:
	_stir(clock)
	if not _ball:
		return
	if Graphics.fur() != _layers:   # the graphics level has changed
		_grow_fur(Graphics.fur(), 1700, 0.17)
	var p := _progress(clock)
	if p.number > _barked and p.since < 0.8 and _voice.stream:   # the other PC may hear of it a little late
		_voice.play()
	_barked = p.number
	_ball.global_transform = _ball_at(p)

	var lie: float = p.lie
	var s: float = p.from + p.walked
	transform = _stands(s)
	var paws := _paws(p)
	_body.position = Vector3(-1.2, -2.9, 0) * lie

	var swing: float = TAU * p.walked / STRIDE
	var walking := 1 - lie
	var breath := sin(clock * 3.1) * 0.035
	# The hips, then the back in one piece, the neck and the head. It bends its neck down to the ball, and pushes with it
	var since: float = p.since
	var dip := smoothstep(0.9, 1.6, since) * (1 - smoothstep(NUDGE + 0.15, NUDGE + 0.9, since))
	var shove := smoothstep(NUDGE - 0.35, NUDGE - 0.12, since) * (1 - smoothstep(NUDGE - 0.12, NUDGE + 0.12, since))   # drawn back, then forward
	var home: Transform3D = _rest["ORG-spine.004"]
	var hips := home.origin + Vector3(-0.9 * lie, -2.8 * lie + walking * (-0.28 + 0.07 * sin(2 * swing)) + breath, 0)
	var pelvis := _bone("ORG-spine.004", hips, lerpf(0, 0.04, lie) + walking * 0.015 * sin(2 * swing + 1))
	var loin := _on("ORG-spine.005", "ORG-spine.004", pelvis, lerpf(0, 0.03, lie), walking * 0.04 * sin(swing))
	var chest := _on("ORG-spine.008", "ORG-spine.005", loin, lerpf(-0.02, -0.03, lie) - 0.12 * dip, -walking * 0.04 * sin(swing))

	# The head follows its target
	var to := transform.affine_inverse() * watching - Vector3(5.0, 6.2 - 3 * lie, 0)
	var want := Vector2(clampf(atan2(-to.z, to.x), -1.15, 1.15), clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.35, 0.3))
	if to.x < 0 and absf(to.z) < -to.x * 0.6:
		want.x = 0   # right behind it: not worth breaking its neck for
	_look = _look.lerp(want, 1 - exp(-6 * delta))
	var yaw := lerpf(_look.x, 0, dip)
	var pitch := lerpf(_look.y + 0.03 * sin(2 * swing) * walking, 0, dip)
	var neck := _on("ORG-spine.009", "ORG-spine.008", chest, lerpf(pitch * 0.4 - 0.10 * walking, -0.75 + shove * 0.2, dip), yaw * 0.35)
	var nape := _on("ORG-spine.010", "ORG-spine.009", neck, lerpf(pitch * 0.6 - 0.12 * walking, -1.0 + shove * 0.2, dip), yaw * 0.65)
	_on("ORG-spine.011", "ORG-spine.010", nape, lerpf(pitch, -0.92 + shove * 0.1, dip), yaw)

	# Legs reach from the body to wherever the paws are
	for i in 4:
		var paw: Dictionary = PAWS[i]
		var foot: Transform3D = transform.affine_inverse() * (paws[i][0] as Transform3D)
		var hind: bool = paw.leg.size() == 3
		if hind:   # tucked under it when it lies down
			foot.origin += Vector3(1.5, 0, 0.6 * signf(paw.at.z)) * lie + Vector3.UP * 0.35 * sin(PI * lie)
		foot.origin.y += paws[i][1] * LIFT
		var stand: Transform3D = _rest[paw.foot]
		_put(paw.foot, Transform3D(foot.basis * Basis(Vector3.BACK, -0.8 * paws[i][1]) * stand.basis, foot.origin))
		var on := pelvis * (_rest["ORG-spine.004"] as Transform3D).affine_inverse() if hind else chest * (_rest["ORG-spine.008"] as Transform3D).affine_inverse()
		if hind:
			on = loin * (_rest["ORG-spine.005"] as Transform3D).affine_inverse()
		var hip: Vector3 = on * (_rest[paw.leg[0]] as Transform3D).origin
		if hind:
			var last: Transform3D = _rest[paw.leg[2]]
			var tilt := lerpf(clampf((foot.origin.x - paw.at.x) * 0.22, -0.75, 0.25) - 0.45 * paws[i][1], 0.92, lie)   # the heel lifts as it pushes off
			var shin := Basis(Vector3.BACK, tilt) * last.basis
			var hock := foot.origin - shin.y * last.origin.distance_to(stand.origin)
			_reach(paw.leg[0], paw.leg[1], hip, hock, last.origin, 1)
			_put(paw.leg[2], Transform3D(shin, hock))   # after the bones it hangs on, or they would carry it off
		else:
			_reach(paw.leg[0], paw.leg[1], hip, foot.origin, stand.origin, -1)

	# The tail hangs behind it and sways, and wags on the ground when it lies there watching
	var joint := pelvis * home.affine_inverse() * (_rest[TAIL[0]] as Transform3D).origin
	for k in 4:
		var rest: Transform3D = _rest[TAIL[k]]
		var wag := sin(clock * lerpf(2.2, 5.5, lie) - k * 0.6) * lerpf(0.07, 0.16, lie) * (k + 1)
		var fall: float = lerpf([-0.95, -1.05, -0.85, -0.6][k], [-0.85, -0.45, -0.05, 0.0][k], lie)
		var way := Basis(Vector3.UP, wag) * Vector3(-cos(fall), sin(fall), 0)
		joint.y = maxf(joint.y, 0.55)
		_put(TAIL[k], Transform3D(Basis(Quaternion(rest.basis.y, way)) * rest.basis, joint))
		if k < 3:
			joint += way * rest.origin.distance_to((_rest[TAIL[k + 1]] as Transform3D).origin)


## The swings, and what floats in the pool. tools/build_back_yard.gd puts them in this group.
func _stir(clock: float) -> void:
	if not is_inside_tree():
		return
	for thing: Node3D in get_tree().get_nodes_in_group("moves"):
		var still: Transform3D = thing.get_meta("still")
		if thing.name.begins_with("Swing"):
			var over: bool = thing.name.begins_with("SwingOver")   # the one above the track goes higher
			thing.transform = still * Transform3D(Basis(Vector3.RIGHT, 0.34 * sin(clock * 1.47) if over else 0.12 * sin(clock * 1.47 + 2)), Vector3.ZERO)
		else:
			var own := still.origin.x   # so they don't all bob together
			var turn := Basis.from_euler(Vector3(0.025 * sin(clock * 1.1 + own), 0.12 * sin(clock * 0.21 + own), 0.02 * sin(clock * 1.4 + own)))
			var drift := Vector3(0.35 * sin(clock * 0.17 + own), 0.05 * sin(clock * 1.6 + own), 0.25 * sin(clock * 0.13 + own))
			thing.transform = Transform3D(turn * still.basis, still.origin + drift)
