extends SceneTree
## Checks the shape of every track in the built room: equal lanes, and nothing in the way of a car. No GPU.
## Run after tools/build_living_room.gd: godot --headless --path . -s tools/test_tracks.gd

const HEADROOM := 0.36     # the car is 0.24 high
const SPARE := 0.1         # gap to keep beside the track
const EVERY := 0.2
var failed := false


func _initialize() -> void:
	var room: Node3D = (load("res://environments/living_room.scn") as PackedScene).instantiate()
	root.add_child(room)
	for lanes in [1, 2, 3, 4]:
		LivingRoomLayout.use_track(room, lanes)
		for i in 3:   # let the physics engine catch up
			await physics_frame
		var track := LivingRoomLayout.track(lanes)
		print("--- %d lane%s: %.1f long" % [lanes, "" if lanes == 1 else "s", track.length])
		_equal_lanes(track, lanes)
		_clear_of_itself(track, lanes)
		_clear_of_the_room(room, track, lanes)
	print("FAILED" if failed else "All track checks passed")
	quit(1 if failed else 0)


func _equal_lanes(track: Track, lanes: int) -> void:
	var longest := 0.0
	var shortest := INF
	var ramp := 0.0
	var n := track.pos.size()
	for lane in lanes:
		var side := Track.lane_offset(lanes, lane)
		var long := 0.0
		for i in n:
			var a := track.pose(track.length * i / n, side)
			var on := track.pose(track.length * (i + 1) / n, side).origin - a.origin
			long += on.length()
			ramp = maxf(ramp, rad_to_deg((-a.basis.z).angle_to(on)))
		longest = maxf(longest, long)
		shortest = minf(shortest, long)
	_check(longest - shortest < 0.005 * track.length, "lanes are the same length (%.2f to %.2f)" % [shortest, longest])
	_check(ramp < 8, "cars point the way their lane goes (at most %.1f degrees out)" % ramp)


## The track and the cars on it, from its clips to a car's roof, against every other stretch of the same track.
func _clear_of_itself(track: Track, lanes: int) -> void:
	var half := Track.half_width(lanes)
	var count := int(track.length / EVERY)
	var poses: Array[Transform3D] = []
	for i in count:
		poses.append(track.pose(track.length * i / count))
	var hits := {}
	for i in count:
		for j in count:
			var apart := absi(i - j)
			if mini(apart, count - apart) * EVERY < 5 or poses[i].origin.distance_to(poses[j].origin) > 2 * half + 1:
				continue
			for x in 9:
				for y: float in [-0.1, 0.1, HEADROOM]:
					var p: Vector3 = poses[i] * Vector3(lerpf(-half, half, x / 8.0), y, 0) * poses[j]   # as seen from there
					if absf(p.x) < half + SPARE and p.y > -0.1 and p.y < HEADROOM and absf(p.z) < EVERY:
						hits[roundi(i * EVERY)] = true
	_check(hits.is_empty(), "the track keeps clear of itself" + _where(hits.keys()))


func _clear_of_the_room(room: Node3D, track: Track, lanes: int) -> void:
	var space := room.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	query.shape = box
	query.collision_mask = Racer.ROOM
	var above := {}
	var beside := {}
	for i in int(track.length / EVERY):
		var at := track.pose(i * EVERY)
		# Room for cars, between the outer rails and from just above the plastic: one book under the dual track's climb reaches a few hundredths into it
		box.size = Vector3(2 * (Track.half_width(lanes) - Track.RAIL), HEADROOM - 0.05, EVERY)
		query.transform = at * Transform3D(Basis.IDENTITY, Vector3(0, (HEADROOM + 0.05) / 2, 0))
		for hit in space.intersect_shape(query):
			above[_name(hit)] = above.get(_name(hit), []) + [roundi(i * EVERY)]
		# The plastic and a gap beside it, which only what holds it up may enter
		box.size = Vector3(2 * (Track.half_width(lanes) + SPARE), HEADROOM, EVERY)
		query.transform = at * Transform3D(Basis.IDENTITY, Vector3(0, HEADROOM / 2, 0))
		for hit in space.intersect_shape(query):
			if hit.collider.get_parent().get_parent().name.rstrip("1234") not in ["Supports", "BookStacks"]:
				beside[_name(hit)] = beside.get(_name(hit), []) + [roundi(i * EVERY)]
	_check(above.is_empty(), "nothing in the room is in a car's way" + _where(above))
	_check(beside.is_empty(), "nothing in the room touches the track" + _where(beside))


func _name(hit: Dictionary) -> String:
	return "%s/%s" % [hit.collider.get_parent().get_parent().name, hit.collider.get_parent().name]


func _where(hits: Variant) -> String:
	return "" if hits.is_empty() else ": " + str(hits)


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed = failed or not ok
