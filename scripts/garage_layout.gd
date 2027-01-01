class_name GarageLayout
extends RefCounted
## Where the track runs through the garage: past the open door, up round a stack of tyres, through the mess on the
## workbench, and down round an oil drum. The circle on the way up cancels out the spiral on the way down, so all lanes
## are the same length. Changing one means changing the other.

const LO := 0.1
const HI := 9.1                         # just above the bench
const BENCH := Rect2(-15, -26, 30, 8)   # x/z
const BENCH_Y := 9.0
const TYRES := Vector2(-22, -15.5)      # the middle of the climb, x/z
const DRUM := Vector2(22.5, -17.5)      # the middle of the spiral
const SHOW_CAR := Vector3(-2, 0.005, 9.5)   # in the sun, where the menu shows one car
const SHOW_FROM := 45.0   # degrees: the side it's seen from. Sunlight on the car, and something to look at behind it
const WHOLE_ROOM_FROM := Vector3(-31, 23, 25)   # from here 86% of the track is in view: the most there is. The rest is behind the tyres and the drum, and in the box
const WHOLE_ROOM_AT := Vector3(-13, 0, 3)
const BLASTS := [Vector3(-17, 0, -20), Vector3(-19, 0, 22)]   # between the tyres and the bench, where most cars come off, and by the door: where Low tries out explosions as it gets ready
const STILLS := {   # for tools/track_shots.gd, as in LivingRoomLayout
	"whole_room": [12.0, WHOLE_ROOM_FROM, WHOLE_ROOM_AT, 62.0],
	"door": [10.0, Vector3(8, 1.6, 14.5), Vector3(14, 0.6, 21), 60.0],
	"climb": [92.0, Vector3(-13.5, 10.5, -7), Vector3(-22.5, 5, -15.5), 60.0],
	"bench": [139.0, Vector3(-1, 13.5, -11.5), Vector3(-0.5, 10, -23), 70.0],
	"drum": [190.0, Vector3(12, 11.5, -7), Vector3(21.5, 5, -17), 60.0],
	"back_to_door": [255.0, Vector3(26, 2.2, -11), Vector3(29, 0.4, 0), 60.0],
	"chase_start": [6.0], "chase_climb": [70.0], "chase_tyres": [103.0], "chase_box": [133.0], "chase_mess": [139.5],
	"chase_saw": [146.0], "chase_drum": [175.0], "chase_door": [262.0],
}


## A slow drift from side to side of the room, with the track right of centre so the menu can sit on the left.
static func menu_view(seconds: float) -> Transform3D:
	var sway := sin(seconds * 0.11)
	var eye := Vector3(8 + 10 * sway, 20.5 - 1.5 * absf(sway), 25)
	var view := Transform3D(Basis.IDENTITY, eye).looking_at(Vector3(2 + 4 * sway, 0, -5))
	return view.translated_local(Vector3(-5, 0, 0))


static func track(lanes := 2) -> Track:
	var t := Track.new()
	t.line(Vector3(23, LO, 19), Vector3(-21, LO, 19))              # past the door, with the start line
	t.arc(-21, 12, 7, 90, 180, LO, LO, 14)                         # right
	t.line(Vector3(-28, LO, 12), Vector3(-28, 1.6, -15.5))         # along the left wall
	t.arc(TYRES.x, TYRES.y, 6, 180, 630, 1.6, HI, 20)              # right, one and a quarter turns up
	t.line(Vector3(-22, HI, -21.5), Vector3(-14, HI, -21.5))
	for i in 260:                                                  # weaving through the mess
		var f := i / 260.0
		t._add(Vector3(-14 + 26 * f, HI, -21.5 - 1.2 * (1 - cos(TAU * 2 * f)) / 2), Vector3.UP, 0.0)
	t.line(Vector3(12, HI, -21.5), Vector3(14, HI, -21.5))
	t.arc(14, -17.5, 4, -90, 0, HI, HI, 12)                        # right, off the end of the bench
	t.arc(DRUM.x, DRUM.y, 4.5, 180, -630, HI, LO, -20)             # left, two and a quarter turns down
	t.line(Vector3(22.5, LO, -13), Vector3(23, LO, -13))
	t.arc(23, -7, 6, -90, 0, LO, LO, 12)                           # right
	t.line(Vector3(29, LO, -7), Vector3(29, LO, 13))
	t.arc(23, 13, 6, 0, 90, LO, LO, 12)                            # right
	t.finish(lanes, 10 if lanes < 3 else 20)
	return t


## Height of whatever the track stands on.
static func ground(x: float, z: float) -> float:
	return BENCH_Y if BENCH.has_point(Vector2(x, z)) else 0.0
