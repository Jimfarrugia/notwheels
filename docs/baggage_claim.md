# Baggage Claim

**Built on 1 January 2027.** Jim approved the layout from [this sketch](baggage_sketch.jpg): "they're great", of this one and the Park's, and then the look from stills, before the light was baked: "Yes, looks good". Id `baggage_claim`, seventh in the list. It unlocks the Firebird.

## The lap

A hall of about 114 x 122 units, with a low steel wall across it and the baggage handlers' side behind.

1. The start line is on a long straight across the front, facing left.
2. Right, and up over a row of other people's bags, to the height of the belt.
3. Through the rubber flaps and along a conveyor belt behind the wall, the covered part Jim asked for.
4. Out through the next flaps onto the carousel, and round it.
5. Back in through the flaps, climbing over its own track on more bags.
6. Down a steel chute for odd-sized baggage, back into the hall.
7. Across the front, and round to the start.

It crosses itself once, behind the wall, so left and right turns cancel out. Changing one bend means changing another.

- **The steel wall is only 80 cm high,** so that the replay can see behind it.
- **The track rides on the outer half of the belt and the bags on the inner half,** so a bag pulled off has to cross it.

## The person and the bag

Jim, 1 January 2027: a person pulls a bag off the belt, and it has to be avoided. They are a real scan in a cap, chosen by Jim from four. `scripts/bag_grab.gd`: the whole movement is the table `MOVES`.

| | |
|---|---|
| When | In half of the laps, by chance, and at least once: once or twice in a race of 3, 1.5 times on average (Jim, 2 January 2027; once in a race before that). It begins when a car is 46 to 66 units away |
| Every second time | The person heaves the bag back onto the belt, by the same moves the other way round, so that it can come again. Claude's idea, which Jim likes. He hasn't seen it move yet |
| The warning | A buzzer and a flashing lamp, suggested by Claude. Jim, after playing on 1 January 2027: "No complaints" |
| The bag | In the way from about 2.6 to 3.8 seconds after the buzzer, or 3.0 to 4.2 on its way back. It blocks each lane for about a second |
| A car that hits it | Explodes on the spot, even with Sticky Tyres on. Under half of top speed it only stops there (Jim, 2 January 2027) |
| Bots | Stop in front of it: 0 hits in 66 tries, 3.0 seconds lost at worst |
| A driver who never looks | Was hit 11 times in 22 |

- **For the Server Room,** which needs a person too: `assets/models/person/person.glb` has bones for hips, spine, chest, head, arms and legs. Fingers don't move. They were planned to be mostly turned away.
- "Male Hoodie Standing" by OverseerThuror, from BlenderKit, CC0 according to the uploader, 4.8 MB. It's a scan of a real man, and Jim agreed on 1 January 2027 that it may be public. `blender/person.py` takes out the logos and changes the colours, and only that result is in git. The original goes in `.person/`, which git ignores.

## Measured

With the game's own `Track`, `RaceCar` and `Autopilot`, for one to four lanes:

| | |
|---|---|
| Lap | 421 units (the Back Yard's is 383) |
| Bot, 3 laps | about 60 seconds |
| Careful driver's lap | about 22 seconds |
| Lanes differ by | 0.02 at most |
| Slowest safe speed | about 17, in the last bend |
| Holding space all the way | Flies off where the track comes out on the carousel |

The track keeps clear of itself, a car that stops anywhere stays on, and it can get going again from anywhere.

## The room

- **No glass above the steel wall,** only posts and a rail. A sheet across the whole picture costs too much on Low.
- The belts stand still, because the track stands on them.
- The hall is 114 x 122 and 46 high, so that the replay's camera at (0, 38, 66) is inside it.
- **Light samples on the track are 0.065 instead of 0.05** (`grain` in `tools/build_living_room.gd`), which leaves about a fifth less to bake. No difference seen. Light for things that move is measured at chosen places (`_probes()`), because the carousel is hollow.
- From Poly Haven (CC0, 11.9 MB): `security_camera_01`, `korean_fire_extinguisher_01`, `terrazzo_tiles` and `rubber_tiles`.

## The light bakes

All on 1 January 2027, with the card held to 125 W. No crash.

| | Time | Hottest | Peak |
|---|---|---|---|
| 1 lane | 21 s | 59°C | 126 W |
| 2 lanes | 29 s | 60°C | 125 W |
| 3 lanes | 35 s | 61°C | 124 W |
| 4 lanes | 43 s | 62°C | 129 W |

## Still to do

- Not tried: the laptop, Dad's PC and four cars at once. Timings on Jim's PC are in [performance.md](performance.md). Low wasn't timed as a first run.
- How much of the track the replay sees since its camera moved.

## The path

It's in `scripts/baggage_claim_layout.gd`.
