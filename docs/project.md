# Not Wheels: project overview

A 3D toy car racing game for Jim and his dad to play together, each on their own PC in the same house.

- What has been agreed, and why: [decisions.md](decisions.md)
- What is left to do: [backlog.md](backlog.md)

**Status, 28 December 2026:** the look test is finished and Jim approved it ("very impressive", "quite satisfied with the look"). It is a furnished living room with a full track and two cars that drive themselves. There is no gameplay yet: no player control, crashes, networking, sound or menus.

## Why we're building it

Jim wants something he and his dad can enjoy together. His dad is a PC gamer but isn't comfortable with a mouse and keyboard and can't use WASD controls, so the game has to be fun with almost no controls.

## The game

- Each player has a toy car on a wild toy track and **holds space to accelerate**. That is the only control during a race.
- Take a corner too fast and the car flies off the track.
- **Single-lane mode:** both cars share one lane. Accelerating into the back of the other car knocks it off.
- **Dual-lane mode:** each player has their own lane, with a barrier between them.
- A car that leaves the track tumbles, **explodes violently when it lands on the floor**, and returns to the track about 3 seconds later from a standstill.
- Physics should look and feel somewhat realistic.
- The art style is realistic, and ambitious for the hardware.
- Several environments: living room first, then a garage workshop and a backyard.

## Constraints

| | |
|---|---|
| Jim's PC | Arch Linux (KDE, Wayland), Ryzen 7 5700X, 32 GB RAM, Radeon RX 580 4 GB. Two 1080p monitors, one at 60 Hz and one at 100 Hz |
| Jim's laptop | ThinkPad X1 Carbon 5th Gen: built-in Intel HD 620 graphics (HD 520 on some models), 1080p screen. Operating system not known. For sitting next to Dad while they play. Must run the Low setting. Not tested yet |
| Dad's PC | Arch Linux (KDE, Wayland), Ryzen 5 2600, 16 GB RAM, Radeon R9 380 4 GB by Gigabyte, 1080p monitor. Current Mesa driver with Vulkan 1.4. Confirmed on his PC on 28 December 2026 |
| Controls | Space only while racing. Menus must be simple too: big buttons, nothing to type if possible |
| Performance | Three graphics levels. High is the approved look test: 60 FPS at 1080p on the RX 580. Low must hold a steady 30 FPS on the laptop |
| Network | Two PCs on one home network, one of them possibly a laptop on Wi-Fi. No internet play needed |
| Delivery | A downloaded app for each PC. Not a web page |
| Branding | Original cars and track only. No Hot Wheels names or logos |
| Pace | Jim is happy for this to take a long time. Quality matters more than speed |

### Protect Jim's graphics card

At 02:18:31 on 28 December 2026, about three minutes into a high-quality light bake, the RX 580 dropped off the PCIe bus and the PC had to be rebooted. The cause is unknown (see the backlog).

- **Ask Jim before any long or full-load GPU job.** That includes every light bake.
- Never raise `gi.quality` above `BAKE_QUALITY_MEDIUM` on this PC. Medium bakes took 27–37 seconds and finished every time.
- Never run two copies of the game at once. That alone reached 154 W and 71°C.
- Anything run with `--headless` (rebuilding the room, importing art, logic tests) doesn't touch the GPU. Checked.

## Stack

| Part | Choice |
|---|---|
| Engine | Godot 4.8 stable, Forward+ renderer on Vulkan, at `~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64` |
| Language | GDScript |
| Modelling | Blender 5.2.2, scripted in Python, at `~/.local/opt/blender-5.2.2-linux-x64/blender` |
| Furniture, textures, sky | [Poly Haven](https://polyhaven.com), CC0 |
| Toy car | [Khronos ToyCar](https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/ToyCar), CC0, by Guido Odendahl and Eric Chadwick. The blue car is a recoloured copy |

Code: <https://github.com/Jimfarrugia/notwheels>, public, so keep private details out of it.

Not installed: Godot's export templates (needed to make the apps, and Jim has approved the download), and a software Vulkan driver (one way to bake without the GPU).

## How it fits together

World scale is **1 unit = 10 cm**. The room is 60 × 50 × 26 units, a car is 0.78 long, a lane is 0.52 wide, and the lap is 188 units (18.8 m).

| File | What it does |
|---|---|
| `scripts/track.gd` | A closed track: an evenly sampled centre line, plus the plastic built around it. `pose(s, offset)` gives the position at any distance. Meant to drive the real physics too |
| `scripts/living_room_layout.gd` | The living room's track path. The single and dual tracks both come from it |
| `scripts/toy_car.gd` | Builds the car, its paint and its contact shadow |
| `blender/living_room.py` | Models walls, windows, curtains, skirting and rug into `assets/room/room.glb` |
| `tools/build_living_room.gd` | Places furniture, track and lights, and saves `environments/living_room.scn`. **Edit this, not the `.scn`: rebuilding overwrites it** |
| `environments/living_room.lmbake`, `.exr` | Baked bounce light |
| `addons/bake_cli/` | Presses the editor's bake button, because Godot has no command-line bake |
| `look_test.gd`, `look_test.tscn` | The self-driving demo. Currently the main scene |
| `look_test_stills/` | Renders of the current look |

The room is lit by one real-time sun with shadows. Bounced light is baked. Small and leafy props take light from probes instead of the bake.

## Commands

Run these from the project folder. `environments/living_room.scn` isn't in git because every rebuild rewrites 30 MB. After a fresh clone, run the import command and then the rebuild command before starting the game.

```bash
# Run the demo (Space changes view, Escape quits)
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --path .

# Rebuild the room after changing the build script or track. No GPU, about 6 seconds
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/build_living_room.gd

# Remodel the room shell. Then import and rebuild
~/.local/opt/blender-5.2.2-linux-x64/blender -b --factory-startup -P blender/living_room.py
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . --import

# Speed test, and one still per view, on a hidden display (about 15 seconds each)
tools/offscreen.sh -- --perf
tools/offscreen.sh -- --shots=/absolute/existing/folder

# True GPU load of the game while it is running
tools/gpu_load.py

# Bake bounced light. ASK JIM FIRST
tools/bake.sh

# Download the art again, with checksums (the toy car has none)
python3 tools/fetch_assets.py
```

A bake is needed after changing baked objects, the track shape or the sun. Moving probe-lit props doesn't need one.

## Performance: where it stands and what we learned

At 1080p on the RX 580, a full lap holds a steady 60 FPS. Frames take 8.5–10.4 ms when uncapped. Real GPU load was a steady 48% in Jim's own window.

- **Time whole laps by the clock.** An early figure of "70–90 FPS" came from Godot's own GPU timer. A real drive averaged 54 FPS, with drops to about 33.
- **Don't trust snapshot load graphs.** The card is at 100% while drawing each frame and 0% while waiting for the next, so btop shows false waves of 100%. `tools/gpu_load.py` reads the driver's exact counter.
- **Shadow blur was the big cost.** `light_angular_distance` on the sun cost up to 18 ms a frame and let light through walls. A fixed `shadow_blur` replaced it. Don't bring it back.
- **Two shadow splits instead of four** changed the lighting on the track. Compare pictures after any shadow change.
- **Filmic tone mapping** keeps the track properly orange. AgX turned it pink.
- **Fine detail needs fine light samples.** Thin rails use 0.05 lightmap texels. Coarse ones look blotchy.
