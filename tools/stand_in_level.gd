extends LivingRoomLayout
## A second level for the tests, so there is something to choose. It never shows in the game: only add() puts it in the list,
## and tools/ stays out of the app. The living room with a plain oval in place of its track, and no animal.

const TITLE := "Stand-in"


static func add() -> void:
	Level.all.append(Level.new("living_room", TITLE, new().get_script()))


static func track(lanes := 2) -> Track:
	var t := Track.new()
	t.line(Vector3(-18, 0.1, -8), Vector3(18, 0.1, -8))
	t.arc(18, 0, 8, -90, 90, 0.1, 0.1, 6)
	t.line(Vector3(18, 0.1, 8), Vector3(-18, 0.1, 8))
	t.arc(-18, 0, 8, 90, 270, 0.1, 0.1, 6)
	t.finish(lanes)
	return t
