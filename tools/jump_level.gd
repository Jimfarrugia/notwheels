extends RefCounted
## A track to try out jumps on, in a bare hall: a ramp, a gap, a loop, a ramp and a gap, as Jim wants in the Theme Park. It never shows
## in the game: only tools/drive_jumps.gd and tools/test_jumps.gd know it, and tools/ stays out of the app.

const Y := 0.1
const SHOW_CAR := Vector3(0, Y, 6)
const SHOW_FROM := -60.0
const WHOLE_ROOM_FROM := Vector3(0, 34, 44)
const WHOLE_ROOM_AT := Vector3(0, -4, 2)
const BLASTS := [Vector3(-20, 1, -6), Vector3(20, 1, -4)]


static func menu_view(seconds: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(-30 + 3 * sin(seconds * 0.11), 7, 12)).looking_at(Vector3(-22, 0, -8))


static func track(lanes := 2) -> Track:
	var t := Track.new()
	var shift := 1.8 if lanes < 3 else 2.8   # the loop comes out this far beside where it went in
	var near := -10.0
	var out := near + shift
	var back := out + 20
	t.line(Vector3(20, Y, back), Vector3(-42, Y, back))   # the finish is here, so that a car that rolls on after it stops before the first gap
	t.arc(-42, (back + near) / 2, (back - near) / 2, 90, 270, Y, Y, 12)
	t.line(Vector3(-42, Y, near), Vector3(-28, Y, near))
	t.jump(Vector3(-28, Y, near), Vector3(-6, Y, near), 6, 1.4, 4)
	t.line(Vector3(-6, Y, near), Vector3(2, Y, near))
	t.loop(Vector3(2, Y, near), 2.3, shift)
	t.line(Vector3(2, Y, out), Vector3(11, Y, out))
	t.jump(Vector3(11, Y, out), Vector3(33, Y, out), 6, 1.4, 4)
	t.line(Vector3(33, Y, out), Vector3(42, Y, out))
	t.arc(42, out + 10, 10, -90, 90, Y, Y, 12)
	t.line(Vector3(42, Y, back), Vector3(20, Y, back))
	t.finish(lanes)
	return t


static func ground(_x: float, _z: float) -> float:
	return 0.0
