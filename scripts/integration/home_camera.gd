extends Camera3D
## HomeCamera — frames the floating device orbs above the control dock.
## Uses look_at so the aim is correct regardless of window size / device screen.

@export var look_target: Vector3 = Vector3(0, 0, 0)

func _ready() -> void:
	look_at(look_target, Vector3.UP)
