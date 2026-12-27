class_name LivingRoomLayout
extends RefCounted
## Where the track runs through the living room. A figure-eight, so both lanes are the same length.

const TABLE := Rect2(-2, 0.1, 12, 6)    # coffee table top, x/z
const TABLE_Y := 3.9
const RUG := Rect2(-11, -4.5, 29, 20)
const FLOOR_Y := 0.1
const RUG_Y := 0.22
const WHOLE_ROOM_FROM := Vector3(25, 17, 11)   # from here 98% of the track is in view, and none of it is under the writing
const WHOLE_ROOM_AT := Vector3(-1, -3, 3)


## A slow drift from side to side of the room, with the track right of centre so the menu can sit on the left.
static func menu_view(seconds: float) -> Transform3D:
	var sway := sin(seconds * 0.11)
	var eye := Vector3(24 - 2 * absf(sway), 15.5 - 2 * sway, 1 + 11 * sway)
	var view := Transform3D(Basis.IDENTITY, eye).looking_at(Vector3(-2, -1, 1 + 3 * sway))
	return view.translated_local(Vector3(-5, 0, 0))


## One and two lanes share a path. Three or four players use the four-lane track.
static func track(lanes := 2) -> Track:
	if lanes > 2:
		return _four_lanes()
	var t := Track.new()
	var hi := TABLE_Y + 0.1
	t.line(Vector3(-19, FLOOR_Y, -13.4), Vector3(0, FLOOR_Y, -13.4))
	t.loop(Vector3(0, FLOOR_Y, -13.4), 2.3, 1.8)
	t.line(Vector3(0, FLOOR_Y, -11.6), Vector3(12, FLOOR_Y, -11.6))
	t.arc(12, -4.3, 7.3, -90, 90, FLOOR_Y, hi, 20)          # right, climbing
	t.line(Vector3(12, hi, 3.0), Vector3(-3, hi, 3.0))      # over the coffee table
	t.line(Vector3(-3, hi, 3.0), Vector3(-7, 3.5, 3.0))
	t.arc(-7, 8.0, 5.0, -90, -270, 3.5, 1.5, -24)           # left, dropping
	t.line(Vector3(-7, 1.5, 13.0), Vector3(3, RUG_Y, 13.0))
	t.line(Vector3(3, RUG_Y, 13.0), Vector3(11, RUG_Y, 13.0))
	t.arc(11, 8.0, 5.0, 90, 0, RUG_Y, RUG_Y, -6)            # left
	t.line(Vector3(16, RUG_Y, 8.0), Vector3(16, RUG_Y, -1.2))
	t.arc(12, -1.2, 4.0, 0, -90, RUG_Y, FLOOR_Y, -6)        # left, under the climb
	t.line(Vector3(12, FLOOR_Y, -5.2), Vector3(-19, FLOOR_Y, -5.2))
	t.arc(-19, -9.3, 4.1, 90, 270, FLOOR_Y, FLOOR_Y, 16)    # right, hairpin by the window
	t.finish()
	return t


## The same figure-eight, with room for a track twice as wide. The loop drifts further sideways so its exit clears its
## entrance, the straights keep off the edge of the rug, and it crosses the coffee table in front of the tea set and chess.
static func _four_lanes() -> Track:
	var t := Track.new()
	var hi := TABLE_Y + 0.1
	t.line(Vector3(-19, FLOOR_Y, -14.0), Vector3(0, FLOOR_Y, -14.0))
	t.loop(Vector3(0, FLOOR_Y, -14.0), 2.3, 2.8)
	t.line(Vector3(0, FLOOR_Y, -11.2), Vector3(12, FLOOR_Y, -11.2))
	t.arc(12, -4.4, 6.8, -90, 90, FLOOR_Y, hi, 20)          # right, climbing
	t.line(Vector3(12, hi, 2.4), Vector3(-3, hi, 2.4))      # over the coffee table
	t.line(Vector3(-3, hi, 2.4), Vector3(-7, 3.5, 2.4))
	t.arc(-7, 7.7, 5.3, -90, -270, 3.5, 1.5, -24)           # left, dropping
	t.line(Vector3(-7, 1.5, 13.0), Vector3(3, RUG_Y, 13.0))
	t.line(Vector3(3, RUG_Y, 13.0), Vector3(11, RUG_Y, 13.0))
	t.arc(11, 8.0, 5.0, 90, 0, RUG_Y, RUG_Y, -6)            # left
	t.line(Vector3(16, RUG_Y, 8.0), Vector3(16, RUG_Y, -1.8))
	t.arc(12, -1.8, 4.0, 0, -90, RUG_Y, RUG_Y, -6)          # left, under the climb and off the rug
	t.line(Vector3(12, RUG_Y, -5.8), Vector3(6, FLOOR_Y, -5.8))
	t.line(Vector3(6, FLOOR_Y, -5.8), Vector3(-19, FLOOR_Y, -5.8))
	t.arc(-19, -9.9, 4.1, 90, 270, FLOOR_Y, FLOOR_Y, 16)    # right, hairpin by the window
	t.finish(4, 20)
	return t


## Show the track for this many players, with its own supports, collision shapes and bounced light.
## `room` is an instance of living_room.scn.
static func use_track(room: Node3D, lanes: int) -> void:
	for part in room.get_children():
		if part.has_meta("lanes"):   # which track it belongs to, set by the build script
			part.visible = part.get_meta("lanes") == model(lanes)
			part.process_mode = Node.PROCESS_MODE_INHERIT if part.visible else Node.PROCESS_MODE_DISABLED   # also takes its shapes out of the physics
	var gi: LightmapGI = room.get_node("LightmapGI")
	var own := light_data(lanes)
	gi.light_data = load(own if ResourceLoader.exists(own) else light_data(2))   # until it has its own bake
	var shine: ReflectionProbe = room.get_node("RoomReflection")
	shine.max_distance = shine.max_distance   # setting anything makes it look at the room afresh


## Three players share the four-lane track, with one lane empty.
static func model(lanes: int) -> int:
	return 4 if lanes > 2 else lanes


static func light_data(lanes: int) -> String:
	return "res://environments/living_room%s.lmbake" % ("" if lanes == 2 else "_%d" % model(lanes))


## Height of whatever the track stands on.
static func ground(x: float, z: float) -> float:
	if TABLE.has_point(Vector2(x, z)):
		return TABLE_Y
	return 0.115 if RUG.has_point(Vector2(x, z)) else 0.0
