class_name BaggageClaimLayout
extends RefCounted
## Where the track runs through the baggage claim: up over a row of bags, through the flaps and along the belt behind the wall,
## out on the carousel and round it, back in and over its own track, and down the chute for odd-sized bags.
## It crosses itself once, so left and right turns cancel out and all lanes are the same length. Changing one bend means
## changing another. blender/baggage_claim.py builds the hall round this, so it has the same numbers.

const LO := 0.1
const BELT := 4.7          # the track on the belts...
const BELT_TOP := 4.2      # ...and what it stands on there
const TOP := 8.5           # over its own track
const FRONT := 34.0        # z of the straight with the start line
const LEAN := 20.0
const WALL_Z := -16.0      # the steel wall
const CAROUSEL := Vector2(24, -4)   # the middle of its round end, x/z. Its belt is 5 to 13.7 from there, and the track keeps to the outer half
const BELT_IN := 5.0
const BELT_OUT := 13.7
const CLIMB_X := -40.0     # the straight over the row of bags
const CHUTE_X := -12.0     # and the one down the chute
const GRAB_Z := -8.0       # where a bag is pulled off, across the straight at CAROUSEL.x + 12
const SHOW_CAR := Vector3(-2, 0.005, 27)   # where the menu shows one car
const SHOW_FROM := 45.0   # degrees: the side it's seen from. Sunlight on the car, and something to look at behind it
const WHOLE_ROOM_FROM := Vector3(0, 38, 66)
const WHOLE_ROOM_AT := Vector3(1, 0, 3)
const BLASTS := [Vector3(-30, 0, 40), Vector3(44, 0, 6), Vector3(-20, 0, -33), Vector3(0, 0, 10)]   # off the first bend, off the carousel, behind the wall, and in the hall
const STILLS := {   # for tools/track_shots.gd, as in LivingRoomLayout
	"whole_room": [12.0, WHOLE_ROOM_FROM, WHOLE_ROOM_AT, 62.0],
	"menu": [12.0, Vector3(-6, 38, 68), Vector3(-10, 0, 2), 62.0],
	"start": [10.0, Vector3(26, 2.6, 41), Vector3(10, 0.6, 32), 60.0],
	"bags": [97.0, Vector3(-27, 9, 16), Vector3(-41, 2.5, -2), 62.0],
	"behind": [150.0, Vector3(-35, 10.5, -19), Vector3(-4, 3.5, -32), 62.0],
	"carousel": [203.0, Vector3(20, 15, 22), Vector3(25, 4, -5), 62.0],
	"grab": [224.0, Vector3(27, 11, 9), Vector3(38, 5.5, -9), 58.0],
	"over": [290.0, Vector3(-30, 15, -40), Vector3(-6, 6, -30), 62.0],
	"chute": [332.0, Vector3(-1, 10, 17), Vector3(-13, 3, -8), 60.0],
	"chase_start": [6.0], "chase_bags": [95.0], "chase_flaps": [108.0], "chase_behind": [146.0], "chase_out": [173.0], "chase_carousel": [200.0],
	"chase_grab": [222.0], "chase_back_in": [239.0], "chase_over": [284.0], "chase_chute": [318.0], "chase_down": [334.0], "chase_last": [385.0],
}


## A slow drift from side to side, with the track right of centre so the menu can sit on the left.
static func menu_view(seconds: float) -> Transform3D:
	var sway := sin(seconds * 0.11)
	var eye := Vector3(2 + 10 * sway, 38 - 2 * absf(sway), 68)
	var view := Transform3D(Basis.IDENTITY, eye).looking_at(Vector3(-2 + 4 * sway, 0, 2))
	return view.translated_local(Vector3(-8, 0, 0))


static func track(lanes := 2) -> Track:
	var t := Track.new()
	_go(t, 28, FRONT, -30, FRONT)                      # across the front, with the start line
	_turn(t, -30, 24, 10, 90, 180)
	var climb := t._p.size()
	_go(t, CLIMB_X, 24, CLIMB_X, -20)                  # up over the bags, through the first flaps
	var belt := t._p.size()
	_turn(t, -32, -20, 8, 180, 270)
	_go(t, -32, -28, 4, -28)                           # along the belt behind the wall
	_turn(t, 4, -20, 8, 270, 360)
	_go(t, 12, -20, 12, -4)                            # out through the next
	_turn(t, CAROUSEL.x, CAROUSEL.y, 12, 180, 0, 12)   # left, round the carousel
	_go(t, 36, -4, 36, -16)
	var over := t._p.size()
	_go(t, 36, -16, 36, -28)                           # and in again
	_turn(t, 28, -28, 8, 0, -90)
	_go(t, 28, -36, -4, -36)
	var top := t._p.size()
	_turn(t, -4, -28, 8, -90, -180)                    # left, over its own track
	_go(t, CHUTE_X, -28, CHUTE_X, -22)
	var chute := t._p.size()
	_go(t, CHUTE_X, -22, CHUTE_X, 11)                  # down the chute
	var down := t._p.size()
	_go(t, CHUTE_X, 11, CHUTE_X, 12)
	_turn(t, -4, 12, 8, 180, 90)
	_go(t, -4, 20, 28, 20)
	_turn(t, 28, 27, 7, -90, 90)
	_lift(t, climb, belt, LO, BELT)
	_lift(t, belt, over, BELT, BELT)
	_lift(t, over, top, BELT, TOP)
	_lift(t, top, chute, TOP, TOP)
	_lift(t, chute, down, TOP, LO)
	t.finish(lanes, 10 if lanes < 3 else 20)
	return t


static func _go(t: Track, x0: float, z0: float, x1: float, z1: float) -> void:
	t.line(Vector3(x0, LO, z0), Vector3(x1, LO, z1))


static func _turn(t: Track, x: float, z: float, r: float, a0: float, a1: float, lean := LEAN) -> void:
	t.arc(x, z, r, a0, a1, LO, LO, lean * signf(a1 - a0))


## Height along part of the path, easing over 15% of it at each end.
static func _lift(t: Track, from: int, to: int, y0: float, y1: float) -> void:
	const E := 0.15
	for i in range(from, to):
		var f := float(i - from) / (to - from)
		var y := f * f / (2 * E) if f < E else (f - E / 2 if f < 1 - E else 1 - E - (1 - f) * (1 - f) / (2 * E))
		t._p[i].y = lerpf(y0, y1, y / (1 - E))


## Height of whatever the track stands on. Nothing can stand where bags or the chute carry it.
static func ground(x: float, z: float) -> float:
	if absf(x - CLIMB_X) < 3 and z < 16 and z > -17 or absf(x - CHUTE_X) < 3 and z > -26 and z < 11 or z < -33.5 and x < 30:
		return 100.0
	var out := Vector2(x, z).distance_to(CAROUSEL) if z > CAROUSEL.y else absf(x - CAROUSEL.x)
	if z > -34 and out > BELT_IN and out < BELT_OUT or z > -31.5 and z < -24.5 and x > -35 and x < 11:
		return BELT_TOP
	return 0.0
