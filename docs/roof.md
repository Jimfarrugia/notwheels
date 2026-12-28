# The Roof

**Built on 28 December 2026,** without baked light. Jim approved the layout from [this sketch](roof_sketch.jpg): "Layout is good." He and Dad have raced it. The track is exactly as planned below. What was built differently is under "As built".

## The lap

The tiled roof of a family home, 96 units along the ridge and 70 from gutter to gutter. The ridge is 13.6 above the eaves, and the ground about 58 below them.

1. The start line is in the front gutter, with 64 units of straight.
2. The track leaves the gutter and slants up the roof, 50 units.
3. It goes over the ridge, with a left bend straight after. **A car going too fast takes off here.**
4. Down the back, along the back gutter, and up again.
5. Over the ridge a second time, on a bridge that also crosses the track's own climb.
6. Along the front, and round into the gutter.

It crosses itself once, so left and right turns cancel out and the lanes are the same length. Changing one bend means changing another.

## Flying off the ridge

Decided by Jim:

- A car going too fast flies straight off the track into the air.
- If it lands cleanly on the track, it doesn't explode. It gets no help, so that should be rare and lucky.
- Otherwise it falls in a way that makes sense, and explodes after the usual time: when it hits the ground, or 2.5 seconds after leaving the track (`Racer.LONGEST_FLIGHT`). So the tiles aren't in the group `floor`.

How it works (the numbers are at the top of `scripts/race_car.gd` and `scripts/racer.gd`):

- **Only the humps in `Track.ridges` throw cars,** and only this level has any. It can't be every hump: the lean at the start of bends would throw cars too.
- **The first ridge throws a car above a speed of 17.3, the second, on the bridge, above 20.** Holding space reaches the first at about 19.5. The robot stays below both.
- A boost doesn't hold a car down. Sticky Tyres do.
- The throw is a little random: upwards by 13 to 27% of the speed, up to 3° to either side, and tumbling. The smallest upward throw matters most: at 8%, 12 to 32% of cars landed.
- **A clean landing** is tilted by at most 25°, turned by at most 20°, and within 1.2 cm of the middle of its own lane. The car settles onto its wheels in about a quarter of a second.
- `touch_down()` looks one tick ahead, because once the physics engine has bounced the car it's too late.

How many land, from 50 to 100 flights each. **Jim: "Yes, keep it".**

| Speed at the first ridge | One or two lanes | Three or four lanes |
|---|---|---|
| 18 | 23–33% | 40–48% |
| 19 | 3–20% | 14–36% |
| 19.5, space held | 6–8% | 6–18% |
| 21 | 0–1% | 0–8% |
| 24 and more | None | None |

The outside right lane lands more often, because the track bends left after the ridge. The second ridge wasn't measured.

## Measured

With the game's own `Track`, `RaceCar` and `Autopilot`, for one to four lanes:

| | |
|---|---|
| Lap | 333 units (the Garage's is 276, the Back Yard's 383) |
| Robot, 3 laps | about 58 seconds |
| Lanes differ by | 0.08 with two, 0.13 with three, 0.15 with four |
| Holding space all the way | Flies off at the ridge |

The track keeps clear of itself, and a car can get going again from anywhere. From one corner above, 99% of the track is in plain sight for the replay. Not checked: whether the real models leave room for the cars.

## The path

```gdscript
const TOP := 13.6      # the ridge, above the eaves at z 34 and -34
const PITCH := 0.4
const GUTTER := -0.3
var t: Track
var lift := 0.3        # so the uphill edge of the track clears the tiles
## Height of the track: along the roof, rounded over the ridge within w of it, and in the gutters.
func high(z: float, w: float) -> float:
	var d := absf(z)
	var fall := PITCH * (d if d > w else d * d / (2 * w) + w / 2)
	return maxf(TOP - fall + lift, GUTTER + 0.1)
func seg(a: Vector2, b: Vector2, w := 0.41, over := -1.0, start := 0.0) -> void:
	var n := roundi(a.distance_to(b) / Track.STEP)
	for i in n:
		var p := a.lerp(b, float(i) / n)
		put(p, w, 0.0, over, start + a.distance_to(p))
func put(p: Vector2, w: float, bank: float, over := -1.0, s := 0.0) -> void:
	# A bridge from just before the ridge until past the other track
	var up := 0.0 if over < 0 else 1.35 * smoothstep(12, 23, s) * (1 - smoothstep(over + 3.5, over + 12.5, s))
	t._add(Vector3(p.x, high(p.y, w) + up, p.y), Vector3.UP, deg_to_rad(bank))
func turn(c: Vector2, r: float, a0: float, a1: float, bank: float, over := -1.0, start := 0.0) -> void:
	var n := roundi(deg_to_rad(absf(a1 - a0)) * r / Track.STEP)
	for i in n:
		var a := deg_to_rad(lerpf(a0, a1, float(i) / n))
		put(c + Vector2(cos(a), sin(a)) * r, 0.41, bank, over, start + float(i) / n * n * Track.STEP)
func path(lanes: int) -> Track:
	t = Track.new()
	lift = 0.1 + PITCH * Track.half_width(lanes)
	var tilt := rad_to_deg(asin(0.4))                             # how far from level with the ridge the long climb runs
	var dir := Vector2(cos(deg_to_rad(tilt)), -0.4)
	seg(Vector2(30, 35), Vector2(-34, 35))                       # the front gutter, start line
	turn(Vector2(-34, 27), 8, 90, 270 - tilt, 13)                # right, out of it
	var a := Vector2(-34, 27) + 8 * Vector2.from_angle(deg_to_rad(270 - tilt))
	var ridge := a + dir * (a.y / 0.4)
	var b := ridge + dir * 2.6
	seg(a, b)                                                    # slanting up the roof and over the ridge: too fast here and it flies
	var c := b - 8 * Vector2.from_angle(deg_to_rad(90 - tilt))
	turn(c, 8, 90 - tilt, 0, -13)                                # left, straight after it
	seg(c + Vector2(8, 0), Vector2(c.x + 8, -23))               # down the back
	turn(Vector2(c.x - 4, -23), 12, 0, -90, -18)                      # left, into the back gutter
	seg(Vector2(c.x - 4, -35), Vector2(-12, -35))
	turn(Vector2(-12, -27), 8, -90, -180, -13)                   # left
	var cross := a.y - (-20 - a.x) / dir.x * 0.4                 # where the long climb passes under
	seg(Vector2(-20, -27), Vector2(-20, 11), 4.0, cross + 27, 0) # up the back, over the ridge and a bridge over the climb
	turn(Vector2(-10, 11), 10, 180, 90, -15, cross + 27, 38)     # left
	seg(Vector2(-10, 21), Vector2(30, 21))                       # along the front
	turn(Vector2(30, 28), 7, -90, 90, 14)                        # right, back into the gutter
	t.finish(lanes, 10 if lanes < 3 else 20)
	return t
```

## Art

**From Poly Haven,** CC0, about 27 MB. Jim approved it on 28 December 2026, and it's downloaded. Anything else needs asking again.

- Models at 1K (9 MB): `modular_metal_gutter` (for downpipes and brackets), `baseball_01`, `fishermans_hat`, `dry_branches_medium_01`
- Textures at 2K (18 MB): `roof_slates_03` for the roof, `red_brick` for the chimney

**The roof is grey slate,** not the red clay of the sketch, so the orange track stands out (Jim's choice).

**Already in the project:** `weathered_plank_siding` for the house's wall and `leafy_grass` for the lawn, both from the Back Yard's list, the football, the rubber duck and the `suburban_garden` sky.

**Made in Blender:** the roof, the wide gutters, chimney, aerial, dish, skylights, solar panels, a frisbee, and trees. Poly Haven's trees have millions of triangles.

## As built

- **The sky, hills, fields, trees and neighbours are drawn** by `tools/build_roof.gd` and `blender/roof.py`, with a pale haze. The garden panorama loomed over the house from up there. The camera sees 600 units far instead of 250, for the hills.
- `roof_slates_03` has a strip of metal along its top. `blender/roof.py` uses only the 26 rows below it.
- **The replay camera** hides nothing of the track, and about 97% of it is clear of the results of two cars. With four it wasn't checked.
- **On Low,** shadows reach only 60 units, so there are few or none in the replay. Otherwise the rails had ragged shadows of themselves.

## Still to do

- **Bake the light.** Ask Jim first. The sky strength is set to 1.2, a guess, so bake two lanes and look at the shade before the others. Until then an even pale light fills the shade, which goes by itself once `roof.lmbake` exists.
- **Low still freezes once** in a first run, for about 0.1 seconds, at an explosion in the garden. It was 0.35.
- **Time the final version** on High, on Medium, on Dad's PC, on the laptop and with four cars.
- **Listen to a landing.** It makes a knock.
- **Small flaws:** the slates are a little soft close up, and some leaves show as dark spikes edge-on.
