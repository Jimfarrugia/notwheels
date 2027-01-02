# Decisions

Everything here was decided on 28 December 2026 unless it says otherwise. Add new entries with a date and a reason. If a decision changes, mark the old one as replaced instead of deleting it.

## Decided by Jim

| Decision | Why |
|---|---|
| Holding space is the only race control. Three special abilities on keys 1 to 3 come after the base game, on both the number row and the number pad: see section 6 of the backlog | Dad isn't comfortable with a mouse and keyboard and can't use WASD. He can manage space, and 1 to 3 on the number pad |
| ~~Two modes: single lane (shared) and dual lane (barrier between)~~ **Replaced:** the single-lane track is only for solo races. Races against anyone are always one lane each | Jim, after racing on two PCs |
| Going too fast into a corner throws the car off | Part of the original idea |
| ~~Accelerating into the back of the other car in single lane knocks it off~~ **Dropped:** no ramming | Jim, after racing on two PCs |
| A car that leaves the track explodes violently when it lands on the floor, then returns about 3 seconds later from a standstill. **The 3 seconds are replaced by 2** | Jim's own version, chosen over losing the round or having lives. After driving it, he asked for 2 seconds, tried it and kept it |
| Stalling never causes a crash, anywhere on the track (**one exception:** the Theme Park's gaps, see the end of this table). The car stays recoverable while it is comfortably on the track, not tipped or off-centre | Jim's request after driving it |
| The faster the car, the less time there is to react before it tips | Jim: "the kind of realism I'm going for" |
| After a race, replay it from the full-room angle until the next race starts, with the lap times and total time on screen | Jim's request |
| Both cars finish the race, and both get a total time | Jim's request after trying the replay |
| The writing on the screen uses the "Clear" style: white text straight on the picture over a soft dark fade, no boxes, and the space bar drawn as a key | Jim picked it from three mock-ups. The others were moulded plastic panels and TV race graphics |
| Messages go at the bottom of the screen | Jim's request |
| During a race, a compact display in the bottom left corner shows the track, position and lap count | Jim's request |
| The robot's difficulty stays as it is | Jim: "seems good" |
| The car should always be visible during a crash | Jim's request. In the loop, the track sometimes hid it |
| Two PCs in the same house | That's how they'll play |
| A downloaded app, not a web page | Jim's choice |
| Several environments: living room first, ~~then garage workshop and backyard~~ **then Jim's own: Garage, Back Yard, Roof, Laundry, Attic, Baggage Claim and Park** | Jim wants variety. His plans for each are in section 5 of the backlog, and replace the first two ideas |
| Realistic 3D, ambitious, but smooth on Jim's RX 580 4 GB and Dad's card | Those are the two cards they have. Dad's was first thought to be a Radeon 290. It's an R9 380 4 GB |
| Godot, on condition that a look test was realistic enough. **It passed** | See "Godot or Unreal" below |
| Blender may be used for custom assets, with custom toy race cars made **after** the base game works | Jim's request |
| Take as long as it needs | Jim said so |
| Low, Medium and High graphics, changed in the game. High matches the look test | So each PC can run it well |
| Low must run on Jim's ThinkPad X1 Carbon (5th Gen) | So Jim can sit next to Dad at his desktop while they play. A steady 30 FPS was acceptable. **Replaced** by 60 on 1 January 2027 |
| Races are 3 laps by default, and players choose the number at the start of a game | Jim's choice |
| Godot's export templates (1.35 GB) may be downloaded | Needed to make the apps |
| Public repository on GitHub | Jim's request |
| A cat replaces the rubber duck | Jim's request. Details in the backlog |
| The cat is a realistic ginger cat, a free model from Blendkit that Claude animates | Jim's choice from three. The others were a paid one with ready-made movements, and a grey tabby |
| The cat crosses about once a race, in every kind of race, and meows and stands up first | Jim's choice |
| Build the game in a new session, working from these docs | Jim's request |
| A main menu when the game launches: Single Player, Multiplayer, Collection and Settings, with a fancy "Not Wheels" logo over a moving wide view of a track | Jim's request, instead of the two PCs pairing up by themselves |
| Single Player: choose Race, Time Trial or Free Ride (see the end of this table), then what each of them needs: difficulty, map, laps and car for Race, and map and car for the other two | Jim's request |
| Multiplayer: one picks Host and the other Join. The host picks the map and laps. Each player picks a car | Jim's request |
| Collection shows the cars and abilities the player has unlocked | Jim's request |
| If a player quits or loses the network mid-race, the race pauses with "Opponent is reconnecting..." and a button to quit. When they're back, a count-in runs before it resumes | Jim's own version, chosen over a robot taking the car |
| With two PCs, both players press space to start a race or a rematch | So nobody is caught out while watching the replay |
| With three or four players, if one is gone for good, anyone left can click "Carry on without Player 2". That car explodes and is out of the race. If they come back, they join the next one. With two players, the race waits as before | Jim's choice, over carrying on by itself after 20 seconds or always waiting |
| The Delorean is called "Great Scoot" | Jim's name for it |
| Multiplayer should support up to 4 players, each with their own lane | Jim's request. Not started: see the backlog |
| No Godot splash at launch, just a near-black screen | Jim's request |
| Cars sound like real race cars: petrol engines and screeching tyres. Some unlockable cars will get their own sounds | Jim's choice, over small electric toy motors |
| Explosions and crashes come from CC0 recordings. ~~Engine, wheels and squeal are made by a script~~ **Replaced:** the engine and squeal are recordings too | Jim, after hearing the first version: the squeal "doesn't sound like screeching at all and the engines don't sound good". "The rest sounds good" |
| The engine is a Toyota Supra, and the squeal a car circling in hard corners | Jim picked them by ear from three engines and two squeals. The others were a Scion FR-S, a Renault 19 and a burnout |
| Music in the menu and in races, with its own volume | Jim's request. He'd like to use songs he owns |
| The same songs play in the menu and in races | Jim's choice |
| "People Who Died" is always the first song in the menu. The first race after starting the game skips to a random one, and it plays on from there | Jim's request |
| "The Power Of Love" unlocks with the Great Scoot, plays first in the next race, and then only joins in with that car | Jim's request |
| Cars are heard only during a race, not in the replay or behind the menu | Jim's choice |
| Races for one and two players are the main focus | Jim can't try three or four PCs any time soon |
| Low may look quite a lot worse than it does now | Jim: "Low could be quite worse and still be fine". Useful for the outdoor levels |
| Abilities work in every kind of race, and each player uses the ones they have unlocked themselves | Jim: Dad can use abilities Jim hasn't unlocked yet, in a race with him |
| On the Roof, a car that flies off and lands cleanly back on the track doesn't explode. It gets no help landing, so it should be rare and lucky | Jim's request. Everywhere else, leaving the track still means exploding |
| Escape closes the game from the main menu, and menus have a Back choice to click or select | Jim's request |
| In the Collection, the car stands out in the open, not on the track | Jim's request, so it's easy to see from all round |
| The Not Rod spits flames out of its exhaust when it slows down | Jim's request |
| The app menu on Jim's PC and Dad's starts the built app, not the project | Jim's request |
| Single player is a series of eight levels (**more since,** see the end of this table). Winning a 3-lap race against a level's robot opens the next one, and unlocks cars, abilities or a song | Jim's plan. The table is in section 6 of the backlog. ~~The Park is last, with nothing to unlock yet~~ (**replaced:** it unlocks the Ice Cream Van, see the end of this table) |
| In races against each other, players can pick any level from the start | Jim's choice |
| 007 hovers very low over the track, Snub Nose behaves like any other car on its two wheels, and Chomper stands taller than the rest | Jim's answers. 007 mustn't look like it's flying |
| Five more cars: Batmobile, 007, Snub Nose, Firebird and Chomper | Jim's choice, from photos. Dad likes the Snub Nose |
| In the Collection, abilities are apart from the cars and shown as pictures. Locked ones are a shape with a question mark, and unlocked ones have one sentence underneath | Jim's request |
| The order of work: sound, then the laptop and graphics levels, then the single-lane and four-lane tracks together, then apps for each PC | Proposed by Claude, agreed by Jim |
| The Garage's layout, from a sketch: up round a stack of tyres, through the mess on the workbench, and down round an oil drum. No vertical loop and no animal | Jim: "I like it." The plan is in [garage.md](garage.md) |
| The Back Yard's layout, from a sketch: a figure-eight under a swing, along the monkey bars, down the slide and straight across the pool | Jim: "it looks good to me". The plan is in [back_yard.md](back_yard.md) |
| In the Back Yard, a car that hits the dog's tennis ball ~~flies off, as with the cat's paws~~ **Replaced:** it explodes, by the blanket rule for obstacles of 2 January 2027 | Suggested by Claude, agreed by Jim |
| The dog is a realistic German Shepherd, a free model from Blendkit | Jim approved it from its picture. The other free ones with a skeleton were a cartoon husky and an unpainted, low-detail dog |
| Effects for the five new cars: the Batmobile spits flames like the Not Rod, 007 trails bubbles with its propellers spinning, Snub Nose does a wheelie as it pulls away, the Firebird has a jet flame near top speed, and Chomper's jaws snap near top speed | Jim's choice, from the ideas the car sessions had. He changed the Batmobile's: it was an afterburner near top speed |
| The abilities stay locked in normal play until levels unlock them, with a test switch to try them | Proposed by Claude, agreed by Jim |
| Oil hits every rival, each the first time they reach that spot. The robot doesn't use abilities (**replaced** for Hard on 29 December 2026), but oil works on it. A boosted car grips twice as well and can still fly off | Suggested by Claude, agreed by Jim |
| Rocket Boost lasts 2 seconds, Sticky Tyres 5, and oil 4 after driving over it | Suggested by Claude, agreed by Jim |
| Ability pictures sit in a row in the bottom right corner, each with its key underneath. One that is used up turns very transparent but stays in the row | Jim's request |
| The Not Rod's backfire is a modern car's antilag, and the Great Scoot's lightning is sparks from a high-voltage supply | Jim picked them by ear from three of each |
| The Batmobile backfires too, with a deeper sound | Suggested by Claude, agreed by Jim. After hearing it: "Sounds right" |
| The font is Rubik, and the logo keeps its own lettering | Jim picked it from four free ones, shown in the real menu and race screen. The others were Fredoka, Exo 2 and Saira |
| Sticky and oily wheels leave green or black lines behind them, the row of abilities goes once you finish, and ~~a sticky car stops dead at a cat's paw~~ **Replaced:** Sticky Tyres don't help against obstacles (2 January 2027) | Proposed by Claude. Jim played it: "they seem good to me" |
| The Roof's layout, from a sketch: along the gutter, slanting up over the ridge, down the back, and over again on a bridge | Jim: "Layout is good". The plan is in [roof.md](roof.md) |
| On the Roof, a car that misses the track falls in a way that makes sense, and explodes after the usual time | Jim's choice |
| 007 trails bubbles whenever it moves, Snub Nose's wheelie stays small, and Chomper's jaws can only be seen from the front | Suggested by Claude, agreed by Jim from stills |
| The Snub Nose's brake lights shine while it slows down, brighter the slower it goes, and fully while it stands. They go out at once when it pulls away. In the Collection too, but not on a car still locked | Jim, 2 January 2027. A quarter of full at top speed, and that only the outer two lamps shine, is Claude's choice |
| The next round is four sessions side by side: the Garage, the abilities, car effects and car sounds. The Back Yard is planned meanwhile | Proposed by Claude, with the effects as a session of their own added by Jim |
| The third round is three sessions side by side: unlocking, the Back Yard and the Roof. The Laundry's track is sketched meanwhile | Suggested by Claude, agreed by Jim |
| The Not Rod, Kind Man Van and Great Scoot are locked as soon as unlocking is built, and so is the Garage in single player. Cars of levels that don't exist yet stay free | Suggested by Claude, agreed by Jim: there's something to win straight away, though he and Dad already have those cars |
| The robot may drive a car that is still locked, and drives one that can be won on that level | Suggested by Claude, agreed by Jim: you see what you're racing for |
| A win counts if the player used abilities | Suggested by Claude, agreed by Jim: they earned them, and the robot stays beatable for Dad |
| Winning something shows it before the replay: a car turning on the spot with "You won the Not Rod!", an ability as its picture and sentence. Space carries on | Suggested by Claude, agreed by Jim |
| The Roof is grey slate instead of the sketch's red clay | Suggested by Claude, agreed by Jim: the orange track stands out |
| The art for the Back Yard (71 MB) and the Roof (27 MB) may be downloaded from Poly Haven | Jim approved both lists from pictures |
| The Laundry's layout, from a sketch: round a basket of washing, in at the washer's door, twice round the barrel, out through its back and along behind the machines | Jim: "I like the Laundry sketch." The plan is in [laundry.md](laundry.md) |
| In the Laundry's replay, the washer may hide some of the track | Jim: "I don't mind". Claude had suggested hiding its casing |
| The Back Yard's look, and its replay camera as it is, though the cars are small there | Jim: "Looks great." and "The current replay is fine." Claude had suggested a camera that follows the cars |
| The dog barks as it gets up | Jim chose [Annie, a German Shepherd](https://freesound.org/people/_natiKatz/sounds/530604/), as Claude suggested |
| On the Roof, a car lands back on the track and drives on about 1 time in 14 with space held all the way | Suggested by Claude, agreed by Jim: "Yes, keep it" |
| Finishing the third round after playing it with Dad | Jim: "The game plays well" |
| Oil stays on the track for the rest of the race. **Replaces** "taken away by the first car to cross it" | Jim, after playing with Dad |
| After a win in single player: "Next Level", with the same car and laps. "Restart race" in the pause menu. An ability just won works in the next race | Jim's requests after playing |
| "Random" is the first choice of level. "Race again" then picks another one | Jim's request |
| The robot is called the bot | Jim's request |
| Bot Difficulty in Settings (**replaced** by a choice before each race, see the end of this table). Normal is as before, Easy crashes once or twice a race, and ~~Hard must be beatable without abilities~~ (**replaced** on 29 December 2026, see the end of this table) | Jim's request |
| The Roof's straight climb is a launch ramp, less steep than the roof, and clean landings are mainly for it | Jim's request after playing |
| How strongly slopes speed cars up and slow them down stays as it is until every track is finished | Jim: fine for now, but maybe slightly too strong |
| An ability can be used again 30 seconds after it was used. **Replaces** once per race. While it waits, its picture fills from the bottom up at 50 to 70% opacity over a used-up one at about 25%. Those two and a ready one at full must be easy to tell apart | Jim's request |
| Using Oil Slick again moves that player's oil: the new patch replaces their old one | Jim's choice, over adding a second patch |
| Menu titles, menu choices, and the names of levels and cars are Capitalized: "Choose a Map", "Restart Race", "Full Screen", "Join a Race" | Jim's request |
| The choice of laps always starts on 3 | Jim's request |
| After a race: "Next Level", "Race Again", "Change Car", "Main Menu", from left to right, with "Next Level" selected if it's there | Jim's request. The place of "Change Car" was suggested by Claude, and Jim approved it from stills: "Looks right" |
| "Continue" instead of "Carry on" in the pause menu | Jim's request |
| The fourth round is four sessions side by side: the Laundry, finishing the Roof and Back Yard, these menu and ability changes, and the Attic from its sketch on | Suggested by Claude. The Attic as a session of its own was Jim's idea |
| The Laundry's art (25 MB) may be downloaded from Poly Haven | Jim approved the list from pictures |
| The Roof's light may be baked once Jim is happy with its ramp | Jim: "yes" |
| The light of the Roof, the Laundry and the Attic may be baked for all four tracks, and merged without showing stills first | Jim, 29 December 2026: "No need - just merge them" and "You can do all the baking" |
| The six levels as they are after the fourth round | Jim, 29 December 2026: "I'm happy with the new levels" |
| The spider's web stays for the whole race, slows a car for 2 seconds, and Sticky Tyres don't help. **It holds a car on a rocket just as strongly,** so the boost is wasted. It keeps running out meanwhile, and what's left works again afterwards | Jim: "Rocket boost shouldn't tear through it. The rest is good." How strongly was suggested by Claude, chosen by Jim |
| The fifth round starts with the Firebird's flame and "After a race" (crashes in the results, and "Change Car"). The web, the Hard bot and shrinking the app follow | Suggested by Claude, agreed by Jim on 29 December 2026, with 76% of the week's usage gone |
| The Roof's ramp stays as it is, with how high cars fly and how often they land | Jim: "It's fine for now" |
| The washer stays a NOT DIRTY and the dryer a NOT WET | Jim: "It's fine for now" |
| The app is made smaller only where it can't show and costs nothing: files the game never loads stay out of it. **Not** making collision shapes as a level loads (63 MB), because levels would load slower. The textures stay as they are too: halving them would save 38 to 129 MB, and might show | Jim, 29 December 2026. What counts for him is keeping later levels small and using less graphics memory, not the size of the download |
| The app is made smaller before the last two levels are built | Suggested by Claude, agreed by Jim |
| The Attic's layout, from a sketch: over a leaning table-tennis table, down through the hatch, up a mattress and along the big beam | Jim: "I like it". The plan is in [attic.md](attic.md) |
| The Attic's art (40 MB) may be downloaded from Poly Haven | Jim approved the list from pictures |
| The look of the Laundry and of the Attic with its spider | Jim, from stills: "Looks right, go on" and "Looks great" |
| The Hard bot uses each ability once in every race, at sensible moments, and only those the player has unlocked. It should be extremely difficult to beat without using abilities well. Before the player has any, it stays as hard as it was | Jim, 29 December 2026, after playing: "Hard difficulty feels too easy" |
| The results show each car's number of crashes, beneath the total times | Jim's request, 29 December 2026 |
| "Change Car" is one of the choices after a race, in multiplayer too, including cars just unlocked. Between PCs, one press of space still means ready, and after that you can't change car until the next race is over. Going back out of the list keeps the old car | Jim's request, 29 December 2026: he had won 007 and wanted it for the next level |
| The Firebird's flame is blue and shoots straight out of the back. **Replaces** the orange one. On Low it's shorter and lighter | Jim, 29 December 2026: from behind it often looks like a flame standing still and pointing up |
| The Great Scoot's flame trails are blue at the base with ordinary yellow flame at the tips, as close as possible to Jim's reference picture. **Replaces** all blue. Its cables glow, growing stronger with speed like the rest of its effect, and flicker like a fluorescent light near full strength | Jim's request, 29 December 2026, with two pictures. Approved from stills: "looks right" |
| The sixth round is the Hard bot, both last levels, Baggage Claim and the Park, and a batch of small fixes. It starts after the usage resets on 31 December 2026 | Jim, 29 December 2026. Claude had suggested one level at a time |
| The Rocket Boost's flame shoots straight out of the back, seen from behind too. The Not Rod's and Batmobile's backfires do as well: one short burst of small puffs, at 60% of their old size, gone about 0.6 seconds after letting go. **Replaces** the crackling for as long as the car coasts | Jim, 29 December 2026: "The flame is too large and lasts too long." He chose the size and the direction from stills |
| Medium looks and runs fine | Jim, 29 December 2026, after playing every level with it on his PC, and the new ones on Dad's |
| Holding space in the Collection shows the selected car's effect, with its sounds | Jim's request, 29 December 2026, because effects are hard to see in a race. The sounds were suggested by Claude |
| There, the Not Rod and Batmobile spit their flames on letting go, as in a race. The Snub Nose keeps its nose up for as long as space is held. Cars without an effect still rev. The prompt says "Hold Space to Rev" | Chosen by Claude. Jim, after trying it, 1 January 2027: "Collection looks great. The sounds are fine" |
| The Great Scoot's crackle is half as loud as it was, in races too: 0.3 instead of 0.95, which is about half to the ear. Only the crackle | Jim, 1 January 2027: "too loud" |
| Baggage Claim and the Park stay as they are, with the buzzer and the swing | Jim, after playing both, 1 January 2027: "They're great. No complaints." |
| The scan of a real man in Baggage Claim may be made public with the repository | Jim, 1 January 2027: "It's fine" |
| Sticky Tyres don't save a car that has already left the track | Jim, 1 January 2027: "Leave it", as Claude suggested |
| **Low keeps its edge smoothing (MSAA).** To reach 60 FPS on the laptop, give up reflections and lighting first | Jim, 29 December 2026, after watching the laptop run without it: "I don't like the jagged edges" |
| On Low, 58% resolution without the room's shine and fine surface detail, rather than 50% with them | Jim, 29 December 2026, from the laptop's own pictures. What stood out most to him was the patchy shadows on the sides of the track |
| **Low runs at up to 60 FPS everywhere, the menu and replay too. Replaces** the cap of 30, though it dips to about 50 there. Low may look worse for it | Jim, 29 December 2026: the 30 FPS cap is what he notices most, and Low looks "much better than I would expect". He chose 60 everywhere on 1 January 2027, after trying it on the laptop |
| The pause menu gets "Settings", with only Full Screen, Sound, Music and Back, and "Next Song". While paused, the top right corner shows "Now Playing: Fuel - Metallica": without the artist if that's unknown, and the file's name if the title is too. When one player pauses a race between PCs, it shows on the other screens too | Jim's request, 29 December 2026 |
| Beating the bot on every level gives a trophy: Bronze on Easy, Silver on Normal, Gold on Hard. A win on Hard gives the other two cups as well. A small cup beside each level in "Choose a Map" shows the best one won there. A trophy takes that cup or better on every level then in the game, and is never taken away when levels are added. Not built yet: see the backlog | Jim, 29 December 2026. The trophies are his idea, and the rest was suggested by Claude, agreed by Jim |
| ~~In the Collection, a turntable of bronze, silver or gold, for the best trophy~~ **Replaced:** see the wooden lazy Susan at the end of this table. The turntable turns the car, the camera stands still, and the trophies are in the background | Jim, 29 December 2026 |
| When the trophies arrive, everyone starts afresh: no earlier win counts, and cars, abilities and levels are locked again | Jim, 29 December 2026: he wants to try the game as a new player would, and Dad would probably like a clear way up that starts out easy |
| Typing "garage" on the main menu adds a hidden "Developer" menu to Settings on that PC, with "Reset Progress" and "Unlock Everything", which gives no trophies. No separate build, and no launch option to remember | Jim asked for developer options, 29 December 2026, and thought of cheats. How it works was suggested by Claude, agreed by Jim |
| "Difficulty" is the first choice after "Single Player" and "Race the Bot". **Replaces** Bot Difficulty in Settings | Jim's request, 29 December 2026 |
| The game won't stop at eight levels. The Recording Studio and then the Theme Park open after the Park (**since 1 January 2027** the Server Room comes between, see below), with the Tour Bus and the Clown Car, and Jim will probably add others over time. Trophies must allow for that, and still be possible to win at any time | Jim, 29 December 2026 |
| The Sticky Tyres fix, the pause menu, Now Playing and the reward screen's shadow go into the sixth round, and the trophies into a seventh | Jim left it to Claude. The sixth is large already |
| Abilities can't be used once the car has left the track | Jim, 29 December 2026. It was built that way already |
| **Every level has something of its own that gets in the players' way and suits its theme.** Built on all eight | Jim's core principle, 1 January 2027, after the Attic's spider and the Back Yard's dog. **Replaces** that the Garage needs nothing like an animal |
| On the Roof, the football lands during the race, rolls across the track and gets stuck by the gutter, instead of lying there from the start. In Baggage Claim, a person pulls a bag off the belt | Jim's request, 1 January 2027 |
| In the Park a swing sweeps across the track, in the Garage a spanner falls and bounces across it, and in the Laundry the washer spills slippery suds | Suggested by Claude, chosen by Jim, 1 January 2027 |
| The Theme Park has a ramp, a gap, a loop, a ramp and a gap. **A car too slow for a gap falls through and explodes,** the only exception to "stalling never causes a crash". It comes back before the ramp. The broken ends look like torn steel, but orange | Jim, 1 January 2027. The exception was suggested by Claude, agreed by Jim |
| After a race, "Watch Replay" in the row of choices hides everything but a hint, and space or Escape brings it back | Jim wanted a way to hide it, 1 January 2027. A choice instead of a new key was suggested by Claude, agreed by Jim |
| 1 lap is only for developers. Everyone else has 3, 5 or 10, and 3 is the default | Jim's request, 1 January 2027 |
| Single Player becomes Race, Time Trial and Free Ride. Race is "Race the Bot" renamed. Free Ride **replaces** "Race Solo", and is endless, without laps to choose or results. Its pause menu says "Restart Ride" and "Quit Ride" | Jim's request, 1 January 2027. What Free Ride is was suggested by Claude, agreed by Jim |
| Time Trial is always 3 laps without abilities, and the total counts. It gives bronze, silver and gold **medals**, which are apart from the cups and trophies for beating the bot. The best time is kept | Jim's idea, 1 January 2027. The laps, abilities and medals were suggested by Claude, agreed by Jim |
| Time Trial is always on the two-lane track, and the ghost of the player's best run is always in the second lane. It's see-through and without effects. **Replaces** a ghost that can be switched off, and one lane without it | Jim, 1 January 2027: two lanes feel more like racing someone than a ghost in his own lane. One kind of track keeps every time comparable |
| The animals, the swing and the bag behave in Time Trial as they do in a race, by chance | Jim, 1 January 2027. Claude had suggested leaving them out, so that every run is alike |
| The ghost is a paler, bluer copy of the car, halfway between a bright first version and a dark one. It tumbles and vanishes when that run crashed, and fades within a second after its finish. ~~It has no dot on the track map~~ **Replaced:** it has a half see-through dot there in its car's colour, until it fades after its finish | Jim chose the look from stills, 1 January 2027: the first was "too bright and transparent", the dark one "too much". The dot is Jim's, 2 January 2027: semi-opaque, to tell it from a rival's. The rest is Claude's choice |
| The medals have a stopwatch in the centre, in the medal's own metal. Bronze is plain and round, silver has a starburst edge with beads, gold has laurels. **No ribbon.** Silver and gold glow like their trophies, but only where they're shown large, not in the list of maps. An empty ring means none. Where they're large, a gleam sweeps across all three after 2 seconds and then every 5.5 | Jim, 1 January 2027, in several steps: blue and white ribbons, and the track's orange and blue, were both tried and dropped. "Looks good" |
| The times for the medals come from simulated drivers, and need a clean run each: a nearly perfect one for gold, a good one for silver, a slow one for bronze. At Jim's pace, one crash still gives bronze, and two give nothing. Baggage Claim allows 1.5 seconds more, for the bag. They count in hundredths, as shown | Jim, 2 January 2027: the first ones were "too easy". He won bronze in the Living Room after several crashes, and gold, 35.08 seconds, with one. "Gold should require a nearly perfect run": 90% of the grip. He first chose 80% over 95 and 90%, and went back to 90% the same day, after a clean 47.40 in the Garage beat its gold of 50.2 by too much for a run that was "pretty good" but not "near-perfect". The new ones are Claude's choice, and only the Living Room is measured against his own pace |
| **Rules of thumb for the medals.** Bronze: careful driving with at most one crash, or more careful driving with none. Silver: relatively careful driving, no crashes. Gold: no crashes, and making use of the grip | Jim, 2 January 2027, after winning all three in the Living Room with gold at 90% of the grip (31.91): "it felt excellent". They say how it should feel, not how it works: **crashes never rule out a medal. "The time is all that matters"** |
| "Reset Progress" also takes medals and best runs. "Unlock Everything" gives no medals | Suggested by Claude |
| Achievements: three for each level (Normal or harder, Hard, and a silly one with no difficulty), general ones and hidden ones. Laps never matter for them. Not built yet: see the backlog | Jim's idea, 1 January 2027, after *StarCraft II* |
| Beating every level without abilities is an achievement on Easy, on Normal and on Hard. The one on Hard is the hardest in the game, and goes if it proves impossible. The Hard bot stays as agreed | Jim, 1 January 2027 |
| The level on Uluru is the real Uluru. Claude had suggested a made-up rock | Jim, 1 January 2027: it's sacred to him too as an Australian, and he wants to celebrate it in his game |
| The order of the rounds: Race, Time Trial and Free Ride are the eighth, the Theme Park the ninth, the Server Room with KITT the tenth, and the Recording Studio with the Tour Bus the eleventh | Jim's choice, 1 January 2027 |
| From the ninth round on, work is ordered by what can be built together, not by the order above: see "What comes next" in the backlog. Levels still open in Jim's order | Suggested by Claude, agreed by Jim, 2 January 2027, to get the most out of his usage |
| The computer room level is called Server Room, and unlocks KITT | Suggested by Claude, agreed by Jim, 1 January 2027 |
| In single player the Server Room opens after the Park, then the Recording Studio, then the Theme Park | Jim, 1 January 2027 |
| The Park unlocks an Ice Cream Van. Near top speed it plays "Greensleeves" and the cone on its roof spins, with toppings on the ice cream so that the spinning shows. The loudspeaker above the windscreen rotates as well. Not built yet | Suggested by Claude, chosen by Jim, 1 January 2027. The toppings and the rotating loudspeaker are his ideas, and the look follows his picture |
| The look test, its stills and nine unused pieces of art are deleted | Jim, 29 December 2026: remove files we won't need any more |
| The layouts of Baggage Claim and the Park, from sketches | Jim, 1 January 2027: "they're great". The plans are in [baggage_claim.md](baggage_claim.md) and [park.md](park.md) |
| The person in Baggage Claim is seen whole, in a cap and mostly turned away | Suggested by Claude, agreed by Jim, 1 January 2027 |
| The spider keeps the sound it has | Jim, 1 January 2027, after hearing three skitterings: "I don't really like any of them." **Replaces** his wish for more of a skittering |
| The Hard bot stays as hard as it is | Jim, 1 January 2027: "Felt perfect" |
| Free, royalty-free assets under 1 GB may be downloaded without asking | Jim, 1 January 2027: what was downloaded so far was "all perfectly acceptable" |
| The Kind Man Van's left rear door flies open at speed 19.5, flaps between about 58 and 82 degrees, and bangs shut as it slows. No sound. Any wider and it would cut into the barrier in a hard right bend | Suggested by Claude. Jim approved it from stills, 1 January 2027: "Looks good" |
| The Ice Cream Van: a pale cone with a pink lattice, as in Jim's picture, and "Greensleeves" from a speed of about 19, which carries on from the same note after a dip. Its dot on the map is peach | Suggested by Claude. Jim approved it from stills, 1 January 2027: "Van looks good" |
| The platform in the Collection always looks like a wooden lazy Susan, whatever has been won. It's at most twice as wide as the first one (built: 1.4 times). Effects turn with it and are clipped at its edge | Jim, 1 January 2027: "no more metal colors for it". "clip the effects to the platform rather than grow the platform to the effect's size" |
| Silver is larger and fancier than bronze, with a subtle glow. Gold is larger again and "absolutely glorious - all the bells and whistles", with a warm glow. Once gold is won, silver doesn't glow. Silver's glow has rays like gold's, but is fainter. The rays turn clockwise, once in 36 seconds, and so do the medals' | Jim, 1 January 2027. The first glows were "too intense", so both are at less than half |
| Bronze glows too, more softly than silver: the cup on the results, the trophy and the large medal. Its glow is paler than its metal. Only the best trophy won glows, as before | Jim, 2 January 2027: on the results, the bronze cup "doesn't stand out enough from the background". The medal and the strength are Claude's choice: "Bronze glow looks good" |
| In the Collection, bronze stands on the left, gold in the middle and silver on the right | Jim, 1 January 2027: silver stood partly behind the dark fade of the menu |
| On the lid: a sports car like a Lamborghini Gallardo on silver, a Formula One car on gold, and the old racing car on bronze | Jim, 1 January 2027 |
| A trophy not won yet is an empty black plinth of its own size. One just won turns on the platform, several at once one by one. In the list of maps, a locked one shows only its lock | Chosen by Claude |
| A light bake may start without asking if the PC isn't busy, with a notification when it starts and ends | Jim, 1 January 2027, so that work goes on while he's away. What counts as busy, in `tools/bake.sh`, is Claude's choice |
| The person in Baggage Claim is a real scan, in a cap | Jim's choice from four, 1 January 2027: "The scan in a cap" |
| The Park's swing creaks differently each way | Jim, 1 January 2027, after playing it: with one creak it was "like it's always creaking in the same direction". Both then a third shorter, 0.63 seconds: "too long in both directions" |
| Never two light bakes at the same time | Jim, 1 January 2027, after the graphics card crashed in one of the Park's bakes |
| The bake rules stay as they are after the second crash, but Jim is reminded to turn on "Fan Brrr" in CoreCtrl before bakes | Jim, 1 January 2027 |
| A locked map says "Win the Attic race to unlock." (or whichever it is) in orange to the right of its name, only while it's lit up. **Replaces** the line under the list, "Beat the bot on a map to open the next one" | Jim, 2 January 2027. Orange was his choice over white |
| On the reward screen for a car, the car stands alone: no trophies, no empty plinths and no glow. The same goes for the list of cars before a race, which is called "Choose a Vehicle". Only the screen for a trophy and the Collection keep them | Jim, 2 January 2027: "The vehicle/unlocks should be the sole focus on that screen". The list of cars and its title came later the same day: this page had wrongly said it keeps them |
| Off the track and past the finish line, the engine winds down to idle, most of the way in about half a second, even with space held. A car that rolls back idles too, at any time in a race | Jim, 2 January 2027: it kept revving. How fast, and rolling back during the race, is Claude's choice |
| In Baggage Claim, a car that hits the bag at half of top speed or more explodes at once, even with Sticky Tyres. A slower one just stops at it until the bag is past. ~~The cat, the ball and the swing still throw a car off~~ **Replaced:** see the next row | Jim, 2 January 2027: "Vehicles should explode if they collide with the bag", and not "if they're moving slow (less than half speed)". That Sticky Tyres don't help, and that a slow car stops, is Claude's reading |
| **Every obstacle a car can run into on the track works like the bag:** at half of top speed or more the car explodes on the spot, even with Sticky Tyres, and a slower one just stops. The cat, dog's ball, swing, spanner, football, spider, magpie, crash cymbal, drop tower and all the rest. The web, suds, oil and the Roof's ridges don't change. **Replaces** that the others throw a car off | Jim, 2 January 2027, after playing: "Let's make this a blanket rule for every obstacle that a player's vehicle can collide with on the track" |
| Everything heard from another car, its explosion too, is a third quieter than from your own, before distance makes it quieter still | Jim, 2 January 2027: the player's own sounds should always be louder |
| A win that earns a better cup on that level than before shows it large beside the results: "You won the Silver Cup!", "You beat the bot on Normal". No cup shows if it adds nothing new. A trophy's own screen says why too: "You beat the bot on every level, on Normal or harder" | Jim, 2 January 2027: it should show that they earned it, and why. The layout is Claude's, as after a Time Trial: "Looks good" |
| "Race Again" against the bot asks for the difficulty first, with the last one lit up. Escape goes back to the results. The level, laps and car stay | Jim, 2 January 2027 |
| The bag in Baggage Claim comes in half of the laps, 1.5 times in a race of 3 on average, and at least once. Every second time the person puts it back on the belt | Jim, 2 January 2027: once "is pretty infrequent". He said both "twice in 5" and "1.5 times" in 3 laps, and Claude took the second. That it goes back is Claude's idea. Jim, after seeing it move: "good" |
| After a Time Trial, the bronze, silver and gold times all stand under the medal, whatever was won. Those this run was too slow for are faint. **Replaces** the one line about the next medal | Jim, 2 January 2027. That some are faint is Claude's choice |
| A Time Trial shows the time so far at the bottom right, where a race has its abilities. It stops at the total | Jim, 2 January 2027 |
| On the Roof, a car is shown in the front gutter, past the end of the track, with the slates and the neighbours' house behind it. **Replaces** the top of the chimney, and the drive before that | Jim, 2 January 2027, from stills of both: "Use the gutter". The chimney was "acceptable" |
| While Jim is away, work goes on without a limit on handovers until he says he's back. Then he gets a breakdown: what was done, what needs him, what's next. Before he leaves he's warned if bakes are likely | Jim, 1 January 2027. Any wording counts, for leaving, coming back and pausing. See [away.md](away.md) |
| The look of the Clown Car and the Tour Bus | Jim, from stills, 2 January 2027 |
| The load on the Tour Bus's roof is a jumble, and similar things needn't be together | Jim, 2 January 2027: the first was too well organised and symmetrical |
| The Clown Car's effect sounds like the recording of a party horn that he picked, not the three party blowers that were made | Jim, 2 January 2027, after hearing them |
| The party horn plays once as the Clown Car's effect starts, and never loops. It fades in and out with the effect, like the Ice Cream Van's chimes. The confetti puffs as before | Jim, 2 January 2027, after playing |
| The Ice Cream Van's chimes, the Tour Bus's neon buzz and the party horn are half as loud | Jim, 2 January 2027: "too loud" |
| The effects of the Clown Car, Tour Bus and KITT, from stills, and the Tour Bus's neon buzz | Jim, 2 January 2027: "The new cars look good from the pictures", "The neon sound is fine" |
| KITT beeps like a heartless robot reading out data: flat tones without pauses, warbles or slides, at the speed called "Slower" | Jim, 2 January 2027, by ear, after several versions. Warbles and slides were "too cute" |
| The suds look too much like snow. How they drive is fine | Jim, 2 January 2027, later than "All tested and good" below |
| In the Server Room the track runs through the patch cabinets, with cables all round. Neither may get in the way of the track and cars during the race. In the replay that's fine | Jim, 2 January 2027 |
| In the Server Room the person who types ideally sits in front of the monitor with the code on its screen. Claude had suggested a small desk of their own, as they might hide the track | Jim, 2 January 2027 |
| On Uluru the track may touch the rock. Claude had suggested supports in front of it, as the Anangu ask people not to climb the real one | Jim, 2 January 2027: "It's fine for the track to touch the rock in our game" |
| The Recording Studio's look, from stills. On Low, the barrier that can't be seen under the drums waits for the light bake | Jim, 2 January 2027: "The sheet looks good" |
| The crash cymbal rocks smoothly to and fro the whole time, and more slowly. **Replaces** resting on the rails for a moment at each end | Jim, 2 January 2027, after playing: "It should be a smooth back and forth the whole time and the tilt should be a bit slower" |
| The crash cymbal is counted in by four kicks of the bass drum in two beats, and then crashes. **Replaces** four clicks of the sticks in four beats. The crash itself is unchanged | Jim, 2 January 2027, by ear |
| The crash cymbal comes in half of the laps, and the front of the Recording Studio has a door, a sofa and flight cases | Jim, 2 January 2027: "keep it", "yes" |
| The Server Room's door is one rack further along than in the sketch, as a car couldn't stop before it | Jim, 2 January 2027: "I agree" |
| Uluru unlocks the Ute, a dusty white pickup with an aerial on a spring. It may come later. **Replaces** Claude's idea of a car with a magpie | Jim, 2 January 2027. His description is under "New cars" in the backlog |
| Uluru's magpie stays as it is, and the landing's slam is right | Jim, 2 January 2027: "keep it", "yes" |
| Jim gives a clip to start from for every new sound effect. Claude cuts and fits it, and doesn't make new ones from scratch | Jim, 2 January 2027: "You're no good with the sound effects" |
| The slam after a jump uses Jim's own clip, which he made with AI and owns. The rest of the landing stays as it was in the Jump Test | Jim, 2 January 2027: "Jump Test looks great but needs the slam sound replaced" |
| The suds' new look, like wet foam. **Replaces** "too much like snow" above | Jim, 2 January 2027, from stills |
| The looks of the Server Room, Uluru and the Theme Park, from stills | Jim, 2 January 2027: "All of the stills look good" |
| The drop tower's ring hits the track 2 seconds into its drop sound, and hangs at the top until then | Jim, 2 January 2027, by ear, after trying 1.85 and 1.75 |
| The crackle of the sparks at the Theme Park's gaps goes on all through the race, as quietly as it was first made, but heard from twice as far away (3 January). Loud enough to beat the engine was "much too loud" | Jim, 2 January 2027. He hadn't heard it at first because it stopped after 3 seconds, not because it was quiet |
| Cars that explode on Uluru leave a scorch mark on the rock. Claude had left it out | Jim, 2 January 2027: "They should leave a scorch mark" |
| The layouts of the Server Room, the Recording Studio, the Theme Park and Uluru, from sketches | Jim, 2 January 2027. Of the last two: "Both are right" |
| Uluru's magpie swoops right at the bend round the oak, a bit further along than in the sketch, as no car can stop before that spot | Jim, 2 January 2027 |
| The suds, spanner, football and their sounds are right as they are | Jim, 2 January 2027, after playing them: "All tested and good" |
| The flat blue plate on the floor under the living room's loop stays as it is | Jim, 2 January 2027: "Leave it" |
| The medal times in the Garage and on the Roof get no extra time for the spanner and football, at least for now | Jim, 2 January 2027 |
| KITT's look, modelled in the ninth round | Jim, 2 January 2027: "Kitt looks good" |
| An achievement's text says what to do, never how: no hints such as "It takes Sticky Tyres." | Jim, 2 January 2027 |
| No achievement may make the player stop playing, such as waiting ten seconds for a view | Jim, 2 January 2027: "That's no fun" |
| Achievements without a difficulty count everywhere, also in Time Trial, Free Ride and races between PCs. Hard wins from before the player had any abilities count for the one about winning every level on Hard without them | Suggested by Claude, agreed by Jim, 2 January 2027 |
| A hidden achievement shows only a question mark until it's earned. "Reset Progress" clears achievements, and "Unlock Everything" gives none | Suggested by Claude, agreed by Jim, 2 January 2027 |

### Godot or Unreal

Jim asked whether Unreal would look more realistic. We stayed with Godot because:

- Unreal's Lumen lighting needs at least a GTX 1070. Both cards are below that, so Unreal would fall back to baked lighting, which Godot also does.
- Epic recommends 8 GB of video memory for development. Jim has 4 GB.

Two other reasons were given at the time and no longer apply, because Dad's PC turned out to run Linux: building Windows games from Linux, and outdated Windows drivers. The decision stands on the reasons above and the look test.

Sources: [Unreal hardware requirements](https://dev.epicgames.com/documentation/unreal-engine/hardware-and-software-specifications-for-unreal-engine), [Lumen](https://dev.epicgames.com/documentation/unreal-engine/lumen-technical-details-in-unreal-engine), [Unreal on Linux](https://dev.epicgames.com/documentation/unreal-engine/linux-development-requirements-for-unreal-engine), [Godot requirements](https://docs.godotengine.org/en/stable/about/system_requirements.html).

## Told to Jim as assumptions, and not challenged

- Releasing space makes the car coast.
- The track has loops, banked turns and jumps. (The Theme Park has the first.)
- ~~In a single-lane ram, the car **in front** is knocked off and the car behind takes the lead.~~ Dropped with ramming.
- ~~Cars and track are original designs with no Hot Wheels branding.~~ Replaced by Jim on 28 December 2026: originality isn't a concern, because the game won't be sold or shared widely. His new cars should look the way he described them.

## Technical choices made during the look test

Made by Claude. Change them if there's a good reason.

| Choice | Why |
|---|---|
| The track is a figure-eight that crosses over itself | Left and right turns cancel out, so both lanes are the same length and dual lane is fair |
| One centre line drives both the visible track and, later, the physics | They can't drift apart |
| 1 unit = 10 cm | Shadows, camera and physics settings misbehave at true toy size |
| The room is assembled by a script | Easy to rebuild, review and copy for the next environment |
| Baked bounce light with one real-time sun | Realistic, and cheap on old cards |
| Low sun, 25° up and 4° off square to the windows | Sunlight reaches the track and table through the windows |
| 60 FPS cap | Gives the card a rest every frame |
| Vulkan on both systems, which is Godot's default | It works on the RX 580, and Dad's PC reports Vulkan 1.4 |

## Choices made while building the first drivable car

Made by Claude on 28 December 2026. Jim has since driven it, including the stalls and the crash camera: "Feels great". The numbers are at the top of `scripts/race_car.gd`.

| Choice | Why |
|---|---|
| On the track, a car is only a distance and a speed. Off it, the physics engine tumbles it | Predictable driving, realistic crashes, and little to send over the network |
| Too fast in a bend tips the car over gradually. It isn't thrown off at once | Dad sees it slide and lean, and can still save it by letting go. A robot driver reacting 0.2 seconds late gets round with few or no crashes |
| Coasting slows the car firmly, like a slot car | Letting go is the only brake |
| Gravity is a little under half of real | At true toy scale a crash is over before anyone can enjoy it |
| Holding space all the way round always crashes, first on the climb after the loop | Otherwise there's no skill in it |
| ~~Letting go in the loop drops the car~~ | Replaced: Jim doesn't want stalls to crash |
| A car too slow for the loop rolls back down, far enough for another run-up. If space is still held it rocks at the foot, and the screen says "Let go to roll back" | Follows Jim's rule, and nobody gets stuck |
| The wheels only push as hard as the car presses on the track | Without this the motor dragged a slow car up past vertical, where it fell |
| One exception: a car that runs out of speed nearly upside down, at the very top of the loop, still drops | It would look glued to the ceiling. Only a narrow band of speeds gets there |
| In a crash the camera glides, but cuts to a clear angle if something hides the car | In 128 test crashes the car was never hidden for more than about 0.15 seconds. Before, it could be 4.5 |
| Small humps never throw a car off | Nobody could see that coming |
| A crashed car bounces off furniture and explodes on the floor or rug. If it hasn't reached the floor after 2.5 seconds, it explodes where it is | Keeps Jim's rule, and nobody waits for a car stuck on the table |
| It returns where it left the track. Near a loop, it returns far enough back to get round | A standing start inside or just before the loop could never clear it |
| The wait counts from the explosion | So there is time to enjoy it |
| Scorch marks and car pieces stay for 15 seconds | The room looks wrecked for a while, but they never pile up |

## Choices made while building the race

Made by Claude on 28 December 2026, after Jim said to continue as seen fit. Jim has since raced it a few times.

| Choice | Why |
|---|---|
| A robot drives the second car for now | There's something to race before networking exists. It never crashes and takes about 38 seconds for 3 laps, so a clean drive beats it and a crash or two usually doesn't. The `0.5` in `game.gd` sets how hard it pushes |
| Space starts the race, and starts a rematch from 1.5 seconds after the finish | It's the only control, and someone still tapping space shouldn't skip the result |
| 3-2-1 countdown. Holding space early does nothing until GO | Simple for Dad, and no penalty for a false start |
| The first car whose nose reaches the line wins and coasts to a stop. The replay starts once the other car is home too. ~~The race ends at the first car~~ | Replaced: Jim wants both cars to finish |
| The replay starts 1.5 seconds after the finish and shows the whole race at normal speed, crashes included | You see the car cross the line first |
| The replay camera is higher than the look test's full-room view, in the same corner | The old angle showed only 79% of the track. This one shows 98%, with none of it under the writing |
| "The track" in the corner is a map with a dot for each car. It fills in orange as you go round | Claude's reading of Jim's request |
| Cars in separate lanes pass through each other if one is flying | Keeps dual-lane fair: another player's crash can't knock you off |

## Choices made while building the menu and two PCs

Made by Claude on 28 December 2026. Jim has since raced on both PCs at once, walking between them: "It seemed to work very well". He hasn't commented on the menu, the logo or the other choices here.

| Choice | Why |
|---|---|
| Each PC runs its own player's car. ~~The host decides everything~~ (an earlier proposal) | Space feels instant on both PCs, and a slow network can't cost anyone time. Nobody needs protecting from cheating here |
| The host is always in the left lane, the joiner in the right | Both screens show the same race. The lanes are the same length |
| Both players may pick the same car | Your own dot on the map is the bigger one |
| Lap choices are 1, 3, 5 and 10 (**since 1 January 2027** 1 only for developers, see the end of Jim's table) | A few big choices are simpler than a number to set |
| The map step shows even though there's only one map | Jim asked for the step, and more maps are planned |
| Escape pauses a race, for both players if there are two, with the same count-in afterwards | A race needs some way out, and this reuses the pause Jim asked for |
| "Quit race" on the reconnecting screen needs a mouse click or Escape, not space | Players tap space all the time, and one tap would have ended the race |
| A race isn't paused if the player who left had already finished | Their time is known, so there's nothing to wait for |
| A player who quits and returns restarts where they were, from a standstill, even if they pick the other button | Otherwise "reconnecting" would only ever work after a network fault |
| The logo is lettering on flames with a toy wheel for the "o" | Jim asked for something fancy |

## Choices made while building the app

Made by Claude on 28 December 2026.

| Choice | Why |
|---|---|
| The game is one file, with everything inside it | Nothing to lose when copying it to another PC |
| The build always imports and rebuilds the room first | An old room can't slip into an app. It adds a few seconds |
| Everything in the project goes in except `addons/`, `tools/` and the look test | Files loaded by path can't go missing, and new sounds or tracks are picked up by themselves. Unused art goes in too until it's deleted: see "Tidy up" in the backlog |
| The bake add-on stays switched on in the project | The app has no editor, so it ignores that setting |
| `install.sh` won't replace a menu entry that starts something else | Jim's PC and Dad's already have one for the project version |
| Godot's own licences ship as a text file beside the game | They require it |

## Choices made while adding sound

Made by Claude on 28 December 2026. Jim has since heard them: "The music and race sounds are good".

| Choice | Why |
|---|---|
| Songs are played from a folder on each PC, never from the project | The repository is public, and Jim's songs are copyrighted. Jim asked whether a private repository would change this. It would limit who sees them, but copies would still go to GitHub and stay in its history |
| No music comes with the game | Jim wants his own |
| A song carries on from the menu into the race, only quieter. **Except in the first race:** see Jim's decisions | The same songs play in both, so there's no reason to cut one off |
| The squeal starts at 60% of the grip a car has, and is at its loudest as it starts to tip | It warns Dad while letting go still saves the car |
| The engine has four gears | Revs that climb and drop make the speed easy to hear |
| Three stretches of the Supra pulling from low to high revs, each held at a steady pitch and faded into the next. A Maserati V8 for the idle | Keeps the real engine's changing character, and still follows the car's speed. The Supra recording has no clean idle |
| Whether a car is pulling or coasting is worked out from how its speed changes | The other PC's car sounds right without sending anything new, so old and new versions can still race |
| The second lane's car is pitched slightly lower | Two identical engines side by side sound like one |
| Beeps for 3-2-1 and GO | Jim asked whether they were planned. Offered, and he didn't object. After playing: "The music and race sounds are good" |
| Menu sounds are short, dry clicks with no note, like a switch | The first ones were electronic blips. Jim: "too silly" |
| Volume goes down in steps of 25%, from full to off, then back to full | One big button, like full screen |

## Choices made while building the one, three and four-lane tracks

Made by Claude on 28 December 2026. Jim has approved all three shapes from renders. He also chose to bake on the graphics card rather than the processor, and to have the dual track's pillars lowered where they poked through the plastic.

| Choice | Why |
|---|---|
| The single lane follows the dual track's path | It already fits the room, and solo lap times compare with races |
| Three and four lanes have their own path, nearly the same figure-eight | A track twice as wide needs a loop that drifts further sideways, straights clear of the rug's edge, and a crossing nearer the edge of the coffee table to miss the tea set and chess. The dual track stays as approved |
| ~~Three players use the four-lane track, with one lane empty~~ **Replaced:** three players get a real three-lane track | Jim's choice, 28 December 2026. It follows the four-lane path, which already has the clearances |
| The lean into bends eases in over twice the distance on three and four lanes | Otherwise the outer lanes meet a ramp |
| Pairs of pillars under three and four lanes, and slimmer ones under one | One in the middle would hold up too little of the width, and a wide one would stick out from under a single lane |
| All the tracks live in one room file, each with its own light file | Swapping takes an eighth of a second. Separate room files would repeat all the furniture |
| Every mesh in the room has a steady name | The bake finds meshes by name. Automatic names shifted whenever anything was added, which would have broken the light |

## Choices made while building races for three and four

Made by Claude on 28 December 2026. Jim hasn't tried any of it yet.

| Choice | Why |
|---|---|
| The race starts when everyone who has joined has pressed space. The host waits to press until everyone is there | Keeps Jim's rule for two players, and the host needs no extra button or step |
| If someone joins or leaves, the host has to press space again | The host always knows who will be in the race |
| The waiting screen lists who has joined and what they're doing, and each new player's car rolls up in its own lane | Everyone can see who they're waiting for. The track is swapped as players join |
| Lanes go by order of arrival, with the host on the left | Nothing to choose |
| Players are called "Player 1" to "Player 4" by lane. With two, the other one is still "Opponent" | Nothing to type. Several players may pick the same car, so its colour isn't enough |
| With three or four, each car has its player's name over it, and the others' dots on the map have numbers. In the replay your own car says "You" | So it's clear which car is yours, whatever cars are picked |
| Results list the players from first to last, and the heading gives your own place | "Player 3 wins" would leave the others to work out how they did |
| With four players, the results cover the left part of the track in the replay | Four columns of times need the room. Two columns still leave the whole track clear |
| Someone who arrives during a race waits for the next one | Joining halfway would be unfair or need a special start |
| Reports go straight from each PC to every other, not through the host | One player's bad connection or quitting doesn't affect the rest, and it's no slower than with two |
| If the host leaves between races, one of the others has to host a new one | Rare, and handing over the job could leave two hosts after a short Wi-Fi drop |
| A dead heat goes to the car further left | Somebody has to be first, and every PC must agree |

## Choices made while building Jim's cars

Made by Claude on 28 December 2026. Jim has approved the Not Rod: "The Not Rod looks good. You can design the rest." He then approved the other three from renders: "All look right".

| Choice | Why |
|---|---|
| Each car's paint, rust and dirt are worked out by its script and baked into one set of textures | One material a car keeps it cheap to draw, and every detail can be changed by editing a number |
| Windows are dark, glossy plastic, not see-through | As on most die-cast toys, and it saves modelling an inside nobody can see at speed |
| Every separate part is also a piece of the explosion | The Not Rod throws its own pipes, wheels and engine about |
| Wheels turn at most 31° a tick | At top speed they'd really turn several times faster, and spokes would seem to stand still or run backwards |
| Effects start at a speed of 18 and are full at 21, out of 24 | A good driver is above 20 for about a fifth of a lap, so they stay a reward |
| Effects are worked out from the car's speed and place alone | The other PC's car and the replay show them without sending or storing anything new |
| The Not Rod's dot on the map is the yellow of its flames | Black disappeared against the results screen |
| The Great Scoot has the time machine's vents, cables, Mr Fusion and OUTATIME plate | Without them it's just a Delorean |
| "Free Candy" is in black paint | The bloody handprint should be the only red thing on the van apart from its tail lamps |
| The Match Box's tray is pulled out a little, with its end cut low | A closed box would hide the match heads |
| Two of the Match Box's buttons are blue and two are brown horn | They look like they came out of a tin of odd buttons |

## Choices made while building the cat

Made by Claude on 28 December 2026. Jim hasn't seen it in a race yet.

| Choice | Why |
|---|---|
| Its movement is worked out in code from the race clock, not from recorded animations | Every PC and the replay show the same cat from one number, and each paw lands exactly between the rails |
| It walks half an oval each time, so it always ends up sitting on the other side, facing the track | It never has to walk backwards or jump back to its place |
| It sets off when a car is about four seconds away | Its paws are then on the track as the car arrives. A car that never lifts is hit about a third of the time |
| Only paws are in the way. Cars fit under its belly | Threading between its legs is half the fun |
| ~~A car moving at walking pace stops at a paw instead of flying off~~ **Replaced:** under half of top speed it stops, and a faster one explodes (2 January 2027) | Nobody should explode at a crawl |
| It sits beside the long straight before the hairpin by the window | Cars see it from far off, and it has room on both sides on every track |
| Its fur is thin layers drawn over the skin | Real hair would be far too heavy for these cards |
| The first player still in the race sends the cat, and the others copy it | A race can carry on without the host |
| The model isn't in the repository | Its licence allows it in a game, but not passing the model on |

## Choices made while building the graphics levels

Made by Claude on 28 December 2026. Jim hasn't seen them in the game yet.

| Choice | Why |
|---|---|
| Low uses Godot's Compatibility renderer | About five times faster than High on the laptop, and still close to the approved look. The Mobile renderer was three to four times slower than Compatibility there |
| Low is capped at 30 FPS. **Replaced** on 1 January 2027 by 60, see Jim's table | The laptop manages little more than that in the menu and replay. An even 30 looks smoother than a rate that wobbles, and keeps it cooler. Jim had said a steady 30 is acceptable |
| Low draws the 3D at 67% resolution (**since 1 January 2027, 58%**), and the writing at full | The biggest saving there was. It was 75% until curing the white flashes on Intel graphics made the whole-room views slower |
| On Low, a hidden plain strip throws the track's shadow, not the rails (1 January 2027) | The rails are about as thin as a dot of the shadow map, so they threw saw teeth on themselves. The rails now throw no shadow |
| On Low, the track's orange is slightly redder (1 January 2027) | Without the sky's reflection, sunlit track turned yellow |
| On Low, bare metal in a room looks like plain paint. Cars keep their shine and the sky's reflection (1 January 2027) | Metal without reflections is black. The cars' reflection costs the laptop about half a millisecond a frame |
| Medium only drops the floor's reflections of the room and the blur behind the car | They cost the most and are missed the least. Everything stays at full sharpness |
| The first run picks the level from the graphics card's name | Dad never has to open Settings. Only three PCs matter, so a benchmark would be more than is needed |
| The button says "Low after a restart", with "Restart now" under it | The renderer can only be chosen as the game starts. It doesn't restart by itself, because Low comes between Medium and High on the button |
| The renderer is saved in the same file as the other settings | Godot can read it from there as it starts, so nothing can get out of step |

## Choices made while adding Back buttons, exhaust flames and the start-up on Low

Made by Claude on 28 December 2026. Jim hasn't seen them yet.

| Choice | Why |
|---|---|
| Back is added to every menu by itself, unless a choice there already does the same | Nobody can forget it in a new menu. "Carry on" and "Quit" already do what Escape does |
| Choosing a car for a race shows it on the rug too, not only the Collection | It's the same view, and the track hid the car just as much there |
| The Not Rod's flames come as a burst when the driver lets go, then odd crackles while it slows down | A steady flame would look like a jet |
| Whether it's slowing down is judged as for the engine's sound: from its speed, less what the hill explains | Climbing with space held isn't letting go, and it works for the other PC's car |
| A replay also remembers each car's speed | An outer lane is longer round a bend, so judging speed from the car's place alone could look like braking |
| Low draws one of everything behind a dark screen as it starts | One wait before the menu is better than freezes in the first race. It's longest the very first time |

## Choices made while adding abilities to the Collection

Made by Claude on 28 December 2026. Jim hasn't seen them yet.

| Choice | Why |
|---|---|
| The ability pictures are drawn like stickers, with a white edge | They stand out on any background, and match the logo's bold style |
| A locked ability doesn't show its name either | The shape and question mark are the tease |
| No cars are locked yet | The levels that unlock them don't exist |
| Jim's photos of cars stay out of git and out of the app | They belong to other people, and the repository is public |

## Choices made while making room for more levels

Made by Claude on 28 December 2026. Jim approved merging it.

| Choice | Why |
|---|---|
| Everyone races on the host's level, also someone who arrives late or comes back | The host already picks the map |
| The menu shows a level's room as soon as it's chosen, and keeps it until the game closes | You see what you picked |
| PCs with different lists of cars or levels can't race each other, and are told why | A car or level is sent as its place in the list. Before, a PC without the new car showed the wrong one |
| A dead heat now names the same winner on every PC. Before, a PC that heard its rival's equal time last kept the wrong one, and both could say "You win!" | Found by the network test, whose robots can tie exactly |
| The race corner's map shrinks for bigger tracks | It would have run into your place beside it |

## Choices made while building the Batmobile, 007, Snub Nose, Firebird and Chomper

Made by Claude on 28 December 2026. Jim approved all five from renders.

| Choice | Why |
|---|---|
| They come after the older cars in the order Jim gave: Batmobile, 007, Snub Nose, Firebird, Chomper | The network sends a car's place in the list |
| The Batmobile's black is painted as a dark metal | It reflects about three times as much as black paint, and reflections are what show its shape |
| The backs of the Batmobile, 007, Snub Nose and Chomper are partly invented | The photos don't show them |
| 007 hovers 1.8 mm up | Jim: it mustn't look like it's flying |
| ~~Snub Nose is a deeper orange than in the photo~~ **Replaced:** it's yellow, painted `#D68700`, which the sun brings up to about `#FFBF00` | Jim, 2 January 2027: its orange was "too similar to the track color". Painted `#FFBF00`, it was "excellent in the shade but too bright in the light". He chose this from three deeper ones |
| The Firebird keeps the real car's proportions, but with a thicker fin and slightly darker pearl | The fin shows from behind, and the shape doesn't wash out in the sun |
| Chomper is twice as tall as the other cars | Otherwise it would be tiny. It has at least 16 cm to spare on every track, even as it tips |
| Dots on the map: violet, lime, bronze, pink and teal | Black and white cars would disappear or look like others |
| The list of cars in the menu shrinks to fit the screen. **The list of maps scrolls instead** (Jim, 1 January 2027), by whole lines, once there are more than eight. **No scroll bar:** Jim hated the thin one he saw in stills | Eleven didn't fit |

## Choices made while building the car effects and the Garage

Made by Claude on 28 December 2026. Jim approved both from stills.

| Choice | Why |
|---|---|
| Snub Nose lifts its nose by 17° at most, and it's down again by a speed of 17 | Any more puts its floor in the track |
| 007's bubbles start at a speed of 3, are thickest from 18, and pop after about a second | Its propellers push it along whenever it moves |
| Chomper's jaws snap every 0.4 seconds, and its front suspension is shorter than before | The old one poked into the open mouth |
| The sun in the Garage is 13° up | Low enough to reach the bench at the back |
| The Garage's block walls are painted: only the shape of the blocks shows | The texture was too busy |
| Oil and glue leave marks on the track | From behind, most cars hide their own wheels |

## Choices made while building the abilities

Made by Claude on 28 December 2026. Jim has played with them.

| Choice | Why |
|---|---|
| A boosted car grips twice as well | Without it, holding space through a boost crashed from 45 of 46 places on the lap |
| A boost reaches a speed of 34, against 24 | A good driver gains about a second |
| On oil, letting go slows a car 35% as much as usual | A robot that doesn't notice the oil flies off about two times in three |
| ~~Oil is taken away by the first car to cross it in its lane~~ **Replaced:** it stays, see Jim's decisions | A rival who is ahead meets it on their next lap |
| No PC is in charge of oil. Each one decides whether its own car ran over it | Simpler than one PC deciding, as first proposed, and nobody waits for the network |

## Choices made while building unlocking

Made by Claude on 28 December 2026. Jim has won all four levels with it.

| Choice | Why |
|---|---|
| Races over 3 laps or more count, and the menu says so while there is something to win | Jim said a 3-lap race. A longer one is harder |
| Solo races on a locked level are locked too | Jim agreed to "locked in single player" |
| A locked car is a grey shape with a question mark and the map to win it on. It can't be chosen | As locked abilities already looked |
| Locked levels keep their name, with a padlock | You can see what's next |
| A prize shows for at least 1 second (1.5 until 2 January 2027) | Someone still tapping space shouldn't skip it |
| A win is saved as the player crosses the line | Quitting before the prize shows loses nothing |
| Where a level gives two cars, the robot drives either at random | You see both what you're racing for |

## Choices made while building the Back Yard and the Roof

Made by Claude on 28 December 2026. Jim approved the Back Yard from stills ("Looks great.") and has raced both with Dad.

| Choice | Why |
|---|---|
| The ball comes about 3 seconds after the dog barks, and the robot lets go for it from 30 units away | Time to react on a long, fast straight |
| Only the ball can ~~knock a car off~~ **Replaced:** wreck a car (2 January 2027), not the dog's paws | Its paws are wider than a lane, so they always clear the track |
| A car that lands in the pool explodes on the water, and its pieces float | It can't sink out of sight |
| Beyond the yard's fences are modelled hedges, trees and lawn | The sky's picture showed a giant garden |
| A clean landing on the Roof is tilted by at most 25°, turned by at most 20°, and within 1.2 cm of the middle of the car's own lane | Tried with hundreds of flights. Jim was told and didn't object |
| ~~Both of the Roof's ridges throw cars, the second above a speed of 20~~ **Replaced:** the second is now a launch ramp that throws cars above 14.5 | Jim couldn't get any air there |
| Sticky Tyres hold a car down over the ridge, a boost doesn't | Sticky means it can't come off. A boost there is a real risk |
| The Roof's sky, hills and neighbours are drawn, not the garden panorama | From up there, a thatched hut loomed over the house |

## Choices made after Jim's playtest

Made by Claude on 28 December 2026. Jim hasn't tried them yet.

| Choice | Why |
|---|---|
| Driving over oil again restarts its 4 seconds | It's still lying there |
| Hard uses 60% of the grip in bends, against 50% on Normal | A careful simulated player wins by 0.9 to 2.1 seconds over 3 laps on every level. One crash costs 3 to 4 and loses it. At 65% the Roof was barely winnable, because its ramp throws off anyone a moment late |
| On Easy the bot is as fast as on Normal between its crashes, and never crashes at a ridge | There it might land and drive on |
| A win unlocks things on any difficulty | Dad should be able to win everything |
| "Next Level" shows only after a win against the bot, and not after a random level | Random already picks the next one |
| The choices after a race are faint for 1 second. A tap meanwhile makes that up to 1.6, and no more | Someone still tapping space shouldn't choose by accident. It was 1.5 seconds, and every tap began 0.6 more without a limit, so an impatient player waited for ever (Jim, 2 January 2027) |
| "Restart race" keeps the song, and the level if it was a random one | It's the same race |
| The Roof's first ridge stays as it was | It's a harder, lower jump and feels different |

## Choices made while building the fourth round

Made by Claude on 28 December 2026. Jim has seen stills of the menus and abilities, and hasn't played them yet.

| Choice | Why |
|---|---|
| An ability's picture is at 25% when used up, 60% where it has filled, and full when it's ready | At 70% a nearly full one looks ready, and at 50% the glue is hard to tell from a used one |
| While an ability works, its picture still drains from the top, and the filling shows underneath as the draining passes it | Nothing jumps |
| The key under a picture stays faint until the ability is ready | A second sign, for Dad |
| Only "a" and "the" stay lowercase in titles and choices | Follows Jim's examples |
| "Looking for a race..." stays as it is | It says what's going on, like "Opponent has paused" |
| A car already slipping on oil that is replaced finishes its 4 seconds | It did drive over it |
| Low's jagged lawn shadows in the Back Yard stay | Nothing cheap helped |
| In the Laundry, one path serves one to four lanes | Once two faults in it were cured, the lanes came out equal enough |
| A stalled car with a hill or a loop behind it is drawn back over it | At the bottom of the washer's barrel it was stuck for ever |
| The washer is a NOT DIRTY and the dryer a NOT WET | A joke on the game's name |
| The web drags a car towards a speed of 8 for 2 seconds, a boost tears through and Sticky Tyres don't help. **Replaced in part:** see Jim's decisions. A held rocket keeps its full flame and its extra grip | It costs about 0.75 seconds each time, the same for everyone |
| The Attic has three skylights the sketch didn't | One small window left it too dark |

## Choices made while building the sixth round

By Claude, 1 January 2027. What was done to Low is under the graphics levels.

| Decision | Why |
|---|---|
| Before a race, the Hard bot tries its abilities all round the lap in simulation, and uses them where they gain most. The lap is random for Rocket Boost and Sticky Tyres, and the first for oil | New levels need nothing set by hand, and it isn't the same every race |
| It never leaves oil where a player who reacts a tenth of a second late would be bound to crash | Losing to that would feel unfair |
| It waits while an animal is about to cross, and uses no rocket in the web or on oil | It would be wasted |
| Pause menu: Continue, Restart Race, Next Song, Settings, Quit Race. Between PCs there's no Restart Race | The most used first |
| With no songs, "Now Playing" isn't shown. A very long title is cut off with "...". A file's name loses its underscores and track number | Jim hadn't said |
| A long line at the bottom never covers the lap count: it moves to the right of it after the finish, and takes two lines during a race | It did with three or four players, and "Your opponent wins! Finish your race" touched it too |
| The living room's sky on Low is corrected by less than the other levels' (`low_gamma` 0.65) | The full correction washed out the view beside High |

## Choices made while building the ninth round

By Claude, 2 January 2027. **Jim hasn't judged any of them yet.**

| Decision | Why |
|---|---|
| The spanner and the football come once in every race, on any lap. ~~A car that hits one flies off~~ **Replaced:** it explodes, or a slow one stops (2 January 2027) | So that no race goes without |
| In a Free Ride, the spanner and suds come once in 10 laps | The spanner has to be back on its hook |
| The football crosses on the back of the roof, and the robot lets go for it from 36 units, before the ridge | On the front it couldn't reach a gutter. Past the ridge a car can't stop |
| Suds fizz away within a lap, unlike the web, and make a car slip for 2 seconds, not oil's 4 | So nobody meets them twice, and it's over before the washer's door |
| Every bot eases off for suds. Easy and Normal still don't notice a player's oil | Otherwise suds would change them a lot |
| A jump has no chance in it: a car that is fast enough at the edge always lands | The Theme Park needs a landing that always works |
| Sticky Tyres don't hold a car down at a gap, nothing can be used in the air, and a car rolling backwards stops at the far edge | |
| The bot lets go for the Attic's spider from 30 units, not 20 | The Hard bot crashed there. It costs about 0.1 seconds a race, and 2 where it used to slip past |
| The clips under the joints have rounded corners, bevels and a groove. The blue plate under the living room's loop stays a plain box | It's a foot, not a joint |

## Proposed, not agreed or built

Starting points for the build. None of this has been discussed with Jim.

- **Typing an address** as a fallback, if the PCs ever fail to find each other.
- **Race length:** a clean lap takes about 11 seconds, so 3 laps are over in 35 to 40. If that feels short, consider a longer or slower track.
