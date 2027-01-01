# The Server Room

**Built on 2 January 2027.** Jim approved the layout from [this sketch](server_room_sketch.jpg), and then the look, from stills. Id `server_room`, ninth in the list. It unlocks KITT.

## The lap

A server room with a programmer's desk in it.

1. The start line is at the front, facing right.
2. Left, and up to the desk.
3. Behind the PC and back out, then past the keyboard and the hands of whoever is typing.
4. Down through both patch cabinets, with cables all round.
5. Left, along a row of racks.
6. Three quarters round a drum of cable, and over its own track.

The drum's bend goes the other way round, so the turns cancel out. Changing one means changing another.

## The rack door

Someone gets up from the desk, walks to the racks and opens a door right across the track. `scripts/rack_door.gd`, with its times at the top.

| | |
|---|---|
| When | Once or twice in a three-lap race, 1.5 times on average, and always in a race of one lap. They get up when a car is about nine seconds away |
| What it does | The handle clacks 5.9 seconds after they begin to get up. The door is in the way from about 2.1 seconds after that until 3.8 seconds after it. Then it's shut, and they go back and sit down |
| A car it hits | Explodes if it's fast, as with the bag |
| Bots | 0 hits in 300 tries, held up for 2.8 seconds at most |
| A driver who never looks | Is hit 96 times in 100 |

- **It's the last rack's door, one further along than in the sketch.** At the third, a car that lets go on the way down from the desk would roll into it.
- The door passes 0.04 above the rails. It and the chair are in the room, in the group "moves".
- The person is the one from [Baggage Claim](baggage_claim.md).

## Measured

| | |
|---|---|
| Lap | 261 units |
| Bot, 3 laps | about 40 seconds |
| Medal times | 47.0, 44.5 and 41.9 seconds, 1.5 of them for the door |
| Cables and cabinets | Hide no car up to 9 ahead, from the racing camera in four lanes |

## The room

- `blender/server_room.py` makes it, and `tools/build_server_room.gd` puts it together.
- The code on the monitor is a piece of the game's own `race_car.gd`, drawn by `tools/draw_code.py` in JetBrains Mono (OFL) and typed by `effects/typing_code.gdshader`.
- All 1,991 lamps are one mesh, and `effects/blink.gdshader` makes them blink.
- From Poly Haven (CC0, 14.4 MB): `office_notepads`, `fire_alarm`, `utility_box_01` and `oak_veneer_01`.

## Still to do

- **The light isn't baked:** that's for the eleventh round. `_probes()` in `tools/build_server_room.gd` says where a bake measures it.
- **Ask Jim, once he has played it,** whether once or twice in three laps is often enough.
- From close by on the left, the sitting person's sleeve has a fold with a hard edge at the armpit. It's in the shared `person.glb`, and doesn't show from the racing camera or the menu.
- Not tried: the laptop, Dad's PC, Medium and races between PCs. Nobody has heard the sounds in the game. Timings on Jim's PC are in [performance.md](performance.md).

## The path

It's in `scripts/server_room_layout.gd`.
