# The Roof: plan

Approved by Jim on 28 December 2026, from [this sketch](roof_sketch.jpg): "Layout is good." Not built yet. How to plug it in: "Adding a level" in [project.md](project.md#adding-a-level). The coloured blocks in the sketch stand in for real models.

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

This needs a new rule. Now, small humps never throw a car off (`RaceCar._drive`), and a car that leaves the track always explodes.

- **By the sums, nothing holds a car down on the ridge above a speed of 17.3.** Holding space all the way up gets it there at 19.5, and the robot at 16.4.
- The robot must know about it: `Autopilot` only thinks of bends. A careful driver would cross at 19.6 and fly.
- **How hard a car is thrown needs tuning.** With today's `launch()` it always comes down 2 to 5 units from the middle of the track, so never on it. With about 0.3 of that throw, a car just above 17 comes down on the edge of its lane, and one at 20 misses. These sums ignore tumbling, so try it in the game.
- "Cleanly" isn't defined yet: Claude suggests on its wheels, in its own lane, and pointing roughly along the track.

## Measured

With the game's own `Track`, `RaceCar` and `Autopilot`, without the new rule, for one to four lanes:

| | |
|---|---|
| Lap | 333 units (the Garage's is 276, the Back Yard's 383) |
| Robot, 3 laps | about 58 seconds |
| Lanes differ by | 0.08 with two, 0.13 with three, 0.15 with four |
| Holding space all the way | Flies off in the back gutter's bend. With the new rule, at the ridge |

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

## Still to work out

- **The gutters** are wider than real ones, to hold the track. Four lanes need 2.4.
- **What's seen from up there:** the garden, trees and neighbours' houses, cheaply. Low can cut most of it.
- **The boost** on the long climb will throw a car a very long way.
