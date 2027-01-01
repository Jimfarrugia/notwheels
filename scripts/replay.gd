class_name Replay
extends RefCounted
## Remembers where every car was at each tick of a race, and plays it back on a loop.

var frames := []   # for each tick, one Racer snapshot per car
var oily := []     # for each tick, whether each car had oil on its tyres. The race only knows when it last ran over some
var webbed := []   # and the same for web...
var sudsy := []    # ...and suds
var clocks := PackedFloat32Array()   # what the cat's clock said
var at := 0


func record(racers: Array[Racer], clock: float) -> void:
	clocks.append(clock)
	oily.append(racers.map(func(r: Racer) -> bool: return r.rules.oily))
	webbed.append(racers.map(func(r: Racer) -> bool: return r.rules.webbed))
	sudsy.append(racers.map(func(r: Racer) -> bool: return r.rules.sudsy))
	frames.append(racers.map(func(r: Racer) -> Array: return r.snapshot()))


## Call once per physics tick, after Race.apply_abilities().
func play(racers: Array[Racer]) -> void:
	if at == 0:
		Explosion.clear_all(racers[0].get_tree())
	for i in racers.size():
		racers[i].rules.oily = oily[at][i]
		racers[i].rules.webbed = webbed[at][i]
		racers[i].rules.sudsy = sudsy[at][i]
		racers[i].show_snapshot(frames[at][i], frames[at - 1][i] if at > 0 else [])
	at = (at + 1) % frames.size()
