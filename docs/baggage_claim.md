# Baggage Claim

**Planned on 1 January 2027, not built yet.** Jim approved the layout from [this sketch](baggage_sketch.jpg): "they're great", of this one and the Park's. Id `baggage_claim`, seventh in the list. It unlocks the Firebird.

## The lap

A hall of about 114 x 96 units, with a low steel wall across it and the baggage handlers' side behind.

1. The start line is on a long straight across the front, facing left.
2. Right, and up over a row of other people's bags, to the height of the belt.
3. Through the rubber flaps and along a conveyor belt behind the wall, the covered part Jim asked for.
4. Out through the next flaps onto the carousel, and round it.
5. Back in through the flaps, climbing over its own track on more bags.
6. Down a steel chute for odd-sized baggage, back into the hall.
7. Across the front, and round to the start.

It crosses itself once, behind the wall, so left and right turns cancel out. Changing one bend means changing another.

- **The steel wall is only 80 cm high, with glass above,** so that the replay can see behind it. From (0, 40, 72) it sees 86% of the track.
- **The track rides on the outer half of the belt and the bags on the inner half,** so a bag pulled off has to cross it.

## The person and the bag

Jim, 1 January 2027: a person pulls a bag off the belt, and it has to be avoided. **The person is seen whole, in a cap and mostly turned away** (suggested by Claude, agreed by Jim). They stand on the right of the carousel, at about (42.5, 0, -8), and never go anywhere near the track themselves.

- The Server Room needs a person too, so make one that can serve both. A free, royalty-free model under 1 GB may be downloaded without asking. Write down the file, source, licence and size.
- As with every level, there's a warning that can be heard, it's the same for all lanes, and it follows from the race clock and `crossings`.
- Claude suggests: the carousel's buzzer or the bag's handle as the warning, and a car that hits the bag flies off, as with the dog's ball.

## Measured

With the game's own `Track`, `RaceCar` and `Autopilot`, for one to four lanes:

| | |
|---|---|
| Lap | 421 units (the Back Yard's is 383) |
| Bot, 3 laps | about 60 seconds |
| Careful driver's lap | about 22 seconds |
| Lanes differ by | 0.02 at most |
| Slowest safe speed | about 17, in the last bend |
| Holding space all the way | Flies off where the track comes out on the carousel |

The track keeps clear of itself, a car that stops anywhere stays on, and it can get going again from anywhere. **Not checked:** whether real models leave room for the cars, speed on any PC, and the light.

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

func baggage() -> void:
	const BELT := 4.7
	var top := 8.5
	go(28, 34, -30, 34)
	turn(-30, 24, 10, 90, 180)
	var a := now()
	go(-40, 24, -40, -20)
	var b := now()
	turn(-32, -20, 8, 180, 270)
	go(-32, -28, 4, -28)
	turn(4, -20, 8, 270, 360)
	go(12, -20, 12, -4)
	turn(24, -4, 12, 180, 0, 12)
	go(36, -4, 36, -16)
	var c := now()
	go(36, -16, 36, -28)
	turn(28, -28, 8, 0, -90)
	go(28, -36, -4, -36)
	var d := now()
	turn(-4, -28, 8, -90, -180)
	go(-12, -28, -12, -22)
	var e := now()
	go(-12, -22, -12, 11)
	var f := now()
	go(-12, 11, -12, 12)
	turn(-4, 12, 8, 180, 90)
	go(-4, 20, 28, 20)
	turn(28, 27, 7, -90, 90)
	lift(a, b, LO, BELT); lift(b, c, BELT, BELT); lift(c, d, BELT, top); lift(d, e, top, top); lift(e, f, top, LO)
```
