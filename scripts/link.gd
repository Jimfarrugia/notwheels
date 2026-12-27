class_name Link
extends RefCounted
## The other PC on the home network: finds it, and swaps reports with it 60 times a second. Each PC drives its own car.
## Every report says everything, so a lost one never matters: the next replaces it.

const PORT := 47810
const SILENCE := 1.0    # seconds without a word before the other PC counts as gone

var host: bool
var theirs := {}        # the other PC's latest report
var _id := randi()
var _socket := PacketPeerUDP.new()
var _heard := -INF
var _problem := ""
var _problem_at := -INF
var _ticks := 0


func _init(hosting: bool) -> void:
	host = hosting
	_socket.set_broadcast_enabled(true)
	if _socket.bind(PORT, "0.0.0.0") != OK:
		push_warning("Port %d is taken, so the other PC can't be reached" % PORT)


## Is the other PC there?
func here() -> bool:
	return _now() - _heard < SILENCE


## Why the PCs can't pair up, if there's a reason.
func problem() -> String:
	return _problem if _now() - _problem_at < 2 else ""


## Call once per physics tick with what the other PC needs to know. Fills in `theirs`.
func exchange(mine: Dictionary) -> void:
	mine.id = _id
	while _socket.get_available_packet_count() > 0:
		_hear(_socket.get_packet(), mine)
	mine.host = host
	mine.hears = here()
	if here():
		_send(var_to_bytes(mine))
	elif _ticks % 30 == 0:   # call out to the whole network
		for address in IP.get_local_addresses():
			if address.count(".") == 3:
				# shortcut: takes the network to be a.b.c.*, as home networks are. Others need the real netmask
				_socket.set_dest_address(address.get_slice(".", 0) + "." + address.get_slice(".", 1) + "." + address.get_slice(".", 2) + ".255", PORT)
				_send(var_to_bytes(mine))
	_ticks += 1


func _hear(packet: PackedByteArray, mine: Dictionary) -> void:
	var said: Variant = bytes_to_var(packet)
	if not said is Dictionary:
		return
	mine.host = host
	mine.hears = here()
	if not _same_shape(said, mine):
		_complain("The two PCs have different versions of the game")
	elif said.id == _id or (here() and said.id != theirs.id):
		pass   # our own call coming back to us, or a third PC
	elif said.host == host and said.saved.is_empty():
		_complain("Both PCs chose to %s. One of you needs to %s" % (["host", "join"] if host else ["join", "host"]))
	else:
		if said.host == host:   # back after quitting a race, but with the other button
			host = not host
		theirs = said
		_heard = _now()
		_socket.set_dest_address(_socket.get_packet_ip(), _socket.get_packet_port())


func _send(packet: PackedByteArray) -> void:
	_socket.put_packet(packet)


func _complain(problem_now: String) -> void:
	_problem = problem_now
	_problem_at = _now()


## Anything on the network can send us a packet, so only accept one just like our own.
static func _same_shape(a: Dictionary, b: Dictionary) -> bool:
	return a.size() == b.size() and b.keys().all(func(key: String) -> bool: return typeof(a.get(key)) == typeof(b[key]))


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
