class_name BagGrab
extends Animal
## The person at the carousel. About every second lap the belt's buzzer sounds and its lamp flashes, they lean over, and heave a
## bag off the belt, right across the track. The next time it wasn't theirs after all, and they heave it back. A fast car that runs into the bag explodes. Like the cat, where everything is depends
## only on the race clock and when it began. The bag itself is in the room, in the group "moves": tools/build_baggage_claim.gd
## puts it there. This has the person, whom blender/person.py makes.

const MODEL := "res://assets/models/person/person.glb"
const BUZZER := "res://assets/sounds/buzzer.ogg"
const SEEN_FROM := 30.0        # how far off a careful driver lets go: enough to stop from top speed
const STANDS := Vector3(40.4, 0, BaggageClaimLayout.GRAB_Z - 0.8)
const LAMP := Vector3(27.6, 5.5, -2)
const GRIPS := 2.1             # when they have hold of the bag, this long after the buzzer...
const CLEAR := 4.2             # ...when it's off the track...
const DOWN := 5.5              # ...and when it's on the floor beside them
const REACHES := 2.4           # a little before it's over the nearest lane. On the way back, it's past the last one then
const BAG := Vector3(4.6, 2.0, 3.1)   # as in blender/baggage_claim.py, where it lies flat with its handle to +x
const HANDLE := Vector3(2.5, 1.0, 0)
const PALM := 1.25             # from the wrist to what the hand holds
# When, where the far end of the bag's underside is, how steeply the bag stands on it in degrees, and how far the person leans and crouches
const MOVES := [
	[0.0, Vector3(29.65, 4.2, BaggageClaimLayout.GRAB_Z), 0.0, 3.0, 0.0],
	[0.5, Vector3(29.65, 4.2, BaggageClaimLayout.GRAB_Z), 0.0, 3.0, 0.0],
	[1.7, Vector3(29.65, 4.2, BaggageClaimLayout.GRAB_Z), 0.0, 69.0, 1.2],
	[GRIPS, Vector3(29.65, 4.2, BaggageClaimLayout.GRAB_Z), 0.0, 71.0, 1.4],
	[2.5, Vector3(30.1, 4.5, BaggageClaimLayout.GRAB_Z), 5.0, 62.0, 1.0],
	[3.0, Vector3(32.8, 4.87, BaggageClaimLayout.GRAB_Z), 2.0, 56.0, 1.2],   # flat across the rails, then its far corner slides off them
	[3.5, Vector3(34.9, 4.92, BaggageClaimLayout.GRAB_Z), 8.0, 46.0, 1.0],
	[3.95, Vector3(37.7, 4.96, BaggageClaimLayout.GRAB_Z + 0.3), 62.0, 16.0, 0.0],
	[4.25, Vector3(39.1, 5.1, BaggageClaimLayout.GRAB_Z + 1.5), 82.0, 6.0, 0.0],
	[4.65, Vector3(40.9, 3.4, BaggageClaimLayout.GRAB_Z + 2.7), 90.0, 12.0, 0.5],
	[DOWN, Vector3(41.0, 0.43, BaggageClaimLayout.GRAB_Z + 2.9), 90.0, 34.0, 2.3],
	[5.8, Vector3(41.0, 0.43, BaggageClaimLayout.GRAB_Z + 2.9), 90.0, 32.0, 2.1],
	[6.8, Vector3(41.0, 0.43, BaggageClaimLayout.GRAB_Z + 2.9), 90.0, 3.0, 0.0],
]

var crossings: Array = []      # race clock when each began. Every second one is the bag going back. Set this before showing it
var lanes := 2
var _voice := AudioStreamPlayer3D.new()
var _heard := 0                # how many of their buzzers
var _lamp := StandardMaterial3D.new()


static func create() -> BagGrab:
	return BagGrab.new()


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
	transform = Transform3D(Basis(Vector3.UP, PI), STANDS)
	var dome := SphereMesh.new()
	dome.radius = 0.6
	dome.height = 1.3
	dome.radial_segments = 20
	dome.rings = 10
	_lamp.albedo_color = Color(0.9, 0.35, 0.02)
	_lamp.roughness = 0.25
	_lamp.emission_enabled = true
	_lamp.emission = Color(1, 0.45, 0.03)
	var lamp := MeshInstance3D.new()
	lamp.mesh = dome
	lamp.material_override = _lamp
	lamp.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	lamp.transform = transform.affine_inverse() * Transform3D(Basis.IDENTITY, LAMP)
	add_child(lamp)
	_voice.bus = "Cars"
	_voice.unit_size = 25   # heard right across the hall, or it wouldn't be a warning
	_voice.max_db = 0
	_voice.process_mode = PROCESS_MODE_PAUSABLE
	if ResourceLoader.exists(BUZZER):
		_voice.stream = load(BUZZER)
	add_child(_voice)


func use_track(_track: Track, lane_count: int) -> void:
	lanes = lane_count


## How far round the track the bag crosses it.
static func place_on(track: Track) -> float:
	var over := Vector3(BaggageClaimLayout.CAROUSEL.x + 12, BaggageClaimLayout.BELT, BaggageClaimLayout.GRAB_Z)
	var best := 0
	for i in track.pos.size():
		if track.pos[i].distance_to(over) < track.pos[best].distance_to(over):
			best = i
	return track.length * best / track.pos.size()


# --- where it is ---

static func crossing_time() -> float:
	return MOVES[-1][0]


## How many times the buzzer has sounded.
func _begun(clock: float) -> int:
	return crossings.filter(func(began: float) -> bool: return began <= clock).size()


## How long ago the last one was. Before the first, less than nothing.
func _since(clock: float) -> float:
	return clock - crossings[_begun(clock) - 1] if _begun(clock) else -INF


## Which moment of MOVES it is. The bag goes back by the same moves from the last to the first.
func _moment(clock: float) -> float:
	var since := _since(clock)
	return since if _begun(clock) % 2 or since < 0 else maxf(0, crossing_time() - since)


## One column of MOVES at this moment, without a jerk at any of its rows.
static func _at(since: float, column: int) -> Variant:
	var t := clampf(since, 0, MOVES[-1][0])
	var i := 0
	while i < MOVES.size() - 2 and t > MOVES[i + 1][0]:
		i += 1
	var rows := [MOVES[maxi(i - 1, 0)], MOVES[i], MOVES[i + 1], MOVES[mini(i + 2, MOVES.size() - 1)]]
	var long: float = rows[2][0] - rows[1][0]
	var f: float = (t - rows[1][0]) / long
	# The speed at each end is that between its neighbours, and nothing where either side stands still
	var before: Variant = (rows[2][column] - rows[0][column]) / (rows[2][0] - rows[0][0]) * long
	var after: Variant = (rows[3][column] - rows[1][column]) / (rows[3][0] - rows[1][0]) * long
	if rows[0][column] == rows[1][column] or rows[1][column] == rows[2][column]:
		before *= 0.0
	if rows[2][column] == rows[3][column] or rows[1][column] == rows[2][column]:
		after *= 0.0
	var f2 := f * f
	var f3 := f2 * f
	return rows[1][column] * (2 * f3 - 3 * f2 + 1) + before * (f3 - 2 * f2 + f) + rows[2][column] * (3 * f2 - 2 * f3) + after * (f3 - f2)


## The middle of the bag's underside. Without `began` it still lies on the belt.
static func bag_at(since: float, began := true) -> Transform3D:
	var t := since if began else 0.0
	return Transform3D(Basis(Vector3.BACK, deg_to_rad(_at(t, 2))), _at(t, 1)) * Transform3D(Basis.IDENTITY, Vector3(BAG.x / 2, 0, 0))


## Is the bag on its way across, or about to be?
func in_the_way(clock: float) -> bool:
	var since := _since(clock)
	return since > 0.5 and since < (CLEAR if _begun(clock) % 2 else crossing_time() - REACHES)


## Call on the PC that decides, every tick of a race. The buzzer sounds when that car is some three seconds away, so the bag
## crosses as it arrives. `plan` comes from think_ahead().
func decide(clock: float, plan: Array, racers: Array[Racer]) -> void:
	for lap: Array in plan:
		var gone: float = racers[int(lap[1]) % racers.size()].rules.dist - lap[0]
		if gone > 0 and gone < 6 and (crossings.is_empty() or clock > crossings[-1] + crossing_time()):
			crossings.append(clock)


## Where in the race it will be: in half of the laps, whichever they are, and at least one. So once or twice in a race of 3.
## Gives how far a car has gone by then, and which car.
static func think_ahead(track: Track, laps: int) -> Array:
	var which := range(laps)
	which.shuffle()
	return which.slice(0, maxi(1, int(laps / 2.0 + randf()))).map(func(lap: int) -> Array:
		return [place_on(track) + lap * track.length - randf_range(46, 66), randi() % 4])


## Is a car here about to run into the bag?
func trips(clock: float, car: Transform3D) -> bool:
	var moment := _moment(clock)
	if moment < GRIPS or moment > DOWN:
		return false
	var from_bag := bag_at(moment).affine_inverse() * (car * Vector3(0, ToyCar.SIZE.y / 2, 0)) - Vector3(0, BAG.y / 2, 0)
	return absf(from_bag.x) < (BAG.x + ToyCar.SIZE.x) / 2 and absf(from_bag.y) < (BAG.y + ToyCar.SIZE.y) / 2 + 0.3 and absf(from_bag.z) < (BAG.z + ToyCar.LENGTH) / 2


# --- how it looks ---

## Put the person, their bag and the lamp as they are at this moment of the race. They don't care about the cars.
func show_at(clock: float, _watching: Vector3, _delta := INF) -> void:
	var since := _since(clock)
	var begun := _begun(clock)
	if begun > _heard and since < 0.8 and _voice.stream:   # the other PC may hear of it a little late
		_voice.play()
	_heard = begun
	_lamp.emission_energy_multiplier = 6.0 if since >= 0 and since < DOWN and fmod(since, 0.5) < 0.25 else 0.15
	if is_inside_tree():
		for thing: Node3D in get_tree().get_nodes_in_group("moves"):
			thing.transform = bag_at(_moment(clock)) * (thing.get_meta("still") as Transform3D)
	_stand(_moment(clock), clock)


func _stand(since: float, clock: float) -> void:
	var lean := deg_to_rad(_at(since, 3))
	var low: float = _at(since, 4)
	var busy := smoothstep(5, 30, rad_to_deg(lean))
	var breath := 0.02 * sin(clock * 1.9)
	var hips := _bone("hips", (_rest["hips"] as Transform3D).origin + Vector3(-1.5 * sin(lean) - 0.25 * low, -low, 0), -0.55 * lean)
	var spine := _on("spine", "hips", hips, -0.85 * lean, 0)
	var chest := _on("chest", "spine", spine, -lean + breath, -0.22 * (1 - busy))
	_on("head", "chest", chest, -0.75 * lean - 0.12, -0.75 * (1 - busy) + 0.12 * sin(clock * 0.43))   # waiting, they watch the flaps the bags come out of
	for side: String in ["L", "R"]:
		var ankle: Vector3 = (_rest["foot" + side] as Transform3D).origin
		_reach("thigh" + side, "shin" + side, _joint(hips, "hips", "thigh" + side), ankle, ankle, 1)
		_put("foot" + side, _rest["foot" + side])
		_arm(side, chest, since, clock)


func _joint(moved: Transform3D, parent: String, bone: String) -> Vector3:
	return moved * (_rest[parent] as Transform3D).affine_inverse() * (_rest[bone] as Transform3D).origin


## Both hands take hold of the handle. The right one lets go when the bag is off the track, the left one when it's down.
func _arm(side: String, chest: Transform3D, since: float, clock: float) -> void:
	var left := side == "L"
	var shoulder := _joint(chest, "chest", "upper_arm" + side)
	var holds := holding(left, since)
	var hang: Vector3 = (_rest["hand" + side] as Transform3D).origin + shoulder - (_rest["upper_arm" + side] as Transform3D).origin
	hang += Vector3(0.15 + 0.05 * sin(clock * 1.1), -0.15, 0.4 if left else -0.4)   # closer to the body than in the scan
	var grip: Vector3 = transform.affine_inverse() * grip_at(since, left)
	var wrist := hang.lerp(grip + (shoulder - grip).normalized() * PALM, holds)
	_reach("upper_arm" + side, "forearm" + side, shoulder, wrist, (_rest["hand" + side] as Transform3D).origin, -1)
	var upper := _skeleton.get_bone_global_pose(_skeleton.find_bone("forearm" + side))
	var turned := upper.basis * (_rest["forearm" + side] as Transform3D).basis.inverse()
	_put("hand" + side, Transform3D(turned * (_rest["hand" + side] as Transform3D).basis, upper * (_rest["forearm" + side] as Transform3D).affine_inverse() * (_rest["hand" + side] as Transform3D).origin))


## Where on the handle a hand belongs.
static func grip_at(since: float, left: bool) -> Vector3:
	return bag_at(since) * HANDLE + Vector3(0, 0, 0.35 if left else -0.35)


## How firmly a hand has hold of the handle, from 0 to 1.
static func holding(left: bool, since: float) -> float:
	var until := 5.8 if left else 3.95
	return smoothstep(0.6, GRIPS - 0.1, since) * (1 - smoothstep(until, until + 0.8, since))
