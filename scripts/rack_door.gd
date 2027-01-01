class_name RackDoor
extends Animal
## The person at the big desk. They type, and now and then get up, walk to the racks, and open a door right across the track to
## look at a server. Then they shut it, go back and sit down. A fast car that runs into the door explodes. Like the cat, where
## everything is depends only on the race clock and when they got up. Door and chair are in the room, in the group "moves":
## tools/build_server_room.gd puts them there. This has the person, whom blender/person.py makes.

const MODEL := "res://assets/models/person/person.glb"
const SOUNDS := ["res://assets/sounds/latch.ogg", "res://assets/sounds/shut.ogg"]
const SEEN_FROM := 36.0    # how far off a careful driver lets go: enough to stop from top speed, on the way down from the desk
const SEAT := Vector3(11, 0, -8.6)       # the chair
const UP := Vector3(11, 0, -9.7)         # where they stand when they've got up...
const AT_RACK := Vector3(-22.5, 0, 10.9)  # ...and while they open the door: past its edge, and beside four lanes
const OPEN := deg_to_rad(82)
const WIDE := 5.8          # the door, and how thick it is
const THICK := 0.22
const LOW := 0.27          # its lower edge: just over the rails, and lower than any car's roof
const ROLL := 2.6          # how far the chair rolls back
const LEG := 8.35          # from the hip to the ankle, all but straight
const PALM := 1.25         # from the wrist to what the hand holds
const SPEED := 13.0
const STRIDE := 12.5
# Seconds after they begin to get up
const STANDS := 1.5
const WALKS := 1.4
const ARRIVES := 5.2       # at the rack. A careful driver begins to slow down
const LATCH := 5.9         # the handle clacks, and then the hinge creaks: the warning
const OPENS := 7.1
const OPENED := 8.3
const SHUTS := 9.4
const SHUT := 10.5
const CLICKS := 0.54       # seconds into its sound that the door clicks shut
const LEAVES := 10.9
const CLEAR := 10.3         # it's off the track

var crossings: Array = []      # race clock when they got up each time. Set this before showing it
var lanes := 2
var _voice := AudioStreamPlayer3D.new()
var _heard := Vector2i.ZERO    # which time they got up, and how many of its sounds have been heard
var _there := _way(UP, Vector3(-9, 0, 0), AT_RACK, Vector3(8, 0, 0))
var _back := _way(AT_RACK, Vector3(5, 0, -3), UP, Vector3(-9, 0, 1))


static func create() -> RackDoor:
	return RackDoor.new()


func _init() -> void:
	var model: Node3D = (load(MODEL) as PackedScene).instantiate()
	add_child(model)
	_learn_bones(model)
	var skin := StandardMaterial3D.new()
	skin.albedo_texture = load("res://assets/models/person/person.jpg")
	skin.roughness = 0.85
	skin.metallic_specular = 0.25
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		mesh.layers = ToyCar.VISUAL_LAYER   # no scorch marks on them
		mesh.material_override = skin
	_voice.bus = "Cars"
	_voice.unit_size = 25   # heard right across the room, or it wouldn't be a warning
	_voice.max_db = 0
	_voice.process_mode = PROCESS_MODE_PAUSABLE
	_voice.top_level = true
	_voice.position = ServerRoomLayout.HINGE + Vector3(0, 10, WIDE)
	_voice.stream = load(SOUNDS[0])
	add_child(_voice)


static func _way(from: Vector3, off: Vector3, to: Vector3, before: Vector3) -> Curve3D:
	var way := Curve3D.new()
	way.add_point(from, Vector3.ZERO, off)
	way.add_point(to, before, Vector3.ZERO)
	return way


func use_track(_track: Track, lane_count: int) -> void:
	lanes = lane_count


## How far round the track the door crosses it.
static func place_on(track: Track) -> float:
	var over := Vector3(ServerRoomLayout.RACKS_X, ServerRoomLayout.LO, ServerRoomLayout.HINGE.z)
	var best := 0
	for i in track.pos.size():
		if track.pos[i].distance_to(over) < track.pos[best].distance_to(over):
			best = i
	return track.length * best / track.pos.size()


# --- where it is ---

## How long a walk takes.
static func _lasts(way: Curve3D) -> float:
	return way.get_baked_length() / SPEED + EASE


static func crossing_time() -> float:
	return 16.0


## How long ago they last got up, and which time that was. Before the first, they have long been sitting.
func _progress(clock: float) -> Dictionary:
	var done := crossings.filter(func(began: float) -> bool: return began <= clock).size()
	return {"since": clock - crossings[done - 1] if done else INF, "number": done}


## How far the door is open, in radians.
static func _angle(since: float) -> float:
	return OPEN * smoothstep(OPENS, OPENED, since) * (1 - smoothstep(SHUTS, SHUT, since))


## The foot of its hinge. Its x axis points along the door, and -z to what was its outside.
static func door_at(since: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, _angle(since) - PI / 2), ServerRoomLayout.HINGE)


## How far the chair has rolled back.
static func _rolled(since: float) -> float:
	return ROLL * smoothstep(0.1, 0.9, _sitting_moment(since))


## They sit down by the same moves as they get up, the other way round: this far into getting up they are.
static func _sitting_moment(since: float) -> float:
	return clampf(minf(since, crossing_time() - since), 0, STANDS)


static func chair_at(since: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, SEAT + Vector3(0, 0, _rolled(since)))


## Is the door across the track, or will it be soon?
func in_the_way(clock: float) -> bool:
	var since: float = _progress(clock).since
	return since > ARRIVES and since < CLEAR


## Call on the PC that decides, every tick of a race. They get up when a car is some nine seconds away, so the door opens as it
## arrives. `plan` comes from think_ahead().
func decide(clock: float, plan: Array, racers: Array[Racer]) -> void:
	for lap: Array in plan:
		var gone: float = racers[int(lap[1]) % racers.size()].rules.dist - lap[0]
		if gone > 0 and gone < 6 and (crossings.is_empty() or clock > crossings[-1] + crossing_time()):
			crossings.append(clock)


## Where in the race they'll get up: every second lap, from the first or the second, and at least once. All of it takes them
## longer than a lap. Gives how far a car has gone by then, and which car. So early that no careful driver is close to the door
## when it begins to open: it can't stop in time, and would roll right under it.
static func think_ahead(track: Track, laps: int) -> Array:
	return range(randi() % mini(laps, 2), laps, 2).map(func(lap: int) -> Array:
		return [maxf(place_on(track) + lap * track.length - randf_range(138, 162), Race.START + 1), randi() % 4])


## Is a car here about to run into the door, or the door into it?
func trips(clock: float, car: Transform3D) -> bool:
	var since: float = _progress(clock).since
	if since < OPENS or since > SHUT:
		return false
	var at := door_at(since).affine_inverse() * car
	var reach := Vector3.ZERO   # half its size, along the door and through it
	for side: Vector3 in [at.basis.x * ToyCar.SIZE.x / 2, at.basis.z * ToyCar.LENGTH / 2]:
		reach += side.abs()
	return at.origin.x > -reach.x and at.origin.x < WIDE + reach.x and absf(at.origin.z) < THICK / 2 + reach.z + 0.05 and at.origin.y + ToyCar.SIZE.y > LOW


# --- how it looks ---

## Put the person, their chair and the door as they are at this moment of the race. They don't care about the cars.
func show_at(clock: float, _watching: Vector3, _delta := INF) -> void:
	var now := _progress(clock)
	var since: float = now.since
	var sounds := int(since >= LATCH) + int(since >= SHUT - CLICKS) if now.number else 0
	var heard := Vector2i(now.number, sounds)
	if sounds and heard != _heard and since - [LATCH, SHUT - CLICKS][sounds - 1] < 0.8:   # the other PC may hear of it a little late
		_voice.stream = load(SOUNDS[sounds - 1])
		_voice.play()
	_heard = heard
	if is_inside_tree():
		for thing: Node3D in get_tree().get_nodes_in_group("moves"):
			thing.transform = (door_at(since) if thing.name.begins_with("RackDoor") else chair_at(since)) * (thing.get_meta("still") as Transform3D)
	_stand(since, clock)


## Everything from the feet up. Their place is that of their hips on the floor, and they face its x axis.
func _stand(since: float, clock: float) -> void:
	var rise := _sitting_moment(since)
	var sits := 1 - smoothstep(0.7, STANDS, rise)
	var leaving := since > LEAVES
	var way := _back if leaving else _there
	walk = {"way": way, "half": way.get_baked_length(), "speed": SPEED, "stride": STRIDE, "down": 0.55, "first": -0.2, "order": [0.0, 0.5]}
	var begun := since - (LEAVES if leaving else WALKS)
	var walked := _walked(begun) if since < crossing_time() else walk.half as float
	var going := smoothstep(0, EASE, begun) * (1 - smoothstep(_lasts(way) - EASE, _lasts(way), begun))
	transform = _on_way(walked, smoothstep(0, 0.7, begun), smoothstep(_lasts(way) - 0.6, _lasts(way), begun))
	# While sitting, the hips stay on the chair
	var on_chair := SEAT.z + _rolled(since) - UP.z
	position.z += on_chair * sits

	var steps := PI * walked / STRIDE * 2
	var breath := 0.02 * sin(clock * 1.9)
	var opens := _angle(since) / OPEN
	var holds := smoothstep(LATCH - 0.7, LATCH - 0.1, since) * (1 - smoothstep(SHUT, LEAVES, since))
	# They lean forward to get up, and at the door
	var lean := deg_to_rad(3 + 5 * sits + 34 * smoothstep(0.35, 0.85, rise) * (1 - smoothstep(0.9, STANDS, rise)) + 9 * holds * (1 - opens) + 2 * going)
	var turned := -0.55 * opens * holds
	var low := 3.9 * sits + 0.12 + 0.16 * going * (0.5 + 0.5 * cos(2 * steps))
	var hips := _bone("hips", (_rest["hips"] as Transform3D).origin + Vector3(-0.8 * sin(lean) * (1 - sits), -low, 0), -0.35 * lean)
	var spine := _on("spine", "hips", hips, -0.65 * lean, turned * 0.4)
	var chest := _on("chest", "spine", spine, -lean + breath, turned + 0.07 * going * sin(steps))
	var at_keys := sits * (1 - smoothstep(0.0, 0.3, rise))
	_on("head", "chest", chest, lerpf(-0.06, -0.13, at_keys) - 0.3 * lean, turned * 0.3 + 0.05 * sin(clock * 0.43) * (1 - going))
	var feet := _feet(walked, sits, rise)
	for i in 2:
		var side: String = ["L", "R"][i]
		var foot: Transform3D = transform.affine_inverse() * feet[i]
		var hip := _joint(hips, "hips", "thigh" + side)
		var far := foot.origin - hip
		if far.length() > LEG:   # the heel comes up behind, and hasn't come down yet in front
			foot = Transform3D(foot.basis * Basis(Vector3.BACK, 0.09 * far.x), hip + far.normalized() * LEG)
		_reach("thigh" + side, "shin" + side, hip, foot.origin, (_rest["foot" + side] as Transform3D).origin, 1)
		_put("foot" + side, Transform3D(foot.basis * (_rest["foot" + side] as Transform3D).basis, foot.origin))
		_arm(side, chest, {"clock": clock, "since": since, "keys": at_keys, "holds": holds, "going": going, "steps": steps, "sits": sits})


## A place on one of the two walks. At either end they face the desk or the racks.
func _on_way(walked: float, off: float, there: float) -> Transform3D:
	var way: Curve3D = walk.way
	var at := way.sample_baked(walked)
	var ahead := way.sample_baked(minf(walked + 0.1, walk.half)) - way.sample_baked(maxf(walked - 0.1, 0))
	var heading := atan2(-ahead.z, ahead.x)
	var ends := [PI / 2, PI] if way == _there else [PI, PI / 2]
	return Transform3D(Basis(Vector3.UP, lerp_angle(lerp_angle(ends[0], heading, off), ends[1], there)), at)


## Where a foot stands when they have walked that far.
func _foothold(i: int, s: float) -> Transform3D:
	var here := _on_way(clampf(s, 0, walk.half), float(s > 0.01), float(s > walk.half - 0.01))
	return here * Transform3D(Basis.IDENTITY, (_rest["footL" if i == 0 else "footR"] as Transform3D).origin)


## Both feet in the room. On the chair they're under the desk. One after the other comes back before they get up.
func _feet(walked: float, sits: float, rise: float) -> Array:
	var out := []
	for paw: Array in _paws({"walked": walked, "from": 0.0}):
		var foot: Transform3D = paw[0]
		foot.origin.y += 0.9 * paw[1]
		out.append(foot)
	if rise < STANDS:
		for i in 2:
			var back := smoothstep(0.45 + 0.2 * i, 0.75 + 0.2 * i, rise)
			var foot: Transform3D = out[i]
			foot.origin.z += -2.3 * (1 - back)
			foot.origin.y += 0.5 * sin(PI * back)
			out[i] = foot
	return out


func _joint(moved: Transform3D, parent: String, bone: String) -> Vector3:
	return moved * (_rest[parent] as Transform3D).affine_inverse() * (_rest[bone] as Transform3D).origin


## Typing, swinging as they walk, or on the door's handle with the right hand.
func _arm(side: String, chest: Transform3D, now: Dictionary) -> void:
	var left := side == "L"
	var out := -1.0 if left else 1.0   # the way from the middle of the body
	var shoulder := _joint(chest, "chest", "upper_arm" + side)
	var hang: Vector3 = (_rest["hand" + side] as Transform3D).origin + shoulder - (_rest["upper_arm" + side] as Transform3D).origin
	hang += Vector3(0.2 + 1.5 * now.going * sin(now.steps) * out, 0.15 + 0.25 * now.going, -0.4 * out)
	var knees := Vector3(2.6, 6.3, 1.1 * out)     # while getting up, on their thighs
	var wrist := hang.lerp(knees, now.sits)
	var t: float = now.clock * (9.0 if left else 10.3)
	var taps := 0.11 * maxf(0, sin(t)) * (0.4 + 0.6 * absf(sin(t * 0.137))) * float(sin(now.clock * 0.9 + 0.8 * sin(now.clock * 0.31)) > -0.75)   # with a pause to think
	var keys := transform.affine_inverse() * Vector3(SEAT.x + (1.25 + 0.25 * sin(t * 0.11)) * out, ServerRoomLayout.DESK + 0.7 + taps, -12.75)
	wrist = wrist.lerp(keys, now.keys)
	if not left:
		var grip := transform.affine_inverse() * grip_at(now.since)
		wrist = wrist.lerp(grip + (shoulder - grip).normalized() * PALM, now.holds)
	_reach("upper_arm" + side, "forearm" + side, shoulder, wrist, (_rest["hand" + side] as Transform3D).origin, -1)
	var lower := _skeleton.get_bone_global_pose(_skeleton.find_bone("forearm" + side))
	var turned := lower.basis * (_rest["forearm" + side] as Transform3D).basis.inverse()
	var palm := Basis((lower.basis * (_rest["forearm" + side] as Transform3D).basis.inverse() * Vector3.DOWN).normalized(), -1.25 * out * now.keys)   # palms down to type
	_put("hand" + side, Transform3D(palm * turned * (_rest["hand" + side] as Transform3D).basis, lower * (_rest["forearm" + side] as Transform3D).affine_inverse() * (_rest["hand" + side] as Transform3D).origin))


## Where the door's handle is.
static func grip_at(since: float) -> Vector3:
	return door_at(since) * Vector3(5.5, 10.5, -0.5)
