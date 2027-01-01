class_name ServerRoomLayout
extends RefCounted
## Where the track runs through the server room: up to the desk, behind the PC and out past the keyboard, down through both patch
## cabinets, along the row of racks, three quarters round a drum of cable, and over itself. The drum's bend goes the other way
## round, so left and right turns cancel out and all lanes are the same length. Changing one bend means changing another.
## blender/server_room.py builds the room round this, so it has the same numbers.

const LO := 0.1
const HI := 7.7            # on the desk...
const DESK := 7.6          # ...and its top
const OVER := 2.6          # over its own track
const LEAN := 20.0
const RACKS_X := -26.0     # the straight past the racks
const HINGE := Vector3(-28.35, 0, 5.1)   # of the rack door in the way. One rack nearer, and a car that lets go on the way down from the desk would roll into it
const SHOW_CAR := Vector3(-10, 0.005, -9)   # where the menu shows one car: in front of the patch cabinets
const SHOW_FROM := 0.0   # degrees: the side it's seen from
const WHOLE_ROOM_FROM := Vector3(6, 41, 62)
const WHOLE_ROOM_AT := Vector3(0, 0, 3)
const BLASTS := [Vector3(44, 0, 12), Vector3(-22, 0, -26), Vector3(-18, 0, 32)]   # off the first bend, behind the cabinets, and by the drum
const STILLS := {   # for tools/track_shots.gd, as in LivingRoomLayout
	"whole_room": [12.0, WHOLE_ROOM_FROM, WHOLE_ROOM_AT, 62.0],
	"menu": [12.0, Vector3(-2, 38, 62), Vector3(-10, 0, -2), 62.0],
	"start": [10.0, Vector3(20, 3.0, 26), Vector3(6, 0.4, 15), 60.0],
	"desk": [88.0, Vector3(24, 15, -6), Vector3(14, 8.5, -21), 62.0],
	"behind": [72.0, Vector3(40, 12, -32), Vector3(29, 9, -24), 62.0],
	"cabinets": [122.0, Vector3(2, 9, -6), Vector3(-10, 5, -18), 62.0],
	"racks": [152.0, Vector3(-12, 12, -10), Vector3(-28, 4, 4), 62.0],
	"drum": [186.0, Vector3(-16, 10, 40), Vector3(-33, 2, 24), 62.0],
	"chase_start": [6.0], "chase_climb": [50.0], "chase_behind": [70.0], "chase_out": [80.0], "chase_keys": [88.0], "chase_keys_2": [94.0], "chase_into": [105.0],
	"chase_cables": [112.0], "chase_cables_2": [117.0], "chase_racks": [136.0], "chase_door": [148.0], "chase_drum": [172.0], "chase_over": [206.0], "chase_last": [225.0],
}


## A slow drift from side to side, with the track right of centre so the menu can sit on the left.
static func menu_view(seconds: float) -> Transform3D:
	var sway := sin(seconds * 0.11)
	var eye := Vector3(2 + 9 * sway, 38 - 2 * absf(sway), 62)
	var view := Transform3D(Basis.IDENTITY, eye).looking_at(Vector3(-2 + 4 * sway, 0, -2))
	return view.translated_local(Vector3(-8, 0, 0))


static func track(lanes := 2) -> Track:
	var t := Track.new()
	var ends := [0]   # how many points there are after each straight and bend
	for part: Array in [[-34, 18, 29, 18], [29, 9, 9, 90, 0],     # across the front, with the start line
			[38, 9, 38, -22], [33, -22, 5, 0, -90],                # up to the desk
			[33, -27, 25.5, -27], [25.5, -23.5, 3.5, -90, -180],   # behind the PC
			[22, -23.5, 22, -22], [18, -22, 4, 0, 90],             # and out
			[18, -18, -18, -18], [-18, -10, 8, -90, -180],         # past the keyboard, and down through the cabinets
			[RACKS_X, -10, RACKS_X, 26], [-34, 26, 8, 0, 270]]:    # past the racks, and round the drum
		if part.size() == 4:
			t.line(Vector3(part[0], LO, part[1]), Vector3(part[2], LO, part[3]))
		else:
			t.arc(part[0], part[1], part[2], part[3], part[4], LO, LO, LEAN * signf(part[4] - part[3]))
		ends.append(t._p.size())
	# Heights, each from one place to the next. 0.7 is seven tenths along the first part
	var heights := [[0.0, OVER], [0.7, LO], [1.3, LO], [2.64, HI], [8.36, HI], [9.4, LO], [10.8, LO], [11.9, OVER], [12.0, OVER]]
	for i in heights.size() - 1:
		_lift(t, _at(ends, heights[i][0]), _at(ends, heights[i + 1][0]), heights[i][1], heights[i + 1][1])
	var begin := _at(ends, 0.64)   # the lap starts here
	t._p = t._p.slice(begin) + t._p.slice(0, begin)
	t._u = t._u.slice(begin) + t._u.slice(0, begin)
	t._b = t._b.slice(begin) + t._b.slice(0, begin)
	t.finish(lanes, 10 if lanes < 3 else 20)
	return t


static func _at(ends: Array, place: float) -> int:
	var part := mini(int(place), ends.size() - 2)
	return ceili(lerpf(ends[part], ends[part + 1], place - part) - 0.001)


## Height along part of the path, easing over 15% of it at each end.
static func _lift(t: Track, from: int, to: int, y0: float, y1: float) -> void:
	const E := 0.15
	for i in range(from, to):
		var f := float(i - from) / (to - from)
		var y := f * f / (2 * E) if f < E else (f - E / 2 if f < 1 - E else 1 - E - (1 - f) * (1 - f) / (2 * E))
		t._p[i].y = lerpf(y0, y1, y / (1 - E))


## Height of whatever the track stands on. Nothing can stand in the patch cabinets, or half on the desk's edge.
static func ground(x: float, z: float) -> float:
	if x > -17 and x < -3 and z < -13 or x > 3.5 and x < 42.5 and z > -13.1 and z < -11.6 or x > 3.4 and x < 5 and z < -12:
		return 100.0
	return DESK if x > 4.3 and x < 42 and z < -12.4 else 0.0
