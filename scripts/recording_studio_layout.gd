class_name RecordingStudioLayout
extends RefCounted
## Where the track runs through the recording studio: past a row of pedals, through a loop in front of a guitar stack, behind the
## drums, back in under the floor tom and behind the bass drum, and up round the kit to come down beside it, under the crash cymbal.
## Five bends turn left and five right, so all lanes are the same length. Changing one bend means changing another.
## blender/recording_studio.py builds the room round this, so it has the same numbers.

const LO := 0.1
const HI := 8.0            # where it passes the crash cymbal
const LEAN := 20.0         # degrees, in the bends
const FRONT := 20.0        # z of the straight with the start line, past the pedals
const LOOP := 2.6          # radius
const KIT_Z := -3.0        # z of the straight under the floor tom and behind the bass drum
const DOWN_X := 7.0        # and x of the one that comes down beside the kit
const SHOW_CAR := Vector3(-28, 0.005, 27)   # where the menu shows one car
const SHOW_FROM := 45.0    # degrees: the side it's seen from. Sunlight on the car, and something to look at behind it
const WHOLE_ROOM_FROM := Vector3(1.5, 34, 47)
const WHOLE_ROOM_AT := Vector3(0.5, 2, -2)
const BLASTS := [Vector3(-36, 0, 22), Vector3(33, 0, 14), Vector3(1, 0, -14)]   # off the first bend, off the climb, and off the last way down. Low tries out explosions there as it gets ready
const STILLS := {   # for tools/track_shots.gd, as in LivingRoomLayout
	"whole_room": [12.0, WHOLE_ROOM_FROM, WHOLE_ROOM_AT, 62.0],
	"sketch": [12.0, Vector3(2, 37, 54), Vector3(0.5, 3.6, -1), 73.0],
	"pedals": [6.0, Vector3(-9, 4.2, 23.5), Vector3(-17, 0.4, 17), 55.0],
	"loop": [84.0, Vector3(7, 7, -11), Vector3(-8, 5, -24), 62.0],
	"kit": [161.0, Vector3(25, 5.2, -8), Vector3(12.5, 2.6, -1.6), 64.0],
	"kit_front": [200.0, Vector3(17, 11, 22), Vector3(15, 5, 0), 58.0],
	"crash": [252.0, Vector3(-3.5, 15, 10.5), Vector3(9, 7, -1.5), 52.0],
	"left": [40.0, Vector3(-8, 11, 9), Vector3(-36, 8, -6), 66.0],
	"right": [216.0, Vector3(12, 15, 2), Vector3(39, 9, -9), 66.0],
	"front": [276.0, Vector3(4, 16, -22), Vector3(0, 9, 60), 66.0],
	"chase_start": [6.0], "chase_left": [36.0], "chase_back": [62.0], "chase_loop": [74.0], "chase_behind": [110.0], "chase_right": [137.0],
	"chase_under": [157.0], "chase_drum": [166.0], "chase_climb": [184.0], "chase_side": [208.0], "chase_top": [232.0], "chase_crash": [245.0], "chase_down": [262.0], "chase_last": [276.0],
}


## A slow drift from side to side, with the track right of centre so the menu can sit on the left.
static func menu_view(seconds: float) -> Transform3D:
	var sway := sin(seconds * 0.11)
	var eye := Vector3(2 + 12 * sway, 31 - 3 * absf(sway), 48)
	var view := Transform3D(Basis.IDENTITY, eye).looking_at(Vector3(-1 + 5 * sway, 1, -2))
	return view.translated_local(Vector3(-9, 0, 0))


static func track(lanes := 2) -> Track:
	var t := Track.new()
	_go(t, -11.1, FRONT, -23, FRONT)                   # past the pedals, with the start line
	_turn(t, -23, 13, 7, 90, 180)
	# The loop drifts to the right so its way out clears its way in, and the straight heads that much to the left
	var drift := 2.0 if lanes < 3 else 2.8
	var off := asin(drift / 64)
	var ahead := Vector3(cos(off), 0, -sin(off))
	var from := 7 * tan((PI / 2 - off) / 2)            # how far before the corners at x -30 and 34 the bends begin
	var to := 7 * tan((PI / 2 + off) / 2)
	_go(t, -30, 13, -30, -20 + from)
	_turn(t, -23, -20 + from, 7, 180, 270 - rad_to_deg(off))
	var a := Vector3(-30, LO, -20) + ahead * from
	var long := (Vector3(34, LO, -20) - ahead * to - a).dot(ahead)
	var b := a + ahead * long * 0.3
	t.line(a, b)
	var side := Vector3(-ahead.z, 0, ahead.x)
	var n := roundi(TAU * LOOP / Track.STEP)
	for i in n:
		var turned := TAU * i / n
		t._add(b + ahead * sin(turned) * LOOP + Vector3.UP * (1 - cos(turned)) * LOOP + side * smoothstep(0, 1, float(i) / n) * drift, Vector3.UP * cos(turned) - ahead * sin(turned), 0.0)
	b += side * drift
	t.line(b, b + ahead * long * 0.7)
	_turn(t, 27, -20 + to, 7, -90 - rad_to_deg(off), 0)
	_go(t, 34, -20 + to, 34, -8)
	_turn(t, 29, -8, 5, 0, 90)
	_go(t, 29, KIT_Z, 9, KIT_Z)                        # in under the floor tom, behind the bass drum
	var climb := t._p.size() + 48
	_turn(t, 9, 2, 5, -90, -180)                       # left, and up round the kit
	_go(t, 4, 2, 4, 4)
	_turn(t, 9, 4, 5, 180, 90)
	_go(t, 9, 9, 21, 9)
	_turn(t, 21, 3, 6, 90, 0)
	_go(t, 27, 3, 27, -7.5)
	_turn(t, 21, -7.5, 6, 0, -90)
	var top := t._p.size()
	_go(t, 21, -13.5, 13, -13.5)
	_turn(t, 13, -7.5, 6, -90, -180)
	_go(t, DOWN_X, -7.5, DOWN_X, 4)                    # past the crash cymbal
	var down := t._p.size()
	_go(t, DOWN_X, 4, DOWN_X, 13)                      # and down to the start
	_turn(t, 0, 13, 7, 0, 90)
	_go(t, 0, FRONT, -11.1, FRONT)
	_lift(t, climb, top, LO, HI)
	_lift(t, top, down, HI, HI)
	_lift(t, down, t._p.size() - 19, HI, LO)
	t.finish(lanes, 10 if lanes < 3 else 20)
	return t


static func _go(t: Track, x0: float, z0: float, x1: float, z1: float) -> void:
	t.line(Vector3(x0, LO, z0), Vector3(x1, LO, z1))


static func _turn(t: Track, x: float, z: float, r: float, a0: float, a1: float) -> void:
	t.arc(x, z, r, a0, a1, LO, LO, LEAN * signf(a1 - a0))


## Takes the path from one height to another between two of its points, easing in and out over the first and last bit.
static func _lift(t: Track, from: int, to: int, y0: float, y1: float) -> void:
	const EASE := 0.15
	for i in range(from, to):
		var f := float(i - from) / (to - from)
		var y := f * f / (2 * EASE) if f < EASE else f - EASE / 2 if f < 1 - EASE else 1 - EASE - (1 - f) * (1 - f) / (2 * EASE)
		t._p[i].y = lerpf(y0, y1, y / (1 - EASE))


## Height of whatever the track stands on.
static func ground(_x: float, _z: float) -> float:
	return 0.0
