class_name LaundryLayout
extends RefCounted
## Where the track runs through the laundry: round a basket of washing, over its own start straight, in at the washer's
## door, twice round the barrel, out through the back, along behind the machines and round the sink.
## It crosses itself once, so left and right turns cancel out and all lanes are the same length. Changing one bend means
## changing another. The way through the washer is finely balanced: a car needs speed for the loops, but has to turn at
## the door first, and four lanes only just fit. Run tools/test_tracks.gd, test_driving.gd and test_bot.gd after any change.

const LO := 0.1
const HI := 4.8                              # over the start straight
const FRONT := 3.8                           # the start straight, z
const SIDE := 17.5                           # beside the sink, x
const CORNER := 5.6                          # how wide the bends round the sink are
const WASHER := Vector3(-1.5, 4.1, 0)        # the middle of its door, and of the barrel behind it
const DRUM := 3.32                           # its inside, and the door's
const BASKET := Vector2(-14.93, 8.8)         # the middle of the first bend, x/z
const LOOP := 2.5                            # radius of the loops...
const LOOP_FOOT := 1.7                       # ...the height of their lowest point...
const LOOP_FROM := -1.1                      # ...where the first begins, z...
const DEEPER := 3.2                          # ...and how much further in each one ends
const ASIDE := 0.85                          # they begin this far past the lowest point, and end as far before it
const SHOW_CAR := Vector3(4, 0.005, 6.85)    # in the sun, where the menu shows one car
const SHOW_FROM := -135.0   # degrees: the side it's seen from. Sunlight on the car, and something to look at behind it
const WHOLE_ROOM_FROM := Vector3(-4, 19.5, 18)   # from here 62% of the track is in view: the most there is. The rest is in and behind the machines
const WHOLE_ROOM_AT := Vector3(-6, 1, -1)
const BLASTS := [Vector3(6, 0, 7.5), Vector3(-21, 0, 11), Vector3(18.5, 0, -7), Vector3(-1.5, 0.9, -4)]   # where most cars land: in front, by the windows, beside the sink, and in the barrel. Low tries out explosions there as it gets ready
const STILLS := {   # for tools/track_shots.gd, as in LivingRoomLayout
	"whole_room": [10.0, WHOLE_ROOM_FROM, WHOLE_ROOM_AT, 62.0],
	"room": [10.0, Vector3(12, 21, 17), Vector3(-3, 1.5, -2.5), 62.0],
	"basket": [36.0, Vector3(-6, 9.5, 16.5), Vector3(-14.5, 3, 8.5), 60.0],
	"door": [59.0, Vector3(-6.5, 6.6, 8.5), Vector3(-1.0, 3.6, -1.5), 58.0],
	"barrel": [80.0, Vector3(-1.9, 4.5, 1.6), Vector3(-1.4, 3.7, -5), 75.0],
	"behind": [104.0, Vector3(15.5, 5.0, -11.5), Vector3(2, 1.4, -10.4), 62.0],
	"out_of_the_back": [97.0, Vector3(-5.8, 6.5, -13.0), Vector3(0.5, 3.0, -7.5), 65.0],
	"sink": [120.0, Vector3(19.5, 5.5, 7), Vector3(14, 1.5, -4), 62.0],
	"chase_start": [6.0], "chase_basket": [34.0], "chase_door": [57.0], "chase_into": [62.0], "chase_barrel": [72.0], "chase_second": [86.0],
	"chase_out": [97.0], "chase_behind": [104.0], "chase_sink": [119.0],
}


## A slow drift from side to side of the room, with the track right of centre so the menu can sit on the left.
static func menu_view(seconds: float) -> Transform3D:
	var sway := sin(seconds * 0.11)
	var eye := Vector3(1 + 6 * sway, 19.5 - absf(sway), 16.3 - 1.6 * sway)   # inside the front wall all the way
	var view := Transform3D(Basis.IDENTITY, eye).looking_at(Vector3(-3 + 2 * sway, 0, 0))
	return view.translated_local(Vector3(-5, 0, 0))


static func track(lanes := 2) -> Track:
	var t := Track.new()
	var drift := rad_to_deg(atan(DEEPER / (TAU * LOOP)))           # the loops slant this much, and the bends before and after begin and end on that slant
	var rise := asin(ASIDE / LOOP)
	var foot := LOOP_FOOT + LOOP * (1 - cos(rise))
	var end := LOOP_FROM - 2 * DEEPER
	var into := Vector2(WASHER.x + ASIDE, LOOP_FROM) - 5.3 * _way(-90 - drift)    # the middles of the bends into the loops, out of them, and behind the machines
	var out := Vector2(WASHER.x - ASIDE, end) - 11.5 * _way(90 - drift)
	var left := out + 11.5 * _way(62)
	var behind := left + 3.7 * _way(-28) - 10 * _way(-118)
	var door := into + 5.3 * _way(-147)
	var back := behind.y - 10

	t.line(Vector3(SIDE - CORNER, LO, FRONT), Vector3(BASKET.x, LO, FRONT))                 # along the front, with the start line
	t.arc(BASKET.x, BASKET.y, 5, -90, -327, LO, HI, -24)                                    # left round the basket, climbing
	t.line(_at(BASKET + 5 * _way(-327), HI), _at(door, foot + 2.4))                         # over the front straight
	var turn := t._p.size()
	t.arc(into.x, into.y, 5.3, -147, -90 - drift, foot + 2.4, foot, 0)                      # right, dropping through the door
	_lean(t, turn - 55, t._p.size() - 2, 22)
	var n := roundi((2 * TAU - 2 * rise) * LOOP / Track.STEP)
	for i in n:                                                                             # twice round the barrel
		var a := lerpf(rise, 2 * TAU - rise, float(i) / n)
		t._add(Vector3(WASHER.x + sin(a) * LOOP, LOOP_FOOT + (1 - cos(a)) * LOOP, lerpf(LOOP_FROM, end, float(i) / n)), Vector3(-sin(a), cos(a), 0), 0.0)
	turn = t._p.size()
	t.arc(out.x, out.y, 11.5, 90 - drift, 62, foot, LOOP_FOOT + 0.2, 0)                     # left, out of the back
	var gone := t._p.size()
	t.line(_at(left, LOOP_FOOT + 0.2), _at(left + 3.7 * _way(-28), LOOP_FOOT))
	_lean(t, turn + 25, gone + 35, -38)
	turn = t._p.size()
	t.arc(behind.x, behind.y, 10, -118, -90, LOOP_FOOT, 0.9, 0)                             # right, behind the dryer
	_lean(t, turn, t._p.size(), 20)
	t.line(Vector3(behind.x, 0.9, back), Vector3(SIDE - CORNER, LO, back))
	t.arc(SIDE - CORNER, back + CORNER, CORNER, -90, 0, LO, LO, 28)                         # right, round the sink
	t.line(Vector3(SIDE, LO, back + CORNER), Vector3(SIDE, LO, FRONT - CORNER))
	t.arc(SIDE - CORNER, FRONT - CORNER, CORNER, 0, 90, LO, LO, 28)                         # right, back to the front
	t.finish(lanes, 29)
	return t


## The unit vector at an angle in degrees, from +X towards +Z.
static func _way(degrees: float) -> Vector2:
	return Vector2.from_angle(deg_to_rad(degrees))


static func _at(place: Vector2, y: float) -> Vector3:
	return Vector3(place.x, y, place.y)


## Lean part of the path that's drawn so far. Unlike the bank of an arc, it can begin before a bend or end after it, and
## doesn't lift the track: four lanes twist too sharply if they lean only where they turn.
static func _lean(t: Track, from: int, to: int, degrees: float) -> void:
	for i in range(from, mini(to, t._p.size())):
		var ahead := (t._p[mini(i + 1, t._p.size() - 1)] - t._p[i - 1]).normalized()
		t._u[i] = t._u[i].rotated(ahead, deg_to_rad(degrees))


## Height of whatever the track stands on. Nothing can stand in the washer: there the track is clipped to the barrel.
static func ground(x: float, z: float) -> float:
	return 100.0 if absf(x - WASHER.x) < 4.8 and z < 0.7 and z > -8.7 else 0.0
