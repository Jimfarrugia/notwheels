# Backlog

In suggested order. Tick items off here, and record any choices in [decisions.md](decisions.md). What was finished in each round is in [history.md](history.md).

## Start here

**Nine rounds are merged. There are nine levels and fifteen cars, and every level now has something in the way.** The Hard bot moved from the fifth to the sixth. After the fourth, on 29 December 2026, Jim said: "I'm happy with the new levels." The levels that are left are in section 5. **Races for one and two players are the main focus** (Jim, 28 December 2026). Low "could be quite worse and still be fine", so outdoor levels can cut much more there.

**The ninth round's batch is settled** (Jim, 2 January 2027). He has played its build: the suds, spanner, football and the three new sounds are "all tested and good". The four layouts, three cars and the achievements are approved, and the medal times and the blue plate under the loop stay as they are. What he decided is in [decisions.md](decisions.md).

- [ ] **Jim still has to try the jumps,** before the Theme Park is built on them. They're in no level yet, only on a test track: `tools/drive_jumps.gd`, then the map "Jump Test".

The tenth round has started (2 January 2027): the cars' effects first, then each level once Jim has approved its layout. All of `build/orchestrator/` is only on Jim's PC.

All PCs need the same version. **Dad's PC and the laptop have the fifth round's version** (29 December 2026). Jim's own has the eighth's with his notes from playing it (2 January 2027). Ask Jim before touching Dad's PC or the laptop. **Updating the other machines to the sixth, seventh and eighth rounds waits:** Dad can't playtest for quite a while (Jim, 1 January 2027). `build/NotWheels` is the same as his.

### What comes next

- [x] **Housekeeping** (29 December 2026): old working copies, branches and builds deleted, the look test and unused art removed from the repository, and test scripts no longer fill the memory. The docs every session loads are down from about 39,000 tokens to 3,000, and `CLAUDE.md` says which work goes to Sonnet and how to keep usage low.
- [x] **Jim's notes from playing the fourth round.** What's still open about the Hard bot is in the next section.
- [x] **Dad's PC and the laptop updated** to the fifth round's version (29 December 2026).
- [ ] **Time the newer levels** on Dad's PC, on Medium. The laptop is done: see [performance.md](performance.md). A first run on Low with the Great Scoot isn't timed yet.
- [x] **Shrink the app** (29 December 2026): from 1.64 GB to 1.50, and the packed copy from 1.12 GB to 0.99. What else could go, and what Jim turned down, is in [decisions.md](decisions.md).
- [x] **The sixth round,** agreed with Jim on 29 December 2026. Begun and finished on 1 January 2027. Dad's PC and the laptop don't have it yet:
  - **Finished and in `master`:** the Sticky Tyres bug, the laptop's speed, the gaps in the track on Low, the Hard bot, the new menus and the small fixes. Jim played this version on 1 January 2027: "The game plays well." The Hard bot "felt perfect". Dad's PC and the laptop don't have it: see [history.md](history.md#the-sixth-round).
  - The rest of Jim's notes from playing the fifth round, also below.
  - **The next two levels:** Baggage Claim and the Park are built, and Jim played both on 1 January 2027: "They're great. No complaints." What's left is on their pages.
- [ ] **After the sixth round** (order suggested by Claude, 29 December 2026):
  - **The seventh is finished** (1 January 2027): see [history.md](history.md#the-seventh-round).
  - **The eighth is finished** (1 January 2027): see [history.md](history.md#the-eighth-round). What's left to try is in section 7.
  - **Ordered by what can be built together** (agreed with Jim, 2 January 2027). Levels still open in the order he chose.
    - **The ninth is merged** (2 January 2027), except the three cars: see [history.md](history.md#the-ninth-round).
    - **The tenth,** once Jim has approved the sketches: those four levels, and the three cars' effects and prizes.
    - **The eleventh:** the achievements, then all the light bakes together, the Recording Studio's among them, with Jim there.
    - **No round yet:** racing against friends' times, Challenge Mode and shared challenges (section 7), and the levels in "Only ideas so far" (section 5).
  - **Each level's design gets a session of its own,** never several in one, as Jim is likely to steer and refine it (Jim, 2 January 2027).
  - [ ] **Make the way of working a policy** (Jim, 2 January 2027): once these rounds have shown what uses the least, for all new features, levels and cars. The steps, agreed with him:
    1. In the ninth and tenth, note for each piece: the model, what it cost, whether it was redone, and how often it needed Jim. `build/orchestrator/usage.py` gives the cost (only on his PC).
    - **Keep an eye on what Sonnet costs** now that it gets more: count what correcting its mistakes uses, in case that eats the saving. "It's yet to be tried" (Jim, 2 January 2027).
    2. After the ninth, draft the policy. The tenth follows the draft, which tries it on whole levels.
    3. After the tenth, keep what worked. Count the cost of a finished piece, with its fixes. Say how many sessions to run at once in a normal week, without double usage. Jim approves the wording.
    4. A few firm rules go in `CLAUDE.md`, in place of "Which model does what" and "Keeping usage low". The recipes for a level, a car and a feature go on a page of their own.
- [ ] **Once all the tracks are finished:** perhaps lessen how much slopes speed cars up and slow them down. Jim finds it fine for now, but maybe slightly too strong. He'll decide then.

### Jim's notes of 29 December 2026

From playing the fourth round. The crashes, "Change Car", the Firebird's flame and the Great Scoot's fire and cables are finished: see [history.md](history.md#the-fifth-round). 

- [x] **A much harder Hard bot, which uses abilities** (1 January 2027): see [history.md](history.md#the-sixth-round). Still open:
  - **How hard it feels is right:** "Felt perfect" (Jim, 1 January 2027). `ARMED` and `CARE["Hard"]` in `scripts/autopilot.gd` set it, so leave them.
  - **The pause before a race on Hard,** while it plans, takes 0.1 to 0.3 seconds on Jim's PC. Not timed on the laptop or Dad's PC. If it stutters there, plan on a thread.
  - [x] The two crashes in 54 races, where the Attic's spider crosses: fixed in the ninth round.
  - Good oil in the Laundry still makes it crash, in 5 of 16 places, all round the barrel.

### Jim's notes from playing the fifth round

29 December 2026, on his PC, with every level on Medium and Low. **Medium: "Everything seemed fine."** The Rocket Boost's flame and the backfires are done: see [history.md](history.md#the-fifth-round). The rest is for the sixth round.

- [x] **The spider's sound stays as it is.** Jim listened to three skitterings on 1 January 2027 and liked none of them.
- [x] **See a car's effect in the Collection** by holding space (1 January 2027): see [history.md](history.md#the-sixth-round). Jim: "Collection looks great."
- [x] **The flickering gaps, and 60 FPS on the laptop** (1 January 2027): see [history.md](history.md#the-sixth-round). If the menu or replay ever needs more, a shadow map of 1024 saves about 1.3 ms on the Roof, and less haze 1 to 3.
- [x] **The blue supports that poked through the Garage's track** (1 January 2027): see [history.md](history.md#the-sixth-round).

### Jim's notes of the evening of 29 December 2026

Jim left the choice of round to Claude: everything is in the sixth, except the Developer menu and the trophies.

- [x] **Bug: a car could fly off the track with Sticky Tyres on** (fixed 1 January 2027): see [history.md](history.md#the-sixth-round). Jim hasn't tried the ridge again yet. The recording `docs/images/sticky-tyres-fail.webp`, only on Jim's PC, can go once he has.
- [x] **The reward screen's shadow, Settings and Next Song in the pause menu, Now Playing, and Difficulty before a race** (1 January 2027): see [history.md](history.md#the-sixth-round).
  - Jim's songs have corrected titles on his PC only. Dad's PC and the laptop get those files together with the new songs Jim wants to add later.
- [x] **Trophies for beating the bot on every level** (1 January 2027): see [history.md](history.md#the-seventh-round). Still open:
  - **The fresh start:** wins from before the trophies give no cup, and Jim wants the cars, abilities and levels already won locked again. "Reset Progress" in the Developer menu does that. **Ask before clearing it on each PC.**
  - **Perhaps later** (tentative): a small plaque at the foot of each trophy with a subtle engraving, such as "Defeated 6/7 vs Hard". Each plinth has a flat front for it.
  - Not timed on the laptop or Dad's PC, and the prize screens were only looked at in the living room.

- [x] **Developer options in the game** (1 January 2027): type "garage" on the main menu. See [history.md](history.md#the-seventh-round).

### Jim's notes from playing the eighth round

2 January 2027, on his PC. All built: see [history.md](history.md#jims-notes-from-playing-the-eighth-round). Seen in stills on High and Low. Still open:

- [x] **Jim has played the new version** (2 January 2027): the sounds, the bag, the race results, the timer, the ghost's dot, the medal times on the results, the Attic's map and bronze's glow are all good.
- **Gold at 90% of the grip** "felt excellent" in the Living Room. On the other levels it counts as fine but untested: Jim won't try them one by one, and says so if one ever feels off (2 January 2027).
- **If Silver feels too easy on a longer level:** simulated at gold's pace, one crash still gives silver in the Garage, Baggage Claim and the Park, and often in the Back Yard, Roof and Attic. In the Laundry, one crash at 80% of the grip mostly gives nothing. Only the times may change for this: crashes never rule out a medal (Jim, 2 January 2027).
- [ ] Not timed: the timer, the ghost's dot and the larger cups, on the laptop or Dad's PC.

### Rules for tasks running together

- Only one may use the graphics card at a time. `tools/offscreen.sh` and `tools/bake.sh` queue by themselves. A bake needs Jim's yes only if the PC is busy.
- Only one may run `tools/test_two_pcs.py` at a time. Don't put it under a memory cap: it chooses how many copies to run from the PC's free memory, and at 8 GB it's killed without a word.
- **A full run of `tools/test_two_pcs.py` crowds even an idle PC,** and then a scenario or two may fail that shouldn't. Repeat what failed by name, a few times.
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

- [x] **The list of maps scrolls** instead of shrinking (1 January 2027): see [history.md](history.md#the-sixth-round).
- [x] **`tools/build_sounds.py` stopped on a fresh clone** (2 January 2027): the checksum in the script was wrong. The recording hasn't changed, and Jim's copy is the current one.
- [ ] **The game crashed once on Dad's PC,** on 29 December 2026 at 10:32, as the Laundry opened for a race against the bot, on Medium. It was his first time in the Laundry, and about a minute after starting the new version. It didn't happen the second time.
  - **It crashed inside the graphics driver** (`libvulkan_radeon.so`, segmentation fault), in one of 12 of Godot's worker threads that were all building pipelines (`vkCreate...Pipelines`, judging by the pattern) at that moment. No script of ours was at fault as far as the report shows. The card itself reported nothing.
  - So the likely cause is a fault in the driver's shader compiler, met only while something is built for the first time. That would explain why it went well the second time: much was kept on disk. **Not proven, and not repeated.** It could come back in the first visit to a level after an update of the game or the driver.
  - Dad has Mesa 26.3.2, and Jim's PC 26.3.3, whose notes list two fixes in that compiler (ACO: strict aliasing, and `small_vec`). Whether either is this one isn't known.
  - **Jim is keeping an eye on it.** Dad will update his drivers soon, and Jim will say if anything like it happens again. Only then: try the Laundry there with empty shader caches, and name the function with Mesa's debug symbols (a download). A way round it may be fewer worker threads. The report is on Jim's desktop, and the core dump on Dad's PC until systemd clears it.
- [ ] **One test run of the built app hung,** on 29 December 2026, for the rest of its 110 seconds. It had used as much processor time as a finished run, so it was probably stuck while quitting, on the hidden display. It didn't come back in 14 quick starts and quits, 5 more drawn runs and 28 simulated ones. If the game ever hangs as it closes, start here.
- [ ] **On oily tyres above a speed of about 19,** the Not Rod and Batmobile don't spit flames or backfire as the driver lets go. `SpeedEffect` doesn't know about oil. The engine's sound does.

From Jim's notes of 1 January 2027, both for the seventh round:

- [x] **"Watch Replay" after a race** (1 January 2027): see [history.md](history.md#the-seventh-round). Between three or four PCs, the hint doesn't say when only some are ready, and neither do the results.
- [x] **1 lap only for developers** (1 January 2027): see [history.md](history.md#the-seventh-round).
- [x] **Simulated races between four PCs had too little time on a busy PC** (1 January 2027): the players now wait twice as long. `rematch` still ran out of time once in a full run, and then passed every time.

## 2. The cat

Jim: "The cat is fine". If it ever needs tuning: how often it crosses (`think_ahead`), how long the warning is (`NOTICE`) and how fast it walks (`SPEED`).

## 3. Known problems in the living room

- [ ] **Find out why the RX 580 dropped out.** Unknown. It had been under full load for about three minutes. No graphics errors in later short tests. Overheating of the main chip looks less likely if the fan was already at the 95% Jim sets in CoreCtrl, but power supply, driver and card age are all possible. If it happens in other games, suspect the hardware.
- [ ] **Uneven motion on the 100 Hz monitor.** 60 FPS doesn't divide evenly into 100 Hz, so it may look slightly jerky there. Consider a frame rate option, or run at 60 Hz.
- [ ] **Thin bright line along the foot of the bookshelf.** Finer light samples shrank it from about half the height of the plinth to a sliver, but didn't remove it. Only worth another go when the room is next baked. In the Laundry, the same kind of line came from a rounded edge thinner than a light sample: see "When a bake comes out too dark or too bright" in [adding.md](adding.md#adding-a-level).
- [ ] **The sun may shine through the living room's window wall,** as it did in the Laundry, because a one-sided sheet only throws a shadow from its front. Not checked. Jim approved the look as it is, and curing it would mean baking again.
- [x] **Blue joint on the loop** (2 January 2027): the clips under all joints have a moulded shape now.

## 4. After the base game

- [x] **Custom toy race cars** in Blender, with separate wheels that turn (28 December 2026). Jim's four designs, in section 6. The die-cast car is still one solid piece, so its wheels don't turn.
- [x] **Tidy up** (29 December 2026): the look test, its stills and nine pieces of art nobody used are gone. They're still in git's history, up to `546670f`.

## 5. New levels

Jim's plans, 28 December 2026. They replace the garage workshop and backyard first noted here. "Medium" is between the living room's 188 units and the Back Yard.

- [x] **Room for more than one level** (28 December 2026): the map chosen in the menu counts, and everyone in a race gets the host's. Checked with headless tests, including 23 races between PCs, and the living room looks, plays and runs as before. See "Adding a level" in [adding.md](adding.md#adding-a-level).
- [x] **Back Yard** (28 December 2026): a long track past the swing, through the playset, along the monkey bars, down the slide and across the pool. A dog rolls its ball across the track. Jim: "Looks great." Checked with headless tests, races between simulated PCs, stills and speed on Jim's PC, then raced by Jim and Dad. What's left is in [back_yard.md](back_yard.md#still-to-do).
- [x] **Garage** (28 December 2026): a medium-length track, between the living room and the Back Yard. It runs up to the messy workbench, with piles of tools and parts covering most of it, goes through the mess, comes down in a spiral and loops back around. Jim approved the look from stills. Checked with headless tests, races between simulated PCs, and speed on Jim's PC. What's left is in [garage.md](garage.md).
- [x] **Roof** (28 December 2026): along the gutter and twice over the top. A car going too fast flies off the ridge, and now and then one lands and drives on. Checked as the Back Yard was, and raced by Jim and Dad. The light isn't baked yet. What's left is in [roof.md](roof.md#still-to-do).
- [x] **Park** (1 January 2027): a long track through a children's play area at a public park. Jim has left the layout open and wants it creative. Snaking through the monkey bars might be nice.
  - **Layout approved by Jim** (1 January 2027): "they're great", and then the look: "Yes, looks good". What's left is in [park.md](park.md#still-to-do).
  - **In the way: a swing** sweeps across the track (suggested by Claude, chosen by Jim, 1 January 2027). Its chains creak first, and its rhythm can be learnt. How often it comes still needs Jim's yes.
- [x] **Attic** (29 December 2026): a medium-length track. In the first lap a spider crawls across the track and leaves some web across all lanes. It slows cars that cross it for a while. Checked with headless tests, races between simulated PCs, stills and speed on Jim's PC. What's left is in [attic.md](attic.md#still-to-do).
- [x] **Laundry** (29 December 2026): a short track round a washer and dryer. It goes into the front-loading washing machine and loops round the inside of the barrel twice before coming out. Checked as the Attic was. What's left is in [laundry.md](laundry.md#still-to-do).
- [x] **Baggage Claim** (1 January 2027): a long track through the baggage claim area of an airport. At some point it runs along the conveyor belt, including the covered part.
  - **Layout approved by Jim** (1 January 2027): "they're great", and then the look: "Yes, looks good". What's left is in [baggage_claim.md](baggage_claim.md#still-to-do).
  - **In the way** (Jim, 1 January 2027): a person pulls a bag off the conveyor belt, and the bag has to be avoided. The person is seen whole, in a cap and mostly turned away (agreed by Jim). The Server Room needs a person too, so make one that serves both. A free one under 1 GB may be downloaded without asking.

All four levels below are sketched, and Jim approved their layouts on 2 January 2027. They're being built in the tenth round.

Jim's two newer ones, 29 December 2026. They open after the Server Room, the Recording Studio first (Jim).

- [x] **Recording Studio** (2 January 2027): a medium-length track through a rock band's studio, with instruments and gear set up in the room. It runs through and around the drum kit, past a row of guitar pedals in the style of Boss's, and has a loop with a guitar or bass amplifier behind it, which can be seen while racing. Unlocks the Tour Bus.
  - **Layout approved by Jim** (2 January 2027), and then the look. What's left, the light bake among it, is in [recording_studio.md](recording_studio.md#still-to-do).
  - **In the way: a crash cymbal,** chosen by Jim. Four quick kicks count it in, then it rocks down onto the track.
- [ ] **Theme Park:** a long track like a roller coaster, with several loops and several places where it bridges over itself. A merry-go-round and carnival games in the background. Unlocks the Clown Car.
  - **One stretch Jim wants** (1 January 2027): a ramp, a gap to jump, a loop, then another ramp and another gap.
  - **A car that is too slow falls through the gap and explodes,** and comes back before the ramp with room for a run-up. This is the only exception to "stalling never causes a crash" (Jim).
  - **The broken ends look like steel wreckage,** torn and twisted as metal would be if something had fallen straight through, but in the track's own orange, perhaps with pieces of the blue supports in it. Sparks fly off one corner of the wreckage. Over the top, "like it's straight out of a child's imagination", yet balanced with the realistic track.
  - [x] **The jump rules are built** (2 January 2027), on a test track only: see [code.md](code.md#jumps) and [adding.md](adding.md#adding-a-level).

Grass and plants are the hardest on older cards.

**Every level has something of its own that gets in the players' way and suits its theme** (Jim's core principle, 1 January 2027), like the Attic's spider and the Back Yard's dog. How to build one is in [adding.md](adding.md#adding-a-level). All nine levels have theirs. These three came in the ninth round:

- [x] **Garage: a spanner** falls and bounces across the track. See [garage.md](garage.md#the-spanner).
- [x] **Roof: the football** lands on the roof and rolls across the track. See [roof.md](roof.md#the-football).
- [x] **Laundry: suds** spill onto the track. See [laundry.md](laundry.md#the-suds).

Jim's two levels of 1 January 2027. The Server Room opens after the Park (Jim). Uluru unlocks the Ute (Jim, 2 January 2027), and opens after the Theme Park, as Claude suggested:

- [ ] **Server Room.** Unlocks KITT.
  - **The lap:** counter-clockwise round the room. Gain some speed, then up to the computer desk, round the back of the desktop PC, and back to the front between monitor and keyboard. Wires come out of the PC above the track, but aren't obstacles. Then down to the floor past a server rack full of patch cables and blinking lights, and across to the other side of the room, past a row of server racks on the right of the track.
  - **In the way:** a person opens the door of one rack in the row for a moment.
  - **The track runs through the patch cabinets,** with cables all round it. Neither may get in the way of the track and cars during the race. In the replay that's fine (Jim, 2 January 2027).
  - **The person** only has to be seen while doing that, perhaps just from below the knee. Jim would like them to sit at a desktop PC and type the rest of the time, if it isn't too expensive. See Baggage Claim, which needs a person first. Ideally they sit in front of the monitor with the code on its screen, as in the sketch (Jim, 2 January 2027).
  - **Mind the lanes:** they're only the same length if the track turns left as much as right. Counter-clockwise all the way round doesn't do that, so it has to cross itself once or circle something the other way, as the Garage does.
- [ ] **Uluru:** a long track.
  - **The lap:** it starts on top of the rock, runs over a smaller rock, into a loop, then through four or five hard S-bends in a row ("SSSS"), and downhill to the ground at the foot.
  - **In the way:** perhaps a kangaroo, or a magpie or kookaburra, which Jim thinks may make more sense. Claude suggests a magpie that swoops across the track, with its call as the warning.
  - **To settle:** how the track gets back up to the start, since it's a closed lap. And how fast cars get on such a long way down: see the note on slopes under "What comes next".
  - **Unlocks the [Ute](#new-cars)** (Jim, 2 January 2027). Until that's built, a win gives only the cup and medals. This replaces Claude's idea of a car with a magpie riding on its roof.
  - **It's the real Uluru** (Jim): as an Australian it's sacred to him too, and the level is there to celebrate it. So make it recognisable, and treat it with care. The track may touch the rock (Jim, 2 January 2027).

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
| 8 | Park | Ice Cream Van |
| 9 | Server Room | KITT |
| 10 | Recording Studio | Tour Bus |
| 11 | Theme Park | Clown Car |
| 12 | Uluru | Ute, once it's built |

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
- [x] **Snub Nose** (28 December 2026): Dad likes this one. A yellow Lotus Elise, cut very short over one huge wheel on each side.
- [x] **Firebird** (28 December 2026): the Firebird I, General Motors' jet car from the 1950s.
- [x] **Chomper** (28 December 2026): a blue shark on monster truck wheels, twice as tall as the others.

- [x] **Effects** (28 December 2026), approved by Jim from stills. Checked with a headless test and renders on High and Low. Not yet tried between two real PCs, on Dad's PC or on the laptop:
  - **Batmobile:** spits flames when it slows down, like the Not Rod, but suited to its own exhaust.
  - **007:** a trail of bubbles whenever it moves, more the faster it goes, with its propellers spinning.
  - **Snub Nose:** a wheelie when it pulls away, and brake lights when it slows down (2 January 2027). In direct sun on High, the bloom of the yellow body turns the lights orange. Hard to notice from behind, and any higher would put its floor in the track. Jim is fine with that.
  - **Firebird:** a jet flame out of the back near top speed.
  - **Chomper:** jaws that snap near top speed. Its own driver only sees them in the replay. Jim is fine with that.
- [ ] **Ute** (Jim, 2 January 2027): won on Uluru. It can wait until after round ten.
  - A white pickup truck, like a Toyota Hilux of the 1990s.
  - Dusty, as if driven through the red sand of the Australian desert, but not covered in it.
  - A big aerial near the left side of the bonnet, on a spring base. That's a popular change to these trucks in Australia, so that the aerial folds back when they drive through trees and bushes.
  - **Its effect:** the aerial gradually leans back, turning at the spring, as the car nears top speed.
- [x] **Clown Car** (Jim, 29 December 2026, and his notes of 1 January 2027): won in the Theme Park.
  - **Modelled,** and approved by Jim on 2 January 2027. Merged with its effect, sound and prize in the tenth round. Free until its level exists.
  - **Something unique,** inspired by `clown-car-inspiration-1` to `-5` in `docs/images/`, not a copy of any of them.
  - **High speed effect:** confetti shoots out of the back, with the sound of a party horn, from a recording Jim picked (2 January 2027). He hasn't heard it in the game yet.
  - Clowns poking out of the car are up to Claude. If there are any, their heads wobble during the effect.
- [x] **Tour Bus** (Jim, 29 December 2026, and his notes of 1 January 2027): won in the Recording Studio.
  - **Modelled,** and approved by Jim on 2 January 2027. Merged with its effect, sound and prize in the tenth round. Free until its level exists.
  - **Something unique,** inspired by `tour-bus-inspiration-1` and `-2` in `docs/images/`, not a copy of either. A 70s vibe, and a size between the VW van and the bus in those pictures.
  - Guitar and bass amps and guitar cases are tied down to the roof.
  - **High speed effect:** a neon sign on the back says "When this van's a rockin'" in cursive. It's unlit until the effect begins, and then flickers on. As the effect ends, it does the reverse. So it stays lit for as long as the player holds high speed, and someone who doesn't hold it for long only sees it flicker.
- [x] **Ice Cream Van** (1 January 2027), approved by Jim from stills: see [history.md](history.md#the-seventh-round). Won in the Park.
  - Jim hasn't tried it in a race. The chimes come in snatches on the Living Room, Garage and Laundry, where a car is near top speed for only a quarter of the lap. If that bothers him, start the tune at a lower speed: `_ring()` in `scripts/car_sound.gd`.
- [x] **KITT** (Jim, 1 January 2027): the black car from *Knight Rider*. His pictures are in `docs/images/KITT/`, only on his PC. Won in the Server Room, and built together with that level.
  - **Modelled,** and approved by Jim on 2 January 2027. Merged with its effect, sound and prize in the tenth round. Free until its level exists.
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
  - [x] **Its left rear door swings open near top speed** (1 January 2027), approved by Jim from stills: see [history.md](history.md#the-seventh-round).
- [x] **Match Box** (28 December 2026): literally a box of matches, with toothpicks for axles and buttons for wheels. The match heads are at the rear and burn near top speed. Approved by Jim from renders.

## 7. Reasons to play again

Jim's notes, 1 January 2027, some of them starting from ChatGPT's suggestions.

### Race, Time Trial and Free Ride

Built in the eighth round: see [history.md](history.md#the-eighth-round). Still open:

- [x] **Watch a Free Ride past 10 laps** (2 January 2027). The cat crossed 3 times in the first 10 laps, and again in lap 13. In the Attic, the old web goes in the middle of lap 11, and the spider lays a new one near the end of it. Jim saw the second part.
- [ ] **Time the ghost on the laptop and Dad's PC.** On Jim's PC it costs next to nothing.
- [ ] **Racing against friends' times** (Jim likes it, but isn't sure how). Claude suggests: PCs that meet on the home network swap their best runs, and then Dad's ghost can be chosen as well. It needs no internet, which the game does without so far.

### Achievements

For the eleventh round. Like those in *StarCraft II*. **The list is settled** (2 January 2027): `build/orchestrator/notes/round_9_achievements.md`, only on Jim's PC. What he decided is in [decisions.md](decisions.md).

- [ ] **Three for each level:**
  - One on Normal or harder, such as "Tidy Up!" in the Living Room: win without crashing once.
  - One on Hard.
  - One with no difficulty, which should be silly or have nothing to do with the race: "Long Way Down" for falling off the Roof, "I'm Outta' Here" for landing outside the door of the Garage.
  - **The number of laps never matters.**
  - The rest have to be thought up: three for every level, with Jim.
- [ ] **General ones:** unlock every car, unlock every level, and beat every level without using an ability, with one each for Easy, Normal and Hard.
  - **The one on Hard is meant to be the hardest in the game,** because the new Hard bot is nearly unbeatable without abilities. If it turns out to be impossible, it goes (Jim). **Simulated on 1 January 2027:** a careful player with abilities who uses none loses every race, by 0.9 seconds at the least (Roof, with Rocket Boost only) and 5.6 at the most (Roof, with all three). A faster or luckier player wasn't tried, so whether it's possible isn't known yet.
  - Landing back on the track after leaving it. Only possible on the Roof now, about 1 time in 14 with space held, but Jim plans jumps on later levels. It needn't be hidden or rare (Jim). A jump that is meant to land, as in the Theme Park, shouldn't count.
  - Lapping a rival: a whole lap ahead of the bot on any difficulty, or of another player (Jim, 2 January 2027).
- [ ] **Hidden ones,** for rare things not worth chasing, such as staying at top speed for 5 seconds, or as long as can be done. Measure what each level allows.
- [ ] **A clip of the moment it was earned,** to watch again from the achievements. Saved as places of the cars, not as video: `Run` in `scripts/run.gd` can already hold any part of a race for one car, but not its soft shadow, oil or web. Jim says "maybe".
- [x] **Tabs in the Collection** (1 January 2027): "Vehicles" and "Abilities", changed with left and right. Achievements still need theirs: `TABS` in `scripts/menu.gd`.
- Claude suggests: "Reset Progress" clears achievements as well, as it does medals and best runs, and "Unlock Everything" gives none.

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
