# Commands

Run these from the project folder. From anywhere else, replace `--path .` with `--path ~/Projects/notwheels`, or Godot opens its project manager instead. The rooms (`environments/*.scn`) aren't in git because every rebuild rewrites 38 MB. After a fresh clone, run the import command and then the rebuild command before starting the game. Rebuild after pulling a change to the build script too: without collision shapes, crashed cars fall through the floor.

For a second checkout on the same PC, copying `.godot` and `environments/living_room.scn` from the first saves the import and rebuild (`cp -r --reflink=auto`).

```bash
# Play (arrows and Space in the menu, hold Space to go, Escape pauses)
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --path .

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

# Stills of the cat on the track with 1 to 4 lanes, on a hidden display (about 25 seconds). Of the dog with --level=back_yard at the end. It doesn't work for the football, the swing or the bag
tools/offscreen.sh -s tools/cat_shots.gd -- 2 /absolute/existing/folder

# Make the person's model again from the downloaded one. No GPU. Then import
~/.local/opt/blender-5.2.2-linux-x64/blender -b --disable-autoexec --factory-startup .person/male_hoodie_standing_2k.blend -P blender/person.py

# Test the person who pulls a bag across the track. No GPU
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_bag_grab.gd

# Test the Park's swing. No GPU
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_swing.gd

# Test the Recording Studio's crash cymbal. No GPU
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_crash_cymbal.gd

# Test the Server Room's rack door. No GPU
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_rack_door.gd

# Test the Garage's spanner, the Roof's football and the Laundry's suds. No GPU
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_spanner.gd
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_football.gd
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_suds.gd

# Check the jumps, and print what each one needs. No GPU
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_jumps.gd

# Drive the jumps: choose the map "Jump Test" in Race or Free Ride, for one or two lanes. Starts after about 4 seconds.
# It uses a copy of the PC's settings, so nothing won there counts. Close every other copy of the game first
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --path . -s tools/drive_jumps.gd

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
SHOTS=/absolute/existing/folder tools/test_two_pcs.py shots   # PLAYERS=2 for a race between two

# The same on another graphics level
LEVEL=Low tools/test_two_pcs.py speed

# Test the sound. No GPU, silent, about 40 seconds. Add "-- --record=/absolute/file.wav" to save a sample race instead, and "--car=2" for another car
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_sound.gd

# Test the menus. No GPU, about 2 seconds
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_menu.gd

# Test the cups, trophies and tabs. No GPU, about 20 seconds
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_trophies.gd

# Model the trophies and the turntable again. No GPU. Then import
~/.local/opt/blender-5.2.2-linux-x64/blender -b --factory-startup -P blender/trophy.py

# Test holding space in the Collection. No GPU, about 3 seconds
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --fixed-fps 60 --path . -s tools/test_collection.gd

# Stills of each car's effect there, and its longest frames, on a hidden display (under a minute)
LIMIT=110 tools/offscreen.sh -s tools/collection_shots.gd -- /absolute/existing/folder

# Test unlocking, from an empty settings file. No GPU, about 40 seconds
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_unlocks.gd

# Test what can be done after a race, and the bot. No GPU, about 40 seconds each
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_after_race.gd
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_bot.gd

# Stills of what is locked, of each prize, Settings, the pause menu and the choices after a race, on a hidden display
LIMIT=150 tools/offscreen.sh -s tools/unlock_shots.gd -- /absolute/existing/folder

# Test Free Ride, the medal times, saved runs with the ghost, and Time Trial. No GPU, up to 30 seconds each
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_free_ride.gd
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_medals.gd
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_ghost.gd
~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64 --headless --path . -s tools/test_time_trial.gd

# Stills of Time Trial, on a hidden display. For Low, see the top of the file. "--time" instead names slow frames
LIMIT=170 tools/offscreen.sh -s tools/time_trial_shots.gd -- /absolute/existing/folder --graphics=High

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
LIMIT=110 tools/offscreen.sh -- --perf   # without LIMIT it's cut off at 60 seconds, too soon for the longer levels
tools/offscreen.sh -- --shots=/absolute/existing/folder

# The same on Medium, then on Low
tools/offscreen.sh -- --graphics=Medium --perf
tools/offscreen.sh --rendering-method gl_compatibility -- --perf

# A first run on Low, with no shader built before. Do this after adding a car, an effect or a level: a slowest frame far above
# the usual means something new is first drawn mid-race, and belongs in _warm_up() in game.gd
# It needs a quiet PC: other work made its slowest frames several times slower. LIMIT=100 keeps it from being cut short
# Not in /tmp, which is in memory: each run left 55 MB there
t=$PWD/build/first_run; mkdir -p "$t"; LIMIT=100 XDG_DATA_HOME=$t XDG_CACHE_HOME=$t MESA_SHADER_CACHE_DIR=$t tools/offscreen.sh --rendering-method gl_compatibility -- --graphics=Low --perf; rm -rf "$t"

# True GPU load of the game while it is running
tools/gpu_load.py

# Build the Linux app into build/. No GPU. Imports and rebuilds the room first: about 15 seconds, or a minute in a fresh clone
tools/build_app.sh

# Speed test the built app. Works for stills too
GODOT=tools/run_app.sh tools/offscreen.sh -- --perf

# Race copies of the built app against each other. No GPU
APP=build/NotWheels/NotWheels tools/test_two_pcs.py

# Bake bounced light for the track with 1 to 4 lanes, in the living room or the level named. Rebuilds the room before and after.
# Shows Jim a notification at the start and end, and a minute before if the "Fan Brrr" profile in CoreCtrl is off. Refuses if the PC stays busy: ask Jim, then put ASKED=1 in front
tools/bake.sh 4
tools/bake.sh 4 garage

# Download the art and the cat again, with checksums (the toy car has none)
python3 tools/fetch_assets.py
```

The bake finds meshes by name, so **an old `living_room.scn` with a newer `.lmbake` shows a dark track**. Rebuild the room. Never save a `.lmbake` from a `--headless` run either: Godot silently drops the light probes, and cars and small props turn black.

The bake opens the editor, which reorders `project.godot` without changing any setting. Leave that out of the commit.

A bake is needed after changing baked objects, the track shape or the sun. Baked furniture is in all four bakes. Moving probe-lit props doesn't need one.

## Putting the app on a PC

`tools/build_app.sh` leaves a folder, `build/NotWheels/`, and the same folder packed as `build/NotWheels.tar.zst`. Copy either to the PC and unpack it where it should stay. Run `NotWheels` to play, or `install.sh` once to add it to the app menu. If the menu already has a Not Wheels that starts something else, `install.sh` leaves it alone and says how to replace it. Settings are shared with the project version. On all three PCs, the menu entry starts the app, so **after changing the game, build it and copy it to each of them**, or they'll play an old version.
