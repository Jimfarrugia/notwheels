class_name ThemeParkLayout
extends RefCounted
## Where the track runs through the theme park, like a roller coaster: past the drop tower, over a gap, round a loop and over a second
## gap along the front, up to the top, two loops along the back, round and under itself, down a spiral round the merry-go-round, and
## under itself again. Jim approved this path from a sketch: see docs/theme_park.md before changing it.

const LO := 0.1
const TOP := 10.0                      # along the back...
const MID := 7.4                       # ...and where it comes back underneath, on its way to the spiral
const LEAN := 20.0                     # degrees, in the bends
const FRONT := Vector2(-40, 58)        # where the front straight would meet the sides, x from and to
const FRONT_Z := 28.0
const BACK_Z := -20.0
const START_Z := 9.0                   # the line, past the drop tower
const UP_TO := 1.3                     # how much higher the track is between the first gap and the loop
const MERRY := Vector2(15, -0.6)       # x/z of the merry-go-round's pole
const MERRY_R := 8.2                   # how far its roof reaches
const TOWER := Vector2(-20, 5.6)       # x/z of the drop tower, as in blender/theme_park.py
const SHOW_CAR := Vector3(8, 0.005, 18.5)   # on the tarmac, where the menu shows one car
const SHOW_FROM := -20.0   # degrees: the side it's seen from. The merry-go-round behind it
const WHOLE_ROOM_FROM := Vector3(4, 47, 82)
const WHOLE_ROOM_AT := Vector3(5, 2, -6)
const BLASTS := [Vector3(-46, 0, 20), Vector3(4, 0, 20)]   # where cars land: beyond the first bend, and inside the front straight. Low tries out explosions there as it gets ready
const STILLS := {   # for tools/track_shots.gd, as in LivingRoomLayout
	"whole_room": [22.0, WHOLE_ROOM_FROM, WHOLE_ROOM_AT, 62.0],
	"sketch": [22.0, Vector3(6, 47, 101), Vector3(5, 4, -8), 75.0],
	"gap_1": [91.0, Vector3(-9.5, 3.3, 34), Vector3(-6.5, 1.2, 26.5), 66.0],
	"gap_2": [136.0, Vector3(23, 3.0, 35), Vector3(28, 1.2, 28), 62.0],
	"torn": [89.5, Vector3(-7.3, 2.6, 31.2), Vector3(-6.6, 1.1, 27.3), 62.0],
	"tower": [20.0, Vector3(-32, 7, 24), Vector3(-19, 6, 5), 62.0],
	"merry": [520.0, Vector3(4, 7, 25), Vector3(15, 6, 0), 62.0],
	"games": [310.0, Vector3(-2, 9, -14), Vector3(0, 7, -46), 70.0],
	"start": [3.0], "at_gap_1": [84.0], "at_loop": [106.0], "at_gap_2": [131.0], "climb": [205.0], "back": [262.0], "under": [395.0], "spiral": [480.0],
}


## A slow drift from side to side of the park, with the track right of centre so the menu can sit on the left.
static func menu_view(seconds: float) -> Transform3D:
	var sway := sin(seconds * 0.11)
	var eye := Vector3(4 + 20 * sway, 27 - 5 * absf(sway), 62)
	var view := Transform3D(Basis.IDENTITY, eye).looking_at(Vector3(4 + 9 * sway, 5, -12))
	return view.translated_local(Vector3(-11, 0, 0))


static func track(lanes := 2) -> Track:
	var t := Track.new()
	var near: float = [1.8, 1.8, 2.8, 2.85][lanes - 1]   # how far sideways the front loop comes out of its way in...
	var far := 2.0 if lanes < 3 else 3.2     # ...and the back ones
	var slant := asin(near / (FRONT.y - FRONT.x))   # the front straight runs askew by so much, so that its loop ends in line with the next bend
	var way := atan2(21, 12)                 # of the straight out of the spiral
	var on := Vector2.from_angle(way)
	var last := Vector2(34, START_Z) + on * 7 * tan((PI - way) / 2)   # where it ends
	var side := last + Vector2(on.y, -on.x) * 7                       # the middle of the bend after it
	var begin := (side.x - 32) / 2
	_go(t, begin, START_Z, -32, START_Z)     # past the drop tower, with the start line
	_turn(t, -32, 17, 8, -90, -180)
	var bend := 90 - rad_to_deg(slant)
	var z := FRONT_Z - 8 * (tan(slant) + 1 / cos(slant))
	_go(t, -40, 17, -40, z)
	_turn(t, -32, z, 8, 180, bend)
	_front(t, near, slant, 2.3 if lanes < 4 else 2.4)
	z = FRONT_Z + 9 * (tan(slant) - 1 / cos(slant))
	_turn(t, 49, z, 9, bend, bend * 0.8)
	var a := t._p.size()
	_turn(t, 49, z, 9, bend * 0.8, 0)        # up to the top
	_go(t, 58, z, 58, lerpf(z, -11, 0.9))
	var b := t._p.size()
	_go(t, 58, lerpf(z, -11, 0.9), 58, -11, TOP)
	_turn(t, 49, -11, 9, 0, -90, TOP)
	_go(t, 49, BACK_Z, 27.25, BACK_Z, TOP)   # two loops along the back, one to either side
	t.loop(Vector3(27.25, TOP, BACK_Z), 2.6, far, 0, Vector3.LEFT)
	_go(t, 27.25, BACK_Z - far, 5.5, BACK_Z - far, TOP)
	t.loop(Vector3(5.5, TOP, BACK_Z - far), 2.6, -far, 0, Vector3.LEFT)
	_go(t, 5.5, BACK_Z, -29.3, BACK_Z, TOP)
	var c := t._p.size()
	_go(t, -29.3, BACK_Z, -38, BACK_Z)       # three quarters round, and back underneath
	_turn(t, -38, -28, 8, 90, 360)
	_go(t, -30, -28, -30, -27.1)
	var d := t._p.size()
	_go(t, -30, -27.1, -30, -19, MID)
	_turn(t, -23, -19, 7, 180, 90, MID)
	_go(t, -23, -12, 7.428, -12, MID)
	var e := t._p.size()
	_go(t, 7.428, -12, 15.035, -12)          # once round the merry-go-round and a bit more, going down
	_turn(t, 15.035, 0, 12, -90, 270 + rad_to_deg(way))
	var from := Vector2(22, -12) + on * 12 * tan(way / 2)
	var part := from.lerp(last, 0.2)
	_go(t, from.x, from.y, part.x, part.y)
	var f := t._p.size()
	_go(t, part.x, part.y, last.x, last.y)   # under itself, and round to the start
	_turn(t, side.x, side.y, 7, 90 + rad_to_deg(way), -90)
	var flat := lerpf(side.x, -32, 0.2)
	_go(t, side.x, START_Z, flat, START_Z)
	var g := t._p.size()
	_go(t, flat, START_Z, begin, START_Z)
	_lift(t, a, b, LO, TOP)
	_lift(t, c, d, TOP, MID)
	_lift(t, e, f, MID, 3.4)
	_lift(t, f, g, 3.4, LO)
	t.finish(lanes, 10 if lanes < 3 else 20)
	return t


## The stretch Jim asked for: a ramp, a gap, a loop, another ramp and another gap.
static func _front(t: Track, shift: float, slant: float, r: float) -> void:
	var ahead := Vector3(cos(slant), 0, -sin(slant))
	var right := ahead.cross(Vector3.UP)
	var long := (FRONT.y - FRONT.x) * cos(slant) - 8 * tan((PI / 2 + slant) / 2) - 9 * tan((PI / 2 - slant) / 2)
	var at := Vector3(FRONT.x, LO, FRONT_Z) + ahead * 8 * tan((PI / 2 + slant) / 2)
	var ramp := at + ahead * 20
	var up := ramp + ahead * 16.5 + Vector3.UP * UP_TO
	var into := ramp + ahead * 23 + Vector3.UP * UP_TO
	var out := ramp + ahead * 23 + right * shift
	t.line(at, ramp)
	t.jump(ramp, up, 5, 1.3, 3.5)      # it lands higher up, which ends the flight sooner, so the loop can be close
	t.line(up, into)
	t.loop(into, r, shift, UP_TO, ahead)
	t.line(out, out + ahead * 7.5)
	t.jump(out + ahead * 7.5, out + ahead * 28, 5, 1.2, 3.5)
	t.line(out + ahead * 28, out + ahead * (long - 43))


static func _go(t: Track, x0: float, z0: float, x1: float, z1: float, y := LO) -> void:
	t.line(Vector3(x0, y, z0), Vector3(x1, y, z1))


static func _turn(t: Track, x: float, z: float, r: float, a0: float, a1: float, y := LO) -> void:
	t.arc(x, z, r, a0, a1, y, y, LEAN * signf(a1 - a0))


## Takes the path from one height to another between two of its points, easing in and out over the first and last bit.
static func _lift(t: Track, from: int, to: int, y0: float, y1: float) -> void:
	const EASE := 0.15
	for i in range(from, to):
		var f := float(i - from) / (to - from)
		var y := f * f / (2 * EASE) if f < EASE else f - EASE / 2 if f < 1 - EASE else 1 - EASE - (1 - f) * (1 - f) / (2 * EASE)
		t._p[i].y = lerpf(y0, y1, y / (1 - EASE))


static func ground(_x: float, _z: float) -> float:
	return 0.0
