# The Attic

**Built on 28 and 29 December 2026.** Jim approved the layout from [this sketch](attic_sketch.jpg), "I like it", and then the room and its spider from stills: "Looks great". After the fourth round: "I'm happy with the new levels".

## The lap

Under the roof of a big old house: 78 units wide, with walls 11 high and the ridge at 39.

1. The start line is on a long straight along the front, facing left.
2. Up onto a table-tennis table that leans against the wall, right round on it, and down again.
3. **Down through the open hatch and up again,** with the lit landing of the floor below underneath.
4. Up an old mattress, turning left on it.
5. Off its top onto the big beam that spans the attic, about 7 up.
6. Left round the chimney, going down evenly, and over its own track.
7. Past the boxes, and a right turn back to the front.

It crosses itself once, so left and right turns cancel out. Changing one bend means changing another.

**The turn isn't on the sloping roof itself** because the inside of a roof leans over the room, so a car on it would hang upside down.

## The spider and its web

| | |
|---|---|
| Where | On the front straight, about 6 before the finish line |
| When | Once a race, always in the first lap. It rustles, and sets off when the first car is about 4 seconds away |
| Size | About 20 cm across its legs. A real house spider is about 7 |
| A car that touches it | Explodes on the spot, even with Sticky Tyres. Under half of top speed it only stops (Jim, 2 January 2027). The bot lets go for it from 30 units away, enough to stop from top speed. At 20, the Hard bot on Sticky Tyres sometimes arrived too fast and was hit |
| The web | Appears behind it across all lanes, and stays for the rest of the race |
| What it does | Drags a car towards a speed of 8 for 2 seconds, each time it crosses. With space held it settles at about 12, half the usual top speed. It can't get stuck |
| What it costs | 0.7 to 0.8 seconds a crossing |
| Rocket Boost | No help. The web holds it as strongly as any other car, and the boost keeps running out meanwhile. What's left works again afterwards. So a catch costs a boosted car 2.3 to 2.5 seconds |
| Sticky Tyres | No help |

**Jim agreed to these rules** on 29 December 2026. The numbers are `WEB_SPEED`, `WEB_PULL` and `WEB_LASTS` in `scripts/race_car.gd`. Down to 10 for 1.5 seconds would cost about 0.5 a crossing, and down to 6 for 3 about 1.3.

**How every PC agrees:** the spider is the level's animal, so it uses `crossings`, as the cat does. Where the web lies follows from the race clock and `crossings[0]`, so nothing new is sent. Each PC works out who runs into it, but only a car's own PC slows it. The replay keeps it for each tick.

**Why there:** before the table, a slow car still gets up. Before the hatch it would spoil the dive.

## Measured

With the game's own `Track`, `RaceCar` and `Autopilot`, for one to four lanes, without the web:

| | |
|---|---|
| Lap | 253 units (the living room's is 188, the Garage's 276) |
| Bot, 3 laps | about 46 seconds on Normal, 44 on Hard |
| Careful driver, 3 laps | about 40 seconds |
| Lanes differ by | 0.09 with two, 0.19 with three, 0.30 with four |
| Holding space all the way | Gets round the table, through the hatch and over the beam, then flies off at the chimney |

A car can get going again from anywhere.

## The path

It's in `scripts/attic_layout.gd`. The table and mattress slope by 34 degrees: any steeper and the bot creeps over the top of the table. `Track.line()` takes its lean in radians and `Track.arc()` in degrees.

## Art

**From Poly Haven,** CC0, about 40 MB. Jim approved it from pictures on 28 December 2026. The list is in `tools/fetch_assets.py`.

**Made in Blender:** the room, table-tennis table, mattress, carpet and dummy by `blender/attic.py`, and the spider by `blender/spider.py`. Its rustle is made by `tools/build_sounds.py`.

## As built

- **Three skylights** light the start, because the sketch's one small window left the room too dark.
- The beam is 9 cm lower than in the sketch, and the track stands on small pillars along it. The leaning bends dipped into it.
- **The light** is baked for all four tracks (29 December 2026), with a sky strength of 6. The first try left the start and the whole left side nearly black. What cured it:
  - `_glow()` in `tools/build_attic.gd`: an almost clear sheet across the room that glows faintly, only while baking. `GLOW` sets how much. It stays in the room, hidden, because baked light is given out by name.
  - Twenty pieces of furniture had `light_baking=1` in their `.import` files, so they got no baked light. It must be 2 for whatever is baked.
  - `_probes()` measures light along the track, as on the Roof.
- It's brighter than in the stills Jim approved, and the track is orange instead of red.
- **On Low the shadows must reach 80 units.** At 65 the back of the attic is falsely sunlit in the replay.
- The web is always drawn, fully clear until the spider lays it. Otherwise Low builds its shader mid-race and freezes.
- **The replay camera** has 90% of the track in plain sight, and 81% clear of the results of two cars.

## Still to do

- **Time it** on Dad's PC, the laptop and with four cars. Its speeds on Jim's PC are in [performance.md](performance.md).
