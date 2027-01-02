# The Recording Studio

**Built on 2 January 2027.** Jim approved the layout from [this sketch](recording_studio_sketch.jpg), and then the look. Id `recording_studio`, tenth in the list. It unlocks the Tour Bus.

## The lap

A rock band's studio, with its gear set up and a control room behind a window.

1. The start line is at the front left, facing left, past a row of twelve guitar pedals.
2. Right, and along the left wall, behind the keyboard and guitars.
3. A loop in front of a guitar stack.
4. Behind the drums and back in, under the floor tom and behind the bass drum.
5. Left, and up round the kit.
6. Down beside it, under the crash cymbal, to the start.

Five bends turn left and five right, so all lanes are the same length. Changing one means changing another.

## The crash cymbal

Chosen by Jim, because it can be seen well in advance. How it behaves was Claude's suggestion. `scripts/crash_cymbal.gd`, with its numbers at the top.

| | |
|---|---|
| When | In half of the laps, by chance, and at least once. It begins when a car is 40 to 80 units before the cymbal |
| What it does | Four quick kicks of the bass drum in two beats (0.9 seconds), then it crashes and rocks smoothly along the track, there and back every 2 seconds, one edge and then the other down to the rails. It swings like that for 3 seconds, then dies away |
| A car it hits | Explodes on the spot, even with Sticky Tyres. Under half of top speed it only stops (Jim, 2 January 2027) |
| Bots | Work out whether an edge will be down as they arrive (`catches()`), and go while it's up. 2 hits in 80 tries, when the count began with a car about 20 units away, too near to stop. 1.5 seconds lost at worst |
| A driver who never looks | Is hit 3 times in 20 |

- **It hangs right over the middle of the track,** so it dips the same for every lane.
- It follows from the race clock and `crossings`, the same on every PC.

## Measured

| | |
|---|---|
| Lap | 290 units (the Back Yard's is 383) |
| Bot, 3 laps | about 47 seconds |
| Careful driver's lap | about 17 seconds |
| Lanes differ by | 0.07 at most |
| Medal times | 53.0, 50.0 and 46.6 seconds |

## The room

- `blender/recording_studio.py` makes it, `tools/build_recording_studio.gd` puts it together, and `tools/build_studio_prints.py` (needs Pillow) draws the posters, pedals and rugs. The bands are made up.
- **The sun stands in for the lamps at the front.** It shines through the walls and ceiling, so whatever hangs on them casts no shadow, and contact shadows are off: those ignore that setting.
- **The floor tom's legs** leave room for four lanes: two on the kit's side, one behind the track.
- From Poly Haven (CC0): `wood_floor` (2K, 6.6 MB) and `fabric_leather_01` (1K, 1.5 MB).

## Still to do

- **The light isn't baked:** that's for the eleventh round. Not known whether Godot's bake leaves out things that are set to cast no shadow. If the floor comes out dark or the shadows are back, take "Foam", "Hung_sail", "Door_door" and "Door_wood" out of `BAKED` in `tools/build_recording_studio.gd`.
- **After the bake, look again on Low** at two things. The track is one flat colour in the shade under the drums, so the lanes' barrier can't be seen there. The drum stool is nearly solid black.
- Not tried: the laptop, Dad's PC and four lanes on Low. Timings on Jim's PC are in [performance.md](performance.md).

## The path

It's in `scripts/recording_studio_layout.gd`.
