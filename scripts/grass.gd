class_name Grass
extends MultiMeshInstance3D
## A patch of grass beside one of the back yard's tracks. tools/build_back_yard.gd says where each tuft stands. Low goes without.

@export var tufts: PackedFloat32Array   # as MultiMesh.buffer has them. Built without a screen, Godot would forget that one


func _ready() -> void:
	if Graphics.fur() == 0:
		queue_free()
	else:
		multimesh.buffer = tufts
