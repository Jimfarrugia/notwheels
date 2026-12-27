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


static func track() -> Track:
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


## Height of whatever the track stands on.
static func ground(x: float, z: float) -> float:
	if TABLE.has_point(Vector2(x, z)):
		return TABLE_Y
	return 0.115 if RUG.has_point(Vector2(x, z)) else 0.0
