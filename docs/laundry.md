# The Laundry

**Built on 28 and 29 December 2026.** Jim approved the layout from [this sketch](laundry_sketch.jpg), "I like the Laundry sketch", and then how it looks, from stills: "Looks right, go on". After the fourth round: "I'm happy with the new levels".

## The lap

A washer, a dryer and a sink side by side, pulled out from the wall, in a room of about 42 × 32 units.

1. The start line is on a long straight along the front of the machines, facing left.
2. The track turns left round a basket of washing, climbing to 4.
3. It crosses over its own start straight and drops through the washer's open door.
4. **Twice round the inside of the barrel,** further in each time.
5. Out through the back of the washer, which has its back panel off.
6. Along behind the machines, among lost socks and pipes.
7. Round the sink, and back to the front.

It crosses itself once, so left and right turns cancel out. Changing one bend means changing another.

**It goes in at the door and out at the back** because a track that winds round inside a barrel can't come out where it went in without crossing its own loops.

## The path

It's in `scripts/laundry_layout.gd`, and serves one to four lanes. Two faults in the plan's path made three and four lanes unfair, and are cured:

- The bends before and after the barrel now begin and end on the slant of the loops. Before, the track turned fully sideways and then kinked back.
- `_lean()` starts leaning before the bend into the door and stops after the one out of the back. Four lanes twist too sharply if they lean only in the bend: `tools/test_tracks.gd` allows 8 degrees, and they reach 7.3.

| | |
|---|---|
| Lap | 131 units, the shortest (the living room's is 188) |
| Bot, 3 laps | 26.7 seconds on Normal, 25.3 on Hard |
| Careful driver, 3 laps | 24.6 seconds |
| Lanes differ by | 0.01 with two, 0.07 with three, 0.16 with four |

**A car that stopped at the bottom of the barrel was stuck there for ever.** So a stalled car with a hill or a loop behind it is now drawn back over it, until there's room for a run-up (`BACK` in `scripts/race_car.gd`). The player still has to let go once. The first four levels drive exactly as before.

## As built

- `tools/build_laundry.gd` extends the Garage's script. `ground()` gives a great height inside the washer, so that no pillar stands there.
- `blender/laundry.py` also makes the blue and white floor, `assets/laundry/tiles.jpg`.
- A small lamp without shadows lights the barrel (`DrumLight`).
- A car that falls out of a loop lands in the barrel and explodes there after 2.5 seconds at most.
- **The light** is baked for all four tracks (29 December 2026), with a sky strength of 8. The first try came out nearly black in the barrel and behind the machines. What cured it:
  - The machines hide that corner from the windows on the left, so there's a third window, over the sink.
  - Godot dims a metal's reflections where its baked light is low, and the drum shows little else. `disable_specular_occlusion` turns that off.
  - The drum's front faced outwards, so its light was measured in the gap behind it.
  - The sun shone through the left wall, because a sheet only throws a shadow from its front. Both side walls now throw one from both sides. So there is less sun than in the first stills, and the basket stands in shade.
- **The replay** shows the whole track in the frame, 62% of it in plain sight. Jim doesn't mind the washer hiding the rest.
- The machines are called NOT DIRTY and NOT WET, Claude's joke. Jim: "It's fine for now".

## Art

**From Poly Haven,** CC0, about 25 MB. Jim approved it on 28 December 2026. Anything else needs asking again.

- Models at 1K (12 MB): `all_purpose_cleaner`, `bleach_bottle`, `multi_cleaner_5_litre`, `drain_cleaner`, `plunger`, `WetFloorSign_01`, `plastic_container`, `plastic_crate_02`, `wall_clock`
- Texture at 2K (3 MB): `floor_tiles_06` for the floor, recoloured to the blue and white of the sketch
- Textures at 1K (11 MB), for the washing: `terry_cloth`, `waffle_pique_cotton`, `gingham_check`, `denim_fabric`

**Already in the project:** `wicker_basket_01`, `cardboard_box_01`, `plastic_broom`, `rubber_duck_toy`, `painted_plaster_wall`, `rough_linen`.

**Made in Blender:** the washer, dryer, sink, pipes, and the washing and socks.

## Still to do

- **Time it** on Dad's PC, the laptop and with four cars. Its speeds on Jim's PC are in [performance.md](performance.md).
- **Small flaw:** on Low, shadows are a little ragged close up.
- [ ] **Suds get in the way** (1 January 2027), in the eleventh round. The washer shakes in its spin cycle and spills suds on the track, which are slippery like oil. Jim chose this from Claude's suggestions.
  - Oil and the Attic's web have most of what it needs: oil how it drives, and the web how every PC agrees on where it lies. It needs a look of its own.
  - **The bots don't notice oil,** and here one patch makes even Normal crash in 7 of 16 races. So every bot has to ease off on suds, or Easy and Normal change a lot. The Hard bot has learnt it since 1 January 2027 (`_gas_on_hard()` in `scripts/autopilot.gd`), Easy and Normal haven't.
  - Claude suggests: the front straight, across all lanes, once a race, with the shaking and its noise as the warning. Not in or just before the barrel.
