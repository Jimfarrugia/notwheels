class_name Medals
extends RefCounted
## The times to beat in Time Trial: 3 laps on the two-lane track, without abilities, from a standing start.

const LAPS := 3

## Each level's times in seconds for its medals, in the order of Unlocks.CUPS. A new level or a changed track needs new ones, and
## tools/test_medals.gd says when. They come from simulated drivers who don't crash, and use a share of the grip in bends.
## Jim's own pace in the Living Room is that of 0.88, and a crash costs about 3 seconds.
## Gold: 0.9 (Jim's choice), up to a tenth, which is nearly perfect. Silver: 0.7, up to a half second. Bronze: 0.55, up to a half second, which leaves Jim one crash.
const TIMES := {
	"living_room": [37.0, 35.0, 32.6],
	"garage": [56.5, 52.5, 48.4],
	"back_yard": [60.5, 58.0, 55.3],
	"roof": [56.0, 53.0, 50.0],
	"laundry": [26.0, 24.5, 22.7],
	"attic": [45.0, 42.5, 39.9],
	"baggage_claim": [69.5, 65.5, 62.0],   # 1.5 more than that, as the bag comes in every race
	"park": [73.0, 68.5, 64.3],
	"server_room": [47.0, 44.5, 41.9],   # 1.5 more, as the door opens in every race
	"recording_studio": [53.0, 50.0, 46.6],
	"theme_park": [99.0, 95.0, 90.3],   # 1.5 more than that, as the ring comes down in every race
	"uluru": [58.0, 54.0, 50.4],   # 1.0 more, as the magpie swoops in every race
}


## The best medal for this total time on a level, by its name in Unlocks.CUPS, or "" for none.
static func best(level: Level, time: float) -> String:
	var times: Array = TIMES.get(level.id, [])
	for i in range(times.size() - 1, -1, -1):
		if shown(time) <= shown(times[i]):
			return Unlocks.CUPS[i]
	return ""


## A time as the player sees it, in hundredths of a second. Compare these, so that equal times on the screen count as equal.
static func shown(time: float) -> int:
	return roundi(time * 100)
