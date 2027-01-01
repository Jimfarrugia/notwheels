class_name Grass
extends MultiMeshInstance3D
## A patch of grass beside one of the back yard's tracks. tools/build_back_yard.gd says where each tuft stands. Low goes without, or with fewer.

@export var tufts: PackedFloat32Array   # as MultiMesh.buffer has them. Built without a screen, Godot would forget that one
@export var low := 0                    # how many of the first ones Low keeps


func _ready() -> void:
	if Graphics.fur() > 0:
		multimesh.buffer = tufts
	elif low:
		multimesh.instance_count = low
		multimesh.buffer = tufts.slice(0, low * 16)
	else:
		queue_free()
