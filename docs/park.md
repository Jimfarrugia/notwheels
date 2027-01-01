# The Park

**Built on 1 January 2027.** Jim approved the layout from [this sketch](park_sketch.jpg): "they're great", of this one and Baggage Claim's, and then the look from stills: "Yes, looks good". Id `park`, eighth in the list. It will unlock the Ice Cream Van, and nothing until that car is built.

## The lap

A children's play area in a public park, with a hedge and trees behind it.

1. The start line is at the front right, facing left. The track rises past the swings at the height of a seat.
2. Right, one and a quarter times round a rope pyramid, climbing and drawing in like the cone it is.
3. Across to the monkey bars, and snaking along underneath them, hung from the rungs.
4. Left, one and three quarter times down a spiral slide.
5. Under the monkey bars and through a concrete pipe.
6. Round the roundabout, and back to the start.

The turns cancel out: 450 degrees right round the pyramid against 630 left on the slide, and the other bends. Changing one means changing another.

## The swing

A swing sweeps across the track (suggested by Claude, chosen by Jim, 1 January 2027). `scripts/swing.gd`, with its numbers at the top. How it behaves was Claude's choice. Jim, after playing on 1 January 2027: "No complaints".

| | |
|---|---|
| When | About once in a three-lap race, when a car is 50 to 85 units away. Never in the first lap, because the start line is only 40 before it, so a race of one lap never has it |
| What it does | Creaks, swings back, and is over the track 2.5 seconds after the first creak. Three sweeps, 4.3 seconds apart, then it dies down. It creaks at every turning point: one creak rises as it swings towards the track, the other is lower and falls as it swings away |
| A car it hits | Flies off. One slower than 4 is only stopped, as with the other animals |
| Bots | Work out whether they'd arrive under the seat (`catches()`), and go between two sweeps. 4 hits in 720 tries |
| A driver who never looks | Is hit about 1 time in 5 |

- **The track runs 6 units to one side of where the swing hangs,** so it hangs clear at rest and only crosses on big swings.
- **The straight past it leans 18 degrees.** The seat moves in a circle, so over a flat track it would pass above the cars in the outer lanes. Now it clears the rails by 0.04 on all four tracks.
- That lean is set straight into `t._u`. **`Track.finish()` makes wide tracks lean less than asked:** 18 degrees gave about 9 with four lanes. Every baked level depends on that, so it was left alone. Mind it in new layouts.
- It follows from the race clock and `crossings`, the same for all lanes.
- **The chains have thicker stand-ins for their shadow,** `CHAIN_SHADE` in `tools/build_park.gd`. At their own width the shadow broke into streaks that came and went (Jim, 1 January 2027).
- **Sticky Tyres pressed a moment after a car has left the track do nothing,** and aren't used up. Jim met this where the monkey bars begin, which is where a car that holds space comes off. It stays like that (Jim, 1 January 2027: "Leave it").

## Measured

With the game's own `Track`, `RaceCar` and `Autopilot`, for one to four lanes:

| | |
|---|---|
| Lap | 415 units (the Back Yard's is 383) |
| Bot, 3 laps | about 64 seconds |
| Careful driver's lap | about 24 seconds |
| Lanes differ by | 0.06 at most |
| Slowest safe speed | about 12.5, under the monkey bars |
| Holding space all the way | Flies off before the monkey bars |
| The replay | 74% of the track in plain sight from (0, 39, 66) |

The track keeps clear of itself, a car that stops anywhere stays on, and it can get going again from anywhere.

## The room

- **The slide is made in `tools/build_park.gd`,** once for each track, because the track's tilt differs with its lanes. So are the slings under the monkey bars and the braces to the rope pyramid.
- From Poly Haven (CC0, 1K, about 22 MB): `painted_wooden_bench`, `metal_trash_can`, `street_lamp_02`, `wooden_bucket_01`, `playground_sand`, `rubberized_track`, `gravel_concrete_03` and `granular_concrete`.
- The sky's picture has houses in it, seen low down, as in the Back Yard.

## Still to do

- **The light for four lanes isn't baked:** the graphics card crashed during it on 1 January 2027, see [project.md](project.md#protect-jims-graphics-card). They borrow the two-lane light, and only the slide looks slightly darker, so it can wait.
- Not tried: the laptop, Dad's PC and four cars at once. Timings on Jim's PC are in [performance.md](performance.md).
- One slow frame of 38 ms turned up in a lap on High. It didn't come back in a second run, with the card at 125 W.

## The path

It's in `scripts/park_layout.gd`.
