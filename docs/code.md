# How the code fits together

Read the section for the part you are changing.

## How it fits together

World scale is **1 unit = 10 cm**. The room is 60 × 50 × 26 units, a car is 0.78 long, a lane is 0.52 wide, and the lap is 188 units (18.8 m).

| File | What it does |
|---|---|
| `game.gd`, `game.tscn` | The game, and the main scene: puts together the menu, the race, the other PCs, cameras and the replay, and has the `--shots` and `--perf` tools. `--abilities` after the `--` lends you all three abilities for that run. `--perf` then uses them |
| `scripts/menu.gd` | The main menu, every choice before a race, and the screens over a paused one, with "Now Playing". Holds what was chosen. `mode` tells Race, Time Trial and Free Ride apart (between PCs it's always Race), and `laps` is 0 in a Free Ride |
| `scripts/link.gd` | The other PCs: finds them on the home network and swaps reports with each of them. See "How two to four PCs race" below |
| `scripts/race_car.gd` | **The racing rules for one car, with nothing drawn**, so tests can run it. Speed, grip, tipping, loops, wrecks, returns, and on the Roof flying off the ridge and landing, and jumping gaps. All the driving numbers to tune are at the top |
| `scripts/race.gd` | The race rules, also with nothing drawn: countdown, laps, pauses and their count-in, winner, rematch, and in `uses` every use of an ability, in `slips` when each car last ran over oil, in `webs` when it last ran into the spider's web, and in `suds` the same for the washer's suds, which isn't sent |
| `scripts/replay.gd` | Records every car's position and speed 60 times a second during a race, and plays it back |
| `scripts/run.gd` | One car's places through a race or part of one, which can be kept in a file, and shown in another lane |
| `scripts/ghost.gd`, `effects/ghost.gdshader` | The see-through car that drives a `Run` again. It isn't one of `racers`, so no animal looks at it |
| `scripts/medals.gd`, `assets/medal_*.svg`, `effects/medal_glow.gdshader`, `effects/medal_sheen.gdshader` | The times for the medals, their pictures, and the glow and gleam of the large ones (`MedalPicture` in `scripts/hud.gd`). **New times are needed when a track or the driving changes:** `tools/test_medals.gd` says when |
| `scripts/graphics.gd` | The graphics levels: picks one on the first run, and changes the room to suit it |
| `scripts/style.gd` | The look of everything written on the screen: font, colours, text, prompts with the drawn space bar, and the dark fades. **Build menus from it** |
| `scripts/showcase.gd`, `effects/halo.gdshader`, `effects/glint.gdshader`, `blender/trophy.py` | The turntable a car is looked at on, and the trophies with their glow and sparkles. **Edit the script, not the model** |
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
| `scripts/car_sound.gd` | What one car sounds like: engine with gears, wheels, tyre squeal, and knocks in a crash, plus backfire, lightning or chimes if its `SpeedEffect` shows any. Worked out from its `RaceCar`, so it needs nothing extra from the other PC |
| `scripts/music.gd` | Plays the players' own songs from a folder on each PC, and `title()` names the one playing. See "Sound and music" below |
| `default_bus_layout.tres` | The mixer: "Cars" goes into "Sound", beside "Music". `game.gd` mutes "Cars" whenever there's no race going on |
| `scripts/autopilot.gd` | The bot: the rival in Single Player, the cars behind the main menu, and the driver in tests and speed measurements. `CARE` is how hard it pushes on each Bot Difficulty, and `plan_blunders()` picks its crashes on Easy. On Hard, `plan_abilities()` chooses before the race where to use each ability, `use_abilities()` does it, and `ARMED` is how hard it pushes once the player has some |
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
| `tools/test_menu.gd` | Headless test of the way back from every menu, of the list of cars fitting the screen, of a long list of maps scrolling, of the abilities in the Collection, and of capitals in every title and name |
| `tools/test_collection.gd`, `tools/collection_shots.gd` | Headless test of holding space in the Collection, and stills of each car's effect there with its longest frames |
| `tools/test_unlocks.gd`, `tools/unlock_shots.gd` | Headless test of Single Player from an empty settings file, and stills of what is locked and of each prize |
| `tools/test_trophies.gd` | Headless test of cups, trophies, the turntable and the tabs |
| `tools/test_free_ride.gd`, `tools/test_medals.gd`, `tools/test_ghost.gd` | Headless tests of an endless ride, of the medal times with a simulated driver, and of saved runs and the ghost |
| `tools/test_time_trial.gd`, `tools/time_trial_shots.gd`, `tools/ghost_shots.gd` | Headless test of Time Trial from the menu to the results, and stills of it and of any car's ghost |
| `tools/test_after_race.gd` | Headless test of Race Again, Next Level, Change Car, Restart, Random, the crash counts, and an ability that was just won |
| `tools/test_bot.gd` | Headless test of the bot on every level: its crashes on Easy, and Hard against a careful player |
| `tools/test_graphics.gd` | Headless test of which level a PC gets, and what the button in Settings does and saves |
| `tools/test_sound.gd` | Headless test of what is heard and when. Can also record a sample race to a file |
| `tools/build_sounds.py` | Makes everything in `assets/sounds/`. **Edit this, not the sounds.** The party horn isn't in git: its recording goes in `.sounds/`, and without it the horn is silent |
| `tools/build_logo.gd` | Draws `assets/logo.svg` from Adwaita Sans. **Edit this, not the `.svg`** |
| `scripts/track.gd` | A closed track: an evenly sampled centre line, plus the plastic built around it. `pose(s, offset)` gives the position at any distance, `bend_at(s)` how sharply it curves. The racing rules use the same line |
| `scripts/level.gd` | **The list of levels,** and what each one needs. `use_track(room, lanes)` shows one of a level's tracks. See [adding.md](adding.md#adding-a-level) |
| `scripts/living_room_layout.gd` | The living room's track paths, `track(lanes)`, and where its cameras go. One and two lanes share a path, and so do three and four |
| `scripts/toy_car.gd` | Builds the car and its contact shadow, turns its wheels, and hands an explosion its pieces. `PAINTS` lists the cars to choose from: paints for the die-cast car, or the name of a model. See [adding.md](adding.md#adding-a-car) |
| `scripts/speed_effect.gd`, `effects/speed_flame.gdshader`, `effects/glowing_cable.gdshader`, `effects/lightning.gdshader`, `effects/bubble.gdshader`, `effects/brake_light.gdshader` | What ten of the cars do, each in a class of its own: flames, lightning, glowing cables, bubbles, a wheelie, snapping jaws, a loose door, a spinning cone. It follows from the car's speed and place alone. `settle()` puts everything back. `stand()` puts a car on the turntable: its trail then turns with it, and the shaders clip at `platform`. A new effect with a shader of its own needs that uniform too, and `test_collection.gd` checks it. The places of the Great Scoot's clamps are written in `glowing_cable.gdshader`: if they move in `blender/great_scoot.py`, move them there too |
| `scripts/ability_effect.gd` | What the abilities look like: the rocket's flame, glue or oil on the wheels and behind them, and the puddles |
| `tools/test_abilities.gd`, `tools/ability_shots.gd` | Headless test of the abilities, and stills of them |
| `blender/not_rod.py`, `great_scoot.py`, `kind_man_van.py`, `match_box.py`, `batmobile.py`, `double_o_seven.py`, `snub_nose.py`, `firebird.py`, `chomper.py`, `ice_cream_van.py`, `clown_car.py`, `tour_bus.py`, `kitt.py` | Model Jim's cars into `assets/models/`. **Edit these, not the models** |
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
| `scripts/baggage_claim_layout.gd`, `tools/build_baggage_claim.gd`, `blender/baggage_claim.py` | The same for Baggage Claim |
| `scripts/bag_grab.gd`, `blender/person.py`, `tools/test_bag_grab.gd` | The person who pulls a bag across the track there, and their headless test |
| `scripts/park_layout.gd`, `tools/build_park.gd`, `blender/park.py` | The same for the Park, from the Back Yard's |
| `scripts/swing.gd`, `tools/test_swing.gd` | The Park's swing, and its headless test |
| `scripts/recording_studio_layout.gd`, `tools/build_recording_studio.gd`, `blender/recording_studio.py` | The same for the Recording Studio. Its build script extends the Garage's |
| `tools/build_studio_prints.py` | Draws the posters, pedals, rugs and cloth there, into `assets/recording_studio/`. Needs Pillow |
| `scripts/crash_cymbal.gd`, `tools/test_crash_cymbal.gd` | The Recording Studio's crash cymbal, and its headless test |
| `scripts/server_room_layout.gd`, `tools/build_server_room.gd`, `blender/server_room.py` | The same for the Server Room, from the Garage's |
| `scripts/drop_ring.gd`, `tools/test_drop_ring.gd` | The Theme Park's drop tower ring, and its headless test |
| `scripts/magpie.gd`, `tools/test_magpie.gd` | Uluru's magpie, and its headless test |
| `scripts/rack_door.gd`, `tools/test_rack_door.gd` | The person who opens a rack door across the track there, and their headless test |
| `effects/blink.gdshader`, `typing_code.gdshader`, `tools/draw_code.py` | Its blinking lamps, and the code typed on its monitor |
| `scripts/theme_park_layout.gd`, `tools/build_theme_park.gd`, `blender/theme_park.py` | The same for the Theme Park, from the Back Yard's. The trestles and torn gaps are made in the build script |
| `effects/bulbs.gdshader`, `fairground`, `canvas`, `sparks`, `scripts/turning.gd` | Its bulbs and their light on the ground, tents, sparks, and what turns |
| `scripts/uluru_layout.gd`, `tools/build_uluru.gd` | The same for Uluru, from the Roof's, without Blender |
| `scripts/spanner.gd`, `tools/test_spanner.gd` | The Garage's spanner, and its headless test |
| `scripts/football.gd`, `tools/test_football.gd` | The Roof's football, and its headless test |
| `scripts/suds.gd`, `effects/suds.gdshader`, `tools/test_suds.gd` | The Laundry's washer and suds, and their headless test. `froth()` makes the foam's bubbles, and some float up with 007's `effects/bubble.gdshader`, which the two share. `like_oil()` tells the bots where they lie |
| `tools/jump_level.gd`, `tools/drive_jumps.gd`, `tools/test_jumps.gd` | A track with jumps in a bare hall, driving it, and the headless test. See "Jumps" below |
| `scripts/spider.gd`, `blender/spider.py`, `effects/web.gdshader`, `tools/test_spider.gd` | The Attic's spider and its web, and their headless test |
| `environments/living_room*.lmbake`, `.exr` | Baked bounce light: `living_room` for the dual track, and `living_room_1`, `_3` and `_4` for the others |
| `addons/bake_cli/` | Presses the editor's bake button, because Godot has no command-line bake |

## Jumps

Built for the Theme Park, the only level with gaps.

- `Track.jump()` leaves a ramp, a gap and a way down, and lists the gap in `track.gaps`. How to declare one is in [adding.md](adding.md#adding-a-level).
- **Whether a car gets over is settled at the edge:** at `Track.Gap.slowest` or faster it's `RaceCar.State.JUMPING`. Nothing is random.
- In the air a car keeps its speed over the ground, so `Track.flight(dist, speed)` gives its height and steepness from those two alone. Replays, saved runs and other PCs need nothing new.
- Too slow: `FLYING` with `fell`, as out of a loop. It loses 15% of its speed (`RaceCar.SHORT`), and comes back where holding space clears the gap.
- A car that stops on a ramp rolls back for a run-up. One that stops on the flat just before the ramp doesn't, and falls in if it holds space. One rolling backwards stops at the far edge.
- Nothing can be used in the air, oil can't be left within 0.7 of an edge, and Sticky Tyres don't hold a car down at one.
- The bot: `Autopilot._for_gaps()` says how fast it must be before a gap, and that goes above the limit for bends.

**The landing is only seen and heard:** the rules don't know about it.

- In the air `Racer._nose()` tilts the car forward, ready to land on its front wheels, from `Track.flight()` alone.
- `Racer.Landing` then drops the rear onto the track, with the slam, and sinks and bounces it. It's harder the faster the car comes down.
- `ToyCar.sink()` turns the whole car about its front axle, and puts the wheels, axles and soft shadow back.
- **Each car's numbers are in `ToyCar.LANDS`.** `tools/test_jumps.gd` measures every model against them.
- The replay keeps the sinking in `Racer.snapshot()`, and is silent. The ghost works it out from its run, so saved runs didn't change.
- Landing back after a ridge on the Roof is separate, and unchanged.

## How two to four PCs race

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

## Unlocking

- A win over 3 laps or more against a level's robot opens the next level and earns its prizes, listed in `PRIZES` in `scripts/unlocks.gd` for every level. Time Trial, Free Ride, multiplayer and robots at the player's wheel (`--perf`, `--shots`, tests) earn nothing.
- A car is locked only if the level that gives it is in `Level.all` and hasn't been won. So **adding a level locks its cars and the level itself** with no other change. Abilities are always locked until earned.
- Levels open in the order of `PRIZES`, not of `Level.all`. In multiplayer every level is open, but each player only has their own cars and abilities.
- It's kept on each PC in the `unlocked` section of `user://settings.cfg`: `levels`, `abilities`, `cups` (the best metal by level id), `trophies`, `medals` (the same for Time Trial), and `song_next` until the Great Scoot's song has played. "Reset Progress" in the Developer menu erases that section and the best runs (`Unlocks.reset()`), and "Unlock Everything" fills it. That menu shows once `on` in the section `developer` is true.
- The best run on each level is in `user://best/<level id>.run`, and the best time is the one in there. A run driven on a changed track no longer counts. Tests have a folder of their own.
- The robot drives a car that can be won on that level, never the player's own.

## Sound and music

- Cars and explosions are only heard during a race, not in its replay or behind the menu. Jim's choice.
- Settings has separate volumes for sound and music, remembered in `user://settings.cfg`.
- **Songs go in `~/.local/share/godot/app_userdata/Not Wheels/music/`.** MP3, OGG and WAV work. They play shuffled in the menu and in races, more quietly in races. `FIRST` in `scripts/music.gd` names the one that always opens the menu. The first race skips to a random one. Each PC needs its own copy, and both desktops have one.
- Songs in folders inside that one don't play, except `music/great_scoot/`. That one holds the song that comes with the Great Scoot, which plays first in the race after winning it, and then only while that car is driven.
- Match a new song's loudness to the rest: they're all at -16 LUFS. For example `ffmpeg -i in.flac -map 0:a -af volume=-4dB -c:a libvorbis -q:a 6 out.ogg`, with the volume set from what `ffmpeg -i in.flac -af ebur128 -f null -` measures.
- **Never put songs in this repository.** It's public, and Jim's songs are copyrighted.

## The cat

- Where it is depends only on the race clock and on `crossings`, the moments it set off. The PC of the first player still in the race decides those and the others copy them, so every PC shows the same cat, and so does the replay. Where it looks is up to each PC.
- **Neither its model nor the dog's is in git.** After a fresh clone, run `tools/fetch_assets.py`, then `blender/cat.py` and `blender/dog.py`, then import. Without them the game still works, with no cat or dog. An app only has them if the PC that builds it does.
- Paws are placed first and the body follows them, so they never slide or stand on a rail.

## Graphics levels

| | High | Medium | Low |
|---|---|---|---|
| Renderer | Forward+ | Forward+ | Compatibility |
| Left out | Nothing | Reflections of the room on the floor, blur behind the car | Those, plus fine contact shading, sunlit haze, dust, and the light cast by the cars' top-speed effects |
| The cat's fur | 9 layers | 4 layers | None: smooth skin |
| Different | | | 3D drawn at 58% resolution, no shine or fine surface detail on the room and track (cars keep theirs), one simpler shadow map instead of four, simpler shapes far away, a plain haze, a softer sun |

- All three keep the baked light, and the writing is always full resolution.
- **On Low the track is changed as it's shown,** by `Graphics.simplify_track()`. `Track.close_gap()` stretches the pieces 0.5 mm so they meet, or the joints flicker. `Shade`, a plain strip made by `Track.shade()` and hidden on High and Medium, throws the track's shadow instead of the thin rails. After changing either, rebuild the rooms. No bake needed.
- The level is remembered in `user://settings.cfg`. Godot reads the renderer from the same file as it starts (`project_settings_override` in `project.godot`), so going to or from Low needs a restart. The game offers one.
- On the first run, built-in graphics get Low, older Radeons ("Radeon R9" and so on) get Medium, and anything else gets High. A PC that needs Low restarts itself once.
- For a run with its own settings, `XDG_DATA_HOME` must be an absolute path. Godot ignores a relative one and uses the real settings.
- To try a level without saving it, add `--graphics=Medium` after the `--`. For Low, put `--rendering-method gl_compatibility` before the `--`. Both work with the speed test and stills.
- **Keep Intel in `depth_prepass/disable_for_vendors`** in `project.godot`. Without it, white patches flash over the furniture in Low on the laptop. It only shows on Intel graphics, so look at Low on the laptop itself, in motion or in consecutive frames.
- **Check anything new in Low too**, especially shaders. Explosions had no fire or smoke there until `effects/puff.gdshader` learned how that renderer stores depth.

## Four tracks in one room

`living_room.scn` holds a track for each number of players from one to four, each with its own pillars and books (`Track1`, `BookStacks1`, `Supports1` and so on). Only one shows at a time. `Level.use_track()` swaps the plastic, the collision shapes and the baked light, which takes about an eighth of a second. A track without its own bake borrows the dual track's light, and its plastic is lit by probes.

| | Lap length | Robot's clean lap | Lanes differ by |
|---|---|---|---|
| Single | 188.0 | 11.1 s | |
| Dual | 188.0 | 11.1 s | 0.04 |
| Three lanes | 188.2 | 11.3 s | 0.07 |
| Four lanes | 188.3 | 11.3 s | 0.11 |

The room is lit by one real-time sun with shadows. Bounced light is baked. Small and leafy props take light from probes instead of the bake.

## Stack

| Part | Choice |
|---|---|
| Engine | Godot 4.8 stable, Forward+ renderer on Vulkan, at `~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64` |
| Language | GDScript |
| Modelling | Blender 5.2.2, scripted in Python, at `~/.local/opt/blender-5.2.2-linux-x64/blender` |
| Font | [Rubik](https://github.com/googlefonts/rubik), SIL Open Font License. The licence sits beside it in `assets/fonts/` and must ship with the game. The logo is drawn from Adwaita Sans, in `tools/logo_font/` |
| Furniture, textures, sky | [Poly Haven](https://polyhaven.com), CC0 |
| Explosions and crashes | [USC Optical Sound Effects Library](https://archive.org/details/Red_Library_Explosions), CC0: old film studio recordings |
| Engine, tyre squeal, backfire, lightning, meow and bark | Freesound, CC0: a [Toyota Supra](https://freesound.org/s/496171/) by editboy23, a [Maserati idling](https://freesound.org/s/585215/) by myeclecticself, [tyres](https://freesound.org/s/71739/) by audible-edge, a [car with antilag](https://freesound.org/s/797835/) by modusmogulus, [sparks](https://freesound.org/s/396470/) by kev_durr, a [meow](https://freesound.org/s/156643/) by Yoyodaman234, and a [bark](https://freesound.org/s/530604/) by _natiKatz. Wheels, the spider's rustle, the swing's creaks, the football's thud, the spanner's clatter, the washer's spin, the baggage belt's buzzer and beeps, the rack door's handle and shutting, and the crash cymbal with its kicks are made by `tools/build_sounds.py` |
| The slam of a landing after a jump, the Server Room's door, the magpie, the drop tower and the sparks at the gaps | Jim's own clips, the slam made with AI, in `tools/recordings/`. Cut by `tools/build_sounds.py` |
| Cat and dog | "Ginger Cat (rigged with IK)" and "German Shepherd" by Paweł Wałasiewicz, from [Blendkit](https://www.blendkit.com), royalty-free. **Not in the repository:** the licence doesn't allow sharing the models |
| Person | "Male Hoodie Standing" by OverseerThuror, from [BlenderKit](https://www.blenderkit.com), CC0 according to the uploader |
| Toy car | [Khronos ToyCar](https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/ToyCar), CC0, by Guido Odendahl and Eric Chadwick. The blue car is a recoloured copy |

Code: <https://github.com/Jimfarrugia/notwheels>, public, so keep private details out of it.

Of Godot's export templates, only the one for 64-bit Linux is installed, in `~/.local/share/godot/export_templates/4.8.stable/`. Not installed: a software Vulkan driver (one way to bake without the GPU).
