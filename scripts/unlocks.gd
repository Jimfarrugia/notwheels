class_name Unlocks
extends RefCounted
## What this player has earned in Single Player, kept with the other settings on this PC.
## Beating a level's bot opens the next level and earns what the level has to give.

## What each level gives: cars by their name in ToyCar.PAINTS, and abilities by theirs in Menu.ABILITIES.
## Levels open in this order. Those not in Level.all yet are left out, and their cars are free until then.
const PRIZES := {
	"living_room": ["Not Rod", "Kind Man Van"],
	"garage": ["Rocket Boost", "Great Scoot"],
	"back_yard": ["Match Box", "Chomper"],
	"roof": ["007", "Oil Slick"],
	"laundry": ["Snub Nose", "Sticky Tyres"],
	"attic": ["Batmobile"],
	"baggage_claim": ["Firebird"],
	"park": ["Ice Cream Van"],
	"server_room": ["KITT"],
	"recording_studio": ["Tour Bus"],
	"theme_park": ["Clown Car"],
	"uluru": [],   # only its cup, until the Ute is built
}
## The cup for beating a level's bot, by how hard it was: in the order of Autopilot.CARE, from the least to the best.
## With the same one or better on every level there is, its trophy is won for good, whatever levels come later.
const CUPS := ["Bronze", "Silver", "Gold"]
const TROPHY := " Trophy"    # after the cup's name, what it's called as a prize
const MEDAL := " Medal"      # the same for a medal from Time Trial
const FEWEST_LAPS := 3       # a shorter race wins nothing
const SINGER := "Great Scoot"   # comes with a song. See Music


## The levels this player has won, by id.
static func won() -> Array:
	return _list("levels")


## The abilities this player has earned.
static func abilities() -> Array:
	var earned := _list("abilities")
	return Menu.ABILITIES.keys().filter(func(ability: String) -> bool: return ability in earned)


## The best cup won on a level, or "" if there is none. Levels won before there were cups have none.
static func cup(level: Level) -> String:
	return _metal("cups", level)


## The best medal won on a level in Time Trial, or "".
static func medal(level: Level) -> String:
	return _metal("medals", level)


## How hard the bot has to be for a cup or trophy.
static func takes(metal: String) -> String:
	var hard: String = Autopilot.CARE.keys()[CUPS.find(metal)]
	return hard if metal == CUPS[-1] else hard + " or harder"


## The trophies won, in the order of CUPS.
static func trophies() -> Array:
	var earned := _list("trophies")
	return CUPS.filter(func(metal: String) -> bool: return metal in earned)


static func has_car(paint: String) -> bool:
	var from := giver(paint)
	return from == null or from.id in won()


## The level that a car has to be won on, or null if there isn't one yet.
static func giver(paint: String) -> Level:
	for level in Level.all:
		if paint in PRIZES.get(level.id, []):
			return level
	return null


## Can this level be raced on in Single Player? It takes a win on the one before it, of those that exist.
static func is_open(level: Level) -> bool:
	var order := _order()
	var at := order.find(level.id)
	return at < 1 or level.id in won() or order[at - 1] in won()


## The level to win to open this one, or null for the first.
static func before(level: Level) -> Level:
	var at := _order().find(level.id)
	return null if at < 1 else Level.all.filter(func(each: Level) -> bool: return each.id == _order()[at - 1])[0]


## The place in Level.all of the level after this one, or -1 if there is none.
static func after(level: Level) -> int:
	var order := _order()
	var at := order.find(level.id)
	if at < 0 or at == order.size() - 1:
		return -1
	return Level.all.map(func(each: Level) -> String: return each.id).find(order[at + 1])


## The ids of the levels that exist, in the order they open.
static func _order() -> Array:
	var ids := Level.all.map(func(each: Level) -> String: return each.id)
	return PRIZES.keys().filter(func(id: String) -> bool: return id in ids)


## The cars that can be won on a level, by their place in ToyCar.PAINTS.
static func cars_on(level: Level) -> Array:
	return range(ToyCar.PAINTS.size()).filter(func(car: int) -> bool: return ToyCar.PAINTS.keys()[car] in PRIZES.get(level.id, []))


## Save a win against a level's robot, and the cup for it. Gives back what it earned, by name: what the level has to give if it
## wasn't won before, and then any trophies.
static func win(level: Level, difficulty: String) -> Array:
	var earned := _win_cup(level, CUPS[Autopilot.CARE.keys().find(difficulty)])
	var levels := won()
	if level.id in levels:
		return earned
	var prizes: Array = PRIZES.get(level.id, [])
	var file := ConfigFile.new()
	file.load(Menu.settings)   # or the other settings would be lost
	file.set_value("unlocked", "levels", levels + [level.id])
	file.set_value("unlocked", "abilities", Menu.ABILITIES.keys().filter(func(ability: String) -> bool: return ability in prizes or ability in abilities()))
	if SINGER in prizes:
		file.set_value("unlocked", "song_next", true)
	file.save(Menu.settings)
	return prizes + earned


## Keep the better of this cup and the one won there before. Gives back the trophies it completes.
static func _win_cup(level: Level, metal: String) -> Array:
	_win_metal("cups", level, metal)
	var had := trophies()
	var new := CUPS.filter(func(each: String) -> bool:
		return each not in had and Level.all.all(func(other: Level) -> bool: return CUPS.find(cup(other)) >= CUPS.find(each)))
	if new:
		Menu._save("unlocked", "trophies", had + new)
	return new.map(func(each: String) -> String: return each + TROPHY)


## Save the medal for this total time on a level, if it's better than the one won there before. Gives back its name then.
static func win_medal(level: Level, time: float) -> Array:
	var metal := Medals.best(level, time)
	return [metal + MEDAL] if _win_metal("medals", level, metal) else []


## Keep the better of this one and the one won there before. Was this one better?
static func _win_metal(kind: String, level: Level, metal: String) -> bool:
	if CUPS.find(metal) <= CUPS.find(_metal(kind, level)):
		return false
	var all := _metals(kind)
	all[level.id] = metal
	Menu._save("unlocked", kind, all)
	return true


## Where the best run on a level is kept: user://best/, or beside the settings of a test, so that none of them touches the player's.
static func best_run(level: Level) -> String:
	return "%s/%s.run" % [Menu.settings.get_basename().replace("settings", "best"), level.id]


## Lock everything that was won again, and forget the best runs. The other settings stay.
static func reset() -> void:
	var file := ConfigFile.new()
	file.load(Menu.settings)
	if file.has_section("unlocked"):
		file.erase_section("unlocked")
		file.save(Menu.settings)
	for level in Level.all:
		for path: String in [best_run(level), best_run(level) + ".new"]:   # one that was never finished
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(path)


## For developers: every level there is counts as won, and every ability as earned. Cups, trophies and medals stay as they are.
static func unlock_all() -> void:
	var file := ConfigFile.new()
	file.load(Menu.settings)   # or the other settings would be lost
	file.set_value("unlocked", "levels", Level.all.map(func(level: Level) -> String: return level.id))
	file.set_value("unlocked", "abilities", Menu.ABILITIES.keys())
	file.save(Menu.settings)


## Has the song just been won, so the race that is starting should play it? True only once.
static func take_song() -> bool:
	var due := str(_saved("song_next")) == "true"
	if due:
		Menu._save("unlocked", "song_next", null)
	return due


## Whatever is in the file, even if someone has edited it.
static func _list(key: String) -> Array:
	var saved: Variant = _saved(key)
	return saved if saved is Array else []


## The cups or the medals, by level.
static func _metals(kind: String) -> Dictionary:
	var saved: Variant = _saved(kind)
	return saved if saved is Dictionary else {}


static func _metal(kind: String, level: Level) -> String:
	var saved: Variant = _metals(kind).get(level.id)
	return saved if saved in CUPS else ""


static func _saved(key: String) -> Variant:
	var file := ConfigFile.new()
	file.load(Menu.settings)
	return file.get_value("unlocked", key) if file.has_section_key("unlocked", key) else null
