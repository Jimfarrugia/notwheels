class_name AtticLayout
extends RefCounted
## Where the track runs through the attic: up round a table-tennis table that leans against the wall, down through the open
## hatch and up again, up an old mattress, along the big beam and down round the chimney, over its own track. That crossing
## cancels out the bends, so all lanes are the same length. Changing one bend means changing another.

const LO := 0.1
const FRONT := 24.0        # z of the straight with the start line...
const MIDDLE := 6.0        # ...of the way across, through the hatch...
const BEAM := -10.0        # ...of the beam...
const BACK := 12.0         # ...and of the way back
const FOOT := 20.0         # the slopes begin this far from the middle...
const CURL := 7.0          # ...rounded off this much...
const STEEP := deg_to_rad(34)   # ...and this steep. Any more, and the bot crawls over the top: it can't slow down on the way down
const UP := 4.0            # straight up the mattress, before the turn
const ROUND := 8.0         # the other turns
const HATCH := Rect2(-3.2, 2.4, 21.4, 7.2)   # x/z
const DIP := 5.5           # how deep the track goes
const CHIMNEY := Vector2(-6, -2)   # the middle of the turn round it, x/z
const HAIRPIN := 16.0      # x where the last turn begins
const HIGH := 8.007        # along the beam: where the turn on the mattress ends
const SHOW_CAR := Vector3(2.7, 0.005, 29.5)   # in the sun, where the menu shows one car
const SHOW_FROM := 45.0   # degrees: the side it's seen from. Sunlight on the car, and something to look at behind it
const WHOLE_ROOM_FROM := Vector3(-8, 31, 44)   # from here 90% of the track is in plain sight, and 81% clear of the results of two cars: about the most there is
const WHOLE_ROOM_AT := Vector3(-12, 0, 4)
const BLASTS := [Vector3(-16, 0, -3), Vector3(24, 0, 20), Vector3(8, -26, 6)]   # by the chimney, off the last turn, and on the landing: where Low tries out explosions as it gets ready
const STILLS := {   # for tools/track_shots.gd, as in LivingRoomLayout
	"whole_room": [12.0, WHOLE_ROOM_FROM, WHOLE_ROOM_AT, 62.0],
	"menu": [12.0, Vector3(3, 27, 40), Vector3(-1, 1, 3), 62.0],
	"start": [8.0, Vector3(8, 2.2, 30), Vector3(0, 0.6, 22), 60.0],
	"table": [52.0, Vector3(-9, 9.5, 28), Vector3(-27, 2.4, 14), 62.0],
	"hatch": [91.0, Vector3(-6.5, 5.2, 9), Vector3(8, -4.2, 5.6), 60.0],
	"mattress": [126.0, Vector3(16, 9, 10), Vector3(30, 5, -1), 62.0],
	"beam": [160.0, Vector3(-1, 11.5, -2), Vector3(14, 7.5, -11), 62.0],
	"chimney": [190.0, Vector3(-22, 9, 14), Vector3(-10, 4, -1), 62.0],
	"way_back": [225.0, Vector3(20, 3.4, 27), Vector3(2, 0.6, 10), 62.0],
	"chase_start": [6.0], "chase_table": [34.0], "chase_table_top": [50.0], "chase_down": [62.0], "chase_hatch": [84.0], "chase_in_hatch": [95.0],
	"chase_mattress": [116.0], "chase_beam": [146.0], "chase_posts": [153.0], "chase_chimney": [181.0], "chase_back": [214.0], "chase_hairpin": [232.0],
}


## A slow drift from side to side, with the track right of centre so the menu can sit on the left.
static func menu_view(seconds: float) -> Transform3D:
	var sway := sin(seconds * 0.11)
	var eye := Vector3(3 + 8 * sway, 27 - 1.5 * absf(sway), 40)
	var view := Transform3D(Basis.IDENTITY, eye).looking_at(Vector3(-1 + 3 * sway, 1, 3))
	return view.translated_local(Vector3(-5, 0, 0))


static func track(lanes := 2) -> Track:
	var t := Track.new()
	var s := Track.STEP
	var curl := CURL * STEEP
	t.line(Vector3(HAIRPIN - 6, LO, FRONT), Vector3(-FOOT, LO, FRONT))   # along the front, with the start line
	for i in roundi(curl / s):                                          # up the table...
		_sloped(t, -1, i * s, FRONT)
	var r := (FRONT - MIDDLE) / 2
	for i in roundi(PI * r / s):                                        # ...right round on it...
		_sloped(t, -1, curl + sin(i * s / r) * r, FRONT - r + cos(i * s / r) * r)
	for i in roundi(curl / s):                                          # ...and down
		_sloped(t, -1, curl - i * s, MIDDLE)
	for i in roundi(2 * FOOT / s):                                      # across the floor, and through the hatch
		var x := -FOOT + i * s
		t._add(Vector3(x, LO - DIP * (1 - cos(clampf((x + 3) / 21, 0, 1) * TAU)) / 2, MIDDLE), Vector3.UP, 0)
	for i in roundi((curl + UP) / s):                                   # up the mattress
		_sloped(t, 1, i * s, MIDDLE)
	for i in roundi(PI / 2 * ROUND / s):                                # left along it
		_sloped(t, 1, curl + UP + sin(i * s / ROUND) * ROUND, MIDDLE - ROUND + cos(i * s / ROUND) * ROUND)
	var side := FOOT + CURL * sin(STEEP) + (UP + ROUND) * cos(STEEP) - ROUND
	var n := roundi(PI / 2 * ROUND / s)
	for i in n:                                                         # left off it, onto the beam
		var a := -PI / 2 * i / n
		var out := Vector3(cos(a), 0, sin(a))
		var lean := lerpf(STEEP, deg_to_rad(12), smoothstep(0, 1, float(i) / n))
		t._add(Vector3(side, HIGH, BEAM + ROUND) + out * ROUND, Vector3.UP * cos(lean) - out * sin(lean), 0)
	t.line(Vector3(side, HIGH, BEAM), Vector3(CHIMNEY.x, HIGH, BEAM))
	var from := t._p.size()
	var left := CHIMNEY.x - ROUND
	t.arc(CHIMNEY.x, CHIMNEY.y, ROUND, -90, -180, HIGH, HIGH, -18)      # left round the chimney...
	t.line(Vector3(left, HIGH, CHIMNEY.y), Vector3(left, HIGH, BACK - ROUND), -deg_to_rad(18))   # ...over its own track
	t.arc(left + ROUND, BACK - ROUND, ROUND, 180, 90, HIGH, HIGH, -18)
	t.line(Vector3(left + ROUND, HIGH, BACK), Vector3(HAIRPIN, HIGH, BACK))
	var down := t._p.size() - from - roundi(14 / s)                     # going down evenly all that way, but for the last bit
	for i in range(from, t._p.size()):
		var f := minf(1, float(i - from) / down)
		t._p[i].y = lerpf(HIGH, LO, lerpf(f, smoothstep(0, 1, f), 0.6))
	t.arc(HAIRPIN, (FRONT + BACK) / 2, (FRONT - BACK) / 2, -90, 90, LO, LO, 20)   # right, back to the front
	t.line(Vector3(HAIRPIN, LO, FRONT), Vector3(HAIRPIN - 6, LO, FRONT))
	t.finish(lanes, 10 if lanes < 3 else 20)
	return t


## On the table (side -1) or the mattress (1), `up` from where the floor begins to curl.
static func _sloped(t: Track, side: float, up: float, z: float) -> void:
	var a := clampf(up / CURL, 0, STEEP)
	var past := maxf(0, up - CURL * STEEP)
	t._add(Vector3(side * (FOOT + CURL * sin(a) + past * cos(STEEP)), LO + CURL * (1 - cos(a)) + past * sin(STEEP), z), Vector3(-side * sin(a), cos(a), 0), 0)


## Height of whatever the track stands on.
static func ground(x: float, z: float) -> float:
	if absf(z - BEAM) < 1:
		return 7.0
	if absf(x) > FOOT and (x < 0 or z > -6.5):   # the table and mattress
		return (absf(x) - FOOT - CURL * tan(STEEP / 2)) * tan(STEEP)
	return 0.0
