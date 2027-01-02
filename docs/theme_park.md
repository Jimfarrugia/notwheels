# The Theme Park

**Built on 2 January 2027.** Jim approved the layout from [this sketch](theme_park_sketch.jpg), and then the look, from stills. Id `theme_park`, eleventh in the list. It unlocks the Clown Car.

**The drop tower's ring of seats comes down over the track:** see below.

## The lap

A travelling fair at dusk, with woods all round. At 622 units it's the longest lap by half.

1. The start is in the middle, facing left. The track passes the foot of the drop tower.
2. Left and left again to the front: a ramp, a gap, a loop, another ramp and another gap. The first jump lands 1.3 higher than it starts, and the loop comes out 1.3 lower than it goes in, so that they can be close together.
3. Left, and up to the top on the right-hand side.
4. Two loops along the back, above the carnival games.
5. Three quarters round and back underneath itself.
6. Once round the merry-go-round and a bit more, going down.
7. Under itself again, round to the left, and back to the start, which runs under the spiral.

**With four lanes** the front loop is a little tighter and comes out further to the side than in the sketch, or the cars would be a hair too askew and too close.

## The gaps

How jumps work is in [code.md](code.md#jumps). Jim wants the broken ends like torn steel in the track's own orange, over the top, "like it's straight out of a child's imagination", yet balanced with the realistic track.

| 2 lanes | First | Second |
|---|---|---|
| Edge, from the start | 92.3 | 137.0 |
| Long | 3.5 | 3.6 |
| Slowest safe speed | 16.0 | 15.6 |
| A careful driver has | 21.3 | 22.3 |
| Run-up needed from a standstill | 11.9 | 10.6 |

- The broken ends are made in `tools/build_theme_park.gd` for each number of lanes: each lane buckles and tears by itself, with bare steel at the edges, buckled blue legs, and pieces on the ground. They bend at random, and the script tries again until nothing is where cars fly.
- None of it is solid. A car that's too slow falls through and explodes on the ground. Solid wreckage would catch a slower car.
- Sparks fly off one corner at each gap (`effects/sparks.gdshader`): one small mesh, moved by its shader. They crackle when you're close.

## Measured

| | |
|---|---|
| Lap | 622.3 units, 623.9 with four lanes |
| Medal times | 99.0, 95.0 and 90.3 seconds |

## The room

- `blender/theme_park.py` makes it, and `tools/build_theme_park.gd` puts it together, with the trestles and the gaps.
- **Hundreds of bulbs cost next to nothing.** They're a few meshes with one shader, `effects/bulbs.gdshader`, and light up nothing. The light under them is a picture that the build script works out, laid over the tarmac by `effects/fairground.gdshader`.
- Nearly everything has its colour in its corners and shares one of a few materials.
- The merry-go-round and the big wheel turn slowly (`scripts/turning.gd`). Trestles keep clear of the merry-go-round and of any track underneath.
- The tents glow a little from inside (`effects/canvas.gdshader`).
- **The last sunlight comes from the left and a little in front,** though the glow in the sky is at the back left. Otherwise everything would be dark from the front.
- From Poly Haven (CC0): the sky `belfast_sunset_puresky` (2K, 4.4 MB) and `horse_statue_01` (1K, 1.3 MB), which becomes the merry-go-round's horses. The statue itself isn't in the app.

## The drop tower's ring

`scripts/drop_ring.gd`. Twelve empty seats. `tools/build_theme_park.gd` puts it in the room, in the group "moves".

| | |
|---|---|
| What it does | It climbs for 2.4 seconds with a clacking, hangs for 1.85, drops in 0.6 over every lane, stays down for 1.4 and rises again. Once or twice in 3 laps, and in every race of two laps or more |
| Never in the first lap | The start is only 19 units before it, too close for a warning |
| A car that hits it | The same as with the Park's swing |
| Under it | 21.7 to 32.4 along the track |
| Comes down to | Just above the rails. The sketch's height would pass over the cars |
| Medal times | 1.5 seconds more for it |

**At the top it's out of the driver's sight** from 30 before it, and at the edge of the picture or hidden at 60. So the clacking is the warning. If that's unfair, lower `TOP` to about 14.

## Still to do

- **Ask Jim, once he has played it:** is the ring's warning fair, is it right that it stays up in the first lap, and are the wreckage and sparks wild enough?
- **The light isn't baked:** that's for the eleventh round.
- **Time it on the laptop first.** From above it draws 652,000 triangles against the Park's 374,000. If the menu or replay is slow: fewer bulbs on the wheel and merry-go-round, and simpler horses.
- Not tried: Dad's PC, Medium, a first run with empty shader caches, a race between PCs, and how it drives by hand. Timings on Jim's PC are in [performance.md](performance.md).

## The path

It's in `scripts/theme_park_layout.gd`.
