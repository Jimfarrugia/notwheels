class_name Music
extends AudioStreamPlayer
## Plays the players' own songs, shuffled, from two folders on this PC: user://music/menu and user://music/race.
## They can be copyrighted, so they never go in the project. With empty folders there's no music.

static var folder := "user://music/"   # tests use their own
const LEVELS := {"menu": 0.6, "race": 0.3}   # quieter in races, under the engines

var _where := ""
var _songs: Array[String] = []


func _init() -> void:
	bus = "Music"
	finished.connect(_next)
	for where: String in LEVELS:
		DirAccess.make_dir_recursive_absolute(folder + where)


## Call as often as you like: the music only changes when the place does.
func play_in(where: String) -> void:
	if where == _where:
		return
	_where = where
	volume_linear = LEVELS[where]
	_songs.clear()
	stop()
	_next()


func _next() -> void:
	if _songs.is_empty():
		_songs.assign(Array(DirAccess.get_files_at(folder + _where)))
		_songs.shuffle()
	if _songs:   # opening one can take a fifth of a second, which would show in a race
		WorkerThreadPool.add_task(_fetch.bind(folder + _where + "/" + _songs.pop_back(), _where))


func _fetch(path: String, where: String) -> void:
	_start.call_deferred(open(path), where)


func _start(song: AudioStream, where: String) -> void:
	if where != _where:   # it moved on while the song was opening
		return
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
