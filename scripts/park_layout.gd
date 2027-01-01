class_name ParkLayout
extends RefCounted
## Where the track runs through the park's play area: past the swings, round and up the rope pyramid, snaking along under the
## monkey bars, down the spiral slide, through a concrete pipe and round the roundabout. Its turns cancel out, so all lanes are
## the same length. Changing one bend means changing another.

const LO := 0.1
const HI := 13.0                       # under the monkey bars
const LEAN := 20.0                     # degrees, in the bends
const START_Z := 26.0                  # the line along the front, past the swings
const SWING := Vector3(-8, 24, 20)     # what the swing in the way hangs from
const PAST := 5.4                      # how high the middle of the track is there
const PYRAMID := Vector2(-32, 11)      # x/z of its pole
const BARS_Z := -24.0
const BARS := Vector2(-31, 17)         # x from and to
const BARS_Y := 15.4
const SLIDE := Vector2(18, -31)        # x/z of its pole
const SLIDE_R := 7.0
const PIPE := Vector3(11, -15, -4)     # x, and z from and to
const SHOW_CAR := Vector3(24.8, 0.035, 15)   # on the matting by the roundabout, where the menu shows one car
const SHOW_FROM := 135.0   # degrees: the side it's seen from. Sunlight on the car, and something to look at behind it
const WHOLE_ROOM_FROM := Vector3(0, 39, 66)   # from here 74% of the track is in view
const WHOLE_ROOM_AT := Vector3(-1, 2, -3)
const BLASTS := [Vector3(-32, 0, 29), Vector3(6, 0, -30)]   # where cars land that never let go: beyond the first bend, and by the slide. Low tries out explosions there as it gets ready
const STILLS := {   # for tools/track_shots.gd, as in LivingRoomLayout
	"whole_room": [12.0, WHOLE_ROOM_FROM, WHOLE_ROOM_AT, 62.0],
	"sketch": [12.0, Vector3(0, 39, 66), Vector3(-1, 2, -3), 75.0],
	"swing": [36.0, Vector3(9, 9.5, 35), Vector3(-8, 5.5, 23), 60.0],
	"pyramid": [110.0, Vector3(-52, 9, 30), Vector3(-32, 7, 9), 66.0],
	"bars": [210.0, Vector3(-30, 14.6, -19.5), Vector3(-6, 12.6, -25), 66.0],
	"slide": [292.0, Vector3(2, 12, -14), Vector3(18, 6, -31), 62.0],
	"pipe": [340.0, Vector3(15, 4, 6), Vector3(11, 1.5, -8), 62.0],
	"roundabout": [380.0, Vector3(24, 7, 27), Vector3(35, 1.5, 15), 62.0],
}


## A slow drift from side to side of the play area, with the track right of centre so the menu can sit on the left.
static func menu_view(seconds: float) -> Transform3D:
	var sway := sin(seconds * 0.11)
	var eye := Vector3(2 + 18 * sway, 25 - 5 * absf(sway), 52)
	var view := Transform3D(Basis.IDENTITY, eye).looking_at(Vector3(-2 + 8 * sway, 3, -8))
	return view.translated_local(Vector3(-9, 0, 0))


static func track(lanes := 2) -> Track:
	var t := Track.new()
	_go(t, 34, START_Z, 24, START_Z)                   # along the front, with the start line
	var a := t._p.size()
	_go(t, 24, START_Z, 6, START_Z)
	var b := t._p.size()
	_go(t, 6, START_Z, -14, START_Z)                   # past the swings
	var c := t._p.size()
	_go(t, -14, START_Z, -32, START_Z)
	var d := t._p.size()
	const WIDE := 15.0                                 # right, one and a quarter times round the rope pyramid, drawing in like a cone
	const NARROW := 8.0
	var n := roundi(deg_to_rad(450) * (WIDE + NARROW) / 2 / Track.STEP)
	for i in n:
		var f := float(i) / n
		var at := PYRAMID + Vector2.from_angle(PI / 2 + deg_to_rad(450) * f) * lerpf(WIDE, NARROW, f)
		t._add(Vector3(at.x, LO, at.y), Vector3.UP, deg_to_rad(LEAN))
	var e := t._p.size()
	_go(t, -40, 11, -40, -16)
	_turn(t, -32, -16, 8, 180, 270)
	n = roundi((SLIDE.x + 32) / Track.STEP)
	for i in n:                                        # snaking under the monkey bars
		var x := lerpf(-32, SLIDE.x, float(i) / n)
		var w := clampf((x + 30) / 46, 0, 1)
		var fade := smoothstep(0, 0.2, w) * smoothstep(0, 0.2, 1 - w)
		t._add(Vector3(x, LO, BARS_Z + sin(w * TAU * 2) * 2 * fade), Vector3.UP, 0.0)
	var g := t._p.size()
	_turn(t, SLIDE.x, SLIDE.y, SLIDE_R, 90, -540, 25)  # left, one and three quarter times down the spiral slide
	var h := t._p.size()
	_go(t, 11, SLIDE.y, 11, 0)                         # through the pipe
	_turn(t, 19, 0, 8, 180, 90)
	_go(t, 19, 8, 34, 8)
	_turn(t, 34, 17, 9, -90, 90)                       # round the roundabout
	# The swing's seat comes round in a curve, so past it the track leans the same way, as it does in the bend after that.
	# finish() would lean a wide track less, and lift it
	var lean := Vector3.UP.rotated(Vector3.LEFT, atan((START_Z - SWING.z) / (SWING.y - PAST)))
	for i in range(b, c):
		t._u[i] = lean
	_lift(t, a, b, LO, PAST)
	_lift(t, b, c, PAST, PAST)
	_lift(t, c, d, PAST, 1.0)
	_lift(t, d, e, 1.0, HI)
	_lift(t, e, g, HI, HI)
	_lift(t, g, h, HI, 1.5)
	_lift(t, h, h + 200, 1.5, LO)
	t.finish(lanes, 10 if lanes < 3 else 20)
	return t


static func _go(t: Track, x0: float, z0: float, x1: float, z1: float) -> void:
	t.line(Vector3(x0, LO, z0), Vector3(x1, LO, z1))


static func _turn(t: Track, x: float, z: float, r: float, a0: float, a1: float, lean := LEAN) -> void:
	t.arc(x, z, r, a0, a1, LO, LO, lean * signf(a1 - a0))


## Takes the path from one height to another between two of its points, easing in and out over the first and last bit.
static func _lift(t: Track, from: int, to: int, y0: float, y1: float) -> void:
	const EASE := 0.15
	for i in range(from, to):
		var f := float(i - from) / (to - from)
		var y := f * f / (2 * EASE) if f < EASE else f - EASE / 2 if f < 1 - EASE else 1 - EASE - (1 - f) * (1 - f) / (2 * EASE)
		t._p[i].y = lerpf(y0, y1, y / (1 - EASE))


## Height of whatever the track stands on. Nothing stands under the monkey bars and the slide, which carry it themselves, or in
## the net of the rope pyramid: tools/build_park.gd ties it to those.
static func ground(x: float, z: float) -> float:
	var at := Vector2(x, z)
	if x > BARS.x - 1 and x < SLIDE.x and absf(z - BARS_Z) < 3.5 or at.distance_to(SLIDE) < SLIDE_R + 1.5 or at.distance_to(PYRAMID) < 11:
		return 100.0
	return 0.0
