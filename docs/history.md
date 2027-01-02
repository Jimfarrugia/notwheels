# What is finished

Moved here from the [backlog](backlog.md) to keep that short. Newest round first.

## The tenth round

- [x] **The Recording Studio** (2 January 2027): through and round a rock band's drum kit, with a crash cymbal that rocks down onto the track. Jim approved the look. The light isn't baked. Not tried on the laptop or Dad's PC. See [recording_studio.md](recording_studio.md).
- [x] **The Server Room, the Theme Park and Uluru** (2 January 2027): twelve levels now. Jim approved the looks. No light is baked, and none is tried on the laptop or Dad's PC. The Theme Park has its drop tower's ring and Uluru its magpie. See [server_room.md](server_room.md), [theme_park.md](theme_park.md) and [uluru.md](uluru.md).
- [x] **A landing after a jump:** on the front wheels, then the rear slams down and bounces, with a slam from Jim's own clip. See [code.md](code.md#jumps).
- [x] **Suds that look like wet foam,** not snow.
- [x] **The Clown Car, Tour Bus and KITT** have their effects, and levels that give them.
- [x] **Jim's notes from playing it** (2 January 2027): every obstacle now wrecks a fast car and only stops a slow one, the cymbal rocks smoothly, the ring's sounds start earlier, the gaps' crackle can be heard, and the van, neon and party horn are quieter. All in `decisions.md`.
- **Races between PCs:** 32 of 33 network checks passed. Four cars on bad Wi-Fi (`four_on_bad_wifi`) failed in 2 of 11 runs: the race clocks seemed 0.3 and 0.4 s apart at the end, against a limit of 0.2. All times and places still agreed. The check counts how old the last message is as well, so lost messages are the likely cause, not proven. Not tried between two real PCs.

## The ninth round

2 January 2027. Jim hasn't played it, and none of it is on Dad's PC or the laptop. Not tried between two real PCs.

- [x] **Something in the way on the last three levels:** a [spanner](garage.md#the-spanner) in the Garage, a [football](roof.md#the-football) on the Roof and [suds](laundry.md#the-suds) in the Laundry. Checked with headless tests and in stills.
- [x] **Jump rules** for the Theme Park, on a test track: see [code.md](code.md#jumps). All the existing tracks drive as before.
- [x] **The Hard bot no longer crashes at the Attic's spider.** It crashed twice in 54 races: with Sticky Tyres in lap 1 it came off the dive too fast. No crash in 24 races afterwards.
- [x] **The clips under the joints** have a moulded shape, on every level.
- [x] **`tools/build_sounds.py` runs on a fresh clone** again.
- [x] **For Jim to judge:** sketches of four levels, a draft list of achievements, and the models of the Clown Car, Tour Bus and KITT, which aren't merged. He approved the first two cars.

## Jim's notes from playing the eighth round

2 January 2027. All of it in `decisions.md` too, with what Jim said.

- [x] **Menus and results:** a locked map says which race opens it. "You win!" over the results, with the cup just won and what it was for, also on a trophy's own screen. "Race Again" asks for the difficulty. The choices after a race come sooner, and tapping space no longer holds them up for ever.
- [x] **Reward screens:** a car just won stands alone, without the trophies. On the Roof the turntable moved from the drive to the top of the chimney, and later the same day into the front gutter. Its light needed no new bake.
- [x] **Sound:** the engine winds down off the track, past the finish line and when a car rolls back. Everything from other cars is a third quieter.
- [x] **The track map:** the Attic's slopes are on it, so the dots stay on its line, and the ghost has a see-through dot of its own.
- [x] **Baggage Claim:** the bag comes in half of the laps, and goes back onto the belt every second time. A car that hits it at half of top speed or more explodes.
- [x] **Time Trial:** a timer at the bottom right, all three medal times on the results, and harder times.

## The eighth round

Begun and finished on 1 January 2027. None of it is on Dad's PC or the laptop.

- [x] **Race and Free Ride** (1 January 2027). "Race the Bot" is now "Race", and Free Ride replaces "Race Solo": a map, a car, and endless driving with abilities. Nothing is recorded, so it doesn't grow. Checked headless for 40 laps on each level, and in stills.
- [x] **Time Trial** (1 January 2027): 3 laps without abilities on the two-lane track, against the ghost of your best run. The results show the laps, the best time, the medal and the time for the next one. Checked headless and in stills of the living room on High and Low. Nobody has played it yet.
- [x] **The ghost** (1 January 2027). A run of 3 laps is a file of about 20 KB. On Low, in the living room on Jim's PC, no frame of a lap with it took over 22 ms.
- [x] **Medals** (1 January 2027) for each level, with times from simulated drivers. Jim chose their look in several steps.
- [x] **Twice as long for the simulated races between PCs** (1 January 2027), which failed on a busy PC.

## The seventh round

Begun and finished on 1 January 2027. None of it is on Dad's PC or the laptop.

- [x] **The Developer menu** (1 January 2027): typing "garage" on the main menu adds "Developer" to Settings on that PC, with "Reset Progress", which asks first, "Unlock Everything" and "Hide This Menu". Checked by key press in headless tests and in stills on High and Low.
- [x] **1 lap only for developers** (1 January 2027). Everyone else has 3, 5 or 10.
- [x] **"Watch Replay" after a race** (1 January 2027) leaves only the replay and a hint. The five choices sit a little closer together, or the last one ended a pixel off the screen. Checked with headless tests, a race between two simulated PCs and stills.
- [x] **The Kind Man Van's loose rear door** (1 January 2027), approved by Jim from stills. In the tightest loops its lower corner dips through the track, up to 4 mm in the living room and 8.6 mm in the Laundry's drum. Not watched in motion yet.
- [x] **The Ice Cream Van** (1 January 2027), won in the Park and approved by Jim from stills. Near top speed its cone spins, its loudspeaker turns and it plays "Greensleeves". At 0.525 it's the tallest car, and every track is clear up to 0.7. Not tried between two real PCs.
- [x] **Trophies** (1 January 2027). Each level keeps the best cup won on it: Bronze on Easy, Silver on Normal, Gold on Hard, shown beside its name in "Choose a Map". With a cup on every level, its trophy is won for good. Checked by key press in `tools/test_trophies.gd`, and in stills on High and Low.
- [x] **The Collection** (1 January 2027): the car stands on a wooden turntable with the trophies behind it, and "Vehicles" and "Abilities" are tabs. Effects turn with the platform and end at its edge. Jim chose the looks from stills, in several steps.

## The sixth round

Begun and finished on 1 January 2027.

- [x] **Baggage Claim** (1 January 2027): along the belts and round the carousel, where a person heaves a bag across the track. It unlocks the Firebird, which everyone could use until now. Not tried on the laptop or Dad's PC. See [baggage_claim.md](baggage_claim.md).
- [x] **The Park** (1 January 2027): a long track through a play area, with a swing that sweeps across it. Jim approved the look from stills. Not tried on the laptop or Dad's PC. See [park.md](park.md).
- [x] **Sticky Tyres hold from the moment they're used** (1 January 2027). An ability used to start one tick late, so a car taking off in that tick flew off with sticky wheels. `Race.use()` now turns it on at once. A test uses the tyres on the last tick before the Roof's ridge. Not yet tried by Jim in a race.
- [x] **Low at up to 60 FPS on the laptop** (1 January 2027), at 58% resolution without shine on the room and track. Jim tried it there. Numbers in [performance.md](performance.md).
- [x] **No more flickering gaps or saw-toothed shadows on Low's track** (1 January 2027). The lines at the joints were thinner than a pixel. A few small notches are left in the shadows on the rails.

- [x] **A much harder Hard bot** (1 January 2027). It uses each of the player's abilities once a race, where they gain most, and slows down for oil it can see. In simulated races of 3 laps, a careful player with abilities who used none lost every race, by 0.9 to 5.6 seconds. One who used them well won all four races on most levels, two of four in the Back Yard and three of four in the Living Room. Oil at 16 places on each level made it crash in 7 races, against 31 before. Without abilities it drives as before. Not yet played by Jim.
- [x] **New menus** (1 January 2027): "Difficulty" before "Choose a Map", Settings and Next Song in the pause menu, and "Now Playing" on every paused screen. Not yet tried with Jim's songs, or between two real PCs.
- [x] **Small fixes** (1 January 2027): a shadow on the reward screen's text, no line over the lap count, more room beside "Total", the living room's sky on Low, the book under its climb, and the Back Yard's trowel. `land_on_the_roof` in `tools/test_two_pcs.py` now lands every time: it took the car's own heading, which the ridge's random spin had already turned.
- [x] **The Garage's blue supports no longer poke through the track** (1 January 2027). Their slanted tops reached up to 1 mm above the plastic, most at 43% and 46% of the lap. `tools/test_tracks.gd` now allows only 0.5 mm. Checked in stills on High.
- [x] **A car's effect in the Collection** (1 January 2027): hold space to see and hear it. The car stays put and its trail slides away behind it, as on a treadmill (`SpeedEffect.slide()`). Checked with a headless test, stills on High, Medium and Low, and no frame over 18 ms while space is held. Jim tried it: "Collection looks great". Not tried on Dad's PC or the laptop.
- [x] **The list of maps scrolls** (1 January 2027) from the ninth level on. Ten lines show at a time, at today's size. In `scripts/menu.gd`, `_menu` holds the heading, the scrolling part and the note, and `_list` only the lines. Checked with a headless test and stills of a pretend list of fourteen. Not tried with a real mouse or the laptop's touchpad, whose small steps may be rounded away.

## The fifth round

29 December 2026. Jim approved what can be seen from stills. The Hard bot was put off to the sixth round. Not yet tried on Dad's PC or the laptop, or watched by Jim in a race.

- [x] **Crashes in the results** (29 December 2026): a "Crashes" line beneath the total times. Each PC reports what it knows, so the counts survive quitting and coming back.
- [x] **"Change Car" after a race** (29 December 2026), in single player and between PCs. While someone is in the list, the others read "Your opponent is choosing a car", and no race can start.
- [x] **The Firebird's flame** (29 December 2026): a blue jet, straight out of the back from every angle. A new `jet` switch in `speed_flame.gdshader`, which only the Firebird sets.
- [x] **The Great Scoot's fire and cables** (29 December 2026), after Jim's two pictures: fire with a blue foot and yellow tips, and cables that glow and flicker. On High a lap still averages 60 FPS, with the slowest frame at 17.6 ms. A first run on Low wasn't timed. Seen very close on Low, the blue has a stepped edge.
- [x] **The web catches a car on a rocket too** (29 December 2026), as strongly as any other. Jim, from stills: "Looks right".
- [x] **A smaller app** (29 December 2026): 143 MB less. Half was art deleted earlier. The rest is models and three pictures that only the build scripts use. The built app loads all six levels without a missing file.
- [x] **The Rocket Boost's flame and the backfires** (29 December 2026), after Jim's play-test: all of them shoot straight back, and the backfires are smaller and shorter.

## The fourth round

Agreed with Jim on 28 December 2026, four sessions side by side:

- [x] **The Laundry** (29 December 2026). Its light is baked for all four tracks. See [laundry.md](laundry.md#still-to-do).
- [x] **Finishing the Roof and Back Yard** (29 December 2026): both hold 60 FPS on High and Medium on Jim's PC, Low no longer freezes at explosions, and the Roof's light is baked for all four tracks.
- [x] **Jim's notes on menus and abilities** (28 December 2026). Checked with headless tests, 28 races between simulated PCs and stills:
  - The choice of laps always starts on 3.
  - Menu titles, menu choices, and the names of levels and cars are Capitalized.
  - After a race: "Next Level" (selected, if it's there), "Race Again", "Main Menu".
  - "Continue" instead of "Carry on" in the pause menu.
  - Abilities can be used again after 30 seconds, with the picture filling up from the bottom meanwhile. New oil replaces the player's old patch.
- [x] **The Attic** (29 December 2026). Its light is baked for all four tracks. See [attic.md](attic.md#still-to-do).

## The three rounds before that

All on 28 December 2026. Jim and Dad played the third: "The game plays well". First: room for more than one level, and five new cars. Second: the Garage, abilities, car effects and car sounds. Third: unlocking, the Back Yard and the Roof, while the Laundry's track was sketched.

## Before the rounds

- [x] **Jim's answers and requests of 28 December 2026.** The menu, the logo, Medium and Low, the cat and 3 laps by default are all fine with him, and Settings needs nothing more for now. Built on the same day, not yet seen by Jim:
  - Escape closes the game from the main menu, and every other menu has a Back choice to click or select. Checked by walking through every menu.
  - The car in the Collection, and when choosing one for a race, stands in the open on the rug. Checked in renders from all round.
  - The Not Rod spits flames from its exhaust when it slows down. Checked with a headless test and renders.
  - The app is on all three PCs, and the menu entries on Jim's PC and Dad's start it. Checked that it starts on each. Dad hasn't played it yet.
  - Four cars timed on Medium and Low, on the RX 580: a steady 60 and 30 FPS.
  - Low hardly freezes in the first race any more. See "Low gets ready behind a dark screen" in [performance.md](performance.md).

- [x] **All of it on three PCs** (28 December 2026): Jim's PC, Dad's and the laptop have the same version. Two cars, two crashes and the cat hold 60 FPS on Dad's PC on Medium (slowest frame 32 ms), and the 30 FPS cap on the laptop on Low (slowest 65 ms).
- [x] **Races for three and four players** (28 December 2026), one lane each: a list of who has joined on the start line, names over the cars, places from 1st to 4th, results for four, and carrying on without someone who is gone for good. Checked by racing up to four headless copies over simulated networks: bad Wi-Fi, one cut off, one or two quitting and coming back, the host quitting for good, arriving late, a fifth player, and two PCs that can't hear each other. Every PC ended with the same times and places. Checked in renders too. Not yet tried by Jim, or on real PCs.
- [x] **The cat** (28 December 2026), as Jim asked: a ginger cat in place of the rubber duck. It watches the cars, and about once a race it gets up and walks across the track. A car that hits a paw flies off, and one that doesn't can drive between its legs. The robot slows down for it. It meows as it gets up. Nobody has heard that in the game yet. Checked with headless tests of every paw on every track, two copies agreeing on it over a simulated network, renders, and 60 FPS while it crosses (slowest frame 17.4 ms). Not yet seen in a race by Jim.
- [x] **Graphics levels** (28 December 2026): High, Medium and Low in Settings, remembered on each PC, with a sensible one picked on the first run. Low holds a steady 30 FPS on Jim's laptop through a lap, two crashes and the replay. Medium holds a steady 60 on Dad's PC, which picked it by itself. Jim then saw white flashes over the furniture on the laptop: fixed, and checked in consecutive frames there. High renders as before. Checked with a headless test, renders of all three, and a first run on the laptop, which picked Low and restarted itself. Not yet tried by Jim.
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
- [x] GPU graph showing waves of 100%. Not a fault: a snapshot effect in the monitor. See [performance.md](performance.md).
