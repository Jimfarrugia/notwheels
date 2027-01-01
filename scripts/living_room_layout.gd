class_name LivingRoomLayout
extends RefCounted
## Where the track runs through the living room. A figure-eight, so both lanes are the same length.

const TABLE := Rect2(-2, 0.1, 12, 6)    # coffee table top, x/z
const TABLE_Y := 3.9
const RUG := Rect2(-11, -4.5, 29, 20)
const FLOOR_Y := 0.1
const RUG_Y := 0.22
const SHOW_CAR := Vector3(10, 0.115, 9)   # on the sunny part of the rug, where the menu shows one car
const SHOW_FROM := -135.0   # degrees: the side it's seen from. Sunlight on the car, and something to look at behind it
const WHOLE_ROOM_FROM := Vector3(25, 17, 11)   # from here 98% of the track is in view, and none of it is under the writing
const WHOLE_ROOM_AT := Vector3(-1, -3, 3)
const BLASTS := [Vector3(-18, 0, 2), SHOW_CAR]   # on the bare floor and on the rug, where Low tries out explosions as it gets ready
const STILLS := {   # for tools/track_shots.gd: where the first car is, then the camera, what it looks at, and its angle. Without a camera, it chases the last car
	"whole_room": [30.0, WHOLE_ROOM_FROM, WHOLE_ROOM_AT, 62.0],
	"loop": [22.0, Vector3(-5.5, 1.6, -7.5), Vector3(0.3, 2.0, -12.8), 58.0],
	"loop_end_on": [31.0, Vector3(9.5, 2.4, -12.6), Vector3(0, 2.0, -12.7), 50.0],
	"climb": [52.0, Vector3(23.5, 4.5, -11.5), Vector3(16, 1.6, -3.0), 60.0],
	"table": [74.0, Vector3(-4.2, 5.4, 6.4), Vector3(4.5, 4.0, 2.4), 50.0],
	"left_bend": [92.0, Vector3(-15.5, 5.5, 14.5), Vector3(-9, 2.0, 8), 60.0],
	"hairpin": [184.0, Vector3(-14.5, 3.5, -4.0), Vector3(-21, 0.2, -10.0), 60.0],
	"chase_start": [3.0], "chase_loop": [21.0], "chase_climb": [52.0], "chase_table": [74.0], "chase_underpass": [133.0],
}


## A slow drift from side to side of the room, with the track right of centre so the menu can sit on the left.
static func menu_view(seconds: float) -> Transform3D:
	var sway := sin(seconds * 0.11)
	var eye := Vector3(24 - 2 * absf(sway), 15.5 - 2 * sway, 1 + 11 * sway)
	var view := Transform3D(Basis.IDENTITY, eye).looking_at(Vector3(-2, -1, 1 + 3 * sway))
	return view.translated_local(Vector3(-5, 0, 0))


## One track for each number of players. One and two lanes share a path, and so do three and four.
static func track(lanes := 2) -> Track:
	if lanes > 2:
		return _wide(lanes)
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


## The same figure-eight, with room for up to four lanes. The loop drifts further sideways so its exit clears its
## entrance, the straights keep off the edge of the rug, and it crosses the coffee table in front of the tea set and chess.
static func _wide(lanes: int) -> Track:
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
	t.finish(lanes, 20)
	return t


## Height of whatever the track stands on.
static func ground(x: float, z: float) -> float:
	if TABLE.has_point(Vector2(x, z)):
		return TABLE_Y
	return 0.115 if RUG.has_point(Vector2(x, z)) else 0.0
