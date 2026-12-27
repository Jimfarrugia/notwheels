class_name Cat
extends Node3D
## The cat in the living room. It sits beside the track watching the cars, and now and then walks across to the other side.
## Where every paw is depends only on the race clock and when each crossing began, so all PCs and the replay show the same
## cat. Only where it looks is up to each PC. The model isn't in git (see docs/project.md): without it, there is no cat.

const MODEL := "res://assets/models/cat/cat.glb"
const MEOW := "res://assets/sounds/meow.ogg"
const NOTICE := 2.4        # from the meow until the first step
const SPEED := 2.7
const REST := 1.6          # sitting down again
const STRIDE := 1.75       # how far it goes in one cycle of all four paws
const DOWN := 0.62         # share of the cycle a paw spends on the ground
const FIRST := 0.19        # where in the cycle it sets off, so that no paw gets left behind
const LIFT := 0.42         # clears the rails, which are 0.13 high
const LEFT_AT := -9.0      # x of its two straights across the track: one there, one back
const TURN := 1.2          # radius of the turns that join them
const NEAR_Z := -2.6       # where the straights begin and end
const FAR_Z := -8.875      # fits FIRST: it also stops with no paw left behind

# The model stands facing +X. Paws in the order a cat walks: left hind, left front, right hind, right front
const PAWS := [
	{"foot": "leg3_control_L", "leg": ["leg1_L", "leg2_L", "leg3_L"], "at": Vector3(-1.42, 0.07, -0.32), "toes": 0.12},
	{"foot": "paw_control_L", "leg": ["paw1_L", "paw2_L"], "at": Vector3(0.40, 0.08, -0.33), "toes": 0.13},
	{"foot": "leg3_control_R", "leg": ["leg1_R", "leg2_R", "leg3_R"], "at": Vector3(-1.42, 0.07, 0.36), "toes": 0.12},
	{"foot": "paw_control_R", "leg": ["paw1_R", "paw2_R"], "at": Vector3(0.40, 0.08, 0.37), "toes": 0.13},
]
const TAIL := ["tail1", "tail2", "tail3", "tail4", "tail5"]

var crossings: Array = []      # race clock at the start of each. Set these before showing the cat
var lanes := 2                 # which track it steps over
var _track_z := -5.2
var _track_y := 0.1
var _skeleton: Skeleton3D
var _skin: BaseMaterial3D
var _layers := 0
var _rest := {}                # each bone's resting place in the model
var _voice := AudioStreamPlayer3D.new()
var _meowed := 0               # for how many of the crossings
var _look := Vector2.ZERO      # yaw and pitch of the head, following its target smoothly


static func create() -> Cat:
	return Cat.new() if ResourceLoader.exists(MODEL) else null


func _init() -> void:
	var model: Node3D = (load(MODEL) as PackedScene).instantiate()
	add_child(model)
	# Something for a flying car to bounce off. Cars on the track pass underneath
	var trunk := CapsuleShape3D.new()
	trunk.radius = 0.6
	trunk.height = 2.6
	var shape := CollisionShape3D.new()
	shape.shape = trunk
	shape.transform = Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-0.4, 1.5, 0))
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	body.collision_layer = Racer.ROOM
	body.add_child(shape)
	var skull := SphereShape3D.new()
	skull.radius = 0.6
	var head := CollisionShape3D.new()
	head.shape = skull
	head.position = Vector3(1.2, 2.5, 0)
	body.add_child(head)
	add_child(body)
	_voice.bus = "Cars"
	_voice.unit_size = 14   # like an explosion: heard right across the room, or it wouldn't be a warning
	_voice.max_db = 0
	_voice.position = Vector3(1.4, 2.4, 0)
	_voice.process_mode = PROCESS_MODE_PAUSABLE
	if ResourceLoader.exists(MEOW):
		_voice.stream = load(MEOW)
	add_child(_voice)
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	for i in _skeleton.get_bone_count():
		_rest[_skeleton.get_bone_name(i)] = _skeleton.get_bone_global_rest(i)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		mesh.layers = ToyCar.VISUAL_LAYER   # no scorch marks on the cat
		for surface in mesh.mesh.get_surface_count():
			var skin := mesh.mesh.surface_get_material(surface) as BaseMaterial3D
			skin.vertex_color_use_as_albedo = false   # that says how long the fur is
			if skin.resource_name == "whiskers":
				skin.albedo_color = Color(0.95, 0.93, 0.9)
			elif skin.resource_name == "hair":
				skin.albedo_color = Color(0.85, 0.85, 0.85)   # or the sun washes it out
				_skin = skin


## Layers of hair, each a little further out.
func _grow_fur(layers: int) -> void:
	_layers = layers
	_skin.next_pass = null
	var under: Material = _skin
	for layer in layers:
		var hair := ShaderMaterial.new()
		hair.shader = load("res://effects/fur.gdshader")
		hair.set_shader_parameter("coat", _skin.albedo_texture)
		hair.set_shader_parameter("out_", (layer + 1.0) / layers)
		under.next_pass = hair
		under = hair


## The track it walks across.
func use_track(track: Track, lane_count: int) -> void:
	lanes = lane_count
	var at := track.pose(place_on(track))
	_track_z = at.origin.z
	_track_y = at.origin.y


## How far round the track the cat crosses it.
static func place_on(track: Track) -> float:
	var best := 0.0
	var near := INF
	for i in track.pos.size():
		var p := track.pos[i]
		var off := absf(p.x - LEFT_AT - TURN) + absf(p.z + 5.5)
		if p.y < 0.5 and off < near:
			near = off
			best = track.length * i / track.pos.size()
	return best


# --- where it is ---

static func _half_way_round() -> float:
	return NEAR_Z - FAR_Z + PI * TURN


static func crossing_time() -> float:
	return NOTICE + _half_way_round() / SPEED + 0.5 + REST


## Is it crossing, or about to? A careful driver slows down for that.
func in_the_way(clock: float) -> bool:
	if crossings.is_empty():
		return false
	var since: float = clock - crossings[-1]
	return since > 0.8 and since < NOTICE + (NEAR_Z - FAR_Z) / SPEED


## Call on the PC that decides, every tick of a race. The cat sets off when a car is some four seconds away, so its paws
## are likely to be on the track as the car arrives. `plan` comes from think_ahead().
func decide(clock: float, plan: Array, racers: Array[Racer]) -> void:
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
			plan.append([place_on(track) + lap * track.length - randf_range(54, 80), randi() % 4])
	return plan


## How far along its oval it is, how much it is sitting (0 to 1), which crossing this is and how long ago it began.
func _progress(clock: float) -> Dictionary:
	var done := crossings.filter(func(began: float) -> bool: return began <= clock).size()
	if done == 0:
		return {"walked": 0.0, "from": 0.0, "sit": 1.0, "since": INF, "number": 0}
	var since: float = clock - crossings[done - 1]
	var half := _half_way_round()
	var going := clampf(since - NOTICE, 0, half / SPEED + 0.5)
	# Eases into its walk over half a second, and out of it again
	var ease := 0.5
	var full := half / SPEED + ease
	var far := 0.0
	if going < ease:
		far = SPEED * going * going / (2 * ease)
	elif going < full - ease:
		far = SPEED * (going - ease / 2)
	else:
		far = half - SPEED * (full - going) ** 2 / (2 * ease)
	var up := smoothstep(0.7, NOTICE - 0.1, since)
	var down := smoothstep(0, 1, (since - NOTICE - full) / REST)
	return {"walked": far, "from": half * (done - 1), "sit": 1 - up + down, "since": since, "number": done}


## A place on the oval, and the way it leads.
static func _on_path(s: float) -> Transform3D:
	var half := _half_way_round()
	var long := NEAR_Z - FAR_Z
	var second := fposmod(s, 2 * half) >= half
	var u := fposmod(s, half)
	var at: Vector3
	var ahead: Vector3
	if u < long:
		at = Vector3(LEFT_AT, 0, NEAR_Z - u)
		ahead = Vector3.FORWARD
	else:
		var a := (u - long) / TURN
		at = Vector3(LEFT_AT + TURN * (1 - cos(a)), 0, FAR_Z - TURN * sin(a))
		ahead = Vector3(sin(a), 0, -cos(a))
	if second:   # the same again, turned round the middle
		var middle := Vector3(LEFT_AT + TURN, 0, (NEAR_Z + FAR_Z) / 2)
		at = 2 * middle - at
		ahead = -ahead
	return Transform3D(Basis(ahead, Vector3.UP, ahead.cross(Vector3.UP)), at)


## Where paw i stands when the cat has walked that far, clear of the track's rails.
func _foothold(i: int, s: float) -> Transform3D:
	var paw: Dictionary = PAWS[i]
	var on := _on_path(s + paw.at.x)
	on.origin += on.basis.z * paw.at.z
	var toes: Vector3 = on.basis.x * paw.toes
	var middle := on.origin + toes
	var off := middle.z - _track_z
	var edge := Track.half_width(lanes)
	if absf(off) < edge + 0.25:
		var best := (edge + 0.25) * (1 if off > 0 else -1)
		for lane in lanes:
			var there := Track.lane_offset(lanes, lane)
			if absf(there - off) < absf(best - off):
				best = there
		middle.z = _track_z + best
	on.origin = middle - toes
	on.origin.y = paw.at.y + _ground(middle)
	return on


func _ground(at: Vector3) -> float:
	if absf(at.z - _track_z) < Track.half_width(lanes):
		return _track_y
	return LivingRoomLayout.ground(at.x, at.z)


## How far the cat has walked when it is right above a paw that landed after `landed`. The first and last places are where
## it sits.
static func _planted(landed: float) -> float:
	if landed <= 0:
		return 0
	var half := _half_way_round()
	return half if landed + DOWN * STRIDE >= half else landed + DOWN * STRIDE / 2


## Each paw's place in the room, and how high it is lifted.
func _paws(p: Dictionary) -> Array:
	var out := []
	var half := _half_way_round()
	var swing := (1 - DOWN) * STRIDE
	var brief := 0.8 * swing                 # the first and last steps may be cut short, but not to a twitch
	for i in 4:
		var stands := 0.0                    # how far along the paw is on the ground...
		var next := 0.0                      # ...and where it's going, if it's in the air
		var t := 0.0
		var landing := (-FIRST - i * 0.25) * STRIDE
		while landing - swing < half:
			var up := maxf(landing - swing, 0)
			var down := maxf(landing, brief) if landing > 0 else 0.0
			if down > half:
				down = half
				up = minf(up, half - brief)
			if p.walked < down:
				next = _planted(landing)
				t = clampf((p.walked - up) / (down - up), 0, 1)
				break
			stands = _planted(landing)
			landing += STRIDE
		var here := _foothold(i, p.from + stands)
		if t > 0:
			here = here.interpolate_with(_foothold(i, p.from + next), smoothstep(0, 1, t))
		out.append([here, sin(PI * t) if t < 1 else 0.0])
	return out


## Is a car here about to run into a paw? Only paws on or just above the track count: cars fit under its belly.
func trips(clock: float, car: Transform3D) -> bool:
	for paw: Array in _paws(_progress(clock)):
		var middle: Vector3 = paw[0].origin + paw[0].basis.x * 0.12
		var from_car := car.affine_inverse() * middle
		if paw[1] * LIFT < ToyCar.SIZE.y and absf(from_car.x) < ToyCar.SIZE.x / 2 + 0.1 and absf(from_car.z) < ToyCar.LENGTH / 2 + 0.16 and absf(from_car.y) < 0.4:
			return true
	return false


# --- how it looks ---

## Move the cat to where it is at this moment of the race, watching something. Without a delta, it looks there at once.
func show_at(clock: float, watching: Vector3, delta := INF) -> void:
	if Graphics.fur() != _layers:   # the level has changed
		_grow_fur(Graphics.fur())
	var p := _progress(clock)
	if p.number > _meowed and p.since < 0.8 and _voice.stream:   # the other PC may hear of it a little late
		_voice.play()
	_meowed = p.number
	var sit: float = p.sit
	var s: float = p.from + p.walked
	var front := _on_path(s + 0.4)
	var back := _on_path(s - 1.42)
	var ahead := (front.origin - back.origin).normalized()
	transform = Transform3D(Basis(ahead, Vector3.UP, ahead.cross(Vector3.UP)), front.origin - ahead * 0.4)
	var paws := _paws(p)
	position.y = (paws[0][0].origin.y + paws[1][0].origin.y + paws[2][0].origin.y + paws[3][0].origin.y) / 4 - 0.075 if sit > 0 else lerpf(_ground(back.origin), _ground(front.origin), 0.5)

	var swing: float = TAU * p.walked / STRIDE
	var walking := 1 - sit
	var breath := sin(clock * 2.2) * 0.012
	# Pelvis, then each bone of the back hangs on the one before it. Angles are extra lift at the front end
	var hips := Vector3(-1.43, 1.87, 0.01).lerp(Vector3(-0.92, 0.50, 0.01), sit)
	hips.y += walking * (-0.17 + 0.025 * sin(2 * swing)) + breath
	var pelvis := _bone("pelvis", hips, lerpf(0, 0.95, sit) + walking * 0.02 * sin(2 * swing))
	var back1 := _on("Bone.001", "pelvis", pelvis, lerpf(0, 0.55, sit), walking * 0.05 * sin(swing))
	var back2 := _on("Bone.002", "Bone.001", back1, lerpf(-0.12, 0.30, sit), 0)

	# The head follows its target
	var head := _on("Bone.004", "Bone.002", back2, 0.0, 0.0)
	var to := transform.affine_inverse() * watching - (head.origin + Vector3(0.35, 0.45, 0))
	var want := Vector2(clampf(atan2(-to.z, to.x), -1.25, 1.25), clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.55, 0.5))
	if to.x < 0 and absf(to.z) < -to.x * 0.6:
		want.x = 0   # right behind it: not worth breaking its neck for
	_look = _look.lerp(want, 1 - exp(-7 * delta))
	back2 = _turned(back2, _look.x * 0.35, 0)
	_put("Bone.002", back2)
	head = _on("Bone.004", "Bone.002", back2, 0.0, 0.0)
	var level := _rest["Bone.004"].basis as Basis
	head.basis = Basis(Vector3.UP, _look.x) * Basis(Vector3.BACK, _look.y) * level
	_put("Bone.004", head)

	# Legs reach from the body to wherever the paws are
	for i in 4:
		var paw: Dictionary = PAWS[i]
		var foot: Transform3D = transform.affine_inverse() * (paws[i][0] as Transform3D)
		var hind: bool = paw.leg.size() == 3
		if hind:   # tucked under it when it sits, one after the other
			var tuck := smoothstep(0.0, 0.7, sit) if i == 0 else smoothstep(0.3, 1.0, sit)
			foot.origin.x += 0.80 * tuck
			foot.origin.z *= 1 + 0.35 * tuck
			foot.origin.y += 0.12 * sin(PI * tuck)
		foot.origin.y += paws[i][1] * LIFT
		var home: Transform3D = _rest[paw.foot]
		_put(paw.foot, Transform3D(foot.basis * Basis(Vector3.BACK, -0.7 * paws[i][1]) * home.basis, foot.origin))
		var hip := (pelvis * (_rest["pelvis"] as Transform3D).affine_inverse() if hind else back1 * (_rest["Bone.001"] as Transform3D).affine_inverse()) * (_rest[paw.leg[0]] as Transform3D).origin
		if hind:
			var last: Transform3D = _rest[paw.leg[2]]
			var tilt := lerpf(clampf((foot.origin.x - paw.at.x) * 1.1, -0.95, 0.3) + 0.35 * paws[i][1], 1.25, sit)   # the heel lifts as it pushes off
			var shin := Basis(Vector3.BACK, tilt) * last.basis
			var length := last.origin.distance_to(home.origin)
			var hock := foot.origin - shin.y * length
			_reach(paw.leg[0], paw.leg[1], hip, hock, last.origin, 1)
			_put(paw.leg[2], Transform3D(shin, hock))   # after the bones it hangs on, or they would carry it off
		else:
			_reach(paw.leg[0], paw.leg[1], hip, foot.origin, home.origin, -1)

	# The tail sways behind it, and curls round it on the floor when it sits
	var joint := pelvis * (_rest["pelvis"] as Transform3D).affine_inverse() * (_rest["tail1"] as Transform3D).origin
	for k in 5:
		var rest: Transform3D = _rest[TAIL[k]]
		var sway := sin(clock * 1.7 - k * 0.7) * 0.10 * (k + 1) / 3
		var yaw: float = lerpf(sway, [0.2, 0.7, 1.35, 1.95, 2.5][k] + (sway if k == 4 else 0.0), sit)
		var pitch: float = lerpf([-0.75, -0.65, -0.25, 0.25, 0.6][k], [-0.75, -0.42, 0.0, 0.0, 0.03 + absf(sway) * 0.5][k], sit)
		var way := Basis(Vector3.UP, yaw) * Vector3(-cos(pitch), sin(pitch), 0)
		joint.y = maxf(joint.y, 0.10)
		_put(TAIL[k], Transform3D(Basis(Quaternion(rest.basis.y, way)) * rest.basis, joint))
		var long: float = 0.42 if k == 4 else rest.origin.distance_to((_rest[TAIL[k + 1]] as Transform3D).origin)
		joint += way * long


## A bone at a place in the model, turned upwards from how it rests.
func _bone(bone: String, at: Vector3, lift: float) -> Transform3D:
	var t := Transform3D(Basis(Vector3.BACK, lift) * (_rest[bone] as Transform3D).basis, at)
	_put(bone, t)
	return t


## A bone hanging on another: carried along by it, then set at an angle of its own.
func _on(bone: String, parent: String, moved: Transform3D, lift: float, yaw: float) -> Transform3D:
	var rest: Transform3D = _rest[bone]
	var at := moved * (_rest[parent] as Transform3D).affine_inverse() * rest.origin
	var t := Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, lift) * rest.basis, at)
	_put(bone, t)
	return t


static func _turned(t: Transform3D, yaw: float, lift: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, lift) * t.basis, t.origin)


## Bend two bones so they reach from a joint to a target. `knee` is 1 if they bend forwards, -1 backwards.
func _reach(upper: String, lower: String, from: Vector3, to: Vector3, end: Vector3, knee: int) -> void:
	var a: Transform3D = _rest[upper]
	var b: Transform3D = _rest[lower]
	var la := a.origin.distance_to(b.origin)
	var lb := b.origin.distance_to(end)
	var way := to - from
	var d := clampf(way.length(), absf(la - lb) + 0.02, la + lb - 0.004)
	way = way.normalized()
	var side := Vector3(knee, 0, 0)
	side = (side - way * side.dot(way)).normalized()
	var along := (la * la - lb * lb + d * d) / (2 * d)
	var joint := from + way * along + side * sqrt(maxf(0, la * la - along * along))
	var ra := (b.origin - a.origin).normalized()
	var rb := (end - b.origin).normalized()
	_put(upper, Transform3D(Basis(Quaternion(ra, (joint - from).normalized())) * a.basis, from))
	_put(lower, Transform3D(Basis(Quaternion(rb, (to - joint).normalized())) * b.basis, joint))


func _put(bone: String, t: Transform3D) -> void:
	_skeleton.set_bone_global_pose(_skeleton.find_bone(bone), t)
