# Backlog

In suggested order. Tick items off here, and record any choices in [decisions.md](decisions.md).

## Start here: the new levels

Everything Jim listed for the base game is built. **Races for one and two players are the main focus** (Jim, 28 December 2026). Section 5 has the levels he has planned and section 6 the rest. On 28 December 2026 he said that's basically everything he has planned.

- Claude suggests the order of the progression: the Garage with Rocket Boost, then the Back Yard with Chomper, and so on. Each step then gives the players something new to win.
- **Don't lock any cars until the levels that unlock them exist**, or Jim and Dad lose cars they have now.
- Claude suggests building a new level's track for one and two lanes first, and three and four later.
- Jim says Low "could be quite worse and still be fine", so outdoor levels can cut much more there.

All PCs need the same version. **Jim wants all three updated after the next round** (28 December 2026). Ask him before touching Dad's PC or the laptop. **The apps on all three are behind the project:** they lack the abilities in the Collection, the car centred there, the choice of level, the Garage, the abilities, the five new cars with their effects, the car sounds and the font (28 December 2026). Until all three are updated, they can still race each other, but not a PC with the new version.

### What can be done at the same time

The first round is done: room for more than one level, and the five new cars (28 December 2026).

The second round is done too (28 December 2026): the Garage, the three abilities, the car effects and the car sounds.

**The next round** isn't agreed with Jim yet. Claude suggests three sessions side by side, while the orchestrator sketches the Laundry's track with him:

| Session | Its files | What it needs from Jim first |
|---|---|---|
| **Unlocking,** section 6 | `scripts/menu.gd`, `scripts/music.gd`, `game.gd` | Answers to the questions under "Single-player progression" |
| **The Back Yard,** from [back_yard.md](back_yard.md) | New ones of its own, the box in `scripts/speed_effect.gd` that trails are drawn in | His OK for its art, about 71 MB |
| **The Roof,** from [roof.md](roof.md) | New ones of its own, plus `scripts/race_car.gd`, `racer.gd` and `autopilot.gd` for flying off the ridge | An art list to approve. None is chosen yet |

Both levels also add a line to `scripts/level.gd` and their art to `tools/fetch_assets.py`.

**Rules for tasks running together:**

- Only one may use the graphics card at a time. `tools/offscreen.sh` and `tools/bake.sh` queue by themselves. Ask Jim before every bake.
- Only one may run `tools/test_two_pcs.py` at a time.
- **Branches that merge without a conflict can still break each other.** In the second round one session changed how a flame is set up, and another used the old way. Merge in a scratch checkout and run the tests there first.
- A new checkout lacks what git ignores: `.godot`, `environments/living_room.scn`, `environments/garage.scn`, `assets/models/cat/` and Jim's photos in `docs/images/`. Copy them from the main checkout.
- Commit the main checkout first, or new ones start from old code.

## 1. Base game

- [ ] **Three and four players: try it for real.** Jim can't do this any time soon. Robots have raced three real PCs against each other, the laptop on Wi-Fi: same times, places and cat on each, and cars shown within about 4 cm. Still to judge then: the results table covering the left of the track with four players, which Jim doesn't expect to be a problem.
- [ ] **Time four cars on Dad's PC and the laptop.** Timed so far on the RX 580 only.
- [ ] **Low's first race on the laptop still hitches** two or three times, for up to 0.3 seconds, once per PC. It was 1.7. Probably not worth more work.
- [ ] **High freezes once just after GO in its very first race,** for 0.45 to 0.9 seconds with some cars (the Great Scoot worst, Green and Blue not at all). Seen with nothing cached. Probably older than the new effects. High has no warm-up as Low has, so that may be the cure.

- [ ] **On oily tyres above a speed of about 19,** the Not Rod and Batmobile don't spit flames or backfire as the driver lets go. `SpeedEffect` doesn't know about oil. The engine's sound does.
- [ ] **The app grew** from 572 to 835 MB when the Garage came in, before its baked light. How much of that is needed hasn't been looked at.

## 2. The cat

Jim: "The cat is fine". If it ever needs tuning: how often it crosses (`think_ahead`), how long the warning is (`NOTICE`) and how fast it walks (`SPEED`).

## 3. Known problems in the living room

- [ ] **Find out why the RX 580 dropped out.** Unknown. It had been under full load for about three minutes. No graphics errors in later short tests. Overheating of the main chip looks less likely if the fan was already at the 95% Jim sets in CoreCtrl, but power supply, driver and card age are all possible. If it happens in other games, suspect the hardware.
- [ ] **Uneven motion on the 100 Hz monitor.** 60 FPS doesn't divide evenly into 100 Hz, so it may look slightly jerky there. Consider a frame rate option, or run at 60 Hz.
- [ ] **Thin bright line along the foot of the bookshelf.** Finer light samples shrank it from about half the height of the plinth to a sliver, but didn't remove it. Only worth another go when the room is next baked.
- [ ] **One book under the dual track's climb** reaches 2 to 5 mm into the plastic at its edge, 52 along the lap. Moving that pile a little would fix it. No bake needed.
- [ ] **The sky through the windows is probably too dark on Low.** The Garage corrects it with `low_gamma` in `environments/window_sky.gdshader`. The living room doesn't yet.
- [ ] **Blue joint on the loop** is a plain rectangle. Give it a moulded shape.

## 4. After the base game

- [x] **Custom toy race cars** in Blender, with separate wheels that turn (28 December 2026). Jim's four designs, in section 6. The die-cast car is still one solid piece, so its wheels don't turn.
- [ ] **Tidy up:** remove the look test once the game replaces it, and delete downloaded art nobody uses. Unused so far: `desk_lamp_arm_01`, `hanging_picture_frame_01`, `standing_picture_frame_01`, `plank_flooring_02`, `quatrefoil_jacquard_fabric`, `oak_veneer_01`, `lythwood_room`.

## 5. New levels

Jim's plans, 28 December 2026. They replace the garage workshop and backyard first noted here. "Medium" is between the living room's 188 units and the Back Yard.

- [x] **Room for more than one level** (28 December 2026): the map chosen in the menu counts, and everyone in a race gets the host's. Checked with headless tests, including 23 races between PCs, and the living room looks, plays and runs as before. See "Adding a level" in [project.md](project.md#adding-a-level).
- [ ] **Back Yard:** a long track with multiple long straights.
  - One of the long straights is laid across the surface of a swimming pool.
  - The track runs through a child's playset: swing, slide and monkey bars.
  - A dog does what the cat does in the living room: it gets up and rolls a tennis ball across the track. A car that hits the ball flies off.
  - **Jim has approved the layout:** see [back_yard.md](back_yard.md). The dog's model is downloaded. The rest of its art still needs his OK.
- [x] **Garage** (28 December 2026): a medium-length track, between the living room and the Back Yard. It runs up to the messy workbench, with piles of tools and parts covering most of it, goes through the mess, comes down in a spiral and loops back around. Jim approved the look from stills. Checked with headless tests, races between simulated PCs, and speed on Jim's PC. What's left is in [garage.md](garage.md).
- [ ] **Roof:** a medium-length track along the roof of a medium-sized family home.
  - At some point it goes over the apex of the roof. A car going too fast flies straight off the track into the air.
  - If that car manages to land cleanly on the track, it doesn't explode. Don't help it land: that should be quite rare and lucky. This needs a new rule, because a car that leaves the track now always explodes.
  - At some point it runs through the gutter.
  - **Jim has approved the layout:** see [roof.md](roof.md). No art chosen yet.
- [ ] **Park:** a long track through a children's play area at a public park. Jim has left the layout open and wants it creative. Snaking through the monkey bars might be nice.
- [ ] **Attic:** a medium-length track. In the first lap a spider crawls across the track and leaves some web across all lanes. It slows cars that cross it for a while.
- [ ] **Laundry:** a short track round a washer and dryer. It goes into the front-loading washing machine and loops round the inside of the barrel twice before coming out.
- [ ] **Baggage Claim:** a long track through the baggage claim area of an airport. At some point it runs along the conveyor belt, including the covered part.

Grass and plants are the hardest on older cards.

## 6. Jim's ideas for after the base game

Jim's requests, 28 December 2026. The cars and abilities are done.

### Special abilities

Each can be used once per race, with 1 to 3. They work in every kind of race, and each player can use the ones they have unlocked themselves, even if the others haven't. Both sets of keys must work: Dad will use the number pad, and Jim's keyboard doesn't have one, so he'll use the number row. Make the number pad work with Num Lock off too.

- [x] **Rocket Boost:** a short burst of super speed.
- [x] **Sticky Tyres:** for a few seconds the car can't come off the track.
- [x] **Oil Slick:** puts oil on the other player's track at this spot. For a few seconds they slow down much less when they let go.
- Built on 28 December 2026, all three. Jim played with them: "they seem good to me". Checked with headless tests, races between simulated PCs and renders. Not tried on Dad's PC, the laptop or a real number pad. They stay locked in normal play until levels unlock them. To try them, start the game with `-- --abilities`.

### Collection

- [x] **Abilities, apart from the cars** (28 December 2026), as Jim asked: a picture of each, with one sentence about it underneath. Those still locked are only a shape with a question mark. All three are locked for now, because nothing unlocks them yet. Checked with a headless test and renders. Not yet seen by Jim.
- [ ] **Locked and unlocked cars,** with the progression.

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

- [ ] **Ask Jim before building it:**
  - The living room and the Garage exist now. Should the cars they unlock (Not Rod, Kind Man Van and Great Scoot) be locked at once, although Jim and Dad already have them? The cars of levels that don't exist yet stay free.
  - Does the robot drive a car that is still locked? Now it takes the next one in the list after the player's.
  - Does a win count if the player used abilities?
  - What does the player see on winning something?
- [ ] Build it. What has been earned is kept on each PC: the Collection already reads abilities from `unlocked/abilities` in `user://settings.cfg`.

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
- [ ] **Where the shared collision box shows:** Chomper's top can sink up to 2.5 cm into furniture as it tumbles, and a raised cat paw can pass through its roof. Snub Nose can bounce about 2 cm before it touches, and its nose is about 2 cm short of the line when it wins.

The older ones, and what's left for them:

- [x] **Their own sounds** (28 December 2026): exhaust backfire for the Not Rod, a deeper one for the Batmobile, and sparks for the Great Scoot. Jim chose them by ear. Checked with a headless test. Every car still has the same engine.
- [x] **Not Rod** (28 December 2026): a black hot rod with flames painted on the sides and 16 exhaust pipes, which are most of what you see from behind. Jim: "The Not Rod looks good."
- [x] **Great Scoot** (28 December 2026): the Delorean from *Back to the Future*. Near top speed it leaves two trails of blue flame behind the wheels, with blue and white lightning round it. Approved by Jim from renders.
  - [ ] Its song (Jim): "The Power Of Love" unlocks with the Great Scoot. It plays first in the next race after that, then joins the usual shuffle whenever that player is driving the Great Scoot. It never plays before then or with other cars. The file is already on both desktops, in `music/great_scoot/`, and `scripts/music.gd` ignores it for now.
- [x] **Kind Man Van** (28 December 2026): a dirty white panel van with "Free Candy" crudely painted on both sides and a bloody handprint on the rear. Approved by Jim from renders.
- [x] **Match Box** (28 December 2026): literally a box of matches, with toothpicks for axles and buttons for wheels. The match heads are at the rear and burn near top speed. Approved by Jim from renders.

## Done

- [x] **Jim's answers and requests of 28 December 2026.** The menu, the logo, Medium and Low, the cat and 3 laps by default are all fine with him, and Settings needs nothing more for now. Built on the same day, not yet seen by Jim:
  - Escape closes the game from the main menu, and every other menu has a Back choice to click or select. Checked by walking through every menu.
  - The car in the Collection, and when choosing one for a race, stands in the open on the rug. Checked in renders from all round.
  - The Not Rod spits flames from its exhaust when it slows down. Checked with a headless test and renders.
  - The app is on all three PCs, and the menu entries on Jim's PC and Dad's start it. Checked that it starts on each. Dad hasn't played it yet.
  - Four cars timed on Medium and Low, on the RX 580: a steady 60 and 30 FPS.
  - Low hardly freezes in the first race any more. See "Low gets ready behind a dark screen" in [project.md](project.md#performance-where-it-stands-and-what-we-learned).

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
- [x] GPU graph showing waves of 100%. Not a fault: a snapshot effect in the monitor. See [project.md](project.md#performance-where-it-stands-and-what-we-learned).
