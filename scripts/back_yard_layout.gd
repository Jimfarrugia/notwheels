class_name BackYardLayout
extends RefCounted
## Where the track runs through the back yard: along the lawn, under a swing and the playset, up behind the monkey bars and
## along the top of them, down the slide, across the pool and between the flower pots. It crosses itself once, so left and
## right turns cancel out and all lanes are the same length. Changing one bend means changing another.

const LO := 0.1
const HI := 13.1                       # on top of the monkey bars, and the playset's platform
const ALONG_Z := -28.0                 # the line from the monkey bars to the far side of the pool
const POOL := Rect2(17, -41, 39, 25)   # x/z
const WATER := -0.35
const FENCES := Rect2(-58, -50, 138, 104)   # the house is along the right side
const SHOW_CAR := Vector3(63.07, 0.035, 11.9)   # on the patio, where the menu shows one car
const SHOW_FROM := -135.0   # degrees: the side it's seen from. Sunlight on the car, and something to look at behind it
const WHOLE_ROOM_FROM := Vector3(24, 46, 46)   # from here 84% of the track is in view: about the most there is. The rest is behind the swings, the kennel and the picnic table
const WHOLE_ROOM_AT := Vector3(23, 0, 3)
const BLASTS := [Vector3(-25, 0, 19), Vector3(71.5, 0, -19)]   # where cars land that never let go: by the swings, and on the patio by the house. Low tries out explosions there as it gets ready
const STILLS := {   # for tools/track_shots.gd, as in LivingRoomLayout
	"whole_room": [12.0, WHOLE_ROOM_FROM, WHOLE_ROOM_AT, 62.0],
	"sketch": [12.0, Vector3(14, 58, 74), Vector3(9, 0, -6), 52.0],
	"front": [30.0, Vector3(40, 3, 38), Vector3(20, 2, 28), 60.0],
	"swing": [92.0, Vector3(-26, 3, 24), Vector3(-19, 7, -10), 62.0],
	"playset": [126.0, Vector3(-2, 9, -4), Vector3(-18, 9, -28), 62.0],
	"climb": [165.0, Vector3(-30, 19, -14), Vector3(-44, 8, -38), 62.0],
	"slide": [228.0, Vector3(9, 13, -15), Vector3(2, 6, -28), 62.0],
	"pool": [262.0, Vector3(12, 9, -20), Vector3(38, 0, -28), 60.0],
	"patio": [318.0, Vector3(57, 7, 20), Vector3(69, 1, -4), 62.0],
	"house": [330.0, Vector3(20, 14, 34), Vector3(80, 10, 0), 60.0],
	"chase_start": [6.0], "chase_ball": [30.0], "chase_swing": [90.0], "chase_under": [112.0], "chase_climb": [150.0], "chase_bars": [190.0],
	"chase_slide": [227.0], "chase_pool": [250.0], "chase_pots": [322.0],
}


## A slow drift from side to side of the yard, with the track right of centre so the menu can sit on the left.
static func menu_view(seconds: float) -> Transform3D:
	var sway := sin(seconds * 0.11)
	var eye := Vector3(14 + 22 * sway, 25 - 5 * absf(sway), 50)
	var view := Transform3D(Basis.IDENTITY, eye).looking_at(Vector3(8 + 8 * sway, 0, -10))
	return view.translated_local(Vector3(-9, 0, 0))


static func track(lanes := 2) -> Track:
	var t := Track.new()
	t.line(Vector3(57, LO, 32), Vector3(-10, LO, 32))              # along the front, with the start line
	t.arc(-10, 24, 8, 90, 180, LO, LO, 11)                         # right
	t.line(Vector3(-18, LO, 24), Vector3(-18, LO, -37))            # under a swing and the playset
	var quarter := PI / 2 * 9                                      # left, three quarters of a turn, climbing behind the monkey bars
	var whole := quarter + 18 + 2 * quarter
	_climb(t, -27, -37, 9, 0, -90, 0, quarter / whole, -14)
	_climb_line(t, Vector2(-27, -46), Vector2(-45, -46), quarter / whole, (quarter + 18) / whole)
	_climb(t, -45, -37, 9, -90, -270, (quarter + 18) / whole, 1, -14)
	t.line(Vector3(-45, HI, ALONG_Z), Vector3(-10, HI, ALONG_Z))   # along the monkey bars and over the platform
	t.line(Vector3(-10, HI, ALONG_Z), Vector3(15, LO, ALONG_Z))    # down the slide
	t.line(Vector3(15, LO, ALONG_Z), Vector3(60, LO, ALONG_Z))     # across the pool
	t.arc(60, -20, 8, -90, 0, LO, LO, 11)                          # right
	for i in 420:                                                  # between the flower pots
		var f := i / 420.0
		t._add(Vector3(68 - 2.2 * (1 - cos(TAU * 2 * f)) / 2, LO, lerpf(-20, 22, f)), Vector3.UP, 0.0)
	t.arc(58, 22, 10, 0, 90, LO, LO, 14)                           # right
	t.line(Vector3(58, LO, 32), Vector3(57, LO, 32))
	t.finish(lanes, 10 if lanes < 3 else 20)
	return t


## Arc with a steady climb. from and to are the share of the whole climb done at its ends.
static func _climb(t: Track, cx: float, cz: float, r: float, a0: float, a1: float, from: float, to: float, bank: float) -> void:
	var n := roundi(deg_to_rad(absf(a1 - a0)) * r / Track.STEP)
	for i in n:
		var f := float(i) / n
		var a := deg_to_rad(lerpf(a0, a1, f))
		t._add(Vector3(cx + cos(a) * r, _height(lerpf(from, to, f)), cz + sin(a) * r), Vector3.UP, deg_to_rad(bank))


static func _climb_line(t: Track, a: Vector2, b: Vector2, from: float, to: float) -> void:
	var n := roundi(a.distance_to(b) / Track.STEP)
	for i in n:
		var f := float(i) / n
		var p := a.lerp(b, f)
		t._add(Vector3(p.x, _height(lerpf(from, to, f)), p.y), Vector3.UP, 0.0)


## Eases in and out of the climb over its first and last bit.
static func _height(f: float) -> float:
	const EASE := 0.15
	var y := f * f / (2 * EASE) if f < EASE else f - EASE / 2 if f < 1 - EASE else 1 - EASE - (1 - f) * (1 - f) / (2 * EASE)
	return lerpf(LO, HI, y / (1 - EASE))


## Height of whatever the track stands on.
static func ground(x: float, z: float) -> float:
	if absf(z - ALONG_Z) < 3:
		if x > -45.5 and x < -10:
			return HI - 0.1   # the monkey bars and the platform
		if x >= -10 and x < 16:
			return lerpf(HI, LO, smoothstep(-10, 15, x)) - 0.1   # the slide
	return 0.0
