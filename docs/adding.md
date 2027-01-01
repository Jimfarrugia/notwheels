# Adding a car or a level

## Adding a car

1. Write `blender/<name>.py`, like `not_rod.py`. It must fit `ToyCar.SIZE` (0.38 wide, 0.236 high, 0.78 long) and stand on its wheels. A car of another shape says so in `ODD`, in both `scripts/toy_car.gd` and `tools/test_cars.gd`. List dark materials first, because stray texels at the edge of a patch take an earlier one.
2. Each object it exports is a piece of its explosion. The ones called `Wheel...` turn. All share one set of textures: `_color`, `_orm` and `_normal`.
3. Import, then in the new `.import` files set the model's `root_scale` to 1 and `light_baking` to 0, and make the textures VRAM-compressed in high quality with mipmaps. Copy the values from `assets/models/not_rod/`. Import again, and delete the `.glb.unwrap_cache` that the first import left.
4. Add it to `PAINTS` in `scripts/toy_car.gd`, and its dot on the map to `CARS` in `scripts/style.gd`. Both PCs need the same list, because the network sends a car's place in it.
5. Say which level gives it in `PRIZES` in `scripts/unlocks.gd`, or it's free from the start.
6. If it does something near top speed, when slowing down or when pulling away, add it to `SpeedEffect.of()`. Parts that move by themselves must be separate, and not be called `Wheel...`. Name those that open in `loose` in `finish()`, or they bake shade onto what's behind them.

7. Give it a line in `ToyCar.LANDS`, for how it lands after a jump, or it gets the die-cast car's. `tools/test_jumps.gd` checks it.

Cars differ in looks only. The rules and the collision box are the same for all. `tools/car_shots.gd` stands every car about 1 cm above the floor, so they seem to float in its first four stills.

**Learnt with the three cars of the tenth round:**

- The kit's `lathe(..., axis="Z")` points down, so a profile meant to go up needs its first numbers negated.
- Two rounded corners closer together than their radii make an outline cross itself, and a boolean cut then empties the whole body without a warning.
- Tubes need ten sides or more to look round, because edges over 38 degrees are kept sharp.
- Very thin parts get black specks from the texture. Give them a plain material in their effect, as the Tour Bus's sign has.
- A glowing colour that looks right on Low is too pale on High and Medium: multiply it by about 0.4 to 0.55 there.
- Copy the `.import` files of another car before the first import, without their `uid`, `path` and `dest_files` lines. Then one import does.

## Adding a level

Everything about a level hangs on its id, such as `garage`.

**Every level needs something of its own that gets in the players' way and suits its theme** (Jim, 1 January 2027), like the Attic's spider and the Back Yard's dog. Plan it with the sketch. So far each has a warning that can be heard, is the same for every lane, and follows from the race clock, so that all PCs and the replay agree.

1. **Layout:** a `..._layout.gd` like `scripts/garage_layout.gd`, with what that one has: `track(lanes)` for 1 to 4 lanes, `menu_view()`, `SHOW_CAR` and `SHOW_FROM` (where the turntable stands, and the side it's seen from in degrees: it needs 2.0 units free behind, 1.25 to each side and 2.9 in front), `WHOLE_ROOM_FROM`, `WHOLE_ROOM_AT`, `BLASTS` (where Low tries out explosions as it gets ready: one or more, anywhere cars might land) and `STILLS` (views for `tools/track_shots.gd`).
2. **Room:** a script like `tools/build_garage.gd`, which extends `build_living_room.gd` and replaces only what differs. It saves `environments/<id>.scn`, which git ignores. It needs the parts in `Level.PARTS`, by those names. Whatever belongs to one track goes in a holder with `lanes` metadata. The plastic's shapes go on the `Racer.TRACK` layer and the rest on `Racer.ROOM`. What a flying car explodes on is in the group `floor`. It takes `--bake=N`: copy `_initialize()`.
3. **Entry:** a line in `Level.all`. Its prizes are already in `scripts/unlocks.gd`, by id. An animal is optional. The order is the menu's, and the network sends a level's place in it.
4. Import, build the room and run the tests. They cover every level by themselves.
   - **Keep the app small:** add the room's own model (`assets/<id>/<id>.glb`) to `exclude_filter` in `export_presets.cfg`, and any picture that only the build script uses. The room carries its own copy, so the game never loads them. Furniture (`.gltf` in `assets/models/`) is left out already. Models that a script loads while the game runs must be `.glb`.
5. Look at it, and time it, with `--level=garage` after the `--`. It works with `--perf` and with the stills of tracks, cars and the cat. `--shots` is made for the living room's loop, and would wait for ever on a track without one.
6. Bake with `tools/bake.sh 2 garage`. It refuses if the PC is busy: then ask Jim. Until then the level works without baked light.

- **An animal** needs every function that `game.gd` calls on the cat: `create`, `place_on`, `think_ahead`, `use_track`, `decide`, `in_the_way`, `trips`, `show_at`, and `crossings`, and `SEEN_FROM`: how far off the robot lets go. `scripts/animal.gd` has the shared parts. It needn't be an animal: see the swing, spanner, football and suds.
- **`SEEN_FROM` of 30 is enough to stop from top speed.** At 20, a fast car arrived too late to stop and too early to miss the spider. Where the crossing is downhill, it must reach back to where a car can still stop (36 on the Roof). Something that isn't meant to stop a careful driver has 0, like the suds.
- **Something that moves takes its baked light from the middle of its box.** Foam flat on the floor was nearly black in the shade until its box was made 3 high (`custom_aabb`).
- **A jump** is declared in the layout's `track()`, between `line()`, `arc()` and `loop()`: `t.jump(a, b, ramp, high, gap)`, straight ahead from a to b, at any height. What's left after the ramp and the gap is the way down. `t.loop()` also takes how much lower it comes out, and which way the car goes.
  - Start from a ramp 6 long and 1.4 high, a gap of 4 and a way down of 12. Draw 9 flat units or more before the ramp, and 23 straight units without a loop after the edge, for the rocket. `tools/test_jumps.gd` prints these numbers for any level with a gap.
  - **The first gap must be at least 50 along from the start,** or a car rolling on after the finish blows up in it. Keep the slowest safe speed under about 18.
  - The plastic ends in plain cuts, and no clip or pillar comes within 1 of an edge. Whatever is put there needs supports of its own, and must stay out of the cars' way.
  - Nothing that gets in the way should cross where cars fly: a car in the air can't be tripped.
  - With 3 and 4 lanes, a slow, late driver fell out of the test track's loop, which shifts further sideways. Watch the loops' width there.
- **Things that move** go in the group "moves", with their place in the metadata "still". The animal moves them from `show_at()`, by the race clock, so the replay and other PCs agree. So the Back Yard always has a `Dog`, without a body on a PC that lacks the model.
- **A hump that throws cars** has to be listed in `Track.ridges`. Everywhere else, humps never do. On a track with ridges, any car that comes off may land back on it.
- **A MultiMesh loses its contents** when a room is built headless. `scripts/grass.gd` fills it in as the room loads.
- **Where no pillar may stand,** `ground()` in the layout returns a great height, as inside the Laundry's washer.
- **Fewer than four lanes** isn't possible yet. It would take a limit on `Level`, used in `_gather()` and `_invitation()` in `game.gd`, the start line's "Room for" in `hud.gd`, `Level.PARTS`, and the track and driving tests.
- **On Low, a level can have its own light:** the sun's metadata `low` (strength), `low_reach` and `low_bias` (shadows), and the environment's `low_haze` (colour), `low_haze_density` and `low_ambient` (how strong the plain light is).
- **On Low, rooms have no shine or fine surface detail,** and bare metal looks like plain paint. That happens by itself (`_dull()` in `scripts/graphics.gd`), so judge how the level reads without it.
- **The sky's strength in a bake** depends on how much of it the level lets in (`environment_custom_energy`): 7 for the living room's windows, 4.5 for the Garage's open door, 1.1 in the Back Yard, 0.9 for the Roof, 8 for the Laundry's three windows and for Baggage Claim, and 6 in the Attic, which also has a glow of its own.
- **A level with something big and hollow in it,** like the Roof's house, must say where a bake measures light for moving things: `_probes()` in `tools/build_roof.gd`. Left to itself, Godot measures inside the hollow, and cars turn dark.
- **When a bake comes out too dark or too bright somewhere,** check these before baking again:
  - A model that is baked needs `light_baking=2` in its `.import`. Nothing warns: it just stays black.
  - Light is only baked on the front of a sheet, and a sheet only throws a shadow from its front.
  - A rounded edge thinner than a light sample can be measured under the floor, in open sky, and then it glows. Give skirting a square foot.
  - Metal needs `disable_specular_occlusion` in dim places.
- **The editor reopens what it had open last time.** On 29 December 2026 that made `tools/bake.sh 2 roof` bake the Garage. Now it waits until the right level is in front, and refuses otherwise. Afterwards, check that the level's `.lmbake` is over 100 KB: an empty one is 385 bytes.
- **Opening the editor for a bake** changes the `.import` files of textures it hasn't seen in 3D before. Commit those.
- Changing level freezes the picture for 1 to 2 seconds on Jim's PC while the room loads.
