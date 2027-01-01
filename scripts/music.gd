class_name Music
extends AudioStreamPlayer
## Plays the players' own songs, shuffled, from a folder on this PC: user://music.
## They can be copyrighted, so they never go in the project. With an empty folder there's no music.
## Songs in folders inside it are left alone, apart from the Great Scoot's own. That one has to be won with the car, and then
## only plays while its owner is driving it.

const FIRST := "People Who Died.ogg"   # opens the menu every time the game starts, if it's there. The first race skips to another
const SPECIAL := "great_scoot/"
const MENU := 0.6
const RACE := 0.3   # under the engines

static var folder := "user://music/"   # tests use their own

var _songs: Array[String] = []
var _raced := false
var _with_scoot := false
var _now := ""              # the song that is playing, or on its way
var _heard := ""            # the file of the stream


func _ready() -> void:
	bus = "Music"
	volume_linear = MENU
	finished.connect(_next)
	DirAccess.make_dir_recursive_absolute(folder + SPECIAL)
	_shuffle()
	if FIRST in _songs:
		_songs.erase(FIRST)
		_songs.append(FIRST)   # they're taken from the end
	_next()


## Quieter in a race. The song carries on, except that the first race since the game started skips to the next one.
func set_racing(racing: bool) -> void:
	if racing and not _raced:
		_raced = true
		_next()
	if not racing:
		_with_scoot = false   # its song may finish, but not start again
	create_tween().tween_property(self, "volume_linear", RACE if racing else MENU, 0.5)


## Call as each race starts: is this player driving the Great Scoot, and have they just won its song, which then plays at once?
func start_race(with_scoot: bool, just_won := false) -> void:
	_with_scoot = with_scoot
	var special := _special()
	if just_won and special:
		_play(special[0])
	elif not _may_play(_now):
		stop()
		_next()
	elif with_scoot and not _now:   # there's no other song on this PC
		_next()


func _shuffle() -> void:
	_songs.assign(Array(DirAccess.get_files_at(folder)))
	if Unlocks.has_car(Unlocks.SINGER):
		_songs.append_array(_special())
	_songs.shuffle()


func _special() -> Array:
	return Array(DirAccess.get_files_at(folder + SPECIAL)).map(func(file: String) -> String: return SPECIAL + file)


func _next() -> void:
	_now = ""
	if not _songs.any(_may_play):
		_shuffle()
	var left := _songs.filter(_may_play)
	if left:
		_songs.erase(left[-1])   # the Great Scoot's song waits its turn until the car is driven
		_play(left[-1])


func _may_play(song: String) -> bool:
	return _with_scoot or not song.begins_with(SPECIAL)


## Opening a song can take a fifth of a second, which would show in a race.
func _play(song: String) -> void:
	_now = song
	WorkerThreadPool.add_task(_fetch.bind(song))


func _fetch(song: String) -> void:
	_start.call_deferred(song, open(folder + song))


func _start(song: String, sound: AudioStream) -> void:
	if song != _now:   # another one has been asked for since
		return
	if sound:
		stream = sound
		_heard = song
		play()
	elif _songs.any(_may_play):
		_next()


## What is playing, as "Title - Artist", or "" with no song.
func title() -> String:
	if not playing:
		return ""
	var tags: Variant = stream.get("tags")   # MP3 has none
	return title_of(tags if tags else {}, _heard)


## Without a title, the file's name: no extension, underscores or track number.
static func title_of(tags: Dictionary, file: String) -> String:
	var known := {}
	for key: String in tags:
		known[key.to_lower()] = str(tags[key]).strip_edges()
	var name: String = known.get("title", "")
	if name:
		var artist: String = known.get("artist", "")
		return name + " - " + artist if artist else name
	name = file.get_file().get_basename().replace("_", " ").strip_edges()
	return RegEx.create_from_string("^\\d{1,3}\\s*[.-]\\s+").sub(name, "")


## Null if it isn't a song Godot can play.
static func open(path: String) -> AudioStream:
	match path.get_extension().to_lower():
		"mp3":
			return AudioStreamMP3.load_from_file(path)
		"ogg":
			return AudioStreamOggVorbis.load_from_file(path)
		"wav":
			return AudioStreamWAV.load_from_file(path)
	return null
