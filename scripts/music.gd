class_name Music
extends AudioStreamPlayer
## Plays the players' own songs, shuffled, from a folder on this PC: user://music.
## They can be copyrighted, so they never go in the project. With an empty folder there's no music.
## Songs in folders inside it are left alone: they're waiting to be unlocked.

const FIRST := "People Who Died.ogg"   # opens the menu every time the game starts, if it's there. The first race skips to another
const MENU := 0.6
const RACE := 0.3   # under the engines

static var folder := "user://music/"   # tests use their own

var _songs: Array[String] = []
var _raced := false


func _ready() -> void:
	bus = "Music"
	volume_linear = MENU
	finished.connect(_next)
	DirAccess.make_dir_recursive_absolute(folder)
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
	create_tween().tween_property(self, "volume_linear", RACE if racing else MENU, 0.5)


func _shuffle() -> void:
	_songs.assign(Array(DirAccess.get_files_at(folder)))
	_songs.shuffle()


func _next() -> void:
	if _songs.is_empty():
		_shuffle()
	if _songs:   # opening one can take a fifth of a second, which would show in a race
		WorkerThreadPool.add_task(_fetch.bind(folder + _songs.pop_back()))


func _fetch(path: String) -> void:
	_start.call_deferred(open(path))


func _start(song: AudioStream) -> void:
	if song:
		stream = song
		play()
	elif _songs:
		_next()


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
