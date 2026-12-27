# Backlog

In suggested order. Tick items off here, and record any choices in [decisions.md](decisions.md).

## Questions for Jim

- How do the menu, the logo and the new writing on the screen look to you?
- What else should Settings have, besides full screen, volumes and graphics levels?
- Are 3 laps (35 to 40 seconds) a good default?

## Start here: the laptop

Jim agreed this order on 28 December 2026: sound, then the laptop and graphics levels, then the new tracks, then apps. He then asked for sound, tracks and apps to be done side by side, so what's left is the laptop and graphics levels. How to reach the laptop isn't known: ask Jim.

Jim and Dad played it together on 28 December 2026: "Plays well and the sound is good". A copy of the game is in `~/Games/notwheels` on Dad's PC, with an entry in his app menu (`~/.local/share/applications/notwheels.desktop`). Both PCs need the same version, so ask Jim, then copy the latest one over first.

## 1. Base game

- [x] **Sound:** built on 28 December 2026. See Done.
- [ ] **Laptop, then graphics settings:** Low, Medium and High, changed in the game under Settings and remembered on each PC (`user://settings.cfg` already remembers full screen). See the next section. The laptop is also the first test over Wi-Fi: both desktops use cables.
- [ ] **Apps for each PC:** `tools/build_app.sh` makes one Linux app for all three PCs, and it runs on Jim's. See "Putting the app on a PC" in [project.md](project.md#putting-the-app-on-a-pc). Left to do:
  - [ ] Try it on Dad's PC and on the laptop. Both need the same version, so rebuild and copy it to every PC together.
  - [ ] Replace the menu entries on Jim's PC and Dad's, which start the project version. Ask Jim first.
- [ ] **Three and four players in the game.** Their tracks are ready, and solo races already use the single lane. `game.gd` keeps one `track` because one and two lanes share a path. Three or four need `LivingRoomLayout.track(lanes)`, and the cars, robot, race screen and start line made again from it. See "Up to four players" in section 6.

## 2. Graphics settings: Low, Medium and High

Jim's request: choose between three levels in the game. **High** looks and runs like the approved look test. **Low** runs on Jim's ThinkPad X1 Carbon (5th Gen), so he can sit next to Dad at his desktop while they play.

- [ ] **Try the current scene on the laptop early.** It can't be judged from Jim's desktop, which has no built-in Intel graphics. `tools/offscreen.sh` needs KDE's `kwin_wayland` and `tools/gpu_load.py` reads AMD counters, so neither will work there as they are. Run the game normally with `-- --perf` instead. The result decides how far Low has to go.
- [ ] **High:** the settings in the look test today. Don't lower them to suit the laptop.
- [ ] **Low:** a steady 30 FPS on the laptop's 1080p screen is good enough. The laptop's Intel graphics are, on paper, very roughly 15 times slower than the RX 580, so switching off a few effects won't be enough. Likely needs Godot's simpler Compatibility renderer, a lower render resolution, cheaper or baked sun shadows, simpler models and smaller textures. Keep the baked bounce light: it is cheap and does most of the work for realism.
- [ ] **Medium:** somewhere between. Aim it at a steady 60 FPS on Dad's R9 380. That card has a little over half the RX 580's computing power, and High measured 58–60 FPS there with nothing to spare.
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
- [ ] **Uneven motion on the 100 Hz monitor.** 60 FPS doesn't divide evenly into 100 Hz, so it may look slightly jerky there. Consider a frame rate option, or run at 60 Hz.
- [ ] **Thin bright line along the foot of the bookshelf.** Finer light samples shrank it from about half the height of the plinth to a sliver, but didn't remove it. Only worth another go when the room is next baked.
- [ ] **One book under the dual track's climb** reaches 2 to 5 mm into the plastic at its edge, 52 along the lap. Moving that pile a little would fix it. No bake needed.
- [ ] **Blue joint on the loop** is a plain rectangle. Give it a moulded shape.

## 5. After the base game

- [ ] **Custom toy race cars** in Blender, with separate wheels that turn. The die-cast car is one solid piece. Give each player a distinct car. Jim's own designs are in section 6.
- [ ] **Garage workshop:** track over workbenches, toolboxes and paint cans, with moody overhead lamps and a concrete floor.
- [ ] **Backyard:** track over a patio, garden beds and a paddling pool in late sun. Grass and plants are the hardest on older cards.
- [ ] **More maps in the menu:** the step is there (`MAPS` in `scripts/menu.gd`) but doesn't do anything yet, and the choice isn't sent to the other PC. Finish it with the second map.
- [ ] **Jumps** in a track.
- [ ] **Tidy up:** remove the look test once the game replaces it, and delete downloaded art nobody uses. Unused so far: `desk_lamp_arm_01`, `hanging_picture_frame_01`, `standing_picture_frame_01`, `plank_flooring_02`, `quatrefoil_jacquard_fabric`, `oak_veneer_01`, `lythwood_room`.

## 6. Jim's ideas for after the base game

Jim's requests, 28 December 2026. Not started. Do these once the base game is ready.

### Special abilities

Each can be used once per race, with 1 to 3. Both sets of keys must work: Dad will use the number pad, and Jim's keyboard doesn't have one, so he'll use the number row. Make the number pad work with Num Lock off too.

- [ ] **Rocket Boost:** a short burst of super speed.
- [ ] **Sticky Tyres:** for a few seconds the car can't come off the track.
- [ ] **Oil Slick:** puts oil on the other player's track at this spot. For a few seconds they slow down much less when they let go.

### Collection

- [ ] The screen is built and shows every car in the game. It needs locked and unlocked cars, and the abilities.

### Single-player progression

- [ ] Beat the robot on a map to earn a new car, an ability, or both.

### New cars

They should look as described here.

- [ ] **Their own sounds** (Jim): exhaust backfire and spitting flames for the Not Rod, sparks and lightning for the Great Scoot. Every car has the same engine for now.
- [ ] **Not Rod:** a black hot rod with flames painted on the sides and a ridiculously large exhaust system poking out of the back. Lots of pipes: from behind, the exhaust should be most of what you see. **In the game** (28 December 2026), with 16 pipes. Waiting for Jim to judge it before the other three are modelled in the same style.
- [ ] **Great Scoot:** the Delorean from *Back to the Future*. Near top speed it leaves a trail of blue flames behind the wheels, with blue and white lightning or sparks around them. The flames and lightning are written (`scripts/speed_effect.gd`). The car isn't modelled yet.
  - [ ] Its song (Jim): "The Power Of Love" unlocks with the Great Scoot. It plays first in the next race after that, then joins the usual shuffle whenever that player is driving the Great Scoot. It never plays before then or with other cars. The file is already on both desktops, in `music/great_scoot/`, and `scripts/music.gd` ignores it for now.
- [ ] **Kind Man Van:** a dirty white panel van with "Free Candy" crudely painted on both sides and a bloody handprint on the rear.
- [ ] **Match Box:** literally a box of matches, with toothpicks for axles and buttons for wheels. The match heads are at the rear of the box and look like they're igniting near top speed. The fire is written (`scripts/speed_effect.gd`). The car isn't modelled yet.

### To settle with Jim before building these

- **Do abilities apply in two-player races,** and does each player need to have unlocked them?
- **More maps come first:** progression needs the garage and backyard, or one car per robot difficulty in the living room.

### Up to four players

- [ ] Multiplayer for up to 4 players, so up to 4 lanes in the track. Jim's request, 28 December 2026.

What it touches:

- **Track:** built and baked for three and four. See section 1.
- **Network:** `scripts/link.gd` pairs exactly two PCs. It needs to keep track of several, and to settle what happens when one of them drops out.
- **Race and screen:** `Race.reported` and `rival` in `game.gd` assume one other car. The place ("1st", "2nd"), map dots and results table need room for four.
- **Cars:** only two paints exist, so four players need more to tell each other apart.
- **Speed:** four cars and up to four explosions at once, measured on Dad's card and the laptop.

## Done

- [x] **Jim and Dad played it together** on their own PCs, with sound (28 December 2026): "it's good". The squeal warned Dad in time. Jim had wondered whether letting go slows the car too much: "Turned out to be fine".
- [x] **Sound** (28 December 2026): petrol engines that change gear, rolling wheels, a tyre squeal that starts before the car tips, crashes, explosions, menu clicks and countdown beeps, plus Jim's songs from a folder on each PC and separate volumes for sound and music. Checked by measuring the mixer in a headless race. Jim chose the engine and squeal from recorded samples, and said the rest "sounds good". After playing, he found the menu's blips "too silly", so they're now dry clicks: "Sounds good".
- [x] **Tracks for one, three and four players, and new baked light for all four tracks** (28 December 2026). Jim approved the shapes from renders. Checked with headless tests of every lane, and 60 FPS over a lap with a car in each. The bake now matches the sun's position, the dark shelf of books is lit, and the dual track's pillars no longer poke through it.
- [x] **Solo races on the single-lane track** (28 December 2026). Checked with a headless test, renders of a race with a crash and its replay, and 60 FPS over a lap (slowest frame 18.6 ms). Not yet tried by Jim.
- [x] **Tested on Dad's PC** (28 December 2026): 58–60 FPS on High, and races against Jim's PC over the real network with a crash, a pause, and quitting and coming back. It found two faults, both fixed: the race clocks drifted apart, and a returning player skipped the count-in.
- [x] **Main menu and two-PC racing** (28 December 2026), as Jim asked: Single Player (robot or solo), Multiplayer (host or join), Collection and Settings, the logo, a moving view of the room behind it, and a choice of map, laps and car. Pauses and counts back in when a player drops out. Checked with two headless copies over simulated networks, including bad Wi-Fi, a cut connection and quitting, and with renders. Jim then raced on both PCs: "It seemed to work very well".
- [x] **Race replay, lap times and corner panel** (28 December 2026), as Jim asked: the race replays from the full-room angle until the next one starts, with lap times and totals. Track map, position and lap sit bottom left during a race, and messages bottom centre. Checked with headless tests, renders, and 60 FPS in the replay. Jim: "Looks fine", apart from the style of the text and panels.
- [x] Both cars finish and get a total time (28 December 2026).
- [x] "Clear" style for everything written on the screen (28 December 2026). Checked in renders. Not yet tried by Jim. Speed repeated on a quiet PC: 60 FPS throughout, slowest frame 25 ms in a lap and 17 ms in crashes and the replay, so the restyle costs nothing noticeable.
- [x] **Dual-lane race against a robot** (28 December 2026): second car in its own lane, start line, countdown, 3 laps, winner, rematch. Checked with the headless test, whole races played by key press, renders, and 60 FPS with both cars crashing. Jim raced it a few times: the robot's difficulty "seems good".
- [x] **One car you can drive** (28 December 2026): hold space to go, slide and tip as a warning, fly off in bends or fall out of the loop, explode on the floor, and return after 2 seconds. Stalls roll back instead of crashing, and the crash camera keeps the car in view. Checked with a headless test, renders, and 60 FPS over a lap and two crashes. Driven and approved by Jim: "Feels great".
- [x] Chase camera through the loop. Jim: "the camera is fine in the loop".
- [x] Look test approved by Jim (28 December 2026).
- [x] Project under git and [on GitHub](https://github.com/Jimfarrugia/notwheels), public.
- [x] GPU pinned at 100%. Shadow blur replaced and frame rate capped: steady 60 FPS, about 48% real load.
- [x] GPU graph showing waves of 100%. Not a fault: a snapshot effect in the monitor. See [project.md](project.md#performance-where-it-stands-and-what-we-learned).
