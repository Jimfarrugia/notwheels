# The Back Yard

**Built on 28 December 2026.** Jim approved the layout from [this sketch](back_yard_sketch.jpg), "it looks good to me", and then how it looks, from stills: "Looks great." He and Dad have raced it. The track is exactly as planned below. What was built differently is under "As built".

## The lap

A fenced yard of about 136 units along the back fence and 90 deep, with the house on the right.

1. The start line is on a long straight across the lawn, 67 units. The dog rolls its ball across the track here.
2. The track turns right and runs 61 units towards the back fence: under a moving swing, then between the legs of the playset, under its own track.
3. It climbs through three quarters of a left turn behind the monkey bars.
4. It runs along the top of the monkey bars, 13 high, and over the playset's platform.
5. It goes down the slide and straight on across the pool, 45 units, lying on foam noodles at the surface.
6. It weaves between flower pots on the patio, then back to the start.

No vertical loop. It crosses itself once, so left and right turns cancel out and the lanes are the same length. Changing one bend means changing another.

## The dog

Decided by Jim: it gets up and rolls a tennis ball across the track, as the cat walks across in the living room. **A car that hits the ball flies off,** like one that hits the cat's paws.

Claude suggests: it pushes the ball across with its nose, steps over the track after it, and settles there until the next time. That way it never has to bring the ball back. Like the cat, everything must follow from the race clock and `crossings`.

**The model:** a rigged [German Shepherd](https://www.blendkit.com) by Paweł Wałasiewicz, who also made the cat. Jim approved it from its picture. Its licence is the same as the cat's, so **it isn't in the repository.** It's only on Jim's PC, in `.dog/german_shepherd_4k.blend` (6.8 MB).

- Blendkit id `d45d4039-660e-460d-b6e6-b3c2a4742a6c`, SHA-256 `3dcb9ae81ec0f6e6363c8ba55a5403955f8e09df7c4aef3915aa8347fc754268`. Add it to `tools/fetch_assets.py` as the cat is, when the level is built.
- Checked in Blender: 42 bones, with controls for each leg and the tail. No bone is named for the jaw. No ready-made movements. About 50,000 faces, and 4K textures for colour and bumps. Its fur is Blender hair, which the game can't use, so it needs layers like the cat's.

## Measured

With the game's own `Track`, `RaceCar` and `Autopilot`, for one to four lanes:

| | |
|---|---|
| Lap | 383 units (the Garage's is 276, the living room's 188) |
| Careful driver's lap | about 19 seconds |
| Robot, 3 laps | about 61 seconds (58 in the Garage, 38 in the living room) |
| Lanes differ by | 0.08 with two, 0.15 with three, 0.21 with four |
| Holding space all the way | Flies off in the first bend |
| Holding space down the slide | Reaches 34, against the usual top speed of 24, then flies off in the bend after the pool |

The track keeps clear of itself, and a car can get going again from anywhere. Not checked: whether the real models leave room for the cars.

## The path

```gdscript
const HI := 13.1     # on top of the monkey bars, and the playset's platform
const LO := 0.1

## Arc with a steady climb that eases in and out over the whole lobe: f0 to f1 is its share of the climb.
func climb(t: Track, cx: float, cz: float, r: float, a0: float, a1: float, f0: float, f1: float, bank: float) -> void:
	var n := roundi(deg_to_rad(absf(a1 - a0)) * r / Track.STEP)
	for i in n:
		var f := float(i) / n
		var a := deg_to_rad(lerpf(a0, a1, f))
		t._add(Vector3(cx + cos(a) * r, rise(lerpf(f0, f1, f)), cz + sin(a) * r), Vector3.UP, deg_to_rad(bank))
func rise(f: float) -> float:
	var e := 0.15   # share of the climb spent easing at each end
	var y := f * f / (2 * e) if f < e else (f - e / 2 if f < 1 - e else 1 - e - (1 - f) * (1 - f) / (2 * e))
	return lerpf(LO, HI, y / (1 - e))
func climb_line(t: Track, a: Vector2, b: Vector2, f0: float, f1: float) -> void:
	var n := roundi(a.distance_to(b) / Track.STEP)
	for i in n:
		var f := float(i) / n
		var p := a.lerp(b, f)
		t._add(Vector3(p.x, rise(lerpf(f0, f1, f)), p.y), Vector3.UP, 0.0)
func path(lanes: int) -> Track:
	var t := Track.new()
	t.line(Vector3(57, LO, 32), Vector3(-10, LO, 32))            # front straight, start line
	t.arc(-10, 24, 8, 90, 180, LO, LO, 11)                       # right
	t.line(Vector3(-18, LO, 24), Vector3(-18, LO, -37))          # through the swings, under the playset
	# left, three quarters of a turn, climbing behind the monkey bars
	var a := PI / 2 * 9
	var whole := a + 18 + 2 * a
	climb(t, -27, -37, 9, 0, -90, 0, a / whole, -14)
	climb_line(t, Vector2(-27, -46), Vector2(-45, -46), a / whole, (a + 18) / whole)
	climb(t, -45, -37, 9, -90, -270, (a + 18) / whole, 1, -14)
	t.line(Vector3(-45, HI, -28), Vector3(-10, HI, -28))         # along the monkey bars, over the platform
	t.line(Vector3(-10, HI, -28), Vector3(15, LO, -28))          # down the slide
	t.line(Vector3(15, LO, -28), Vector3(60, LO, -28))           # across the pool
	t.arc(60, -20, 8, -90, 0, LO, LO, 11)                        # right
	for i in 420:                                                # between the flower pots
		var f := i / 420.0
		t._add(Vector3(68 - 2.2 * (1 - cos(TAU * 2 * f)) / 2, LO, lerpf(-20, 22, f)), Vector3.UP, 0.0)
	t.arc(58, 22, 10, 0, 90, LO, LO, 14)                         # right
	t.line(Vector3(58, LO, 32), Vector3(57, LO, 32))
	t.finish(lanes, 10 if lanes < 3 else 20)
	return t
```

## Art

**From Poly Haven,** CC0, about 71 MB. Jim approved it on 28 December 2026, and it's downloaded. Anything else needs asking again.

- Models at 1K (34 MB): `wooden_picnic_table`, `plastic_monobloc_chair_01`, `planter_box_01`, `planter_box_03`, `planter_pot_clay`, `potted_plant_04`, `garden_hose_wall_mounted_01`, `garden_sprinkler_01`, `garden_gnome`, `watering_can_metal_01`, `trowel_01`, `compost_bags`, `shrub_03`, `shrub_04`
- Textures at 2K (37 MB): `leafy_grass`, `weathered_plank_siding`, `patio_tiles`, `square_tiles_03`

**Already in the project:** the `suburban_garden` sky, the rubber duck and the football.

**Made in Blender:** fences, the house's wall, the playset, pool, kennel, tennis ball, and the tree. Poly Haven's trees have 0.3 to 4.7 million triangles, far too many.

`leafy_grass` looks brown and scruffy for a mown lawn, so make it greener.

## As built

- The yard is 104 deep instead of 90, because the dog needs room to turn round by the front fence. Beyond the fences are hedges, trees and lawn.
- **The dog** lies with its nose near the ball, barks, pushes it, gets up, steps over the track after it, and lies down on the other side. The ball comes about 3 seconds after the bark. Its paws always clear the track and cars pass underneath, so only the ball is in the way.
- **The pool** is solid. Its shader works out the tiles you'd see through the water, so it's the same on Low. A car that lands in it explodes on the water.
- **Not used:** `shrub_03` and `shrub_04` (single sprigs, one with 27,000 triangles), the football (it looked like a rock) and most of `compost_bags`. Bushes, tree and flowers are cards of leaves from `blender/back_yard.py`.
- **The replay camera** sees 84% of the track, with cars about 11 pixels long. Jim: "The current replay is fine."
- **The light** is baked for all four tracks, with a sky strength of 1.1. The fences have coarser light samples, or they'd be a quarter of the bake.

## Still to do

- **Low freezes once** in a first run, for 0.15 seconds, at an explosion. The last commit moved `BLASTS` to where cars really land, by the swings and on the patio. That hasn't been timed. Measure it two or three times with the "first run on Low" command in [project.md](project.md#commands) and `--level=back_yard --abilities --perf`.
- **Time it** on Medium, on Dad's PC, on the laptop and with four cars, and how long it takes to load there.
- **Look at effects at a speed of 34** on the slide. The Great Scoot's flames probably run out a little early there.
- **Small flaws:** Low's lawn is flat with jagged shadows close up, and the dog's hind legs fold a little sharply as it lies down.
