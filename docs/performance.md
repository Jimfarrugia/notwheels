# Performance: where it stands and what we learned

At 1080p on the RX 580, a full lap holds a steady 60 FPS. Frames take 8.5–10.4 ms when uncapped. Real GPU load was a steady 48% in Jim's own window. In the game with two cars, a lap averages 60 FPS (slowest single frame 20.5 ms). So do crashes with both cars exploding, and the replay (slowest 17.2 ms). The main menu averages 60 FPS too. How much is left over during an explosion hasn't been measured. A lap of the four-lane track with four cars also holds 60 FPS (slowest 16.7 ms), without explosions or the race screen. A whole race of four over the network, with every car crashing once and the race screen showing, averages 60 FPS (slowest 18.5 ms), and so does its replay (slowest 21.4 ms).

Jim's cars cost nothing noticeable: with the Great Scoot and Match Box racing, effects and all, a lap averages 60 FPS (slowest frame 21 ms), and so do crashes and the replay (slowest 17.7 ms). They're lighter than the die-cast car, which has the most detail of all. The five from his photos cost nothing noticeable either: the Batmobile against 007, and the Firebird against Chomper, average 60 FPS over a lap on High (slowest frame 22 ms), in crashes and in the replay (slowest 18 ms). With all eleven, a first run on Low is as before: slowest frame 36 ms in a lap and 51 in the replay. Not measured on Dad's card or the laptop.

The five newer cars' effects cost little too: 60 FPS on High (slowest frame 26 ms). A first run on Low held 30 FPS with each of them (slowest frame 36 ms in a lap, 52 in crashes and the replay). The PC was busy with other work, so those are rough.

With everything from 28 December 2026 in, abilities used and two crashes, on the RX 580:

| | Average | Slowest frame in a lap | Slowest in crashes and replay |
|---|---|---|---|
| High, Garage, Batmobile and 007 | 60 FPS | 24.7 ms | 17.8 ms |
| High, living room, Firebird and Chomper | 60 FPS | 17.2 ms | 19.3 ms |
| Low, first run, Garage | 30 FPS (its cap) | 34.3 ms | 34.5 ms |
| Low, first run, living room | 30 FPS (its cap) | 35.8 ms | 51.5 ms |

The two outdoor levels, two cars with abilities and two crashes, on the RX 580. **Neither has been timed on Dad's PC or on the laptop.** On Medium both are lighter than the living room, so they should suit Dad's card.

| | Average | Slowest frame in a lap | Slowest in crashes and replay | Card busy over a lap |
|---|---|---|---|---|
| High, Back Yard | 60 FPS | 24.4 ms | 19.9 ms | 54% |
| High, Roof | 60 FPS | 18.4 ms | 17.7 ms | 53% |
| Medium, Back Yard | 60 FPS | 17.5 ms | 17.9 ms | 37% |
| Medium, Roof | 60 FPS | 26.1 ms | 20.1 ms | 34% |
| Medium, living room, to compare | 60 FPS | 17.3 ms | 23.6 ms | 40% |
| Low, first run, Back Yard | 30 FPS (its cap) | 44.2 ms | 34.6 ms | 7% |
| Low, first run, Roof | 30 FPS (its cap) | 36.5 ms | 38.0 ms | 8% |
| High, four cars over the network, Back Yard | 60 FPS | 18.7 ms | 19.2 ms (replay) | |
| High, four cars over the network, Roof | 60 FPS | 19.3 ms | 19.9 ms (replay) | |

The PC was busy with other work, so single slow frames are rough. With the Roof's baked light, on 29 December 2026: High 60 FPS (slowest 18 ms), and a first run on Low at its 30 (slowest 35 ms).

The Laundry and the Attic, the same way, on 29 December 2026, with their baked light. Not timed on Dad's PC, on the laptop or with four cars:

| | Average | Slowest frame in a lap | Slowest in crashes and replay |
|---|---|---|---|
| High, Laundry | 60 FPS | 17.2 ms | 18.1 ms |
| Medium, Laundry (before the bake) | 60 FPS | 18.6 ms | 19.3 ms |
| Low, first run, Laundry | 30 FPS (its cap) | 37.6 ms | 34.4 ms |
| High, first run, Attic | 60 FPS | 17.6 ms | 17.7 ms |
| Medium, Attic (before the bake) | 60 FPS | 20.2 ms | 17.8 ms |
| Low, first run, Attic | 30 FPS (its cap) | 34.6 ms | 34.5 ms |
| High, Park (1 January 2027) | 60 FPS | 37.9 ms, once | 17.6 ms |
| High, Park, card held to 125 W | 60 FPS | 17.2 ms | 17.8 ms |
| Medium, Park | 60 FPS | 17.3 ms | 17.8 ms |
| Low, first run, Park | 60 FPS | 18.0 ms | 17.7 ms |
| High, Baggage Claim, 125 W | 60 FPS | 17.1 ms | 17.7 ms |
| Medium, Baggage Claim, 125 W | 60 FPS | 18.3 ms | 17.7 ms |
| Low, Baggage Claim, 125 W | 60 FPS | 17.7 ms | 17.7 ms |
| High, Recording Studio (2 January 2027, before the bake) | 60 FPS | 17.2 ms | 19.4 ms |
| Low, Recording Studio (before the bake) | 60 FPS | 17.8 ms | not measured |
| High, Server Room (2 January 2027, before the bake) | 60 FPS | 18.3 ms. 188 ms once, in the very first lap, never again | 50 ms in that run's replay |
| Low, Server Room (before the bake) | 60 FPS | 19.0 ms | not noted |
| High, Theme Park (before the bake) | 60 FPS | 19.3 ms. 36 ms once in a crash, before its models were made lighter | not noted |
| Low, Theme Park (before the bake) | 60 FPS | 17.5 ms | not noted |
| High, Uluru (before the bake) | 60 FPS | 19.1 ms | 19.4 ms |
| Low, Uluru (before the bake) | 60 FPS | 25.2 ms | 24.4 ms |
| High, Theme Park with the drop tower's ring, 125 W | 60 FPS | 18.3 ms | 27.1 ms, in a crash |
| Low, Theme Park with the ring, 125 W | 60 FPS | 19.1 ms | 18.2 ms |
| High, Uluru with the magpie, 125 W | 60 FPS | 17.2 ms | 18.1 ms |
| Low, Uluru with the magpie, 125 W | 60 FPS | 17.7 ms | 17.6 ms |

The built app is as fast as the project version: 60 FPS throughout, slowest frame 24 ms in a lap, the same GPU load, and the same picture.

On Dad's R9 380, with the same settings at 1080p: 58–59 FPS over a lap, 60 in the menu, crashes and replay. Slowest frame about 20 ms, apart from one of 60 ms the first time it ever ran. It peaked at 64°C and 121 W. High is right at the limit of his card. With sound and the new light it's the same: 58 FPS over a lap (slowest 30.6 ms) and 60 elsewhere.

The three levels, over a lap, two crashes and their replay (28 December 2026):

| | Where | Speed | Card busy over a lap |
|---|---|---|---|
| High | RX 580 | 60 FPS | 57% |
| Medium | RX 580 | 60 FPS | 40% |
| High | Dad's R9 380 | 58 FPS over the lap, 60 elsewhere | 99% |
| Medium | Dad's R9 380 | 60 FPS throughout, slowest frame 26 ms | 70% |
| Low | RX 580 | 30 FPS (its cap) | 5% |
| Low | Laptop | 30 FPS (its cap), 99% of frames within 37 ms, slowest 68 ms | Not measured |

On Dad's PC, Medium peaked at 68°C and 112 W, and High at 72°C and 125 W. A race of four over the network, with every car crashing once, holds 60 FPS on Medium (slowest frame 19.5 ms, replay 20.4 ms) and Low's 30 FPS cap (slowest 66.5 ms, replay 38.2 ms), both on the RX 580. Four cars haven't been timed on Dad's PC or the laptop. The laptop's longest test was about two and a half minutes.

- **High and Medium set off two explosions behind a dark screen as they start** (`_try_blasts()` in `game.gd`), for ten frames. On a new PC the first explosion froze the race for 0.32 seconds, and the first with one of Jim's cars for 0.36 more. The first of Jim's cars to be drawn cost up to 1.3 seconds just after GO, so the robot now drives one behind the menu. Since then: 0.1 seconds at worst, over all nine cars. **It also shows glue, oil, the rocket and the web on a car** (29 December 2026): on a new PC, the first use of each ability froze a race for up to 0.35 seconds, on every level.
- **Low gets ready behind a dark screen.** Compatibility builds each shader when it's first needed, then keeps it on disk. That froze the first race on the laptop for up to 1.7 seconds at a time, and could happen again after a graphics driver update. `_warm_up()` in `game.gd` now draws one of everything before the menu: every car, a blast with each of them with and without its flash, the race screen, and views from round the lap. **Anything new that first appears mid-race must be drawn there too.**
  - **It ends by looking down on the whole level, in every mix of flash, scorch mark and reflection.** Low builds a shader for each mix of those with each material. Without that view, the first explosion somewhere new froze the Back Yard for about 0.14 seconds and the Roof for up to 0.09. It works for every level by itself, and makes a first start up to 2 seconds longer on the RX 580.
  - Worst freeze in a first race: from 0.79 to 0.07 seconds on the RX 580, and from 1.7 to about 0.3 on the laptop. The laptop still hitches two or three times in that race: at the top of the loop, at a blast in the replay, and sometimes in the first crash. Drawing those views in the warm-up made no difference. The look from above came later and hasn't been tried there.
  - The very first start takes about 24 seconds on the laptop. Later ones take about 10 there, and 3 on the RX 580.
  - Godot's own shader files aren't the whole story. The driver also builds something for each new mix of light and material it draws, which is why a blast has to be drawn without its flash too.
- **What Low is up against:** the laptop runs High at 5 to 7 FPS and Godot's Mobile renderer at 7 to 18, but Compatibility at 26 to 31 before any cuts. After that it's nearly all pixels: 75% resolution took a frame from 30 to 21 ms. Curing the white flashes cost several of those in views of the whole room, so it went down to 67%. The heaviest view, the menu, now takes about 30 ms: there's nothing to spare for more in the room.
- **Low on the laptop since 1 January 2027,** at 58% resolution, without shine on the room and track, with a shadow map of 2048. Measured with the built app and no limit. FPS on average, and the slowest 1% of a lap's frames. The processor reached 81°C:

  | | Menu | A lap | Slowest 1% | Slower crash | Replay |
  |---|---|---|---|---|---|
  | Living Room | 54 | 66 | 18.5 ms | 62 | 48 |
  | Garage | 64 | 77 | 19.5 ms | 68 | 60 |
  | Back Yard | 56 | 67 | 18.4 ms | 57 | 52 |
  | Roof | 56 | 64 | 21.2 ms | 52 | 54 |
  | Laundry | 62 | 77 | 16.3 ms | 69 | 60 |
  | Attic | 53 | 66 | 26.5 ms | 52 | 53 |

  The Roof and Garage had one hitch each in their lap, of 49 and 74 ms. A shadow map of 1024 takes the Roof's lap from 64 to 69 FPS. The sky's reflection on the cars costs about half a millisecond. **So a new level has nothing to spare over these.** The rows above for Low, and everything below, are from before this, with the limit of 30.
- **Before that, Low on the laptop without its 30 FPS cap,** with the built app, on 29 December 2026. FPS on average, and the slowest 1% of a lap's frames. The processor reached 80°C:

  | | Menu | A lap | Slowest 1% | Replay |
  |---|---|---|---|---|
  | Living Room | 36 | 40 | 37 ms | 32 |
  | Garage | 45 | 51 | 26 ms | 43 |
  | Back Yard | 42 | 48 | 28 ms | 37 |
  | Roof | 38 | 40 | 37 ms | 39 |
  | Laundry | 42 | 47 | 36 ms | 41 |
  | Attic | 37 | 43 | 37 ms | 38 |
  | **Living Room, with three cuts** | 57 | 71 | 17.5 ms | 55 |
  | **Roof, with three cuts** | 71 | 82 | 16.4 ms | 67 |

  The three cuts: 50% resolution instead of 67%, no MSAA, and a sun shadow map of 1024 instead of 4096. 60 FPS needs 16.7 ms.
- **What each part of Low costs on the laptop,** in ms a frame, out of 23 to 34, in stopped races on the Living Room, Roof and Attic: resolution 67% rather than 50%, 4 to 8. MSAA 2 to 4. The sun's shadow 2 to 3 indoors, but 6 to 12 on the Roof, and a map of 1024 saves nearly all of it there. Glow 1 to 2, haze 1 to 3, the writing under 1, simpler shapes almost nothing.
- **What High spends on the RX 580,** out of 9.4 ms a frame behind the car: background blur 1.4, floor reflections 1.1, TAA 1.0, glow 0.4, haze 0.3, contact shading 0.3.
- **Split shadows go missing in Compatibility** near the camera when what casts them is far away, like the window wall. Low uses a single shadow map.
- **To check that a change didn't alter the picture,** compare the posed stills from `tools/track_shots.gd` and `tools/cat_shots.gd`. Two runs of the same code differ by at most about 0.07 out of 255. `--shots` runs on the real clock, so its moving stills always differ. To compare whole races, step old and new code headless with `--fixed-fps 60`.
- **Time whole laps by the clock.** An early figure of "70–90 FPS" came from Godot's own GPU timer. A real drive averaged 54 FPS, with drops to about 33.
- **Don't trust snapshot load graphs.** The card is at 100% while drawing each frame and 0% while waiting for the next, so btop shows false waves of 100%. `tools/gpu_load.py` reads the driver's exact counter.
- **Shadow blur was the big cost.** `light_angular_distance` on the sun cost up to 18 ms a frame and let light through walls. A fixed `shadow_blur` replaced it. Don't bring it back.
- **Two shadow splits instead of four** changed the lighting on the track. Compare pictures after any shadow change.
- **Filmic tone mapping** keeps the track properly orange. AgX turned it pink.
- **Call `reset_physics_interpolation()` after placing something, not before.** Otherwise it's drawn on its way from where it was. And a physics body's place comes back a hair off after each tick, so compare it with `is_equal_approx()`. Both together made the car twitch in the car menu.
- **Anything that moves needs `GI_MODE_DYNAMIC`.** Without it, a mesh gets no bounced light and turns black in shade.
- **Keep explosion materials loaded.** `Explosion.prepare()` builds them once at the start, so a blast never waits for its shaders.
- **Fine detail needs fine light samples.** Thin rails use 0.05 lightmap texels. Coarse ones look blotchy.
