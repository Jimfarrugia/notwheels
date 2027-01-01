class_name Level
extends RefCounted
## A place to race. Every level there is stands in `all`, in the order of the menu.
## To add one, add its files and a line here. For a level with the id "garage" they are:
##   scripts/garage_layout.gd           where its tracks run, and where the cameras go: everything in living_room_layout.gd
##   tools/build_garage.gd              puts its room together and saves it. tools/build_app.sh and tools/bake.sh run it
##   environments/garage.scn            the room, not in git. PARTS says what the game expects in it
##   environments/garage.lmbake         its baked light for two lanes, and garage_1, _3 and _4 for the others

## What every room needs, by name. Whatever belongs to only one of the tracks also says which, in its "lanes" metadata.
const PARTS := ["Environment", "Sun", "Dust", "LightmapGI", "RoomReflection", "Track1", "Track2", "Track3", "Track4"]

static var all: Array[Level] = [
	Level.new("living_room", "Living Room", LivingRoomLayout, Cat),
	Level.new("garage", "Garage", GarageLayout, Spanner),
	Level.new("back_yard", "Back Yard", BackYardLayout, Dog),
	Level.new("roof", "Roof", RoofLayout, Football),
	Level.new("laundry", "Laundry", LaundryLayout, Suds),
	Level.new("attic", "Attic", AtticLayout, Spider),
	Level.new("baggage_claim", "Baggage Claim", BaggageClaimLayout, BagGrab),
	Level.new("park", "Park", ParkLayout, Swing),
	Level.new("server_room", "Server Room", ServerRoomLayout, RackDoor),
	Level.new("recording_studio", "Recording Studio", RecordingStudioLayout, CrashCymbal),
	Level.new("theme_park", "Theme Park", ThemeParkLayout, DropRing),
	Level.new("uluru", "Uluru", UluruLayout, Magpie),
]

var id: String
var title: String         # in the menu
var layout: GDScript
var animal: GDScript      # what crosses the track, or null. It needs every function that game.gd calls on the cat


func _init(files: String, called: String, where: GDScript, who: GDScript = null) -> void:
	id = files
	title = called
	layout = where
	animal = who


## The place in the list of the level named after "--" on the command line, as in --level=garage. Without one, the first.
static func asked() -> int:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--level="):
			for i in all.size():
				if all[i].id == arg.trim_prefix("--level="):
					return i
			push_error("There is no level called " + arg.trim_prefix("--level="))
	return 0


func room() -> Node3D:
	return (load("res://environments/%s.scn" % id) as PackedScene).instantiate()


func track(lanes := 2) -> Track:
	return layout.track(lanes)


## Show the track for this many players, with its own supports, collision shapes and bounced light.
## `in_room` is what room() gave.
func use_track(in_room: Node3D, lanes: int) -> void:
	for part in in_room.get_children():
		if part.has_meta("lanes"):   # which track it belongs to, set by the build script
			part.visible = part.get_meta("lanes") == lanes
			part.process_mode = Node.PROCESS_MODE_INHERIT if part.visible else Node.PROCESS_MODE_DISABLED   # also takes its shapes out of the physics
			if part.visible:
				Graphics.simplify_track(part)
	var gi: LightmapGI = in_room.get_node("LightmapGI")
	var light := light_data(lanes)
	if not ResourceLoader.exists(light):
		light = light_data(2)   # until it has its own bake
	gi.light_data = load(light) if ResourceLoader.exists(light) else null   # a new level has none
	var shine: ReflectionProbe = in_room.get_node("RoomReflection")
	shine.max_distance = shine.max_distance   # setting anything makes it look at the room afresh


func light_data(lanes: int) -> String:
	return "res://environments/%s%s.lmbake" % [id, "" if lanes == 2 else "_%d" % lanes]
