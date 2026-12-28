class_name Link
extends RefCounted
## The other PCs on the home network: finds them, and swaps reports with each of them 60 times a second. Each PC drives
## its own car. Every report says everything and goes to everyone, so a lost one never matters, and neither does losing a PC.

const PORT := 47810
const MOST := 4         # players in one race
const SILENCE := 1.0    # seconds without a word before another PC counts as gone...
const PATIENCE := 30.0  # ...unless it said it was busy, bringing out another level

var id := randi()
var leader := 0         # the PC hosting the races this one is in, which may be this one
var _others := {}       # for each other PC, its latest report, when it came and where from
var _version := [ToyCar.PAINTS.keys(), Level.all.map(func(level: Level) -> String: return level.title)].hash()   # a car or level sent by its place in the list must mean the same to everyone
var _once := []         # every id this PC has gone by, to know its own voice
var _socket := PacketPeerUDP.new()
var _problem := ""
var _problem_at := -INF
var _ticks := 0


func _init(hosting: bool) -> void:
	be(id, id if hosting else 0)
	_socket.set_broadcast_enabled(true)
	if _socket.bind(PORT, "0.0.0.0") != OK:
		push_warning("Port %d is taken, so the other PCs can't be reached" % PORT)


## Go by this id from now on: a player who quit a race and came back is still the same player.
func be(who: int, led_by: int) -> void:
	id = who
	leader = led_by
	_once.append(id)


func hosting() -> bool:
	return leader == id


## Is this other PC there?
func here(who: int) -> bool:
	return _others.has(who) and _now() - _others[who].at < (PATIENCE if _others[who].said.busy else SILENCE)


## Every other PC that is there, in the order they arrived.
func company() -> Array:
	return _others.keys().filter(here)


## The latest report from another PC, even if it has gone. Empty if it was never heard.
func said(who: int) -> Dictionary:
	return _others[who].said if _others.has(who) else {}


## Where on the network another PC is, or was.
func home(who: int) -> String:
	return _others[who].ip if _others.has(who) else ""


## Is there a race to join, or are we hosting one?
func paired() -> bool:
	return hosting() or here(leader)


## Why the PCs can't pair up, if there's a reason.
func problem() -> String:
	return _problem if _now() - _problem_at < 2 else ""


## Call once per physics tick with what the other PCs need to know.
func exchange(mine: Dictionary) -> void:
	mine.id = id
	mine.tick = _ticks
	mine.version = _version
	mine.follows = leader if paired() else 0
	while _socket.get_available_packet_count() > 0:
		_hear(_socket.get_packet(), mine)
	mine.follows = leader if paired() else 0
	var packet := var_to_bytes(mine)
	for who: int in company():
		_send(packet, _others[who].ip, _others[who].port)
	if _ticks % 30 == 0:   # call out to the whole network, for anyone who hasn't heard of us yet
		for address in IP.get_local_addresses():
			if address.count(".") == 3:
				# shortcut: takes the network to be a.b.c.*, as home networks are. Others need the real netmask
				_send(packet, address.get_slice(".", 0) + "." + address.get_slice(".", 1) + "." + address.get_slice(".", 2) + ".255", PORT)
	_ticks += 1


func _hear(packet: PackedByteArray, mine: Dictionary) -> void:
	var report: Variant = bytes_to_var(packet)
	if not report is Dictionary:
		return
	if not _same_shape(report, mine):
		_complain("The PCs have different versions of the game")
		return
	if report.id in _once or (here(report.id) and report.tick <= _others[report.id].said.tick):
		return   # our own call coming back to us, or an old report overtaken by a newer one
	_others[report.id] = {"said": report, "at": _now(), "ip": _socket.get_packet_ip(), "port": _socket.get_packet_port()}
	if report.follows == report.id:
		if hosting():
			_complain("Both PCs chose to host. One of you needs to join")
		elif not here(leader):
			leader = report.id
	elif report.follows == 0 and not paired():
		_complain("%s chose to join. One of you needs to host" % ("Both PCs" if company().size() == 1 else "Everyone"))


func _send(packet: PackedByteArray, ip: String, port: int) -> void:
	_socket.set_dest_address(ip, port)
	_socket.put_packet(packet)


func _complain(problem_now: String) -> void:
	_problem = problem_now
	_problem_at = _now()


## Anything on the network can send us a packet, so only accept one just like our own, with something about every car in its race.
static func _same_shape(a: Dictionary, b: Dictionary) -> bool:
	if a.size() != b.size() or not b.keys().all(func(key: String) -> bool: return typeof(a.get(key)) == typeof(b[key])):
		return false
	if a.version != b.version or a.level < 0 or a.level >= Level.all.size():
		return false
	var lanes: int = a.grid.size()
	return lanes <= MOST and a.laps > 0 and a.times.size() == lanes * a.laps and [a.cars, a.dists, a.homes, a.slips, a.crashes].all(func(each: Variant) -> bool: return each.size() == lanes) \
		and Array(a.uses).all(func(use: Vector4) -> bool: return use.is_finite() and int(use.x) in range(lanes) and int(use.y) in RaceCar.Ability.values())


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
