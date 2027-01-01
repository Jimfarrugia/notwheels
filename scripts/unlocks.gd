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
}
const FEWEST_LAPS := 3       # a shorter race wins nothing
const SINGER := "Great Scoot"   # comes with a song. See Music


## The levels this player has won, by id.
static func won() -> Array:
	return _list("levels")


## The abilities this player has earned.
static func abilities() -> Array:
	var earned := _list("abilities")
	return Menu.ABILITIES.keys().filter(func(ability: String) -> bool: return ability in earned)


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


## Save a win against a level's robot. Gives back what it earned, by name: nothing if the level was won before.
static func win(level: Level) -> Array:
	var levels := won()
	if level.id in levels:
		return []
	var prizes: Array = PRIZES.get(level.id, [])
	var file := ConfigFile.new()
	file.load(Menu.settings)   # or the other settings would be lost
	file.set_value("unlocked", "levels", levels + [level.id])
	file.set_value("unlocked", "abilities", Menu.ABILITIES.keys().filter(func(ability: String) -> bool: return ability in prizes or ability in abilities()))
	if SINGER in prizes:
		file.set_value("unlocked", "song_next", true)
	file.save(Menu.settings)
	return prizes


## Lock everything that was won again. The other settings stay.
static func reset() -> void:
	var file := ConfigFile.new()
	file.load(Menu.settings)
	if file.has_section("unlocked"):
		file.erase_section("unlocked")
		file.save(Menu.settings)


## For developers: every level there is counts as won, and every ability as earned.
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


static func _saved(key: String) -> Variant:
	var file := ConfigFile.new()
	file.load(Menu.settings)
	return file.get_value("unlocked", key) if file.has_section_key("unlocked", key) else null
