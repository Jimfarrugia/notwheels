class_name Turning
extends Node3D
## Something in a room that turns for ever, such as the theme park's merry-go-round. Only to look at: nothing in a race depends on it.

@export var speed := Vector3.ZERO   # radians a second


func _physics_process(delta: float) -> void:
	rotation = (rotation + speed * delta).posmod(TAU)
	for part: Node3D in get_children():
		if part.name.begins_with("WheelSeat"):   # these hang
			part.rotation = -rotation
