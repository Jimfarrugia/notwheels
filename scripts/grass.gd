extends Node3D
## Blades of grass beside one of the back yard's tracks, planted by tools/build_back_yard.gd. Low goes without.


func _ready() -> void:
	if Graphics.fur() == 0:
		queue_free()
