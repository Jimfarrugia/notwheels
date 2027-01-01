# Uluru

**Built on 2 January 2027.** Jim approved the layout from [this sketch](uluru_sketch.jpg), and then the look, from stills. Id `uluru`, twelfth in the list. It gives its cup and medals only, until the Ute is built.

**The magpie is still to come.** It's what will get in the way.

## The lap

The real Uluru in the last sun, seen from its sunset side.

1. The start line is on top of the rock at its left end, facing right. Seven hard bends along the top, the middle five of about 115 degrees.
2. Right, down over a red sand dune, and round to face left.
3. A loop, then four sweeping bends down to the ground.
4. Left, three quarters round a desert oak and over itself, and up the long climb to the left end of the rock.

The turns cancel out: changing one means changing another.

## Treated with care

- Uluru is sacred to the Anangu, and to Jim too, and the level celebrates it. Jim, 2 January 2027: "It's fine for the track to touch the rock in our game."
- Only plain flutes: no caves, no markings, nothing written, nobody on it. Keep it so.
- Nothing stands on it but the track's own posts.
- **Explosions leave a scorch mark on it,** as elsewhere. It isn't in the group "floor", so a car that lands on it rolls, and bursts only if it's still there after 2.5 seconds, as on furniture.
- The smaller rock is a sand dune. Trees are at most half as high as the rock: the build script refuses a taller one.

## The place

- **Everything is made in `tools/build_uluru.gd`, without Blender,** because the rock and dune must stay just under the track. `_find_room()` works out how high they may come, for 2 and 4 lanes. The script extends the Roof's, for its posts, sky, haze and light.
- The rock is drawn round a line, from its foot to that line, so its sides can be steep. Its flutes are `_rib()`, at three sizes. Across the top run the edges of its layers.
- Plants are spinifex mounds and rings, straw, grey bushes and twigs. They don't move. Low keeps 30% (`LOW_KEEPS`, `Grass.low`).
- The sun is low, 25 degrees up, from the front left. Low has its own strength for it.
- From Poly Haven (CC0, 1K, 4.7 MB): `red_sand` and `worn_rock_natural_01`.

## Measured

With the game's own `Track`, `RaceCar` and `Autopilot`:

| | |
|---|---|
| Lap | 302 units |
| Bot, 3 laps, with 1, 2 and 4 lanes | 48.1, 49.4 and 51.3 seconds |
| Careful driver's lap | about 18 to 20 seconds |
| Lanes differ by | 0.12 at most |
| Medal times | 57.0, 53.0 and 49.4 seconds |

## The magpie's place

For whoever builds it. Distances are along the track from its zero, as `Track.pose()` takes them, with 2 lanes.

| | |
|---|---|
| Crosses at | 222, at (-44.8, 0.4, 22.5), just as the bend round the oak begins. **Not at about 203 as in the sketch:** once a car is past 150, it can't stop before 212 |
| `SEEN_FROM` | 44. A car then stops between 213 and 219, within 4.7 seconds. With 36 it stops as late as 221.6 |
| Seen from | 178 and before: the camera looks over open sand at the oak |
| Speed there | Bot about 22 to 24, careful driver 18 to 23 |
| Flies | Across all lanes from the outside of the bend, where the oaks at (-60, 2) and (-68, -8) are a good place to sit, to the inside, over the oak at (-42, 30) |
| Free height | The track leans 14 degrees there. Overhead is free: the climb crosses 11 units before |
| Call | Starts about 2.5 to 3 seconds before it swoops, and carries 45 units: `unit_size` 25, as the swing's |
| First lap | 222 is far round the lap, so it can come in any lap |

## Still to do

- **The magpie and its call.** Jim gives a clip to start from for every new sound. The level's entry in `Level.all` has no animal yet.
- **The light isn't baked:** that's for the eleventh round. `environment_custom_energy` is the Roof's 0.9. The rock, dune and near sand have their light maps laid out, and the far plain, plants and oaks stay out.
- Not tried: the laptop, Dad's PC, Medium, four cars over the network, the abilities by hand, and how a crash on the rock looks. Timings on Jim's PC are in [performance.md](performance.md).

## The path

It's in `scripts/uluru_layout.gd`: the sketch's corners, worked out into lines and arcs.
