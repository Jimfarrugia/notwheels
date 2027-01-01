class_name Medals
extends RefCounted
## The times to beat in Time Trial: 3 laps on the two-lane track, without abilities, from a standing start.

const LAPS := 3

## Each level's times in seconds for its medals, in the order of Unlocks.CUPS. A new level or a changed track needs new ones, and
## tools/test_medals.gd says when. They come from simulated drivers, who use a share of the grip in bends and react 6 ticks late.
## Gold: the careful one (0.65) plus 1%, up to a tenth. Silver: a slower one (0.5) plus 1%, up to a half second.
## Bronze: silver plus what one crash costs there, up to a whole second.
const TIMES := {
	"living_room": [41.0, 37.5, 35.1],
	"garage": [61.0, 57.5, 53.3],
	"back_yard": [65.0, 62.0, 58.8],
	"roof": [61.0, 57.5, 53.8],
	"laundry": [30.0, 27.0, 24.8],   # the slower one stalls in the loop here, so its silver is from one that doesn't react late
	"attic": [49.0, 46.0, 43.1],
	"baggage_claim": [73.0, 69.5, 65.5],
	"park": [78.0, 74.5, 69.7],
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
