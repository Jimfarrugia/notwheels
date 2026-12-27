# Decisions

Everything here was decided on 28 December 2026. Add new entries with a date and a reason. If a decision changes, mark the old one as replaced instead of deleting it.

## Decided by Jim

| Decision | Why |
|---|---|
| Holding space is the only race control | Dad isn't comfortable with a mouse and keyboard and can't use WASD |
| Two modes: single lane (shared) and dual lane (barrier between) | Part of the original idea |
| Going too fast into a corner throws the car off | Part of the original idea |
| Accelerating into the back of the other car in single lane knocks it off | Part of the original idea |
| A car that leaves the track explodes violently when it lands on the floor, then returns about 3 seconds later from a standstill | Jim's own version, chosen over losing the round or having lives |
| Two PCs in the same house | That's how they'll play |
| A downloaded app, not a web page | Jim's choice |
| Several environments: living room first, then garage workshop and backyard | Jim wants variety and liked all three |
| Realistic 3D, ambitious, but smooth on Jim's RX 580 4 GB and Dad's card | Those are the two cards they have. Dad's was first thought to be a Radeon 290. It's an R9 380 4 GB |
| Godot, on condition that a look test was realistic enough. **It passed** | See "Godot or Unreal" below |
| Blender may be used for custom assets, with custom toy race cars made **after** the base game works | Jim's request |
| Take as long as it needs | Jim said so |
| Low, Medium and High graphics, changed in the game. High matches the look test | So each PC can run it well |
| Low must run on Jim's ThinkPad X1 Carbon (5th Gen) | So Jim can sit next to Dad at his desktop while they play. A steady 30 FPS is acceptable |
| Races are 3 laps by default. Later, players choose the number at the start of a game | Jim's choice. The choosing part can wait |
| Godot's export templates (1.35 GB) may be downloaded | Needed to make the apps |
| Public repository on GitHub | Jim's request |
| A cat replaces the rubber duck | Jim's request. Details in the backlog |
| Build the game in a new session, working from these docs | Jim's request |

### Godot or Unreal

Jim asked whether Unreal would look more realistic. We stayed with Godot because:

- Unreal's Lumen lighting needs at least a GTX 1070. Both cards are below that, so Unreal would fall back to baked lighting, which Godot also does.
- Epic recommends 8 GB of video memory for development. Jim has 4 GB.

Two other reasons were given at the time and no longer apply, because Dad's PC turned out to run Linux: building Windows games from Linux, and outdated Windows drivers. The decision stands on the reasons above and the look test.

Sources: [Unreal hardware requirements](https://dev.epicgames.com/documentation/unreal-engine/hardware-and-software-specifications-for-unreal-engine), [Lumen](https://dev.epicgames.com/documentation/unreal-engine/lumen-technical-details-in-unreal-engine), [Unreal on Linux](https://dev.epicgames.com/documentation/unreal-engine/linux-development-requirements-for-unreal-engine), [Godot requirements](https://docs.godotengine.org/en/stable/about/system_requirements.html).

## Told to Jim as assumptions, and not challenged

- Releasing space makes the car coast.
- The track has loops, banked turns and jumps. (There are no jumps yet.)
- In a single-lane ram, the car **in front** is knocked off and the car behind takes the lead.
- Cars and track are original designs with no Hot Wheels branding.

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

## Proposed, not agreed or built

Starting points for the build. None of this has been discussed with Jim.

- **Car physics:** each car is a distance and speed along the centre line. Compare cornering force with grip and banking to decide when it flies off, and let it fall from a loop if it is too slow. Once off, it becomes a real tumbling body.
- **Warning before a crash:** lean, slide and tyre squeal near the limit, so Dad can feel it coming.
- **Networking:** one PC hosts and decides everything (positions, crashes, explosions, the cat). The other sends only "space held" and shows the result, smoothing over small Wi-Fi delays. Either PC should be able to host: when Jim is on the laptop, Dad's desktop may be the better choice.
- **Finding each other:** the joining PC asks the network "is anyone hosting?" and the host replies, so nobody types an address. Keep typing an address as a fallback.
- **Fair respawns:** for about 2 seconds after returning, a car can't be rammed.
- **Rams:** the car behind must be accelerating. A gentle bump only passes speed along.
- **Race format:** a 3-2-1 countdown, and space for a rematch. The demo cars lap in about 10 seconds, so 3 laps could be over in half a minute. If that feels short, consider a longer or slower track.
