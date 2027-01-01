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

## The suds

The washer roars and shakes in its spin cycle, and suds come out of its door and creep over the floor, across all four lanes of the front straight. Built on 2 January 2027 (`scripts/suds.gd`).

| | |
|---|---|
| When | Once a race, in any lap but the last, so never in a 1-lap race. Once in 10 laps in a Free Ride |
| Set off by | The first car, 68 to 76 units before them: 3.5 to 4.9 seconds before it gets there |
| Timing | Shakes for 6.5 seconds. Suds come out after 1.3 and cover the lanes after 3.5. Slippery until 10.3, gone at 11.3 |
| What they do | Slippery like oil for 2 seconds (oil lasts 4), so it's over before the washer's door. White foam on the wheels, a little bluish and glossy, and "Suds on your tyres! Let go early" |
| Who meets them | Nobody twice. A car more than about 6 seconds behind the first misses them |
| The bots | All of them ease off. Easy and Normal still don't notice a player's oil |

Everything follows from the race clock and `crossings`, so all PCs and the replay agree.

**They look like wet foam** (2 January 2027; Jim had found the first look too much like snow): low see-through foam made of bubbles of four sizes, with clear ones sitting in it and a few floating up. `effects/suds.gdshader` draws it before everything else that's see-through. On Jim's PC the new look costs about the same as the old.

**They are mild.** The climb round the basket slows a slipping car by itself: bots that ignored them never crashed. A driver at all of the grip who lets go 0.2 seconds late does. Lasting 3 or 4 seconds, or lying 2.5 units nearer the bend, changed nothing for the bots. To bite, they'd have to lie before another bend, such as the one into the sink: Jim's choice. **Medal times can stay:** a simulated gold driver takes 22.60 seconds with suds and 22.68 without.

## Art

**From Poly Haven,** CC0, about 25 MB. Jim approved it on 28 December 2026.

- Models at 1K (12 MB): `all_purpose_cleaner`, `bleach_bottle`, `multi_cleaner_5_litre`, `drain_cleaner`, `plunger`, `WetFloorSign_01`, `plastic_container`, `plastic_crate_02`, `wall_clock`
- Texture at 2K (3 MB): `floor_tiles_06` for the floor, recoloured to the blue and white of the sketch
- Textures at 1K (11 MB), for the washing: `terry_cloth`, `waffle_pique_cotton`, `gingham_check`, `denim_fabric`

**Already in the project:** `wicker_basket_01`, `cardboard_box_01`, `plastic_broom`, `rubber_duck_toy`, `painted_plaster_wall`, `rough_linen`.

**Made in Blender:** the washer, dryer, sink, pipes, and the washing and socks.

## Still to do

- **Time it** on Dad's PC, the laptop and with four cars. Its speeds on Jim's PC are in [performance.md](performance.md).
- **Small flaw:** on Low, shadows are a little ragged close up.
- **Nobody has heard the washer's spin.**
- **The suds aren't tried** between two PCs, on the laptop or on Dad's PC. On Jim's PC the slowest frame with the washer going was 19.4 ms on High and under 18 on Low. One of 25 to 30 ms at the spill was seen once with each look on Low.
- **Small flaw:** seen close, a trace of ribs is left in the foam on the sides of the rails.
