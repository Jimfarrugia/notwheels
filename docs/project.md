# Not Wheels: project overview

A 3D toy car racing game for Jim and his dad to play together, each on their own PC in the same house.

This page is loaded into every session, so keep it short. The rest is read only when it's needed:

| Before you... | Read |
|---|---|
| choose or start work | [backlog.md](backlog.md) |
| change how something looks, plays, sounds or is worded | [decisions.md](decisions.md): search it for your topic. It's long |
| change code | [code.md](code.md): the list of files, and the section on your part |
| add or bake a car or level | [adding.md](adding.md) |
| run, test, time, build or bake | [commands.md](commands.md) |
| touch graphics, shaders, or anything drawn mid-race | [performance.md](performance.md) |
| work on a level | [garage.md](garage.md), [back_yard.md](back_yard.md), [roof.md](roof.md), [laundry.md](laundry.md), [attic.md](attic.md), [baggage_claim.md](baggage_claim.md), [park.md](park.md) or [recording_studio.md](recording_studio.md) |
| keep working while Jim is away, or stop | [away.md](away.md) |
| look up what was finished, and when | [history.md](history.md) |

**Status, 2 January 2027:** the game opens on a main menu. One player can race a robot, race the ghost of their own best run for medals, or just drive, and two to four PCs can race each other over the home network, one lane each, with the space bar. There are nine levels, the living room, the Garage, the Back Yard, the Roof, the Laundry, the Attic, Baggage Claim, the Park and the Recording Studio, and fifteen cars, thirteen of them chosen or designed by Jim. Beating the bot on a level opens the next one and wins cars, abilities or a song, and a cup for how hard it was. Cups on every level win a trophy, shown in the Collection. In the living room a ginger cat now and then walks across the track, and in the Back Yard a dog rolls its ball across it. On the Roof, a car going too fast flies off the ridge. In the Attic, a spider leaves a web that slows cars. In Baggage Claim, a person heaves a bag across the track. In the Park, a swing now and then sweeps across the track. In the Recording Studio, a crash cymbal now and then rocks down onto it. The Garage has a falling spanner, the Roof a football and the Laundry suds. Cars lean, tip, fly off, explode and come back. After a race, it replays on a loop from up in the corner of the room, with lap times. There is sound, and each PC can play its own songs. Three graphics levels suit Jim's PC, Dad's PC and the laptop, and each PC picks its own the first time. Jim and Dad have played it together twice. The second time was with everything here, on both their PCs: "The game plays well". The look on High is the one Jim approved in the look test ("very impressive", "quite satisfied with the look"). Medium is fine, and Low looks better than he expected.

## Why we're building it

Jim wants something he and his dad can enjoy together. His dad is a PC gamer but isn't comfortable with a mouse and keyboard and can't use WASD controls, so the game has to be fun with almost no controls.

## The game

- Each player has a toy car on a wild toy track and **holds space to accelerate**. That is the only control during a race.
- Take a corner too fast and the car flies off the track.
- **Races:** each player has their own lane, with a barrier between them. Two lanes now, up to four planned.
- **Solo:** Time Trial, 3 laps against the ghost of your best run, or an endless Free Ride on a single-lane track.
- A car that leaves the track tumbles, **explodes violently when it lands on the floor**, and returns to the track about 2 seconds later from a standstill (3 at first, until Jim tried 2).
- Running out of speed is never a crash in itself. A car that stalls rolls back and can try again. The only exception is a jump's gap, for the Theme Park to come: too slow, and the car falls in.
- Physics should look and feel somewhat realistic.
- The art style is realistic, and ambitious for the hardware.
- Several environments: living room first, then nine more that Jim has planned. In single player, beating the robot on a level unlocks cars and abilities. The plans are in the backlog.

## Constraints

| | |
|---|---|
| Jim's PC | Arch Linux (KDE, Wayland), Ryzen 7 5700X, 32 GB RAM, Radeon RX 580 4 GB. Two 1080p monitors, one at 60 Hz and one at 100 Hz |
| Jim's laptop | ThinkPad X1 Carbon 5th Gen: i5-6300U with built-in Intel HD 520 graphics, 8 GB RAM, 1080p 60 Hz screen, Arch Linux with Hyprland. For sitting next to Dad while they play. Runs the Low setting at about 60 FPS |
| Dad's PC | Arch Linux (KDE, Wayland), Ryzen 5 2600, 16 GB RAM, Radeon R9 380 4 GB by Gigabyte, 1080p monitor. Current Mesa driver with Vulkan 1.4. Confirmed on his PC on 28 December 2026 |
| Controls | Space only while racing. Dad can also manage 1 to 3 on the number pad, for the abilities planned after the base game. Menus must be simple too: big buttons, nothing to type if possible |
| Network | Two to four PCs on one home network, some of them possibly laptops on Wi-Fi. No internet play needed |
| Performance | Three graphics levels. High is the approved look test: 60 FPS at 1080p on the RX 580. Medium is for Dad's R9 380. Low aims for 60 on the laptop: a lap averages 64 to 77 there, the menu and replay 48 to 64. See [code.md](code.md#graphics-levels) |
| Delivery | A downloaded app for each PC. Not a web page |
| Pace | Jim is happy for this to take a long time. Quality matters more than speed |

### Protect Jim's graphics card

At 02:18:31 on 28 December 2026, about three minutes into a high-quality light bake, the RX 580 dropped off the PCIe bus and the PC had to be rebooted. The cause is unknown (see the backlog). **It happened again at 13:26:09 on 1 January 2027, in a medium bake:** the Park's four-lane one, after 69 seconds of load, the fourth bake in about eight minutes. Nothing else of ours was on the card. The last good reading was 72°C and 131 W.

- **Ask Jim before any long or full-load GPU job.** Since 1 January 2027, a normal light bake may start without asking when the PC is quiet. `tools/bake.sh` checks the card's load and heat, the processor and the memory, and refuses if the PC stays busy. Then ask him, and put `ASKED=1` in front once he says yes.
- Never raise `gi.quality` above `BAKE_QUALITY_MEDIUM` on this PC. Medium isn't safe either (see above). Most have finished. The living room's took 42, 47, 54 and 61 seconds for one to four lanes, at up to 66°C and about 105 W, with peaks near 159 W. The Garage's took 33, 44, 55 and 72 seconds, at up to 63°C and about 113 W, with peaks near 158 W, cooling down to 45°C between them. The Back Yard's took 32, 42, 49 and 59 seconds, at up to 61°C, with peaks near 159 W. The Roof's, Laundry's and Attic's took 16 to 45, 17 to 32 and 35 to 60 seconds, at up to 61°C, with peaks near 158 W.
- **Never two bakes at the same time** (Jim, 1 January 2027).
- Since then the card runs with a fast fan, "3D Fullscreen" and a power limit of 125 W instead of 155, set by Jim in CoreCtrl. Baggage Claim's five bakes then finished, at 62°C and 129 W at most. Not known yet whether that stops the crashes. Timings from before are from 155 W.
- Never run two copies of the game at once. That alone reached 154 W and 71°C.
- `tools/offscreen.sh` and `tools/bake.sh` take turns, even between checkouts, and refuse if a copy is open (`tools/gpu_turn.sh`). A copy started any other way isn't in that queue.
- Anything run with `--headless` (rebuilding the room, importing art, logic tests) doesn't touch the GPU. Checked.

## Easy to get wrong

- World scale is **1 unit = 10 cm**.
- **Generated files:** rooms, sounds, the logo and Jim's cars are made by scripts in `tools/` and `blender/`. Edit the script, never what it makes.
- **After a fresh clone or a pull,** import and rebuild the rooms before starting the game: see [commands.md](commands.md).
- **Check anything new in Low too,** and draw anything that first appears mid-race in `_warm_up()` and `_try_blasts()` in `game.gd`, or a first race freezes.
- **Every PC needs the same version** of the game, with the same lists of cars and levels, in the same order.
- **Never in git:** songs, the Clown Car's horn, the cat, the dog and Jim's photos.
- **`/tmp` is in memory** on Jim's PC. Put big files in `build/`, and delete them afterwards.
