# Backlog

In suggested order. Tick items off here, and record any choices in [decisions.md](decisions.md).

## Questions for Jim

- Are 3 laps (35 to 40 seconds) long enough?
- Which look should the text and panels have? Jim isn't pleased with the current one and wants it more modern.
- Once two PCs work, should the robot stay, for playing alone?

## Start here: two PCs

One player can race a robot. Replace the robot with the other PC: see "Two PCs" below and the networking notes in [decisions.md](decisions.md#proposed-not-agreed-or-built). `RaceCar` and `Race` have nothing drawn in them, so the host can run them for both cars. Try it first as two headless copies on Jim's PC (never two copies with graphics), then on the real PCs.

Before that, or alongside it, **try the game on Dad's PC and the laptop**, because both could change the plan. Ask first.

## 1. Base game

- [ ] **Single-lane mode**, with ramming. The track model exists but is hidden, and has never been looked at. It also isn't in the light bake (only the dual track is), so its shading won't match. The two tracks occupy the same space, so they need separate bakes or another way to light them.
- [ ] **Two PCs:** (the race waits for both cars to finish, so decide what happens if a player leaves) host and join on the home network without typing an address. Either PC can host. Test on the real PCs, including the laptop on Wi-Fi.
- [ ] **A modern look for the text and panels.** Settle the font, colours and panel shapes before building menus, so everything that follows uses them.
- [ ] **Menus and display:** big, simple buttons for mode, host and join. Lap and position already show during the race; speed doesn't.
- [ ] **Graphics settings:** Low, Medium and High, changed in the game and remembered on each PC. See the next section.
- [ ] **Sound:** motor, rolling wheels, squeal, crash, explosion. (Not discussed with Jim yet.)
- [ ] **Apps for each PC:** one Linux app should cover both desktops and the ThinkPad, since all three run Arch Linux. Jim has approved downloading Godot's export templates: `Godot_v4.8-stable_export_templates.tpz`, 1.35 GB, from [Godot's official release](https://github.com/godotengine/godot/releases/tag/4.8-stable). Check it against the release's `SHA512-SUMS.txt`. Leave `addons/bake_cli` out.
- [ ] **Test on Dad's PC early.** Nothing has run on his R9 380 yet. It's also Linux with an AMD card, so `tools/offscreen.sh` and `tools/gpu_load.py` should work there. Ask before running anything on his PC. If it struggles, lower the render resolution first, then reflections and light haze.

- [ ] **Tune the driving, later:** letting go may slow the car slightly too much (Jim). It's `FRICTION` and `DRAG` at the top of `scripts/race_car.gd`. Run `tools/test_driving.gd` after any change.

## 2. Graphics settings: Low, Medium and High

Jim's request: choose between three levels in the game. **High** looks and runs like the approved look test. **Low** runs on Jim's ThinkPad X1 Carbon (5th Gen), so he can sit next to Dad at his desktop while they play.

- [ ] **Try the current scene on the laptop early.** It can't be judged from Jim's desktop, which has no built-in Intel graphics. `tools/offscreen.sh` needs KDE's `kwin_wayland` and `tools/gpu_load.py` reads AMD counters, so neither will work there as they are. Run the game normally with `-- --perf` instead. The result decides how far Low has to go.
- [ ] **High:** the settings in the look test today. Don't lower them to suit the laptop.
- [ ] **Low:** a steady 30 FPS on the laptop's 1080p screen is good enough. The laptop's Intel graphics are, on paper, very roughly 15 times slower than the RX 580, so switching off a few effects won't be enough. Likely needs Godot's simpler Compatibility renderer, a lower render resolution, cheaper or baked sun shadows, simpler models and smaller textures. Keep the baked bounce light: it is cheap and does most of the work for realism.
- [ ] **Medium:** somewhere between. Aim it at a steady 60 FPS on Dad's R9 380. That card has a little over half the RX 580's computing power, so High should land near 60 FPS there with nothing to spare. That's an estimate, so measure it.
- [ ] **Pick a sensible level on first run**, so Dad never has to open the settings.
- [ ] The level only changes looks. Physics, the cat and race results stay the same, because players may use different levels in one race.

Worth knowing: Godot chooses its renderer when the game starts. If Low uses Compatibility, changing to or from Low needs a restart, which the game can do itself. Compatibility shows baked light but has no reflections on the floor (SSR), background blur or light haze. See [Godot's renderer comparison](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html).

## 3. The cat (replaces the rubber duck)

Jim's request: replace the rubber duck in the living room with a cat that watches the cars go around the track and occasionally walks across it. The cat doesn't break the track, but a car that runs into its feet flies off.

- [ ] Remove the duck: `_put("rubber_duck_toy", ...)` in `tools/build_living_room.gd`. It sits inside the left-hand bend at (-7.4, 0, 8). It isn't part of the light bake, so no new bake is needed.
- [ ] Get a realistic, animated cat: sitting, watching, standing up, walking, stepping over the rails. Make it in Blender, or ask Jim before downloading one. Convincing fur that runs fast on old cards is the hard part.
- [ ] Head and eyes follow the cars.
- [ ] Now and then it walks across the track. Its paws land on or over the track without moving or damaging it.
- [ ] A car that hits a paw flies off, using the same crash, explosion and return as any other.
- [ ] Both PCs show the same cat in the same place, so the host decides when it walks.

To settle with Jim: how often it crosses, and whether players get a warning, such as a meow or the cat standing up. For scale, a real cat stands about 25 cm at the shoulder, or 2.5 units: more than three car lengths tall.

## 4. Known problems in the living room

- [ ] **Find out why the RX 580 dropped out.** Unknown. It had been under full load for about three minutes. No graphics errors in later short tests. Overheating of the main chip looks less likely if the fan was already at the 95% Jim sets in CoreCtrl, but power supply, driver and card age are all possible. If it happens in other games, suspect the hardware.
- [ ] **Rebake the bounce light.** The sun moved after the last bake, so bounced light is slightly wrong. Find a way that doesn't work the GPU hard: Blender's Cycles on the processor, or Godot on a software Vulkan driver (a system package, so ask first). A medium GPU bake is the fallback, with Jim's OK. Include the next two fixes in the same bake:
  - [ ] **Bright strip along the bottom of the bookshelf.** Coarse light samples land under the floor. Untested fix: in `_put`, for `wooden_bookshelf_worn`, duplicate the mesh and call `lightmap_unwrap(Transform3D.IDENTITY, 0.06)` before placing it.
  - [ ] **One shelf of books is too dark.** Untested fix: include the shelf books in the bake by dropping `false` from their `_put` call.
- [ ] **Uneven motion on the 100 Hz monitor.** 60 FPS doesn't divide evenly into 100 Hz, so it may look slightly jerky there. Consider a frame rate option, or run at 60 Hz.
- [ ] **Blue joint on the loop** is a plain rectangle. Give it a moulded shape.

## 5. After the base game

- [ ] **Custom toy race cars** in Blender, with separate wheels that turn. The current car is one solid piece. Give each player a distinct car.
- [ ] **Garage workshop:** track over workbenches, toolboxes and paint cans, with moody overhead lamps and a concrete floor.
- [ ] **Backyard:** track over a patio, garden beds and a paddling pool in late sun. Grass and plants are the hardest on older cards.
- [ ] **Choose the number of laps** at the start of a game. The default stays 3.
- [ ] **Environment choice** in the menu, once there is more than one.
- [ ] **Jumps** in a track.
- [ ] **Tidy up:** remove the look test once the game replaces it, and delete downloaded art nobody uses. Unused so far: `desk_lamp_arm_01`, `hanging_picture_frame_01`, `standing_picture_frame_01`, `plank_flooring_02`, `quatrefoil_jacquard_fabric`, `oak_veneer_01`, `lythwood_room`.

## Done

- [x] **Race replay, lap times and corner panel** (28 December 2026), as Jim asked: the race replays from the full-room angle until the next one starts, with lap times and totals. Track map, position and lap sit bottom left during a race, and messages bottom centre. Checked with headless tests, renders, and 60 FPS in the replay. Jim: "Looks fine", apart from the style of the text and panels.
- [x] Both cars finish and get a total time (28 December 2026).
- [x] **Dual-lane race against a robot** (28 December 2026): second car in its own lane, start line, countdown, 3 laps, winner, rematch. Checked with the headless test, whole races played by key press, renders, and 60 FPS with both cars crashing. Jim raced it a few times: the robot's difficulty "seems good".
- [x] **One car you can drive** (28 December 2026): hold space to go, slide and tip as a warning, fly off in bends or fall out of the loop, explode on the floor, and return after 2 seconds. Stalls roll back instead of crashing, and the crash camera keeps the car in view. Checked with a headless test, renders, and 60 FPS over a lap and two crashes. Driven and approved by Jim: "Feels great".
- [x] Chase camera through the loop. Jim: "the camera is fine in the loop".
- [x] Look test approved by Jim (28 December 2026).
- [x] Project under git and [on GitHub](https://github.com/Jimfarrugia/notwheels), public.
- [x] GPU pinned at 100%. Shadow blur replaced and frame rate capped: steady 60 FPS, about 48% real load.
- [x] GPU graph showing waves of 100%. Not a fault: a snapshot effect in the monitor. See [project.md](project.md#performance-where-it-stands-and-what-we-learned).
