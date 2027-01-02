# The Garage

**Built on 28 December 2026.** Jim approved the layout from [this sketch](garage_sketch.jpg), "I like it", and then how it looks, from stills. Not raced on Dad's PC or the laptop yet.

## The lap

A garage of 66 × 52 × 26 units, with the big door open at the front and low sun coming in through it.

1. The start line is on a long straight across the open door, the place for Rocket Boost.
2. The track climbs along the left wall, then circles once round a stack of tyres, up to the workbench.
3. It weaves through the mess on the bench: through a cardboard box with its ends cut out, between paint tins, under a saw lying across the track, and past the vice.
4. It leaves the end of the bench and goes down round an oil drum, two and a quarter turns, then back to the door.

No vertical loop and no animal: Jim doesn't need them here. Since 1 January 2027 he does want something to get in the way: see "The spanner".

**The circle on the way up is there for fairness.** Lanes are only the same length if the track turns left as much as right, so it cancels out the spiral. Changing one means changing the other.

## The spanner

A combination wrench on the pegboard shakes loose, clangs down on its end behind the track, topples, and hops across. It rests on the front of the bench. Built on 2 January 2027 (`scripts/spanner.gd`).

- Over the track from about 2.1 to 3.1 seconds after it shakes loose. A car that hits it explodes on the spot, even with Sticky Tyres, or only stops under half of top speed (Jim, 2 January 2027). A flying car goes through it.
- Once in every race, Time Trial too, on any lap. In a Free Ride once in 10 laps, back on its hook each time.
- It falls when a car is some 4 seconds away. A careful driver lets go from 30 units.
- The clatter is the warning.
- The wrench on the pegboard hangs at x 1.25, not 3.4: it crosses in the widest gap between the things on the bench.

## Measured

With the game's own `Track`, `RaceCar` and `Autopilot`, for one, two and four lanes:

| | |
|---|---|
| Lap | 276 units (the living room's is 188) |
| Careful driver's lap | about 16 seconds |
| Robot, 3 laps | about 58 seconds (38 in the living room) |
| Lanes differ by | 0.06 with two, 0.14 with four |
| Holding space all the way | Flies off in the first bend |

The track keeps clear of itself, and a car can get going again from anywhere. Not checked: whether the real models leave room for the cars. `tools/test_tracks.gd` will tell.

## The path

`HI` is 9.1, just above the bench, and `LO` is 0.1. The bench top is 9 high, from x -15 to 15 and z -26 to -19.

```gdscript
t.line(Vector3(23, LO, 19), Vector3(-21, LO, 19))            # past the door, start line
t.arc(-21, 12, 7, 90, 180, LO, LO, 14)                       # right
t.line(Vector3(-28, LO, 12), Vector3(-28, 1.6, -15.5))       # along the left wall
t.arc(-22, -15.5, 6, 180, 630, 1.6, HI, 20)                  # right, one and a quarter turns up
t.line(Vector3(-22, HI, -21.5), Vector3(-14, HI, -21.5))
for i in 260:                                                # weaves through the mess
	var f := i / 260.0
	t._add(Vector3(-14 + 26 * f, HI, -21.5 - 1.2 * (1 - cos(TAU * 2 * f)) / 2), Vector3.UP, 0.0)
t.line(Vector3(12, HI, -21.5), Vector3(14, HI, -21.5))
t.arc(14, -17.5, 4, -90, 0, HI, HI, 12)                      # right, off the end of the bench
t.arc(22.5, -17.5, 4.5, 180, -630, HI, LO, -20)              # left, two and a quarter turns down
t.line(Vector3(22.5, LO, -13), Vector3(23, LO, -13))
t.arc(23, -7, 6, -90, 0, LO, LO, 12)                         # right
t.line(Vector3(29, LO, -7), Vector3(29, LO, 13))
t.arc(23, 13, 6, 0, 90, LO, LO, 12)                          # right
t.finish(lanes, 10 if lanes < 3 else 20)
```

## Art

**From Poly Haven,** CC0. Jim has approved downloading these, about 93 MB.

- Models at 1K (56 MB): `bench_vice_01`, `old_drill_press`, `metal_toolbox`, `cardboard_box_01`, `cross_pein_hammer`, `adjustable_wrench`, `combination_wrench`, `pliers`, `screwdrivers_02`, `ratchet_wrench`, `measuring_tape_01`, `Drill_01`, `hand_plane_no4`, `handsaw_wood`, `small_oil_can_01`, `oil_tin`, `spray_paint_bottles`, `cleaner_tin_01`, `can_rusted`, `barrel_03`, `old_tyre`, `metal_tool_chest`, `steel_frame_shelves_01`, `metal_jerrycan_green`, `ladder_sectioned_01`, `plastic_broom`, `hand_truck`, `cement_bag`, `mounted_fluorescent_lights`
- Textures at 2K (37 MB): `garage_floor`, `concrete_block_wall`, `wooden_garage_door`, `plywood`

**Made in Blender:** the room, the open door, the workbench, the pegboard behind it and the cardboard box with its ends cut out.

## As built

- The bench is 1 unit deeper towards the room than planned, to fit loose tools in front of the track. The path is exactly as planned.
- The shelves are squeezed to about half their depth, to leave room for the track.
- **The replay camera** sees 86% of the track, the most a search of the room found. The tyres, the drum and the box hide the rest.
- On Low it has slightly fewer triangles than the living room, but more separate objects in the menu's view (600 against 389).
- **The light** is baked for all four tracks (28 December 2026), with a sky strength of 4.5. A first bake at 2 left the shade too dark. The inside of the cardboard box is still dark, because hardly any light gets in. If that bothers anyone, put a small lamp in the box: that needs no bake.

## Still to do

- **Try it on the laptop and Dad's PC,** and time how long it takes to load there. Other PCs wait 30 seconds for one that is loading a level (`Link.PATIENCE`).
- **Time four cars here.**
- **Listen to the spanner's clatter,** and watch it fall in a real race.
- **The spanner in the replay** is small, and in sight for only about two thirds of its time over the track.
- **The medal times were set without the spanner.** Baggage Claim's got 1.5 seconds more for its bag. Jim hasn't decided.
- **The spanner isn't tried** between two PCs or on Dad's PC.
