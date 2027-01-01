class_name UluruLayout
extends RefCounted
## Where the track runs at Uluru: hard S-bends along the top of the rock, down over a red sand dune, through a loop, in sweeping
## bends to the ground, round a desert oak and over itself, and back up the left end. Its turns cancel out, so all lanes are
## the same length. Changing one bend means changing another.

const LO := 0.1
const TOP := 16.0                      # along the top of the rock. Its stone is just under that: tools/build_uluru.gd
const LEAN := 20.0                     # degrees, in the bends
const LOOP_R := 2.3                    # with 2.6, the Easy and Normal robots fell out of it
const OAK := Vector2(-42, 30)          # x/z of the desert oak that the track goes round
const SHOW_CAR := Vector3(14, 0.03, 42)   # out on the sand, where the menu shows one car
const SHOW_FROM := 20.0                # degrees: the side it's seen from, with the rock behind it
const WHOLE_ROOM_FROM := Vector3(-7, 52, 90)   # from here 96% of the track is in view
const WHOLE_ROOM_AT := Vector3(-3, 2, 5)
const BLASTS := [Vector3(-44, 0, -6), Vector3(64, 0, 24), Vector3(4, 0, 34)]   # where cars land: left of the climb, beyond the dune, and in front. Low tries out explosions there as it gets ready
const STILLS := {   # for tools/track_shots.gd, as in LivingRoomLayout
	"whole_room": [12.0, WHOLE_ROOM_FROM, WHOLE_ROOM_AT, 62.0],
	"rock": [40.0, Vector3(-30, 5, 62), Vector3(4, 8, -10), 62.0],
	"bends": [40.0, Vector3(-24, 29, 7), Vector3(9, 14, -14), 62.0],
	"dune": [125.0, Vector3(74, 20, 30), Vector3(46, 9, 4), 62.0],
	"oak": [228.0, Vector3(-18, 6.2, 36), Vector3(-36, 2, 24), 62.0],
	"start": [10.0], "on_top": [45.0], "off_the_top": [88.0], "to_loop": [121.0], "sweeping": [160.0], "straight": [196.0], "round_oak": [225.0], "climb": [262.0],
}


## A slow drift from side to side in front of the rock, with the track right of centre so the menu can sit on the left.
static func menu_view(seconds: float) -> Transform3D:
	var sway := sin(seconds * 0.09)
	var eye := Vector3(4 + 22 * sway, 21 - 5 * absf(sway), 66)
	var view := Transform3D(Basis.IDENTITY, eye).looking_at(Vector3(2 + 8 * sway, 6, -6))
	return view.translated_local(Vector3(-12, 0, 0))


static func track(lanes := 2) -> Track:
	var t := Track.new()
	_go(t, -24.377, -8, -19.992, -8)                   # along the top, with the start line
	var a := t._p.size()
	_go(t, -19.992, -8, -12.482, -8)
	_turn(t, -12.482, -12.5, 4.5, 90, 32.242)          # seven hard bends, from side to side
	_go(t, -8.676, -10.099, -5.606, -14.966)
	for k in 5:
		var x := -1.8 + 8.2 * k
		var side := 1 if k % 2 == 0 else -1
		_turn(t, x, -14.5 + 1.935 * side, 4.5, -147.758 * side, -32.242 * side)
		if k < 4:
			_go(t, x + 3.806, -14.5 - 0.466 * side, x + 4.394, -14.5 + 0.466 * side)
	_go(t, 34.806, -14.966, 37.876, -10.099)
	_turn(t, 41.682, -12.5, 4.5, 147.758, 90)
	_go(t, 41.682, -8, 41.946, -8)
	var b := t._p.size()
	_go(t, 41.946, -8, 43, -8)
	_turn(t, 43, 1, 9, -90, 0)                         # down over the dune
	var wide := lanes > 2                              # a wider track's loop has to drift further, so what's round it differs a little
	var z := 3.201 if wide else 3.437
	var skew := 94.867 if wide else 93.475             # how far it turns to face the loop
	_go(t, 52, 1, 52, z)
	_turn(t, 43, z, 9, 0, 0.9 * skew)
	var c := t._p.size()
	_turn(t, 43, z, 9, 0.9 * skew, skew)
	var from := Vector2(42.236, 12.169) if wide else Vector2(42.455, 12.420)
	var ahead := Vector2.from_angle(deg_to_rad(90 + skew))
	var long := 17.038 if wide else 17.524
	var aside := -2.8 if wide else -2.0
	var foot := from + ahead * 0.3 * long
	_go(t, from.x, from.y, foot.x, foot.y)
	var e := t._p.size()
	_loop(t, foot, ahead, aside)
	var g := t._p.size()
	foot += ahead.orthogonal() * -aside
	var on := foot + ahead * 0.5 * long
	_go(t, foot.x, foot.y, on.x, on.y)
	var h := t._p.size()
	_go(t, on.x, on.y, on.x + ahead.x * 0.2 * long, on.y + ahead.y * 0.2 * long)
	if wide:
		_turn(t, 23.919, 26.466, 13, -85.133, -135)    # sweeping down to the ground
		_go(t, 14.726, 17.274, 13.391, 18.609)
	else:
		_turn(t, 24.054, 26.331, 13, -86.525, -135)
		_go(t, 14.862, 17.138, 13.391, 18.609)
	_turn(t, 7.027, 12.245, 9, 45, 125.538)
	_go(t, 1.796, 19.569, -0.384, 18.012)
	_turn(t, -6.196, 26.149, 10, -54.462, -123.69)
	_go(t, -11.743, 17.829, -14.977, 19.985)
	_turn(t, -21.633, 10, 12, 56.31, 90)
	_go(t, -21.633, 22, -33.853, 22)
	var k := t._p.size()
	_go(t, -33.853, 22, -42, 22)
	var m := t._p.size()
	_turn(t, OAK.x, OAK.y, 8, -90, -360)               # round the oak, and over itself
	_go(t, -34, 30, -34, 0)
	_turn(t, -26, 0, 8, -180, -90)
	var o := t._p.size()
	_go(t, -26, -8, -24.377, -8)
	const EDGE := 15.2                                 # where the climb ends, and eases on to the top
	_lift(t, m, o, LO, EDGE)
	_lift(t, o, t._p.size() + a, EDGE, TOP)            # across the start of the list
	_lift(t, a, b, TOP, TOP)
	_lift(t, b, c, TOP, 9)
	_lift(t, c, e, 9, 9)
	for i in range(e, g):
		t._p[i].y += 9
	_lift(t, g, h, 9, 9)
	_lift(t, h, k, 9, LO)
	_lift(t, k, m, LO, LO)
	t.finish(lanes, 10 if lanes < 3 else 20)
	return t


static func _go(t: Track, x0: float, z0: float, x1: float, z1: float) -> void:
	t.line(Vector3(x0, LO, z0), Vector3(x1, LO, z1))


static func _turn(t: Track, x: float, z: float, r: float, a0: float, a1: float) -> void:
	t.arc(x, z, r, a0, a1, LO, LO, LEAN * signf(a1 - a0))


## Track.loop(), but for a car travelling any way.
static func _loop(t: Track, foot: Vector2, ahead: Vector2, aside: float) -> void:
	var n := roundi(TAU * LOOP_R / Track.STEP)
	for i in n:
		var a := TAU * i / n
		var p := foot + ahead * sin(a) * LOOP_R - ahead.orthogonal() * smoothstep(0, 1, float(i) / n) * aside
		t._add(Vector3(p.x, (1 - cos(a)) * LOOP_R, p.y), Vector3(-sin(a) * ahead.x, cos(a), -sin(a) * ahead.y), 0.0)


## Takes the path from one height to another between two of its points, easing in and out over the first and last bit.
static func _lift(t: Track, from: int, to: int, y0: float, y1: float) -> void:
	const EASE := 0.15
	for i in range(from, to):
		var f := float(i - from) / (to - from)
		var y := f * f / (2 * EASE) if f < EASE else f - EASE / 2 if f < 1 - EASE else 1 - EASE - (1 - f) * (1 - f) / (2 * EASE)
		t._p[i % t._p.size()].y = lerpf(y0, y1, y / (1 - EASE))
