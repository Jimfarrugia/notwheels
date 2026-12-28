class_name RoofLayout
extends RefCounted
## Where the track runs over the roof of a house: along the front gutter, slanting up over the ridge, along the back gutter,
## and over the ridge again on a bridge that crosses the way up. That crossing cancels out the bends, so all lanes are the
## same length. Changing one bend means changing another. Heights are from the eaves.

const TOP := 13.6          # the ridge, above the eaves at z 34 and -34
const EAVES := 34.0
const HALF_LONG := 48.0    # from the middle to either gable
const PITCH := 0.4
const GUTTER := -0.3       # the bottom of the gutters
const EARTH := -58.0
const SHOW_CAR := Vector3(22, EARTH + 0.305, 66)   # on the drive in front of the house, where the menu shows one car from all round
const WHOLE_ROOM_FROM := Vector3(-20, 66, 75)   # from here nothing hides the track, and 97% of it is clear of the results of two cars
const WHOLE_ROOM_AT := Vector3(-40, -6, 12)
const BLASTS := [Vector3(5, 2, 29), Vector3(22, 7.6, -15), Vector3(-29, 11.6, -5),   # by the gutter, the solar panels and the chimney...
	Vector3(-24, EARTH, -46), Vector3(-88, EARTH, 20)]   # ...behind the house and under a tree: where Low tries out explosions as it gets ready
const STILLS := {   # for tools/track_shots.gd, as in LivingRoomLayout
	"whole_roof": [30.0, Vector3(40, 42, 52), Vector3(8, -6, 12), 62.0],
	"replay": [30.0, WHOLE_ROOM_FROM, WHOLE_ROOM_AT, 62.0],
	"menu": [30.0, Vector3(30, 33, 52), Vector3(0, 2, 4), 62.0],
	"start": [12.0, Vector3(14, 2.4, 41), Vector3(20, 0, 34.5), 60.0],
	"out_of_gutter": [80.0, Vector3(-26, 5.5, 33), Vector3(-40, 1.5, 27), 60.0],
	"climb": [112.0, Vector3(-16, 11.5, 16), Vector3(-13, 9.5, 7), 60.0],
	"ridge": [136.0, Vector3(4, 16.2, 6), Vector3(10, 13.4, -1.5), 60.0],
	"down_the_back": [156.0, Vector3(5, 13, -8), Vector3(15, 7, -16), 65.0],
	"back_gutter": [186.0, Vector3(-9, 5, -27), Vector3(2, 0, -35), 60.0],
	"bridge": [253.0, Vector3(-30, 14.5, 17), Vector3(-19.5, 11.3, 9), 60.0],
	"along_the_front": [282.0, Vector3(-6, 9.5, 30), Vector3(8, 5, 20), 60.0],
	"chase_start": [6.0], "chase_gutter": [50.0], "chase_climb": [112.0], "chase_ridge": [135.0], "chase_back": [160.0],
	"chase_back_gutter": [190.0], "chase_up": [226.0], "chase_bridge": [252.0], "chase_front": [285.0],
}


static func menu_view(seconds: float) -> Transform3D:
	var sway := sin(seconds * 0.11)
	var eye := Vector3(30 + 14 * sway, 33 - 2 * absf(sway), 52)
	var view := Transform3D(Basis.IDENTITY, eye).looking_at(Vector3(4 * sway, 2, 4))
	return view.translated_local(Vector3(-5, 0, 0))


static func track(lanes := 2) -> Track:
	var t := Track.new()
	var lift := 0.1 + PITCH * Track.half_width(lanes)            # so the uphill edge of the track clears the slates
	var tilt := asin(0.4)                                        # how far from level with the ridge the long climb runs
	var dir := Vector2(cos(tilt), -0.4)
	_line(t, lift, Vector2(30, 35), Vector2(-34, 35))            # the front gutter, with the start line
	_turn(t, lift, Vector2(-34, 27), 8, 90, 270 - rad_to_deg(tilt), 13)   # right, out of it
	var a := Vector2(-34, 27) + 8 * Vector2.from_angle(1.5 * PI - tilt)
	var b := a + dir * (a.y / 0.4 + 2.6)
	_line(t, lift, a, b)                                         # slanting up the roof and over the ridge: too fast here and it flies
	var c := b - 8 * Vector2.from_angle(PI / 2 - tilt)
	_turn(t, lift, c, 8, 90 - rad_to_deg(tilt), 0, -13)          # left, straight after it
	_line(t, lift, c + Vector2(8, 0), Vector2(c.x + 8, -23))     # down the back
	_turn(t, lift, Vector2(c.x - 4, -23), 12, 0, -90, -18)       # left, into the back gutter
	_line(t, lift, Vector2(c.x - 4, -35), Vector2(-12, -35))
	_turn(t, lift, Vector2(-12, -27), 8, -90, -180, -13)         # left
	var over := a.y - (-20 - a.x) / dir.x * 0.4 + 27             # how far along this straight the long climb passes under it
	_line(t, lift, Vector2(-20, -27), Vector2(-20, 11), 4.0, over)   # up the back, over the ridge and a bridge over the climb
	_turn(t, lift, Vector2(-10, 11), 10, 180, 90, -15, over, 38)  # left
	_line(t, lift, Vector2(-10, 21), Vector2(30, 21))            # along the front
	_turn(t, lift, Vector2(30, 28), 7, -90, 90, 14)              # right, back into the gutter
	t.finish(lanes, 10 if lanes < 3 else 20)
	for i in t.pos.size():   # both times over the ridge, but not the small bumps where a bend's lean begins
		if (t.pos[i].z > 0) != (t.pos[i - 1].z > 0):
			var top := t.length * i / t.pos.size()
			var wide := 2.0 if t.ridges.is_empty() else 6.5
			t.ridges.append(Vector2(top - wide, top + wide))
	return t


static func _line(t: Track, lift: float, a: Vector2, b: Vector2, w := 0.41, over := -1.0) -> void:
	var n := roundi(a.distance_to(b) / Track.STEP)
	for i in n:
		var p := a.lerp(b, float(i) / n)
		_put(t, lift, p, w, 0, over, a.distance_to(p))


## An arc from angle a0 to a1, in degrees from +X towards +Z.
static func _turn(t: Track, lift: float, c: Vector2, r: float, a0: float, a1: float, bank: float, over := -1.0, start := 0.0) -> void:
	var n := roundi(deg_to_rad(absf(a1 - a0)) * r / Track.STEP)
	for i in n:
		_put(t, lift, c + r * Vector2.from_angle(deg_to_rad(lerpf(a0, a1, float(i) / n))), 0.41, bank, over, start + i * Track.STEP)


## On the slates, in the gutters, or on the bridge that starts just before the ridge and ends well past the other track.
## The ridge is rounded off within w of it.
static func _put(t: Track, lift: float, p: Vector2, w: float, bank: float, over: float, along: float) -> void:
	var d := absf(p.y)
	var high := maxf(TOP - PITCH * (d if d > w else d * d / (2 * w) + w / 2) + lift, GUTTER + 0.1)
	var bridge := 0.0 if over < 0 else 1.35 * smoothstep(12, 23, along) * (1 - smoothstep(over + 3.5, over + 12.5, along))
	t._add(Vector3(p.x, high + bridge, p.y), Vector3.UP, deg_to_rad(bank))


## Height of whatever the track stands on.
static func ground(_x: float, z: float) -> float:
	return maxf(TOP - PITCH * absf(z), GUTTER)
