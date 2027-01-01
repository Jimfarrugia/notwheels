extends SceneTree
## Checks every track of every level in its built room: equal lanes, and nothing in the way of a car. No GPU.
## Run after each level's build script, such as tools/build_living_room.gd: godot --headless --path . -s tools/test_tracks.gd

const HEADROOM := 0.6      # the Ice Cream Van is 0.525 high while its cone spins
const SPARE := 0.1         # gap to keep beside the track
const EVERY := 0.2
var failed := false


func _initialize() -> void:
	for level in Level.all:
		var room := level.room()
		root.add_child(room)
		var missing := Level.PARTS.filter(func(part: String) -> bool: return not room.has_node(part))
		_check(missing.is_empty(), "%s has everything the game expects in a room" % level.title + _where(missing))
		_right_way_out(room)
		for lanes in [1, 2, 3, 4]:
			level.use_track(room, lanes)
			for i in 3:   # let the physics engine catch up
				await physics_frame
			var track := level.track(lanes)
			print("--- %s, %d lane%s: %.1f long" % [level.title, lanes, "" if lanes == 1 else "s", track.length])
			_equal_lanes(track, lanes)
			if lanes == 2:   # the line down the middle is the same for all
				_on_the_map(track)
			_clear_of_itself(track, lanes)
			_clear_of_the_room(room, track, lanes)
		room.free()
	await _in_the_game()
	print("FAILED" if failed else "All track checks passed")
	quit(1 if failed else 0)


## The dots on the map stay on its line, but for in a loop, which it leaves out. Any other steep stretch has to be on it.
func _on_the_map(track: Track) -> void:
	var map := Hud.RaceCorner.new()
	map.use(track)
	var upright := range(int(track.length)).map(func(i: int) -> float: return track.pose(i).basis.y.y)
	var worst := 0.0
	for i: int in upright.size():
		var from := i
		var to := i
		while upright[from] <= map.STEEP and from > 0:
			from -= 1
		while upright[to] <= map.STEEP and to < upright.size() - 1:
			to += 1
		if upright.slice(from, to + 1).min() > 0:   # a loop turns upside down somewhere
			var at := map._at(i)
			var off := INF
			for j in map._path.size() - 1:
				off = minf(off, at.distance_to(Geometry2D.get_closest_point_to_segment(at, map._path[j], map._path[j + 1])))
			worst = maxf(worst, off)
	_check(worst < 4, "the dots stay on the map's line, within %.1f pixels" % worst)
	map.free()


## An inside-out pillar shows the underside of its foot, which flickers against the floor.
func _right_way_out(room: Node3D) -> void:
	var wrong := []
	for pillar: MeshInstance3D in room.find_children("Pillar*", "MeshInstance3D", true, false):
		var corners := pillar.mesh.get_faces()
		var volume := 0.0
		for i in range(0, corners.size(), 3):
			volume += corners[i].dot(corners[i + 2].cross(corners[i + 1])) / 6
		if volume <= 0:
			wrong.append(pillar.name)
	_check(wrong.is_empty(), "the pillars are the right way out" + _where(wrong))


## A Free Ride runs down the middle of the single lane, and everything else on the dual track.
func _in_the_game() -> void:
	print("--- in the game")
	var game: Node = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	for i in Level.all.size():
		game.menu.level = i
		for solo: bool in [true, false, true]:
			game.menu.mode = Menu.Mode.FREE_RIDE if solo else Menu.Mode.RACE
			game.menu.laps = 0 if solo else 3
			game._line_up()
			await physics_frame
			var shown: Array = game.room.get_children().filter(func(part: Node) -> bool: return part.name.begins_with("Track") and part.visible).map(func(part: Node) -> String: return part.name)
			var middle: Vector3 = game.track.pose(Race.START).origin
			var aside: float = game.racer.position.distance_to(middle)
			_check(shown == (["Track1"] if solo else ["Track2"]) and absf(aside - (0.0 if solo else 0.285)) < 0.01,
				"%s, %s: %s, with the car %.2f from its middle" % [Level.all[i].title, "Free Ride" if solo else "against the robot", shown, aside])
			game._to_menu()
			_check(game.room.get_node("Track2").visible, "back on the dual track behind the menu")
	game.free()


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
		# Room for cars, between the outer rails and from just above the plastic (0.5 mm)
		box.size = Vector3(2 * (Track.half_width(lanes) - Track.RAIL), HEADROOM - 0.005, EVERY)
		query.transform = at * Transform3D(Basis.IDENTITY, Vector3(0, (HEADROOM + 0.005) / 2, 0))
		for hit in space.intersect_shape(query):
			above[_name(hit)] = above.get(_name(hit), []) + [roundi(i * EVERY)]
		# The plastic and a gap beside it, which only what holds it up may enter
		box.size = Vector3(2 * (Track.half_width(lanes) + SPARE), HEADROOM, EVERY)
		query.transform = at * Transform3D(Basis.IDENTITY, Vector3(0, HEADROOM / 2, 0))
		for hit in space.intersect_shape(query):
			if not hit.collider.get_parent().get_parent().has_meta("lanes"):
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
