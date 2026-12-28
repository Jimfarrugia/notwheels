class_name Animal
extends Node3D
## What the cat and the dog have in common: bones that are set one by one, layers of fur, and paws that stay where they're
## put down. Each says for itself where it walks, and how its body follows.

const EASE := 0.5              # seconds to get into its walk, and out of it again

## half: how far it goes each time. speed. stride: how far it gets in one cycle of all four paws. down: share of the cycle a
## paw spends on the ground. first: where in the cycle it sets off. order: when each paw's turn comes, as a share of the cycle
var walk := {}
var _skeleton: Skeleton3D
var _skin: BaseMaterial3D      # what the fur grows on
var _layers := 0
var _rest := {}                # each bone's resting place in the model


func _learn_bones(model: Node3D) -> void:
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	for i in _skeleton.get_bone_count():
		_rest[_skeleton.get_bone_name(i)] = _skeleton.get_bone_global_rest(i)


## Layers of hair, each a little further out.
func _grow_fur(layers: int, hairs := 520.0, long := 0.075) -> void:
	_layers = layers
	_skin.next_pass = null
	var under: Material = _skin
	for layer in layers:
		var hair := ShaderMaterial.new()
		hair.shader = load("res://effects/fur.gdshader")
		hair.set_shader_parameter("coat", _skin.albedo_texture)
		hair.set_shader_parameter("hairs", hairs)
		hair.set_shader_parameter("hair_length", long)
		hair.set_shader_parameter("out_", (layer + 1.0) / layers)
		under.next_pass = hair
		under = hair


# --- walking ---

## How far it has got this long after its first step.
func _walked(since: float) -> float:
	var full: float = walk.half / walk.speed + EASE
	var going := clampf(since, 0, full)
	if going < EASE:
		return walk.speed * going * going / (2 * EASE)
	if going < full - EASE:
		return walk.speed * (going - EASE / 2)
	return walk.half - walk.speed * (full - going) ** 2 / (2 * EASE)


## Where paw i stands in the room when the animal has walked that far.
func _foothold(_i: int, _s: float) -> Transform3D:
	return Transform3D.IDENTITY


## How far the animal has walked when it is right above a paw that landed after `landed`. The first and last places are where
## it sits.
func _planted(landed: float) -> float:
	if landed <= 0:
		return 0
	var long: float = walk.down * walk.stride
	return walk.half if landed + long >= walk.half else landed + long / 2


## Each paw's place in the room, and how high it is lifted.
func _paws(p: Dictionary) -> Array:
	var out := []
	var half: float = walk.half
	var swing: float = (1 - walk.down) * walk.stride
	var brief := 0.8 * swing                 # the first and last steps may be cut short, but not to a twitch
	var order: Array = walk.get("order", [0.0, 0.25, 0.5, 0.75])
	for i in order.size():
		var stands := 0.0                    # how far along the paw is on the ground...
		var next := 0.0                      # ...and where it's going, if it's in the air
		var t := 0.0
		var landing: float = (-walk.first - order[i]) * walk.stride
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
			landing += walk.stride
		var here := _foothold(i, p.from + stands)
		if t > 0:
			here = here.interpolate_with(_foothold(i, p.from + next), smoothstep(0, 1, t))
		out.append([here, sin(PI * t) if t < 1 else 0.0])
	return out


# --- bones ---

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
