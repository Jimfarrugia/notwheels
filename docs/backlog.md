# Backlog

In suggested order. Tick items off here, and record any choices in [decisions.md](decisions.md). What was finished in each round is in [history.md](history.md).

## Start here

**Five rounds are finished, with six levels.** The Hard bot moved from the fifth to the sixth. After the fourth, on 29 December 2026, Jim said: "I'm happy with the new levels." Four levels are left, in section 5. **Races for one and two players are the main focus** (Jim, 28 December 2026). Low "could be quite worse and still be fine", so outdoor levels can cut much more there.

All PCs need the same version. **All three have the fifth round's version, with the new rocket flame and backfires** (29 December 2026). Ask Jim before touching Dad's PC or the laptop.

### What comes next

- [x] **Housekeeping** (29 December 2026): old working copies, branches and builds deleted, the look test and unused art removed from the repository, and test scripts no longer fill the memory. The docs every session loads are down from about 39,000 tokens to 3,000, and `CLAUDE.md` says which work goes to Sonnet and how to keep usage low.
- [ ] **Jim's notes from playing the fourth round.** See the next section.
- [x] **Dad's PC and the laptop updated** to the fifth round's version (29 December 2026).
- [ ] **Time the newer levels** on Dad's PC, on Medium. The laptop is done: see [performance.md](performance.md). A first run on Low with the Great Scoot isn't timed yet.
- [x] **Shrink the app** (29 December 2026): from 1.64 GB to 1.50, and the packed copy from 1.12 GB to 0.99. What else could go, and what Jim turned down, is in [decisions.md](decisions.md).
- [ ] **The sixth round,** agreed with Jim on 29 December 2026. It starts after his usage resets, on 31 December at 20:00 UTC:
  - **First, the Sticky Tyres bug,** before the Hard bot, which will use abilities the same way. Sonnet: the cause and the fix are written below.
  - The Hard bot: see Jim's notes below. Opus.
  - Jim's notes from playing the fifth round, also below. **The laptop's speed comes before the new levels** (agreed with Jim), because it decides how much detail they can afford.
  - **The next two levels,** Baggage Claim and the Park, each from a sketch first: see section 5. Opus.
  - A batch of small fixes, on Sonnet:
    - From Jim's notes of the evening of 29 December, below: the reward screen's shadow, the pause menu's Settings and Next Song, Now Playing, and choosing the Difficulty before a race.
    - "You win! Waiting for Player 3 and Player 4" is written over the lap count: section 1.
    - The sky through the living room's windows on Low, and the book under its climb: section 3.
    - In the results, "Total" nearly touches your own time when that is over a minute (about 3 pixels). `Results` in `scripts/hud.gd`.
    - Make `land_on_the_roof` in `tools/test_two_pcs.py` land every time: see the rules for tasks running together.
    - In the Back Yard, the ground pokes slightly through the trowel near the house (Jim, 29 December 2026). It lies at a height of 0.45, set by hand in `tools/build_back_yard.gd` (line 114).
- [ ] **After the sixth round** (order suggested by Claude, 29 December 2026):
  - **The seventh: the Developer menu, then the trophies,** see Jim's notes of the evening of 29 December, and the Kind Man Van's door, see section 6.
  - **The eighth: the Recording Studio and the Tour Bus. The ninth: the Theme Park and the Clown Car.** See sections 5 and 6. Each level from a sketch first. Opus.
  - **Jim's notes of 1 January 2027 fit in like this** (suggested by Claude, not agreed yet):
    - **The seventh, as well:** "Watch Replay" after a race, and 1 lap only for developers, which needs the Developer menu. Both are small, and written down well enough for Sonnet: see section 1. Opus: the Collection's tabs, since the trophies rebuild that view anyway: see section 7.
    - **The ninth, as well:** the Theme Park's jumps. They need new driving rules, so build and test those before the level's room.
    - **The tenth: Race, Time Trial and Free Ride,** with best times, medals and the ghost: section 7. Opus. It doesn't wait for the new levels, so it can come before the eighth if Jim would rather have it sooner.
    - **The eleventh: something that gets in the way on the Garage, Roof and Laundry, then the achievements.** In that order, because some achievements may be about those. Opus for the first, and for saving clips.
    - **The twelfth: the computer room and KITT. The thirteenth: Uluru.** Each level from a sketch first. Opus.
    - **No round yet:** the levels in "Only ideas so far" (section 5), Challenge Mode and shared challenges (section 7).
- [ ] **Once all the tracks are finished:** perhaps lessen how much slopes speed cars up and slow them down. Jim finds it fine for now, but maybe slightly too strong. He'll decide then.

### Jim's notes of 29 December 2026

From playing the fourth round. **Still to do: the Hard bot.** Jim put it off until the week's usage resets, on 31 December 2026 at 20:00 UTC. The crashes, "Change Car", the Firebird's flame and the Great Scoot's fire and cables are finished: see [history.md](history.md#the-fifth-round). 

- [ ] **A much harder Hard bot, which uses abilities.** Jim: "Hard difficulty feels too easy." It should be extremely difficult to beat without using your own abilities effectively.
  - It uses each ability once in every race, and only those the player has unlocked (`Unlocks.abilities()`).
  - It chooses its moments: no Rocket Boost straight into a hard turn unless Sticky Tyres are also active, no Sticky Tyres at the start of a long straight, and so on.
  - `scripts/autopilot.gd` knows the fastest safe speed all round the lap (`limit`), which is what it needs to pick them. `Race.use()` takes any car.
  - Hard uses 60% of the grip in bends (`CARE`). More makes it faster, but at 65% the Roof was barely winnable.
  - **Before the player has any abilities,** it should be about as hard as now (Jim).
  - **Why Hard seemed worse than Normal: Jim's oil.** Jim: it "would often drive recklessly". In the Laundry he needed over 10 tries to beat Normal and fewer than 3 for Hard, though he had practised by then. Measured on 29 December 2026, in simulated races of 3 laps:
    - On a clear track Hard never crashes, and is faster than Normal on every level. But only by 1.4 to 3 seconds: 25.3 against 26.7 in the Laundry.
    - With one patch of oil in its lane, both crash in 7 of 16 races in the Laundry, depending on where it lies. A crash costs 3 to 4 seconds, so one good patch outweighs Hard's whole lead. In the Living Room and on the Roof, oil makes Hard crash more often than Normal.
    - Jim did use Oil Slick in the Laundry races he won: "That must be it." **The bot doesn't notice that it's on oil.** A Hard bot that eases off while `oily` would cure most of it. The web and the animals weren't measured. The script is `build/orchestrator/oil_bot.gd`, only on Jim's PC: add `-- 4` for the Laundry.
  - `tools/test_bot.gd` demands that a careful player beats Hard without abilities. Keep that for a bot without abilities. For a bot with them, such a player should nearly always lose, and one who uses abilities well should be able to win, on every level.
  - **Boosts and the web** (measured on 29 December 2026 in the Attic, with Hard's care): one catch costs an ordinary car about 1 second and a boosted one 2.3 to 2.5. Once the web is there, a boost lit from about 17 before it (235 on the lap) until it lets go is mostly wasted. It's worth most lit at 24 to 48: about 2 seconds. Holding space for a whole boost crashes if it's lit at 72 to 78, or at 114 to about 230. The full table is in `build/orchestrator/notes/round_5_web.md`, only on Jim's PC.
  - Easy and Normal stay as they are.

### Jim's notes from playing the fifth round

29 December 2026, on his PC, with every level on Medium and Low. **Medium: "Everything seemed fine."** The Rocket Boost's flame and the backfires are done: see [history.md](history.md#the-fifth-round). The rest is for the sixth round.

- [ ] **The spider's sound** before it sets off should be more of a skittering. It's `rustle()` in `tools/build_sounds.py`, all synthetic. Jim picked earlier sounds by ear from three of each. A recording would be a download, so ask first.
- [ ] **See a car's effect in the Collection** by holding space with the car selected, because "it's hard to see some of the effects" in a race.
  - Space does nothing there now. The view is `_show_car()` in `game.gd`, and the list is `_open_cars()` in `scripts/menu.gd`.
  - Effects follow the speed given to `follow()`, and the car on show stands still. So the Great Scoot's trails, which are left behind on the track, need something of their own. The Not Rod and Batmobile spit flames on letting go, and the Snub Nose lifts as it pulls away.
  - Green and Blue have no effect, and a car still to be won must stay secret. Cars are muted behind the menu, but **here the car's sounds should play too** (Jim).
- [ ] **On Low, thin gaps flicker across the track** as the car drives along it. In Jim's recording (Roof, on his PC) they're at the joints between the pieces. `pieces()` in `scripts/track.gd` leaves 0.8 mm between them on purpose. Probable cause, not tried: at Low's 67% resolution that's thinner than a pixel, so it comes and goes, while High's TAA smooths it. Changing the pieces' shape would mean baking again. Something behind the gap, or drawn over it on Low only, wouldn't.
- [ ] **60 FPS, or close to it, on the laptop.** Jim: the 30 FPS cap is "the most noticeable thing about low settings", and Low looks "much better than I would expect", so there's room to cut. **Replaces** the choice of an even 30, if it can be reached.
  - **Measured on 29 December 2026: it can be reached.** Without the cap, laps already average 40 to 51 FPS. With 50% resolution, no MSAA and a shadow map of 1024 instead of 4096, they average 71 in the living room and 82 on the Roof, the two slowest levels. The menu and replay reach 55 to 71. See [performance.md](performance.md).
  - **But Jim doesn't want MSAA off:** he saw the jagged edges, and would rather lose reflections and lighting. He only saw it off together with 50% resolution, which makes edges coarser too, so check whether 50% with MSAA is good enough for him.
  - **Measured with MSAA on** (29 December 2026, stopped races and the menu on the Living Room, Roof and Attic, in ms a frame): 50% and the small shadow map 15 to 20. The same without room reflections 13 to 17, and without any shine or normal maps 11 to 15. **58% resolution without shine or normal maps: 13 to 18,** and 67% 15 to 21. The track's clear coat costs nothing. All of it is in `build/orchestrator/laptop_speed/shine.txt`, only on Jim's PC.
  - **Jim chose 58% without shine or normal maps,** from the laptop's pictures. **The most stand-out flaw to him: the shadows on the sides of the track.** They turn into patches with the 1024 shadow map, and have small saw teeth with today's 4096. Try 2048, and the sun's `low_bias` and `low_reach`, and compare close-ups of the living room's bend at 75% of the lap. On the Roof the small map saves 6 to 10 ms, so time it again there.
  - **Cars must keep their shine and reflections:** without them, Green turned black. And without shine the Roof's track turns yellower.
  - All of it is set in `_apply()` in `scripts/graphics.gd`. **Still to do:** judge how it looks, on the laptop's own screen too, decide on a cap of 60, and time the other four levels. Haze costs 1 to 3 ms, if the living room's menu and replay need a little more.
  - It makes the track gaps above flicker more, so cure those first or together.
  - Mind the heat: the processor reached 80°C in runs of a minute and a half. Needs the laptop online, and Jim's yes.
  - Best done before the two new levels, because it decides how much they may cost.

### Jim's notes of the evening of 29 December 2026

Nothing here is built yet. Jim left the choice of round to Claude: everything is in the sixth, except the Developer menu and the trophies.

- [ ] **Bug: a car can fly off the track with Sticky Tyres on.** It has happened to Jim four times where the track first crosses the Roof's ridge, each time with Rocket Boost on too and the car accelerating. Perhaps once or twice on other levels, but he isn't sure. The fourth is in `docs/images/sticky-tyres-fail.webp` (10 seconds, only on Jim's PC). Once this is fixed the new test takes its place, and the recording can go.
  - **Cause: an ability starts one tick (1/60 second) late.** `Race.use()` only notes that it was used. `_race()` in `game.gd` then moves the car first, and turns the ability on afterwards, in `_show_abilities()`. If the car takes off in that one tick, the ability counts as used, but the tyres weren't sticky yet.
  - The recording fits: Rocket Boost is used about 4.10 seconds in, Sticky Tyres one frame later with the car still on the track, and in the frame after that the car is in the air with green wheels.
  - Repeated on 29 December 2026 in a headless simulation of that ridge, with the game's own order of steps: both abilities used on the very tick of the take-off, and the car flies. Used 1 to 5 ticks earlier, it holds. With the abilities turned on before the car moves, it holds every time.
  - **Rocket Boost isn't needed for it.** Any place where a car comes off can do the same, so other levels too. The ridge is probably the worst because a car takes off there in a single tick, and it's where one saves the tyres for.
  - **Using abilities after leaving the track isn't allowed** (Jim), and already isn't: `Race.use()` refuses unless the car is driving.
  - **Fix, not tried in the game:** turn the ability on as soon as it's used, before the car next moves. `tools/test_abilities.gd` misses this because it sets `sticky` on the car itself. Add a test that goes through `Race.use()` on the last tick before the take-off.
- [ ] **A drop shadow on the reward screen's text,** to make it easier to read. It's `Prize` in `scripts/hud.gd`: "You won the Not Rod!", and an ability's sentence. The countdown, `_count` in the same file, already has a soft one.
- [ ] **"Settings" in the pause menu,** with Full Screen, Sound, Music and Back. Back goes to the pause menu. Graphics stays in the main menu's Settings only.
  - The pause menu is `pause()` in `scripts/menu.gd`, and there's one list for single player and one for races between PCs. The three settings are in `_settings()`, but each one opens the full Settings again when it's changed.
  - `_open()` sets `pausing` to false, and `_held()` in `game.gd` then closes the menu. So the new menu must set it to true again, as `pause()` does.
- [ ] **"Next Song" in the pause menu** skips to the next song. `_next()` in `scripts/music.gd` does that already, and leaves out the Great Scoot's song when another car is driven.
- [ ] **"Now Playing" in the top right corner while the game is paused,** such as "Now Playing: Fuel - Metallica".
  - Behind it a subtle gradient from dark to transparent, like the pause menu's, but only as large as the text needs. `Style.fade()` makes those.
  - Without an artist, only the title: "Now Playing: Fuel". With neither, the file's name without its extension, tidied up if needed.
  - Godot 4.8 reads the title and artist of OGG and WAV files (`tags` on the stream, checked with one of Jim's songs), but has no `tags` for MP3. All of Jim's songs are OGG. All eleven have both since 29 December 2026, on Jim's PC only. Dad's PC and the laptop get the corrected files together with the new songs Jim wants to add later.
  - **When one player pauses a race between PCs, it shows on the other screens too** (Jim). Each PC plays its own songs, so each shows its own. The others see `wait()` in `scripts/menu.gd`, not `pause()`.
  - Jim hasn't said what happens with no title but an artist, or with no songs at all.
- [ ] **Choose the difficulty before the race, not in Settings.** After "Single Player" and "Race the Bot", the first choice is a menu called "Difficulty": Easy, Normal or Hard. "Choose a Map" follows. "Bot Difficulty" goes from Settings.
  - In `scripts/menu.gd`, `_choose_rival()` goes straight to `_choose_map()` now, and Back in there goes to `_single`. With the bot it should go back to "Difficulty". "Race Solo" and Multiplayer don't change.
  - Start on the difficulty chosen last, which is saved already. Graphics moves up a line in Settings, and `_switch_graphics()` names its line by number.
  - `tools/test_bot.gd` calls `_switch_difficulty()`, and `tools/test_menu.gd` checks the way back from every menu.
- [ ] **Trophies for beating the bot on every level: Bronze on Easy, Silver on Normal, Gold on Hard.** Settled with Jim on 29 December 2026.
  - **Each level keeps the best cup won on it.** A small one beside each level's name in "Choose a Map" shows it, so it's clear what's left to beat. A win on Hard gives Silver and Bronze as well, and one on Normal gives Bronze.
  - **A trophy is won once every level then in the game has that cup or a better one. It's saved by itself and never taken away.** A new level only adds an empty cup. So trophies can be won at any time, however many levels are added.
  - **In the Collection,** the car stands on a turntable of bronze, silver or gold, for the best trophy won, with the trophies in the background. **The turntable turns the car, and the camera stands still.** What the scene is gets decided when we come to it: Jim isn't attached to the living room's floor.
    - Now the camera circles a car that stands still, on the floor of whichever level is loaded (`SHOW_CAR` in each layout), with what's behind it out of focus: `_show_car()` in `game.gd`. Choosing a car for a race uses the same view.
    - Before the first trophy the turntable is plain black plastic.
  - **Wins from before the trophies don't count.** Jim prefers a fresh start, to try the game as a new player would, and thinks Dad would too, with a clear way up that starts out easy. When the trophies arrive, the cars, abilities and levels already won are locked again too (Jim). **Ask before clearing it on each PC.**
  - The game doesn't remember which difficulty a level was won on, only that it was won (`levels`, see `scripts/unlocks.gd`). `Unlocks.win()` returns early for a level that was won before, so save the cup ahead of that.
  - Everything there is to win now still comes with a win on any difficulty: see [decisions.md](decisions.md).
  - **Perhaps later, once the trophies are in** (tentative): a small plaque at the foot of each trophy with a subtle engraving, such as "Defeated 6/7 vs Hard".

- [ ] **Developer options in the game,** for things like resetting progress (Jim, 29 December 2026). He wants no separate build and no launch option to remember. Agreed with Jim:
  - Typing a word on the main menu (**Jim still has to pick it**) adds "Developer" to Settings on that PC. It's saved in `user://settings.cfg`, so it's typed once, and a line in there hides it again.
  - To begin with it holds only "Reset Progress", which asks first, and "Unlock Everything", which gives every car, ability and level but no cups or trophies.
  - Progress is the `unlocked` section of that file: see "Unlocking" in [code.md](code.md#unlocking). Resetting mustn't touch the volumes, the graphics level or the songs.
  - Build it in the seventh round, just before the trophies, which need it for testing and for the fresh start.

### Rules for tasks running together

- Only one may use the graphics card at a time. `tools/offscreen.sh` and `tools/bake.sh` queue by themselves. Ask Jim before every bake.
- Only one may run `tools/test_two_pcs.py` at a time. Don't put it under a memory cap: it chooses how many copies to run from the PC's free memory, and at 8 GB it's killed without a word.
- **A full run of `tools/test_two_pcs.py` crowds even an idle PC,** and then a scenario or two may fail that shouldn't. Repeat what failed by name, a few times. **`land_on_the_roof` misses its landing by itself too,** in 2 of 9 runs, both before and after the newest change (29 December 2026). Probably because each take-off gets a random swerve, before the test straightens the car. It's the test, not the game. Making it steady is one of the small fixes above.
- **Branches that merge without a conflict can still break each other.** In the second round one session changed how a flame is set up, and another used the old way. Merge in a scratch checkout and run the tests there first.
- **`tools/offscreen.sh` and `tools/bake.sh` used to leave three or four KDE helpers running after every use.** By 28 December 2026 there were over 1,300 of them, holding about 8 GB, which probably helped the PC run out of memory. Both scripts stop them now.
- A new checkout lacks what git ignores: `.godot`, every `environments/*.scn`, `assets/models/cat/`, `assets/models/dog/` and Jim's photos in `docs/images/`. Copy them from the main checkout.
- **Mind the memory.** It ran out again at 03:54 on 29 December, when a script started sixty headless Godots at once: run many copies only with `xargs -P3` under a memory cap (`systemd-run --user --scope -p MemoryMax=6G`). At 19:01 on 28 December 2026 the PC ran out and the Claude app was closed, with three sessions, four Blender renders and copies of the project in `/tmp` at once. `/tmp` is in memory here: put copies in `build/`, and run no more than two renders side by side. On 29 December, 6 GB of old stills and test settings were still lying there. Delete what you put in `/tmp`, and don't use `mktemp -d` for a game's settings without removing it afterwards.
- Commit the main checkout first, or new ones start from old code.

## 1. Base game

- [ ] **Three and four players: try it for real.** Jim can't do this any time soon. Robots have raced three real PCs against each other, the laptop on Wi-Fi: same times, places and cat on each, and cars shown within about 4 cm. Still to judge then: the results table covering the left of the track with four players, which Jim doesn't expect to be a problem.
- [ ] **Time four cars on Dad's PC and the laptop.** Timed so far on the RX 580 only.
- [ ] **Low's first race on the laptop still hitches** two or three times, for up to 0.3 seconds, once per PC. It was 1.7. Probably not worth more work.
- [x] **High froze just after GO in its very first race,** for up to 1.3 seconds, and again at the first explosion (28 December 2026). Now 0.1 at worst. See "High and Medium set off two explosions" in [performance.md](performance.md).
- [ ] **On Low, the Garage's first replay hitches once** for about 0.13 seconds, in the very first run. It was 0.09 before unlocking came in.

- [ ] **With four players, "You win! Waiting for Player 3 and Player 4" is written over the lap count** in the corner. From before the fourth round.
- [ ] **The game crashed once on Dad's PC,** on 29 December 2026 at 10:32, as the Laundry opened for a race against the bot, on Medium. It was his first time in the Laundry, and about a minute after starting the new version. It didn't happen the second time.
  - **It crashed inside the graphics driver** (`libvulkan_radeon.so`, segmentation fault), in one of 12 of Godot's worker threads that were all building pipelines (`vkCreate...Pipelines`, judging by the pattern) at that moment. No script of ours was at fault as far as the report shows. The card itself reported nothing.
  - So the likely cause is a fault in the driver's shader compiler, met only while something is built for the first time. That would explain why it went well the second time: much was kept on disk. **Not proven, and not repeated.** It could come back in the first visit to a level after an update of the game or the driver.
  - Dad has Mesa 26.3.2, and Jim's PC 26.3.3, whose notes list two fixes in that compiler (ACO: strict aliasing, and `small_vec`). Whether either is this one isn't known.
  - **Jim is keeping an eye on it.** Dad will update his drivers soon, and Jim will say if anything like it happens again. Only then: try the Laundry there with empty shader caches, and name the function with Mesa's debug symbols (a download). A way round it may be fewer worker threads. The report is on Jim's desktop, and the core dump on Dad's PC until systemd clears it.
- [ ] **One test run of the built app hung,** on 29 December 2026, for the rest of its 110 seconds. It had used as much processor time as a finished run, so it was probably stuck while quitting, on the hidden display. It didn't come back in 14 quick starts and quits, 5 more drawn runs and 28 simulated ones. If the game ever hangs as it closes, start here.
- [ ] **On oily tyres above a speed of about 19,** the Not Rod and Batmobile don't spit flames or backfire as the driver lets go. `SpeedEffect` doesn't know about oil. The engine's sound does.

From Jim's notes of 1 January 2027, both for the seventh round:

- [ ] **"Watch Replay" after a race** hides the results and everything else on screen, so the replay can be watched. A small hint stays, such as "Space: Show Results", and space brings everything back. No new key (Jim).
  - Jim wants this so that the results can hold more without worrying about covering the replay. Best times, medals and achievements will need that room.
  - It's another choice in the row: `show_results()` and the row under it in `scripts/hud.gd`. Its place in the row isn't settled. Claude suggests before "Main Menu".
  - Between PCs, space already means "ready" after a race. While the results are hidden it should only bring them back. If another player gets ready meanwhile, the hint should say so.
- [ ] **1 lap only for developers.** Everyone else chooses 3, 5 or 10, in every kind of race. 3 stays the default.
  - **Needs the Developer menu:** 1 lap is there once that has been switched on.
  - It's `LAPS` and `_choose_laps()` in `scripts/menu.gd`. Many tests set `menu.laps = 1` themselves, which should go on working.
  - The note "Win over 3 laps or more to earn something new" can then be simpler, as every race is long enough.

## 2. The cat

Jim: "The cat is fine". If it ever needs tuning: how often it crosses (`think_ahead`), how long the warning is (`NOTICE`) and how fast it walks (`SPEED`).

## 3. Known problems in the living room

- [ ] **Find out why the RX 580 dropped out.** Unknown. It had been under full load for about three minutes. No graphics errors in later short tests. Overheating of the main chip looks less likely if the fan was already at the 95% Jim sets in CoreCtrl, but power supply, driver and card age are all possible. If it happens in other games, suspect the hardware.
- [ ] **Uneven motion on the 100 Hz monitor.** 60 FPS doesn't divide evenly into 100 Hz, so it may look slightly jerky there. Consider a frame rate option, or run at 60 Hz.
- [ ] **Thin bright line along the foot of the bookshelf.** Finer light samples shrank it from about half the height of the plinth to a sliver, but didn't remove it. Only worth another go when the room is next baked. In the Laundry, the same kind of line came from a rounded edge thinner than a light sample: see "When a bake comes out too dark or too bright" in [adding.md](adding.md#adding-a-level).
- [ ] **The sun may shine through the living room's window wall,** as it did in the Laundry, because a one-sided sheet only throws a shadow from its front. Not checked. Jim approved the look as it is, and curing it would mean baking again.
- [ ] **One book under the dual track's climb** reaches 2 to 5 mm into the plastic at its edge, 52 along the lap. Moving that pile a little would fix it. No bake needed.
- [ ] **The sky through the windows is probably too dark on Low.** The Garage corrects it with `low_gamma` in `environments/window_sky.gdshader`. The living room doesn't yet.
- [ ] **Blue joint on the loop** is a plain rectangle. Give it a moulded shape.

## 4. After the base game

- [x] **Custom toy race cars** in Blender, with separate wheels that turn (28 December 2026). Jim's four designs, in section 6. The die-cast car is still one solid piece, so its wheels don't turn.
- [x] **Tidy up** (29 December 2026): the look test, its stills and nine pieces of art nobody used are gone. They're still in git's history, up to `546670f`.

## 5. New levels

Jim's plans, 28 December 2026. They replace the garage workshop and backyard first noted here. "Medium" is between the living room's 188 units and the Back Yard.

- [x] **Room for more than one level** (28 December 2026): the map chosen in the menu counts, and everyone in a race gets the host's. Checked with headless tests, including 23 races between PCs, and the living room looks, plays and runs as before. See "Adding a level" in [adding.md](adding.md#adding-a-level).
- [x] **Back Yard** (28 December 2026): a long track past the swing, through the playset, along the monkey bars, down the slide and across the pool. A dog rolls its ball across the track. Jim: "Looks great." Checked with headless tests, races between simulated PCs, stills and speed on Jim's PC, then raced by Jim and Dad. What's left is in [back_yard.md](back_yard.md#still-to-do).
- [x] **Garage** (28 December 2026): a medium-length track, between the living room and the Back Yard. It runs up to the messy workbench, with piles of tools and parts covering most of it, goes through the mess, comes down in a spiral and loops back around. Jim approved the look from stills. Checked with headless tests, races between simulated PCs, and speed on Jim's PC. What's left is in [garage.md](garage.md).
- [x] **Roof** (28 December 2026): along the gutter and twice over the top. A car going too fast flies off the ridge, and now and then one lands and drives on. Checked as the Back Yard was, and raced by Jim and Dad. The light isn't baked yet. What's left is in [roof.md](roof.md#still-to-do).
- [ ] **Park:** a long track through a children's play area at a public park. Jim has left the layout open and wants it creative. Snaking through the monkey bars might be nice.
  - **In the way: a swing** sweeps across the track (suggested by Claude, chosen by Jim, 1 January 2027). Its chains creak first, and its rhythm can be learnt.
- [x] **Attic** (29 December 2026): a medium-length track. In the first lap a spider crawls across the track and leaves some web across all lanes. It slows cars that cross it for a while. Checked with headless tests, races between simulated PCs, stills and speed on Jim's PC. What's left is in [attic.md](attic.md#still-to-do).
- [x] **Laundry** (29 December 2026): a short track round a washer and dryer. It goes into the front-loading washing machine and loops round the inside of the barrel twice before coming out. Checked as the Attic was. What's left is in [laundry.md](laundry.md#still-to-do).
- [ ] **Baggage Claim:** a long track through the baggage claim area of an airport. At some point it runs along the conveyor belt, including the covered part.
  - **In the way** (Jim, 1 January 2027): a person pulls a bag off the conveyor belt, and the bag has to be avoided. To settle with the sketch: how much of the person is seen, and where they come from. The computer room needs a person too, so make one that serves both. A downloaded one needs Jim's yes.

Jim's two newer ones, 29 December 2026. Neither has a sketch yet. They open after the Park, the Recording Studio first (Jim): **The Recording Studio has nothing in the way yet:** see the rule below.

- [ ] **Recording Studio:** a medium-length track through a rock band's studio, with instruments and gear set up in the room. It runs through and around the drum kit. At least one straight passes a row of guitar pedals, in the style of Boss's. A loop has a guitar or bass amplifier behind it, which can be seen while racing. Unlocks the Tour Bus.
- [ ] **Theme Park:** a long track like a roller coaster, with several loops and several places where it bridges over itself. A merry-go-round and carnival games in the background. Unlocks the Clown Car.
  - **One stretch Jim wants** (1 January 2027): a ramp, a gap to jump, a loop, then another ramp and another gap.
  - **A car that is too slow falls through the gap and explodes,** and comes back before the ramp with room for a run-up. This is the only exception to "stalling never causes a crash" (Jim).
  - **The broken ends look like steel wreckage,** torn and twisted as metal would be if something had fallen straight through, but in the track's own orange, perhaps with pieces of the blue supports in it. Sparks fly off one corner. Over the top, "like it's straight out of a child's imagination", yet balanced with the realistic track. Claude takes "one corner" to mean a corner of the wreckage, not a bend: ask with the sketch.
  - **What the jumps need that the game doesn't have:**
    - A track with a hole in it. `Track` is one closed line with plastic all along it.
    - A landing that always works when the car is fast enough. Now only humps in `Track.ridges` throw cars, and about 1 in 14 lands: see [roof.md](roof.md#flying-off-the-ridge).
    - A bot that knows a slowest safe speed. `scripts/autopilot.gd` only knows the fastest.
    - Enough speed for the second ramp after the loop, for every lane, and after a restart from standstill.

Grass and plants are the hardest on older cards.

**Every level has something of its own that gets in the players' way and suits its theme** (Jim's core principle, 1 January 2027), like the Attic's spider and the Back Yard's dog. How to build one is in [adding.md](adding.md#adding-a-level). The living room, Back Yard and Attic have theirs. Still to do on finished levels, in the eleventh round:

- [ ] **Garage: a spanner** falls and bounces across the track. See [garage.md](garage.md#still-to-do).
- [ ] **Roof: the football** lands on the roof and rolls across the track. See [roof.md](roof.md#still-to-do).
- [ ] **Laundry: suds** spill onto the track. See [laundry.md](laundry.md#still-to-do).

Jim's two levels of 1 January 2027. No sketches yet, and where they open and what they unlock isn't settled. Claude suggests after the Theme Park:

- [ ] **A computer room or server room.** It has no name yet. Claude suggests "Server Room".
  - **The lap:** counter-clockwise round the room. Gain some speed, then up to the computer desk, round the back of the desktop PC, and back to the front between monitor and keyboard. Wires come out of the PC above the track, but aren't obstacles. Then down past a server rack full of patch cables and blinking lights, and across to the other side of the room, past a row of server racks on the right of the track. The notes say "down ... to the before before curving": Claude reads that as the floor.
  - **In the way:** a person opens the door of one rack in the row for a moment.
  - **The person** only has to be seen while doing that, perhaps just from below the knee. Jim would like them to sit at a desktop PC and type the rest of the time, if it isn't too expensive. See Baggage Claim, which needs a person first.
  - **Mind the lanes:** they're only the same length if the track turns left as much as right. Counter-clockwise all the way round doesn't do that, so it has to cross itself once or circle something the other way, as the Garage does.
- [ ] **Uluru:** a long track.
  - **The lap:** it starts on top of the rock, runs over a smaller rock, into a loop, then through four or five hard S-bends in a row ("SSSS"), and downhill to the ground at the foot.
  - **In the way:** perhaps a kangaroo, or a magpie or kookaburra, which Jim thinks may make more sense. Claude suggests a magpie that swoops across the track, with its call as the warning.
  - **To settle:** how the track gets back up to the start, since it's a closed lap. And how fast cars get on such a long way down: see the note on slopes under "What comes next".
  - **For Jim to think about** (Claude): Uluru is sacred to the Anangu, its owners, and climbing it has been closed since October 2019. This repository is public. A made-up red rock in the outback would play the same.

**Only ideas so far** (Jim, 1 January 2027). They need fleshing out with him before anyone sketches them:

| Level | In the way |
|---|---|
| Office, perhaps in the style of *Severance* | The track goes through a printer, and the print head has to be avoided |
| Library | The pendulum of a grandfather clock |
| Movie Theatre | Popcorn, thrown or tumbling |
| Sewer, entered down a drain in the house or a manhole outside | A rat |
| Waterfall or lagoon | A rock or something else splashes into the water and wets part of the track. That acts like oil but looks like water. The Laundry's suds can share how it works |
| Aquarium | Nothing yet |

## 6. Jim's ideas for after the base game

Jim's requests, 28 December 2026. The cars and abilities are done.

### Special abilities

Used with 1 to 3, and again 30 seconds later. They work in every kind of race, and each player can use the ones they have unlocked themselves, even if the others haven't. Both sets of keys must work: Dad will use the number pad, and Jim's keyboard doesn't have one, so he'll use the number row. Make the number pad work with Num Lock off too.

- [x] **Rocket Boost:** a short burst of super speed.
- [x] **Sticky Tyres:** for a few seconds the car can't come off the track.
- [x] **Oil Slick:** puts oil on the other player's track at this spot. For a few seconds they slow down much less when they let go.
- Built on 28 December 2026, all three. Jim played with them: "they seem good to me". Checked with headless tests, races between simulated PCs and renders. Not tried on Dad's PC, the laptop or a real number pad. The Garage gives Rocket Boost, the Roof Oil Slick, and the Laundry Sticky Tyres. To try them all, start the game with `-- --abilities`.

### Collection

- [x] **Abilities, apart from the cars** (28 December 2026), as Jim asked: a picture of each, with one sentence about it underneath. Those still locked are only a shape with a question mark. All three are locked for now, because nothing unlocks them yet. Checked with a headless test and renders. Not yet seen by Jim.
- [x] **Locked and unlocked cars** (28 December 2026), with the progression.

### Single-player progression

Win a 3-lap race against a level's robot to earn what it unlocks, and to open the next level. Green and Blue are there from the start. In races against each other, players can pick any level from the start. Jim's plan:

| | Level | Unlocks |
|---|---|---|
| 1 | Living Room | Not Rod, Kind Man Van |
| 2 | Garage | Rocket Boost, Great Scoot and its song, "The Power Of Love" |
| 3 | Back Yard | Match Box, Chomper |
| 4 | Roof | 007, Oil Slick |
| 5 | Laundry | Snub Nose, Sticky Tyres |
| 6 | Attic | Batmobile |
| 7 | Baggage Claim | Firebird |
| 8 | Park | Nothing planned yet |
| 9 | Recording Studio | Tour Bus |
| 10 | Theme Park | Clown Car |

- **Agreed with Jim on 28 December 2026:**
  - The Not Rod, Kind Man Van and Great Scoot are locked at once, and so is the Garage in single player. The cars of levels that don't exist yet stay free.
  - The robot may drive a car that is still locked, and drives one that can be won on that level.
  - A win counts if the player used abilities.
  - What was won shows before the replay: the car turning on the spot with "You won the Not Rod!", or the ability's picture and sentence. Space carries on.
- [x] Built on 28 December 2026. Checked with a headless test from an empty settings file, stills on High and Low, and races between simulated PCs. Jim has won all four levels. How it works: "Unlocking" in [code.md](code.md#unlocking).

### New cars

Made from Jim's photos in `docs/images/`. **Those photos are only on Jim's PC:** they belong to other people and this repository is public, so git ignores them. Jim approved all five from renders.

- [x] **Batmobile** (28 December 2026), from *Batman Returns*.
- [x] **007** (28 December 2026): the white Lotus Esprit from the James Bond film, in underwater mode. It hovers 1.8 mm above the track.
- [x] **Snub Nose** (28 December 2026): Dad likes this one. An orange Lotus Elise, cut very short over one huge wheel on each side.
- [x] **Firebird** (28 December 2026): the Firebird I, General Motors' jet car from the 1950s.
- [x] **Chomper** (28 December 2026): a blue shark on monster truck wheels, twice as tall as the others.

- [x] **Effects** (28 December 2026), approved by Jim from stills. Checked with a headless test and renders on High and Low. Not yet tried between two real PCs, on Dad's PC or on the laptop:
  - **Batmobile:** spits flames when it slows down, like the Not Rod, but suited to its own exhaust.
  - **007:** a trail of bubbles whenever it moves, more the faster it goes, with its propellers spinning.
  - **Snub Nose:** a wheelie when it pulls away. Hard to notice from behind, and any higher would put its floor in the track. Jim is fine with that.
  - **Firebird:** a jet flame out of the back near top speed.
  - **Chomper:** jaws that snap near top speed. Its own driver only sees them in the replay. Jim is fine with that.
- [ ] **Clown Car** (Jim, 29 December 2026): confetti shoots out of the back near top speed. Won in the Theme Park. Ask Jim for a picture or a description.
- [ ] **Tour Bus** (Jim, 29 December 2026): won in the Recording Studio. No effect named yet. Ask Jim for a picture or a description.
- [ ] **KITT** (Jim, 1 January 2027): the black car from *Knight Rider*. His pictures are in `docs/images/KITT/`, only on his PC. Claude suggests winning it in the computer room, and building it together with that level.
  - **Near top speed, its rear window shows graphics like those in `dash.png`:** the red voice bars, and lit panels such as "AUTO CRUISE" and "PURSUIT". They must move and change, not be one picture that pops in and out. The player sees this one from behind.
  - **The red light bar on its nose sweeps smoothly from side to side.** Like Chomper's jaws, its own driver only sees that in the replay and the Collection.
  - As with every effect, it has to follow from the car's speed and place alone, so the replay and other PCs show it too: `scripts/speed_effect.gd`. The window has to be a part of its own in the model.
- [ ] **Where the shared collision box shows:** Chomper's top can sink up to 2.5 cm into furniture as it tumbles, and a raised cat paw can pass through its roof. Snub Nose can bounce about 2 cm before it touches, and its nose is about 2 cm short of the line when it wins.

The older ones, and what's left for them:

- [x] **Their own sounds** (28 December 2026): exhaust backfire for the Not Rod, a deeper one for the Batmobile, and sparks for the Great Scoot. Jim chose them by ear. Checked with a headless test. Every car still has the same engine.
- [x] **Not Rod** (28 December 2026): a black hot rod with flames painted on the sides and 16 exhaust pipes, which are most of what you see from behind. Jim: "The Not Rod looks good."
- [x] **Great Scoot** (28 December 2026): the Delorean from *Back to the Future*. Near top speed it leaves two trails of fire behind the wheels, with blue and white lightning round it and glowing cables. Approved by Jim from renders.
  - [x] Its song (28 December 2026, checked only with a stand-in file) (Jim): "The Power Of Love" unlocks with the Great Scoot. It plays first in the next race after that, then joins the usual shuffle whenever that player is driving the Great Scoot. It never plays before then or with other cars. The file is on both desktops, in `music/great_scoot/`.
- [x] **Kind Man Van** (28 December 2026): a dirty white panel van with "Free Candy" crudely painted on both sides and a bloody handprint on the rear. Approved by Jim from renders.
  - [ ] **Its left rear door swings open near top speed** (Jim, 29 December 2026): the one without the handprint. The van has no effect yet. Both doors are only lines painted on the body in `blender/kind_man_van.py`, so the left one has to be cut out as a part of its own, with its hinges, window and an inside to see. Chomper's jaw turns on a hinge in the same way: `Jaws` in `scripts/speed_effect.gd`.
- [x] **Match Box** (28 December 2026): literally a box of matches, with toothpicks for axles and buttons for wheels. The match heads are at the rear and burn near top speed. Approved by Jim from renders.

## 7. Reasons to play again

Jim's notes, 1 January 2027, some of them starting from ChatGPT's suggestions. Nothing here is built.

### Race, Time Trial and Free Ride

For the tenth round. "Single Player" gets three choices:

- [ ] **Race:** "Race the Bot" under a new name. The "Difficulty" menu of the sixth round follows it, as planned.
- [ ] **Free Ride replaces "Race Solo":** endless driving, with no laps to choose, no finish and no results. Leave through the pause menu. Abilities work.
  - To check: a race records every tick for its replay (`scripts/replay.gd`), which must not grow for ever here.
- [ ] **Time Trial:** always 3 laps, no abilities, and the total time counts.
  - **Three times to beat on each level: a bronze, a silver and a gold medal.** Medals look different from the cups and trophies for beating the bot, and only show in Time Trial. Claude suggests setting the times from the simulated careful driver, then having Jim try them.
  - **The best time on each level is kept and shown after the race,** with something special for a new best.
  - It's on the one-lane track, unless there's a ghost.
  - Only on levels that are already open, as agreed for "Race Solo". Claude suggests showing the best single lap too.
- [ ] **The ghost:** a see-through copy of the car from the player's best run, which can be switched on or off. It shows none of the cars' effects, such as flames.
  - **It drives in the second lane of the two-lane track.** Claude had suggested the player's own lane, so that every time is set on the same track. Jim: two lanes look better and feel more like racing someone.
  - **Still open: are times on one and two lanes comparable?** Nearly, by design: the one-lane track follows the middle of the two-lane one. But the lanes sit to either side of that, so bends differ a little. Measure it with the simulated careful driver on every level first. If the difference matters, Claude suggests running every Time Trial on the two-lane track, with the second lane empty when the ghost is off.
  - **Needs a run that can be saved to a file.** `Replay` already holds every car's place for each tick, but only in memory. Save places, not key presses, so that later changes to the driving don't spoil old runs. A changed track does, so note which version of it a run belongs to. The achievements' clips need the same thing: build it once.
  - See-through cars must be tried on Low too.
- [ ] **Racing against friends' times** (Jim likes it, but isn't sure how). Claude suggests: PCs that meet on the home network swap their best runs, and then Dad's ghost can be chosen as well. It needs no internet, which the game does without so far. Only after the ghost works.

### Achievements

For the eleventh round, after the trophies, and after the Garage, Roof and Laundry have something in the way. Like those in *StarCraft II*.

- [ ] **Three for each level:**
  - One on Normal or harder, such as "Tidy Up!" in the Living Room: win without crashing once.
  - One on Hard.
  - One with no difficulty, which should be silly or have nothing to do with the race: "Long Way Down" for falling off the Roof, "I'm Outta' Here" for landing outside the door of the Garage.
  - **The number of laps never matters.**
  - The rest have to be thought up: three for every level, with Jim.
- [ ] **General ones:** unlock every car, unlock every level, and beat every level without using an ability, with one each for Easy, Normal and Hard.
  - **The one on Hard is meant to be the hardest in the game,** because the new Hard bot is nearly unbeatable without abilities. If it turns out to be impossible, it goes (Jim). Check with a simulated race once that bot is built.
  - Jim's sentence in the notes breaks off after "or", so there may be more.
- [ ] **Hidden ones,** for rare things not worth chasing. Jim's examples, with what Claude noticed:
  - Landing back on the track after leaving it. That can only happen on the Roof, where it's about 1 in 14 with space held, so it isn't very rare.
  - Staying at top speed for 5 seconds, or as long as can be done. Measure what each level allows.
- [ ] **A clip of the moment it was earned,** to watch again from the achievements. Saved as places of the cars, not as video: see the ghost above. Jim says "maybe".
- [ ] **Tabs in the Collection:** Vehicles, Achievements and so on. Jim says "maybe".
  - Abilities are apart from the cars already, and would get a tab.
  - The turntable and the trophies behind it stay as agreed, in the tab for cars. Claude suggests building the tabs together with them, in the seventh round, so the Collection is only rebuilt once.
  - Each tab must be reachable without a mouse, with the keys the menus use now.
- Claude suggests: "Reset Progress" clears achievements, medals, best times and ghosts as well, and "Unlock Everything" gives none of them.

### Challenge Mode

Only an idea. Jim wants to flesh it out before deciding.

- Objectives on the track earn points, which add up to a score at the end of the level. They sit on a few patches of track, called "challenges".
- **Example, "speed":** pass it fast. It lies where that's risky, such as just before a bend. On the way there it shows red if the car is too slow for it, and green if not.
- Most should teach better racing: bends, using abilities well, not crashing. A few may be silly, for the spectacle.
- A high enough score could give achievements or unlock something.
- To settle: whether it's a fourth choice under "Single Player", whether there's a bot, and what happens to the score in a crash.

### Shared challenges

The vaguest idea, for races between PCs. Jim is only sure that something like it makes sense at some point.

- **Jim's thought:** the players race on random levels until one of them reaches the goal, and so wins.
- **From ChatGPT's suggestions:** now and then a race has a goal that is the same for everyone, and the results are compared afterwards. Such as a lap without a crash, bends without tyre squeal, three laps of nearly the same time, full speed on certain straights, a win without abilities, or beating a time in spite of a crash. Its warning: chance should add variety, but not spoil learning the tracks.
- It could use the same goals as Challenge Mode and the achievements, so settle those first.
