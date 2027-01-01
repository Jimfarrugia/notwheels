# The Park

**Planned on 1 January 2027, not built yet.** Jim approved the layout from [this sketch](park_sketch.jpg): "they're great", of this one and Baggage Claim's. Id `park`, eighth in the list. It will unlock the Ice Cream Van, and nothing until that car is built.

## The lap

A children's play area in a public park, with a hedge and trees behind it.

1. The start line is at the front right, facing left. The track rises past the swings at the height of a seat.
2. Right, one and a quarter times round a rope pyramid, climbing and drawing in like the cone it is.
3. Across to the monkey bars, and snaking along underneath them, hung from the rungs.
4. Left, one and three quarter times down a spiral slide.
5. Under the monkey bars and through a concrete pipe.
6. Round the roundabout, and back to the start.

The turns cancel out: 450 degrees right round the pyramid against 630 left on the slide, and the other bends. Changing one means changing another.

## The swing

Suggested by Claude, chosen by Jim, 1 January 2027: a swing sweeps across the track. Its chains creak first, and its rhythm can be learnt.

- **The track runs 6 units to one side of where the swing hangs,** at the height its seat reaches on a big swing. So it hangs clear at rest, and only crosses the track on big swings, once out and once back.
- The top bar is at (y 24, z 20), the chains are 19 long and the track passes at z 26, 5.4 high. The seat is above it at 19 degrees.
- It follows from the race clock and `crossings`, the same for all lanes. Claude suggests: now and then it swings up, crosses a few times, and dies down. A car it hits flies off.

## Measured

With the game's own `Track`, `RaceCar` and `Autopilot`, for one to four lanes:

| | |
|---|---|
| Lap | 415 units (the Back Yard's is 383) |
| Bot, 3 laps | about 64 seconds |
| Careful driver's lap | about 24 seconds |
| Lanes differ by | 0.06 at most |
| Slowest safe speed | about 12.5, under the monkey bars |
| Holding space all the way | Flies off before the monkey bars |
| The replay | 74% of the track in plain sight from (0, 39, 66) |

The track keeps clear of itself, a car that stops anywhere stays on, and it can get going again from anywhere. **Not checked:** whether real models leave room for the cars, speed on any PC, and the light.

**Mind the laptop:** grass, trees and sun shadows cost the most on Low, and it has nothing to spare. Jim: Low "could be quite worse and still be fine", so outdoor levels can cut much more there. See [performance.md](performance.md).

## The path

`t` is the `Track`, `LO` is 0.1 and `LEAN` is 20. Finish with `t.finish(lanes, 10 if lanes < 3 else 20)`.

```gdscript
func now() -> int: return t._p.size()
## Height from one index to another, easing 15% at each end.
func lift(a: int, b: int, y0: float, y1: float) -> void:
	var e := 0.15
	for i in range(a, b):
		var f := float(i - a) / (b - a)
		var y := f * f / (2 * e) if f < e else (f - e / 2 if f < 1 - e else 1 - e - (1 - f) * (1 - f) / (2 * e))
		t._p[i].y = lerpf(y0, y1, y / (1 - e))
func go(x0: float, z0: float, x1: float, z1: float) -> void: t.line(Vector3(x0, LO, z0), Vector3(x1, LO, z1))
func turn(x: float, z: float, r: float, a0: float, a1: float, lean := LEAN) -> void: t.arc(x, z, r, a0, a1, LO, LO, lean * signf(a1 - a0))

func park() -> void:
	var high := 13
	var seat := 5.4
	go(34, 26, 24, 26)
	var a := now()
	go(24, 26, 6, 26)
	var b := now()
	go(6, 26, -14, 26)
	var c := now()
	go(-14, 26, -32, 26)
	var d := now()
	var turns := deg_to_rad(450)                                   # right, up the rope pyramid
	var r0 := 15.0; var r1 := 8
	var n := roundi(turns * (r0 + r1) / 2 / Track.STEP)
	for i in n:
		var f := float(i) / n
		var ang := PI / 2 + turns * f
		var r := lerpf(r0, r1, f)
		t._add(Vector3(-32 + cos(ang) * r, LO, 11 + sin(ang) * r), Vector3.UP, deg_to_rad(LEAN))
	var e := now()
	go(-32 - r1, 11, -32 - r1, -16)
	turn(-24 - r1, -16, 8, 180, 270)
	var x0 := -24 - r1
	var x1 := 18.0
	var weave := 2.0
	var waves := 2
	var m := roundi((x1 - x0) / Track.STEP)
	for i in m:                                                    # snaking under the monkey bars
		var x := lerpf(x0, x1, float(i) / m)
		var w := clampf((x + 30) / 46, 0, 1)
		var fade := smoothstep(0, 0.2, w) * smoothstep(0, 0.2, 1 - w)
		t._add(Vector3(x, LO, -24 + sin(w * TAU * waves) * weave * fade), Vector3.UP, 0)
	var g := now()
	var rs := 7
	turn(18, -24 - rs, rs, 90, -540, 25)             # left, down the spiral slide
	var h := now()
	go(18 - rs, -24 - rs, 18 - rs, 0)
	turn(26 - rs, 0, 8, 180, 90)
	go(26 - rs, 8, 34, 8)
	turn(34, 17, 9, -90, 90)
	lift(a, b, LO, seat); lift(b, c, seat, seat); lift(c, d, seat, 1.0); lift(d, e, 1.0, high); lift(e, g, high, high)
	lift(g, h, high, 1.5); lift(h, h + 200, 1.5, LO)
```
