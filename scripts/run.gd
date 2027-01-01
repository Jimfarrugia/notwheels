class_name Run
extends RefCounted
## Where one car was at each tick of a race, or of any part of one, that can be kept in a file.
## Places are kept relative to the track under the car's lane, so they can be shown in another lane: a car that stands, leans or
## loops does so the same way there. World positions couldn't be moved over without knowing that anyway.

const VERSION := 1         # of the file. Raise it when what's in it changes, and older files count as missing
const WIDTH := 8           # numbers for each tick in `moves`: along the track, speed, and the car's place and angles from there
const FINE := 1.0 / 4096   # places are rounded to this, 0.02 mm, which makes the file smaller
const POINTS := 256        # where the track is compared...
const SAME := 0.01         # ...and how far off it may be: 1 mm. Another PC may work out the same track a hair differently, so no checksum
const LIMIT := 1 << 26     # bytes unpacked. Far more than any race, so a bad file can't fill the memory
const KINDS := [TYPE_INT, TYPE_STRING, TYPE_STRING, TYPE_FLOAT, TYPE_PACKED_VECTOR3_ARRAY, TYPE_PACKED_FLOAT64_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_BYTE_ARRAY]

var level: String          # its id
var car: String            # its name in ToyCar.PAINTS, as that list grows
var offset: float          # of the lane it drove in
var crossings := PackedFloat64Array()   # the clock at the end of each lap, as in Race. None if it isn't a whole race
var moves := PackedFloat32Array()
var states := PackedByteArray()         # for each tick, a RaceCar.State
var _path: PackedVector3Array           # where the track ran


func _init(on: Level, racer: Racer) -> void:
	if racer:   # not when it's read from a file
		level = on.id
		car = ToyCar.PAINTS.keys()[racer.rules.model]
		offset = racer.rules.offset
		_path = _path_of(racer.rules.track)


## Call on each tick, together with Replay.record().
func record(racer: Racer) -> void:
	var rules := racer.rules
	var at := rules.track.pose(rules.dist, offset).affine_inverse() * racer.transform
	var angles := at.basis.get_euler()
	for each: float in [rules.dist, rules.speed, at.origin.x, at.origin.y, at.origin.z, angles.x, angles.y, angles.z]:
		moves.append(snappedf(each, FINE))
	states.append(rules.state)


func speed(tick: int) -> float:
	return moves[tick * WIDTH + 1]


## Where the car was at each tick, on a track like the one it drove on, but in the lane at `aside`.
func places(track: Track, aside: float) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var flown := 0.0
	for tick in states.size():
		var i := tick * WIDTH
		var lane := track.pose(moves[i], aside)
		var at := lane * Transform3D(Basis.from_euler(Vector3(moves[i + 5], moves[i + 6], moves[i + 7])), Vector3(moves[i + 2], moves[i + 3], moves[i + 4]))
		# In a banked bend the other lane is higher or lower, but the floor isn't. So a flying car soon goes as high as it really did
		flown = flown + 1.0 / Engine.physics_ticks_per_second if states[tick] == RaceCar.State.FLYING else 0.0
		at.origin.y -= lane.basis.x.y * (aside - offset) * smoothstep(0, 0.25, flown)
		out.append(at)
	return out


## Keep it in a file. The one that was there stays until the new one is complete.
func save(path: String) -> Error:
	var all := var_to_bytes([VERSION, level, car, offset, _path, crossings, moves, states])
	var size := PackedByteArray([0, 0, 0, 0])
	size.encode_u32(0, all.size())
	var data := size + all.compress(FileAccess.COMPRESSION_ZSTD)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path + ".new", FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	file.store_buffer(_sum(data) + data)
	file.flush()
	var went := file.get_error()
	file.close()
	return went if went != OK else DirAccess.rename_absolute(path + ".new", path)


## The run in a file, or null if there's none, it's damaged or of another version, or it was driven on another track than this.
static func read(path: String, on: Level, track: Track) -> Run:
	var file := FileAccess.get_file_as_bytes(path)   # empty if there's none
	if file.size() <= 36 or _sum(file.slice(32)) != file.slice(0, 32) or file.decode_u32(32) > LIMIT:
		return null
	var got: Variant = bytes_to_var(file.slice(36).decompress(file.decode_u32(32), FileAccess.COMPRESSION_ZSTD))   # makes no objects
	if not got is Array or got.map(func(part: Variant) -> int: return typeof(part)) != KINDS or got[0] != VERSION:
		return null
	var run := Run.new(null, null)
	run.level = got[1]
	run.car = got[2]
	run.offset = got[3]
	run._path = got[4]
	run.crossings = got[5]
	run.moves = got[6]
	run.states = got[7]
	return run if run._makes_sense() and run.level == on.id and run._is_on(track) else null


func _makes_sense() -> bool:
	if car not in ToyCar.PAINTS or states.is_empty() or moves.size() != states.size() * WIDTH or not absf(offset) < 10:
		return false
	for state in states:
		if state > RaceCar.State.WRECKED:
			return false
	for list: Variant in [moves, crossings]:
		for each: float in list:
			if not absf(each) < 1e6:   # also what isn't a number
				return false
	return true


func _is_on(track: Track) -> bool:
	var now := _path_of(track)
	if _path.size() != now.size():
		return false
	for i in now.size():
		if not _path[i].distance_to(now[i]) < SAME:
			return false
	return true


## Points beside the middle of the track all the way round, so that they move with its bends, its heights and how it leans.
static func _path_of(track: Track) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in POINTS:
		out.append(track.pose(track.length * i / POINTS, Track.lane_offset(2, 1)).origin)
	return out


static func _sum(data: PackedByteArray) -> PackedByteArray:
	var sum := HashingContext.new()
	sum.start(HashingContext.HASH_SHA256)
	sum.update(data)
	return sum.finish()
