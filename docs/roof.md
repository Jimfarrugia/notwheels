# The Roof

**Built on 28 December 2026,** and lit on the 29th. Jim approved the layout from [this sketch](roof_sketch.jpg): "Layout is good." He and Dad have raced it. The track is as planned, except for the ramp up the back, which was made gentler after they played it.

## The lap

The tiled roof of a family home, 96 units along the ridge and 70 from gutter to gutter. The ridge is 13.6 above the eaves, and the ground about 58 below them.

1. The start line is in the front gutter, with 64 units of straight.
2. The track leaves the gutter and slants up the roof, 50 units.
3. It goes over the ridge, with a left bend straight after. **A car going too fast takes off here.**
4. Down the back, along the back gutter, and up again.
5. **Up the ramp:** straight up the back, over the ridge a second time and over a bridge that crosses the track's own climb. **This is the launch ramp.** Too fast here and a car flies high.
6. Along the front, and round into the gutter.

It crosses itself once, so left and right turns cancel out and the lanes are the same length. Changing one bend means changing another.

## Flying off the ridge

Decided by Jim:

- A car going too fast flies straight off the track into the air.
- If it lands cleanly on the track, it doesn't explode. It gets no help, so that should be rare and lucky.
- Otherwise it falls in a way that makes sense, and explodes after the usual time: when it hits the ground, or 2.5 seconds after leaving the track (`Racer.LONGEST_FLIGHT`). So the tiles aren't in the group `floor`.

How it works (the gaps of [code.md](code.md#jumps) are something else):

- **Only the humps in `Track.ridges` throw cars,** and only this level has any. `scripts/roof_layout.gd` says for each where it is, how hard it kicks and how fast the nose drops. It can't be every hump: the lean at the start of bends would throw cars too.
- A boost doesn't hold a car down. Sticky Tyres do.
- The throw is a little random: upwards, up to 3° to either side, and tumbling. The smallest upward kick decides most how many land.
- **A clean landing** is tilted by at most 25°, turned by at most 20°, and within 1.2 cm of the middle of its own lane. The car settles onto its wheels in about a quarter of a second.
- `touch_down()` in `scripts/race_car.gd` looks one tick ahead, because once the physics engine has bounced the car it's too late.

| | First ridge, slanting over | The ramp |
|---|---|---|
| Takes off above a speed of | 17.3 | 14.5 |
| Holding space reaches | 19.6, flies | 16.2, flies every time (990 of 990) |
| Careful driver | Stays on | 13.9, stays on |
| The bot | Stays on | About 10, stays on |
| Height above the track | 5.5 cm | 10 cm |
| Lands with space held | About 1 in 13 | 1 in 14 with one or two lanes, 1 in 13 over all |

**Jim wants landings to be rare and lucky, and mainly on the ramp.** He approved about 1 in 14 for the first ridge: "Yes, keep it". The ramp's, and how high cars fly there: "It's fine for now" (29 December 2026). If he ever wants more landings, Claude would try 1 in 8, with a kick of 0.2 to 0.3 instead of 0.28 to 0.38, at the price of some height. Slower cars land more often, about 1 in 4 just above the take-off speed.

**Why the ramp was changed:** Jim found it almost impossible to get any air there and thought it was steeper than the roof. It was: 0.58 against 0.4, because the bridge rose while the track was still climbing. Cars arrived at 14.6 and needed 20. Now it's one even slope of 0.3 from the back gutter to just above the ridge, on posts round the bend.

## The football

It no longer lies in the gutter from the start. It drops onto the back slope at (5, -7) with a thud, rolls down across the way down the back at about z -18, and comes to rest in the back gutter, past the end of the track. Built on 2 January 2027 (`scripts/football.gd`).

- Once in every race, in a random lap. In a Free Ride, once in each stretch that is planned.
- It sets off when a car is some 4 seconds away. A car that hits it explodes on the spot, even with Sticky Tyres, or only stops under half of top speed (Jim, 2 January 2027).
- **A careful driver lets go from 36 units** (`SEEN_FROM`), before the ridge: past it the track runs downhill and a car can't stop. A player has to let go there too, on hearing the thud.
- It crosses on the back, not the front, where the track would close it in short of a gutter.
- The replay camera sees it, right of the results.

## Measured

With the game's own `Track`, `RaceCar` and `Autopilot`, for one to four lanes:

| | |
|---|---|
| Lap | 332 units (the Garage's is 276, the Back Yard's 383) |
| Robot, 3 laps | about 58 seconds |
| Lanes differ by | 0.08 with two, 0.13 with three, 0.15 with four |
| Holding space all the way | Flies off at the ridge |

The track keeps clear of itself, and a car can get going again from anywhere. From one corner above, 99% of the track is in plain sight for the replay. Not checked: whether the real models leave room for the cars.

## The path

It's in `scripts/roof_layout.gd`. The ramp's slope, way down, height and rounding are the constants `RAMP`, `DROP`, `PEAK` and `CREST` at the top. **Any steeper than 0.3 and a car arrives too slow to fly.**

## Art

**From Poly Haven,** CC0, about 27 MB. Jim approved it on 28 December 2026, and it's downloaded.

- Models at 1K (9 MB): `modular_metal_gutter` (for downpipes and brackets), `baseball_01`, `fishermans_hat`, `dry_branches_medium_01`
- Textures at 2K (18 MB): `roof_slates_03` for the roof, `red_brick` for the chimney

**The roof is grey slate,** not the red clay of the sketch, so the orange track stands out (Jim's choice).

**Already in the project:** `weathered_plank_siding` for the house's wall and `leafy_grass` for the lawn, both from the Back Yard's list, the football, the rubber duck and the `suburban_garden` sky.

**Made in Blender:** the roof, the wide gutters, chimney, aerial, dish, skylights, solar panels, a frisbee, and trees. Poly Haven's trees have millions of triangles.

## As built

- **The sky, hills, fields, trees and neighbours are drawn** by `tools/build_roof.gd` and `blender/roof.py`, with a pale haze. The garden panorama loomed over the house from up there. The camera sees 600 units far instead of 250, for the hills.
- `roof_slates_03` has a strip of metal along its top. `blender/roof.py` uses only the 26 rows below it.
- **The replay camera** hides nothing of the track, and about 97% of it is clear of the results of two cars. With four it wasn't checked.
- **The light** is baked for all four tracks (29 December 2026), with a sky strength of 0.9. The hills, trees and neighbours stay out of the baked light and carry the light of the shade themselves (`_shaded()`), or they'd go dark. The lawn is baked, coarsely.
- **Leaves are cards with a back of their own,** lit like the front (`leafy()` in `blender/roof.py`). Seen from behind, they were dark spikes.
- **On Low,** shadows reach only 60 units, so there are few or none in the replay. Otherwise the rails had ragged shadows of themselves.

## Still to do

- **Time it** on Dad's PC and the laptop. Its speeds on Jim's PC are in [performance.md](performance.md).
- **Listen to a landing.** It makes a knock.
- **Listen to the football's thud,** and watch it in a real race. Its speed on Low and two PCs aren't checked either.
- **The medal times were set without the football.**
