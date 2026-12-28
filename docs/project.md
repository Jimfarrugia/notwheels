# Not Wheels: project overview

A 3D toy car racing game for Jim and his dad to play together, each on their own PC in the same house.

- What has been agreed, and why: [decisions.md](decisions.md)
- What is left to do: [backlog.md](backlog.md)
- The levels built since the living room: [garage.md](garage.md), [back_yard.md](back_yard.md), [roof.md](roof.md), [laundry.md](laundry.md) and [attic.md](attic.md)

**Status, 29 December 2026:** the game opens on a main menu. One player can race a robot or the clock, and two to four PCs can race each other over the home network, one lane each, with the space bar. There are six levels, the living room, the Garage, the Back Yard, the Roof, the Laundry and the Attic, and eleven cars, nine of them chosen or designed by Jim. Beating the robot on a level opens the next one and wins cars, abilities or a song. In the living room a ginger cat now and then walks across the track, and in the Back Yard a dog rolls its ball across it. On the Roof, a car going too fast flies off the ridge. In the Attic, a spider leaves a web that slows cars. The Laundry and the Attic are new: nobody has driven them yet. Cars lean, tip, fly off, explode and come back. After a race, it replays on a loop from up in the corner of the room, with lap times. There is sound, and each PC can play its own songs. Three graphics levels suit Jim's PC, Dad's PC and the laptop, and each PC picks its own the first time. Jim and Dad have played it together twice. The second time was with everything here, on both their PCs: "The game plays well". Jim has feedback from that which isn't written down yet. The look on High is the one Jim approved in the look test ("very impressive", "quite satisfied with the look"). He hasn't judged Medium and Low yet.

## Why we're building it

Jim wants something he and his dad can enjoy together. His dad is a PC gamer but isn't comfortable with a mouse and keyboard and can't use WASD controls, so the game has to be fun with almost no controls.

## The game

- Each player has a toy car on a wild toy track and **holds space to accelerate**. That is the only control during a race.
- Take a corner too fast and the car flies off the track.
- **Races:** each player has their own lane, with a barrier between them. Two lanes now, up to four planned.
- **Solo:** one car against the clock, on a single-lane track.
- A car that leaves the track tumbles, **explodes violently when it lands on the floor**, and returns to the track about 2 seconds later from a standstill (3 at first, until Jim tried 2).
- Running out of speed is never a crash in itself. A car that stalls rolls back and can try again.
- Physics should look and feel somewhat realistic.
- The art style is realistic, and ambitious for the hardware.
- Several environments: living room first, then seven more that Jim has planned. In single player, beating the robot on a level unlocks cars and abilities. The plans are in the backlog.

## Constraints

| | |
|---|---|
| Jim's PC | Arch Linux (KDE, Wayland), Ryzen 7 5700X, 32 GB RAM, Radeon RX 580 4 GB. Two 1080p monitors, one at 60 Hz and one at 100 Hz |
| Jim's laptop | ThinkPad X1 Carbon 5th Gen: i5-6300U with built-in Intel HD 520 graphics, 8 GB RAM, 1080p 60 Hz screen, Arch Linux with Hyprland. For sitting next to Dad while they play. Runs the Low setting at a steady 30 FPS |
| Dad's PC | Arch Linux (KDE, Wayland), Ryzen 5 2600, 16 GB RAM, Radeon R9 380 4 GB by Gigabyte, 1080p monitor. Current Mesa driver with Vulkan 1.4. Confirmed on his PC on 28 December 2026 |
| Controls | Space only while racing. Dad can also manage 1 to 3 on the number pad, for the abilities planned after the base game. Menus must be simple too: big buttons, nothing to type if possible |
| Network | Two to four PCs on one home network, some of them possibly laptops on Wi-Fi. No internet play needed |
| Performance | Three graphics levels. High is the approved look test: 60 FPS at 1080p on the RX 580. Medium is for Dad's R9 380. Low must hold a steady 30 FPS on the laptop. See "Graphics levels" below |
| Delivery | A downloaded app for each PC. Not a web page |
| Pace | Jim is happy for this to take a long time. Quality matters more than speed |

### Protect Jim's graphics card

At 02:18:31 on 28 December 2026, about three minutes into a high-quality light bake, the RX 580 dropped off the PCIe bus and the PC had to be rebooted. The cause is unknown (see the backlog).

- **Ask Jim before any long or full-load GPU job.** That includes every light bake.
- Never raise `gi.quality` above `BAKE_QUALITY_MEDIUM` on this PC. Medium bakes have finished every time. The latest took 42, 47, 54 and 61 seconds for one to four lanes, at up to 66°C and about 105 W, with peaks near 159 W. The Garage's took 33, 44, 55 and 72 seconds, at up to 63°C and about 113 W, with peaks near 158 W, cooling down to 45°C between them. The Back Yard's took 32, 42, 49 and 59 seconds, at up to 61°C, with peaks near 159 W. The Roof's, Laundry's and Attic's took 16 to 45, 17 to 32 and 35 to 60 seconds, at up to 61°C, with peaks near 158 W.
- Never run two copies of the game at once. That alone reached 154 W and 71°C.
- `tools/offscreen.sh` and `tools/bake.sh` take turns, even between checkouts, and refuse if a copy is open (`tools/gpu_turn.sh`). A copy started any other way isn't in that queue.
- Anything run with `--headless` (rebuilding the room, importing art, logic tests) doesn't touch the GPU. Checked.

## Stack

| Part | Choice |
|---|---|
| Engine | Godot 4.8 stable, Forward+ renderer on Vulkan, at `~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64` |
| Language | GDScript |
| Modelling | Blender 5.2.2, scripted in Python, at `~/.local/opt/blender-5.2.2-linux-x64/blender` |
| Font | [Rubik](https://github.com/googlefonts/rubik), SIL Open Font License. The licence sits beside it in `assets/fonts/` and must ship with the game. The logo is drawn from Adwaita Sans, in `tools/logo_font/` |
| Furniture, textures, sky | [Poly Haven](https://polyhaven.com), CC0 |
| Explosions and crashes | [USC Optical Sound Effects Library](https://archive.org/details/Red_Library_Explosions), CC0: old film studio recordings |
| Engine, tyre squeal, backfire, lightning, meow and bark | Freesound, CC0: a [Toyota Supra](https://freesound.org/s/496171/) by editboy23, a [Maserati idling](https://freesound.org/s/585215/) by myeclecticself, [tyres](https://freesound.org/s/71739/) by audible-edge, a [car with antilag](https://freesound.org/s/797835/) by modusmogulus, [sparks](https://freesound.org/s/396470/) by kev_durr, a [meow](https://freesound.org/s/156643/) by Yoyodaman234, and a [bark](https://freesound.org/s/530604/) by _natiKatz. Wheels, the spider's rustle and beeps are made by `tools/build_sounds.py` |
| Cat and dog | "Ginger Cat (rigged with IK)" and "German Shepherd" by Paweł Wałasiewicz, from [Blendkit](https://www.blendkit.com), royalty-free. **Not in the repository:** the licence doesn't allow sharing the models |
| Toy car | [Khronos ToyCar](https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/ToyCar), CC0, by Guido Odendahl and Eric Chadwick. The blue car is a recoloured copy |

Code: <https://github.com/Jimfarrugia/notwheels>, public, so keep private details out of it.

Of Godot's export templates, only the one for 64-bit Linux is installed, in `~/.local/share/godot/export_templates/4.8.stable/`. Not installed: a software Vulkan driver (one way to bake without the GPU).

## How it fits together

World scale is **1 unit = 10 cm**. The room is 60 × 50 × 26 units, a car is 0.78 long, a lane is 0.52 wide, and the lap is 188 units (18.8 m).

| File | What it does |
|---|---|
| `game.gd`, `game.tscn` | The game, and the main scene: puts together the menu, the race, the other PCs, cameras and the replay, and has the `--shots` and `--perf` tools. `--abilities` after the `--` lends you all three abilities for that run. `--perf` then uses them |
| `scripts/menu.gd` | The main menu, every choice before a race, and the screens over a paused one. Holds what was chosen |
| `scripts/link.gd` | The other PCs: finds them on the home network and swaps reports with each of them. See "How two to four PCs race" below |
| `scripts/race_car.gd` | **The racing rules for one car, with nothing drawn**, so tests can run it. Speed, grip, tipping, loops, wrecks, returns, and on the Roof flying off the ridge and landing. All the driving numbers to tune are at the top |
| `scripts/race.gd` | The race rules, also with nothing drawn: countdown, laps, pauses and their count-in, winner, rematch, and in `uses` every use of an ability, and in `slips` when each car last ran over oil |
| `scripts/replay.gd` | Records every car's position and speed 60 times a second during a race, and plays it back |
| `scripts/graphics.gd` | The graphics levels: picks one on the first run, and changes the room to suit it |
| `scripts/style.gd` | The look of everything written on the screen: font, colours, text, prompts with the drawn space bar, and the dark fades. **Build menus from it** |
| `scripts/hud.gd` | What is written on the screen: prompts, countdown, who has joined, names over the cars, the race corner with the track map, the row of abilities, what was won, the results, and what to do next after a race |
| `scripts/unlocks.gd` | **What each level gives**, what this player has earned, and saving it. See "Unlocking" below |
| `scripts/racer.gd` | One car in the room. Shows what the rules decide, and hands the car to the physics engine (Jolt) when it leaves the track |
| `scripts/cat.gd` | The cat: when it crosses, where every paw is, whether one is in a car's way, and how its body follows. All its numbers are at the top |
| `effects/fur.gdshader` | One layer of its fur, and the dog's |
| `scripts/animal.gd` | What the cat and the dog share: bones, fur, and paws that stay put |
| `scripts/dog.gd`, `blender/dog.py` | The dog, its ball, and everything else that moves in the Back Yard. The second makes `assets/models/dog/` from the download |
| `tools/test_dog.gd` | Headless test of the dog and ball on every track |
| `blender/cat.py` | Turns the downloaded cat into `assets/models/cat/cat.glb`. See "The cat" below |
| `scripts/explosion.gd`, `effects/puff.gdshader` | The explosion. One shader draws both fire and smoke |
| `scripts/car_sound.gd` | What one car sounds like: engine with gears, wheels, tyre squeal, and knocks in a crash, plus backfire or lightning if its `SpeedEffect` shows any. Worked out from its `RaceCar`, so it needs nothing extra from the other PC |
| `scripts/music.gd` | Plays the players' own songs from a folder on each PC. See "Sound and music" below |
| `default_bus_layout.tres` | The mixer: "Cars" goes into "Sound", beside "Music". `game.gd` mutes "Cars" whenever there's no race going on |
| `scripts/autopilot.gd` | The bot: the rival in Single Player, the cars behind the main menu, and the driver in tests and speed measurements. `CARE` is how hard it pushes on each Bot Difficulty, and `plan_blunders()` picks its crashes on Easy |
| `tools/test_driving.gd` | Headless test of the speed, corner, loop and race rules, in every lane of every track of every level |
| `tools/test_tracks.gd` | Headless test of every level's built room: lanes of equal length, and nothing in a car's way |
| `tools/test_levels.gd` | Headless test of choosing a level and changing to another. `tools/stand_in_level.gd` is a second level that only the tests see |
| `tools/test_cat.gd` | Headless test of the cat's paws on every track, and of races with it in the way |
| `tools/cat_shots.gd` | Saves stills of the cat sitting, crossing and sitting down again |
| `tools/track_shots.gd` | Saves stills of any of the tracks, with a car in every lane |
| `tools/test_two_pcs.py`, `tools/two_pcs_player.gd` | Races two to four headless copies against each other over private test networks: clean, bad Wi-Fi, cut off, quitting and coming back, carrying on without someone. Can also draw one of them, for stills and speed |
| `tools/build_app.sh`, `export_presets.cfg` | Builds the Linux app, and says what stays out of it. `tools/godot_license.gd` writes the licences that must go with Godot |
| `tools/app/` | Goes into the app's folder as it is: the menu entry script and the icon |
| `tools/run_app.sh` | Runs the built app in place of Godot, for the hidden display |
| `assets/abilities/` | A picture of each ability, drawn by hand as SVG. Edit these directly, then import |
| `tools/test_menu.gd` | Headless test of the way back from every menu, of the list of cars fitting the screen, of the abilities in the Collection, and of capitals in every title and name |
| `tools/test_unlocks.gd`, `tools/unlock_shots.gd` | Headless test of Single Player from an empty settings file, and stills of what is locked and of each prize |
| `tools/test_after_race.gd` | Headless test of Race again, Next Level, Restart, Random, and an ability that was just won |
| `tools/test_bot.gd` | Headless test of the bot on every level: its crashes on Easy, and Hard against a careful player |
| `tools/test_graphics.gd` | Headless test of which level a PC gets, and what the button in Settings does and saves |
| `tools/test_sound.gd` | Headless test of what is heard and when. Can also record a sample race to a file |
| `tools/build_sounds.py` | Makes everything in `assets/sounds/`. **Edit this, not the sounds** |
| `tools/build_logo.gd` | Draws `assets/logo.svg` from Adwaita Sans. **Edit this, not the `.svg`** |
| `scripts/track.gd` | A closed track: an evenly sampled centre line, plus the plastic built around it. `pose(s, offset)` gives the position at any distance, `bend_at(s)` how sharply it curves. The racing rules use the same line |
| `scripts/level.gd` | **The list of levels,** and what each one needs. `use_track(room, lanes)` shows one of a level's tracks. See "Adding a level" below |
| `scripts/living_room_layout.gd` | The living room's track paths, `track(lanes)`, and where its cameras go. One and two lanes share a path, and so do three and four |
| `scripts/toy_car.gd` | Builds the car and its contact shadow, turns its wheels, and hands an explosion its pieces. `PAINTS` lists the cars to choose from: paints for the die-cast car, or the name of a model. See "Adding a car" below |
| `scripts/speed_effect.gd`, `effects/speed_flame.gdshader`, `effects/lightning.gdshader`, `effects/bubble.gdshader` | What eight of the cars do, each in a class of its own: flames, lightning, bubbles, a wheelie, snapping jaws. It follows from the car's speed and place alone. `settle()` puts everything back |
| `scripts/ability_effect.gd` | What the abilities look like: the rocket's flame, glue or oil on the wheels and behind them, and the puddles |
| `tools/test_abilities.gd`, `tools/ability_shots.gd` | Headless test of the abilities, and stills of them |
| `blender/not_rod.py`, `great_scoot.py`, `kind_man_van.py`, `match_box.py`, `batmobile.py`, `double_o_seven.py`, `snub_nose.py`, `firebird.py`, `chomper.py` | Model Jim's cars into `assets/models/`. **Edit these, not the models** |
| `blender/car_kit.py` | Shared by those: shapes, paint worked out for every texel, and baking on the processor |
| `tools/test_cars.gd` | Headless test of every car: its size, its wheels, its colour on the map, its pieces and its effect |
| `tools/car_shots.gd` | Saves stills of one car: from all round, from the chase camera, and blowing up |
| `blender/living_room.py` | Models walls, windows, curtains, skirting and rug into `assets/room/room.glb` |
| `tools/build_living_room.gd` | Places furniture, track, lights and collision shapes, and saves `environments/living_room.scn`. **Edit this, not the `.scn`: rebuilding overwrites it** |
| `scripts/garage_layout.gd`, `tools/build_garage.gd`, `blender/garage.py` | The same three things for the Garage. Its build script extends the living room's |
| `scripts/back_yard_layout.gd`, `tools/build_back_yard.gd`, `blender/back_yard.py` | The same for the Back Yard. The last also draws `assets/back_yard/leaves.png` |
| `scripts/grass.gd`, `effects/lawn.gdshader`, `grass`, `water` and `tennis_ball` | The yard's blades beside the track, lawn, pool and ball |
| `scripts/roof_layout.gd`, `tools/build_roof.gd`, `blender/roof.py` | The same for the Roof. The layout fills `Track.ridges`, which says where cars can take off |
| `scripts/laundry_layout.gd`, `tools/build_laundry.gd`, `blender/laundry.py` | The same for the Laundry. Its build script extends the Garage's |
| `scripts/attic_layout.gd`, `tools/build_attic.gd`, `blender/attic.py` | The same for the Attic, also from the Garage's |
| `scripts/spider.gd`, `blender/spider.py`, `effects/web.gdshader`, `tools/test_spider.gd` | The Attic's spider and its web, and their headless test |
| `environments/living_room*.lmbake`, `.exr` | Baked bounce light: `living_room` for the dual track, and `living_room_1`, `_3` and `_4` for the others |
| `addons/bake_cli/` | Presses the editor's bake button, because Godot has no command-line bake |
| `look_test.gd`, `look_test.tscn` | The self-driving demo Jim approved, kept to compare against |
| `look_test_stills/` | Renders of the current look |

### How two to four PCs race

- Each PC runs its own player's car completely, so pressing space is instant for everyone. Nothing waits for the network.
- 60 times a second, each PC sends every other PC a report with everything it knows about the race (UDP port 47810). A lost report doesn't matter: the next one replaces it.
- **No PC is in the middle.** The host only decides who is in the next race, which lane each gets, and when it starts. If the host drops out during a race, the others can finish it without them.
- Each PC times its own laps from its own GO, so a slow network can't cost anyone time. The best total wins. Reports carry everyone's lap times, so all PCs end up with the same results even if one missed something.
- **Every use of an ability is an entry in `Race.uses`:** which car, which ability, the clock, and how far round the track. Reports carry the whole list, and each PC adds any entry it lacks. So a lost report doesn't matter, and nobody gets an early second use by quitting and coming back. Each PC decides whether its own car ran over oil.
- **Old oil stays in that list, because the replay needs its place.** `Race.oil(now)` picks each player's newest patch at that moment.
- **Never send those entries as 64-bit numbers.** A `Vector4` rounds them to 32 bits before anyone hears of them. With more digits, the same use would be added twice.
- A report is about 1 KB. In 10 laps with everyone using everything, it reaches 3 KB between four. Above about 1.4 KB it travels as several packets, which doesn't matter at 60 a second.
- The other cars are drawn where they must be by now, worked out from the last report's position, speed and clock.
- **Random:** the host picks the next level once everyone has pressed space, and waits until all of them have brought it out.
- To find each other, each PC calls out to the whole network twice a second. Nobody types an address. This assumes the network's addresses only differ in the last number, as on nearly every home network.
- Everyone races on the host's level. A PC goes quiet while it loads one, so it says it's busy first, and the others wait up to 30 seconds for it.
- After 1 second of silence from one PC, the race pauses on all of them.
- If a player quits and comes back, the waiting PCs say where their car was. They restart from there, standing still. They're recognised by their PC's address on the network, so if that changes between quitting and coming back, they can't get back into that race.
- If three or more were racing, those left can carry on. Whoever is left out hears of it from the others and waits for the next race.
- All PCs need the same version of the game. If they differ, it says so. A different list of cars or levels counts as a different version, so **a PC with a new car can't race one without it**.
- A firewall must let UDP port 47810 in. Neither Jim's PC nor Dad's has one running.
- **Keep `run/delta_smoothing` off** in `project.godot`. With it on, the game on Dad's PC ran up to 2% fast whenever his frame times wobbled, so the two PCs' races drifted 0.3 seconds apart in one lap and the other car was drawn 18 cm out of place. With it off, it's within about 4 cm.

### Unlocking

- A win over 3 laps or more against a level's robot opens the next level and earns its prizes, listed in `PRIZES` in `scripts/unlocks.gd` for all eight levels. Solo races, multiplayer and robots at the player's wheel (`--perf`, `--shots`, tests) earn nothing.
- A car is locked only if the level that gives it is in `Level.all` and hasn't been won. So **adding a level locks its cars and the level itself** with no other change. Abilities are always locked until earned.
- Levels open in the order of `PRIZES`, not of `Level.all`. In multiplayer every level is open, but each player only has their own cars and abilities.
- It's kept on each PC in the `unlocked` section of `user://settings.cfg`: `levels`, `abilities`, and `song_next` until the Great Scoot's song has played. To start afresh, delete that section.
- The robot drives a car that can be won on that level, never the player's own.

### Sound and music

- Cars and explosions are only heard during a race, not in its replay or behind the menu. Jim's choice.
- Settings has separate volumes for sound and music, remembered in `user://settings.cfg`.
- **Songs go in `~/.local/share/godot/app_userdata/Not Wheels/music/`.** MP3, OGG and WAV work. They play shuffled in the menu and in races, more quietly in races. `FIRST` in `scripts/music.gd` names the one that always opens the menu. The first race skips to a random one. Each PC needs its own copy, and both desktops have one.
- Songs in folders inside that one don't play, except `music/great_scoot/`. That one holds the song that comes with the Great Scoot, which plays first in the race after winning it, and then only while that car is driven.
- Match a new song's loudness to the rest: they're all at -16 LUFS. For example `ffmpeg -i in.flac -map 0:a -af volume=-4dB -c:a libvorbis -q:a 6 out.ogg`, with the volume set from what `ffmpeg -i in.flac -af ebur128 -f null -` measures.
- **Never put songs in this repository.** It's public, and Jim's songs are copyrighted.

### Adding a car

1. Write `blender/<name>.py`, like `not_rod.py`. It must fit `ToyCar.SIZE` (0.38 wide, 0.236 high, 0.78 long) and stand on its wheels. A car of another shape says so in `ODD`, in both `scripts/toy_car.gd` and `tools/test_cars.gd`. List dark materials first, because stray texels at the edge of a patch take an earlier one.
2. Each object it exports is a piece of its explosion. The ones called `Wheel...` turn. All share one set of textures: `_color`, `_orm` and `_normal`.
3. Import, then in the new `.import` files set the model's `root_scale` to 1 and `light_baking` to 0, and make the textures VRAM-compressed in high quality with mipmaps. Copy the values from `assets/models/not_rod/`. Import again, and delete the `.glb.unwrap_cache` that the first import left.
4. Add it to `PAINTS` in `scripts/toy_car.gd`, and its dot on the map to `CARS` in `scripts/style.gd`. Both PCs need the same list, because the network sends a car's place in it.
5. Say which level gives it in `PRIZES` in `scripts/unlocks.gd`, or it's free from the start.
6. If it does something near top speed, when slowing down or when pulling away, add it to `SpeedEffect.of()`. Parts that move by themselves must be separate, and not be called `Wheel...`.

Cars differ in looks only. The rules and the collision box are the same for all. `tools/car_shots.gd` stands every car about 1 cm above the floor, so they seem to float in its first four stills.

### Adding a level

Everything about a level hangs on its id, such as `garage`.

1. **Layout:** a `..._layout.gd` like `scripts/garage_layout.gd`, with what that one has: `track(lanes)` for 1 to 4 lanes, `menu_view()`, `SHOW_CAR`, `WHOLE_ROOM_FROM`, `WHOLE_ROOM_AT`, `BLASTS` (where Low tries out explosions as it gets ready: one or more, anywhere cars might land) and `STILLS` (views for `tools/track_shots.gd`).
2. **Room:** a script like `tools/build_garage.gd`, which extends `build_living_room.gd` and replaces only what differs. It saves `environments/<id>.scn`, which git ignores. It needs the parts in `Level.PARTS`, by those names. Whatever belongs to one track goes in a holder with `lanes` metadata. The plastic's shapes go on the `Racer.TRACK` layer and the rest on `Racer.ROOM`. What a flying car explodes on is in the group `floor`. It takes `--bake=N`: copy `_initialize()`.
3. **Entry:** a line in `Level.all`. Its prizes are already in `scripts/unlocks.gd`, by id. An animal is optional. The order is the menu's, and the network sends a level's place in it.
4. Import, build the room and run the tests. They cover every level by themselves.
5. Look at it, and time it, with `--level=garage` after the `--`. It works with `--perf` and with the stills of tracks, cars and the cat. `--shots` is made for the living room's loop, and would wait for ever on a track without one.
6. Bake with `tools/bake.sh 2 garage`. **Ask Jim first.** Until then the level works without baked light.

- **An animal** needs every function that `game.gd` calls on the cat: `create`, `place_on`, `think_ahead`, `use_track`, `decide`, `in_the_way`, `trips`, `show_at`, and `crossings`, and `SEEN_FROM`: how far off the robot lets go. `scripts/animal.gd` has the shared parts.
- **Things that move** go in the group "moves", with their place in the metadata "still". The animal moves them from `show_at()`, by the race clock, so the replay and other PCs agree. So the Back Yard always has a `Dog`, without a body on a PC that lacks the model.
- **A hump that throws cars** has to be listed in `Track.ridges`. Everywhere else, humps never do. On a track with ridges, any car that comes off may land back on it.
- **A MultiMesh loses its contents** when a room is built headless. `scripts/grass.gd` fills it in as the room loads.
- **Where no pillar may stand,** `ground()` in the layout returns a great height, as inside the Laundry's washer.
- **Fewer than four lanes** isn't possible yet. It would take a limit on `Level`, used in `_gather()` and `_invitation()` in `game.gd`, the start line's "Room for" in `hud.gd`, `Level.PARTS`, and the track and driving tests.
- **On Low, a level can have its own light:** the sun's metadata `low` (strength), `low_reach` and `low_bias` (shadows), and the environment's `low_haze` (colour) and `low_haze_density`.
- **The sky's strength in a bake** depends on how much of it the level lets in (`environment_custom_energy`): 7 for the living room's windows, 4.5 for the Garage's open door, 1.1 in the Back Yard, 0.9 for the Roof, 8 for the Laundry's three windows, and 6 in the Attic, which also has a glow of its own.
- **A level with something big and hollow in it,** like the Roof's house, must say where a bake measures light for moving things: `_probes()` in `tools/build_roof.gd`. Left to itself, Godot measures inside the hollow, and cars turn dark.
- **When a bake comes out too dark or too bright somewhere,** check these before baking again:
  - A model that is baked needs `light_baking=2` in its `.import`. Nothing warns: it just stays black.
  - Light is only baked on the front of a sheet, and a sheet only throws a shadow from its front.
  - A rounded edge thinner than a light sample can be measured under the floor, in open sky, and then it glows. Give skirting a square foot.
  - Metal needs `disable_specular_occlusion` in dim places.
- **The editor reopens what it had open last time.** On 29 December 2026 that made `tools/bake.sh 2 roof` bake the Garage. Now it waits until the right level is in front, and refuses otherwise. Afterwards, check that the level's `.lmbake` is over 100 KB: an empty one is 385 bytes.
- **Opening the editor for a bake** changes the `.import` files of textures it hasn't seen in 3D before. Commit those.
- Changing level freezes the picture for 1 to 2 seconds on Jim's PC while the room loads.

### The cat

- Where it is depends only on the race clock and on `crossings`, the moments it set off. The PC of the first player still in the race decides those and the others copy them, so every PC shows the same cat, and so does the replay. Where it looks is up to each PC.
- **Neither its model nor the dog's is in git.** After a fresh clone, run `tools/fetch_assets.py`, then `blender/cat.py` and `blender/dog.py`, then import. Without them the game still works, with no cat or dog. An app only has them if the PC that builds it does.
- Paws are placed first and the body follows them, so they never slide or stand on a rail.

### Graphics levels

| | High | Medium | Low |
|---|---|---|---|
| Renderer | Forward+ | Forward+ | Compatibility |
| Left out | Nothing | Reflections of the room on the floor, blur behind the car | Those, plus fine contact shading, sunlit haze, dust, and the light cast by the cars' top-speed effects |
| The cat's fur | 9 layers | 4 layers | None: smooth skin |
| Different | | | 3D drawn at 67% resolution, one simpler shadow map instead of four, simpler shapes far away, a plain haze, a softer sun, 30 FPS cap |

- All three keep the baked light, and the writing is always full resolution.
- The level is remembered in `user://settings.cfg`. Godot reads the renderer from the same file as it starts (`project_settings_override` in `project.godot`), so going to or from Low needs a restart. The game offers one.
- On the first run, built-in graphics get Low, older Radeons ("Radeon R9" and so on) get Medium, and anything else gets High. A PC that needs Low restarts itself once.
- For a run with its own settings, `XDG_DATA_HOME` must be an absolute path. Godot ignores a relative one and uses the real settings.
- To try a level without saving it, add `--graphics=Medium` after the `--`. For Low, put `--rendering-method gl_compatibility` before the `--`. Both work with the speed test and stills.
- **Keep Intel in `depth_prepass/disable_for_vendors`** in `project.godot`. Without it, white patches flash over the furniture in Low on the laptop. It only shows on Intel graphics, so look at Low on the laptop itself, in motion or in consecutive frames.
- **Check anything new in Low too**, especially shaders. Explosions had no fire or smoke there until `effects/puff.gdshader` learned how that renderer stores depth.

### Four tracks in one room

`living_room.scn` holds a track for each number of players from one to four, each with its own pillars and books (`Track1`, `BookStacks1`, `Supports1` and so on). Only one shows at a time. `Level.use_track()` swaps the plastic, the collision shapes and the baked light, which takes about an eighth of a second. A track without its own bake borrows the dual track's light, and its plastic is lit by probes.

| | Lap length | Robot's clean lap | Lanes differ by |
|---|---|---|---|
| Single | 188.0 | 11.1 s | |
| Dual | 188.0 | 11.1 s | 0.04 |
| Three lanes | 188.2 | 11.3 s | 0.07 |
| Four lanes | 188.3 | 11.3 s | 0.11 |

The room is lit by one real-time sun with shadows. Bounced light is baked. Small and leafy props take light from probes instead of the bake.

## Commands

Run these from the project folder. From anywhere else, replace `--path .` with `--path ~/Projects/notwheels`, or Godot opens its project manager instead. The rooms (`environments/*.scn`) aren't in git because every rebuild rewrites 38 MB. After a fresh clone, run the import command and then the rebuild command before starting the game. Rebuild after pulling a change to the build script too: without collision shapes, crashed cars fall through the floor.

For a second checkout on the same PC, copying `.godot` and `environments/living_room.scn` from the first saves the import and rebuild (`cp -r --reflink=auto`).

```bash
# Play (arrows and Space in the menu, hold Space to go, Escape pauses)
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --path .

# Run the look test instead (Space changes view, Escape quits)
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --path . look_test.tscn

# Test the driving rules. No GPU, about a second
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_driving.gd

# Test the cat. No GPU, about 30 seconds
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_cat.gd

# Make the cat's model again from the downloaded one. No GPU. Then import
~/.local/opt/blender-5.2.2-linux-x64/blender -b --disable-autoexec --factory-startup .cat/ginger_cat_4k.blend -P blender/cat.py

# The same for the dog
~/.local/opt/blender-5.2.2-linux-x64/blender -b --disable-autoexec --factory-startup .dog/german_shepherd_4k.blend -P blender/dog.py

# Test the dog. No GPU, about 20 seconds
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_dog.gd

# Stills of the cat on the track with 1 to 4 lanes, on a hidden display (about 25 seconds). Of the dog with --level=back_yard at the end
tools/offscreen.sh -s tools/cat_shots.gd -- 2 /absolute/existing/folder

# Test the spider and its web. No GPU, about 30 seconds
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_spider.gd

# Check every track's shape and clearances in the room as last built. No GPU, about 2 seconds
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_tracks.gd

# Test choosing and changing levels. No GPU, about 10 seconds
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_levels.gd

# Check every car. No GPU, about a second
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_cars.gd

# Stills of one car, by its place in ToyCar.PAINTS from 0, on a hidden display (about 15 seconds)
tools/offscreen.sh -s tools/car_shots.gd -- 2 /absolute/existing/folder

# Model a car again. No GPU, about a minute. SIZE=512 makes a quick draft. Then import
~/.local/opt/blender-5.2.2-linux-x64/blender -b --factory-startup -P blender/not_rod.py

# Stills of the track with 1 to 4 lanes, on a hidden display (about 15 seconds)
tools/offscreen.sh -s tools/track_shots.gd -- 4 /absolute/existing/folder

# Test two to four PCs racing. No GPU, about 2 minutes. On a busy PC a scenario can fail that shouldn't, so repeat it by name.
# Add names from the script to run only some, and VERBOSE=1 for details.
# Don't run it in two checkouts at once: they slow each other down, and tests fail that shouldn't
tools/test_two_pcs.py

# Speed of a race between four, each crashing once, and stills of one. One copy is drawn on a hidden display (about a minute each)
tools/test_two_pcs.py speed
ROOM="Back Yard" tools/test_two_pcs.py speed   # on another level, by its name in the menu
SHOTS=/absolute/existing/folder tools/test_two_pcs.py shots

# The same on another graphics level
LEVEL=Low tools/test_two_pcs.py speed

# Test the sound. No GPU, silent, about 40 seconds. Add "-- --record=/absolute/file.wav" to save a sample race instead, and "--car=2" for another car
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_sound.gd

# Test the menus. No GPU, about 2 seconds
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_menu.gd

# Test unlocking, from an empty settings file. No GPU, about 40 seconds
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_unlocks.gd

# Test what can be done after a race, and the bot. No GPU, about 40 seconds each
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_after_race.gd
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_bot.gd

# Stills of what is locked, of each prize, Settings, the pause menu and the choices after a race, on a hidden display
LIMIT=150 tools/offscreen.sh -s tools/unlock_shots.gd -- /absolute/existing/folder

# Test the graphics levels. No GPU, about 2 seconds
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_graphics.gd

# Make the sounds again. No GPU. Downloads its recordings (8 MB) the first time. Then import
tools/build_sounds.py

# Redraw the logo. No GPU. Then import
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/build_logo.gd

# Test the abilities. No GPU, a few seconds
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_abilities.gd

# Rebuild the room after changing the build script or track. No GPU, about 6 seconds. There's a script for each level
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/build_living_room.gd

# Remodel the room shell. Then import and rebuild
~/.local/opt/blender-5.2.2-linux-x64/blender -b --factory-startup -P blender/living_room.py
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . --import

# Speed test (the menu, a lap, two crashes and their replay), and stills of a race and its replay, on a hidden display (under a minute each).
# Put look_test.tscn before the "--" to do the same for the look test
LIMIT=110 tools/offscreen.sh -- --perf   # without LIMIT it's cut off at 60 seconds, too soon for the longer levels
tools/offscreen.sh -- --shots=/absolute/existing/folder

# The same on Medium, then on Low
tools/offscreen.sh -- --graphics=Medium --perf
tools/offscreen.sh --rendering-method gl_compatibility -- --perf

# A first run on Low, with no shader built before. Do this after adding a car, an effect or a level: a slowest frame far above
# the usual means something new is first drawn mid-race, and belongs in _warm_up() in game.gd
# It needs a quiet PC: other work made its slowest frames several times slower. LIMIT=100 keeps it from being cut short
t=$(mktemp -d); LIMIT=100 XDG_DATA_HOME=$t XDG_CACHE_HOME=$t MESA_SHADER_CACHE_DIR=$t tools/offscreen.sh --rendering-method gl_compatibility -- --graphics=Low --perf

# True GPU load of the game while it is running
tools/gpu_load.py

# Build the Linux app into build/. No GPU. Imports and rebuilds the room first: about 15 seconds, or a minute in a fresh clone
tools/build_app.sh

# Speed test the built app. Works for stills too
GODOT=tools/run_app.sh tools/offscreen.sh -- --perf

# Race copies of the built app against each other. No GPU
APP=build/NotWheels/NotWheels tools/test_two_pcs.py

# Bake bounced light for the track with 1 to 4 lanes, in the living room or the level named. Rebuilds the room before and after. ASK JIM FIRST
tools/bake.sh 4
tools/bake.sh 4 garage

# Download the art and the cat again, with checksums (the toy car has none)
python3 tools/fetch_assets.py
```

The bake finds meshes by name, so **an old `living_room.scn` with a newer `.lmbake` shows a dark track**. Rebuild the room. Never save a `.lmbake` from a `--headless` run either: Godot silently drops the light probes, and cars and small props turn black.

The bake opens the editor, which reorders `project.godot` without changing any setting. Leave that out of the commit.

A bake is needed after changing baked objects, the track shape or the sun. Baked furniture is in all four bakes. Moving probe-lit props doesn't need one.

### Putting the app on a PC

`tools/build_app.sh` leaves a folder, `build/NotWheels/`, and the same folder packed as `build/NotWheels.tar.zst`. Copy either to the PC and unpack it where it should stay. Run `NotWheels` to play, or `install.sh` once to add it to the app menu. If the menu already has a Not Wheels that starts something else, `install.sh` leaves it alone and says how to replace it. Settings are shared with the project version. On all three PCs, the menu entry starts the app, so **after changing the game, build it and copy it to each of them**, or they'll play an old version.

## Performance: where it stands and what we learned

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
