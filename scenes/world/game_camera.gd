class_name GameCamera
extends Camera2D
## Follows a target smoothly and looks ahead in the direction it is moving, so you
## see more of the sea in front of the ship than behind it.
##
## The follow runs in _physics_process, 60 times a second like the ships. With physics
## interpolation on (Project Settings), Camera2D blends between physics frames by
## itself, so the view stays smooth on monitors faster than 60 Hz. That is also why
## the scene sets Process Callback to Physics.

## The node to follow. Pick it in the Inspector.
@export var target: Node2D
## How quickly the camera catches up with the target. Higher is snappier, lower is floatier.
@export_range(0.1, 20.0, 0.1) var follow_speed: float = 3.0
## How far ahead to look, as seconds of the target's travel at its current speed.
@export_range(0.0, 3.0, 0.05, "suffix:s") var look_ahead_time: float = 0.8
## The look-ahead never goes further than this.
@export_range(0.0, 1000.0, 1.0, "suffix:px") var max_look_ahead: float = 240.0


func _ready() -> void:
	# Run after the ships have moved each physics frame, so we follow where they are now.
	process_physics_priority = 100
	snap_to_target()


## Jumps straight to the target without smoothing, e.g. at the start or after a respawn.
func snap_to_target() -> void:
	if not is_instance_valid(target):
		return
	global_position = target.global_position
	# This is a jump, not movement: tell physics interpolation not to glide here.
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		return  # The target is gone (e.g. sunk): stay where we are.
	var goal: Vector2 = target.global_position + _look_ahead()
	# Close the same share of the remaining gap every second: fast when far, gentle when near.
	global_position = global_position.lerp(goal, 1.0 - exp(-follow_speed * delta))


func _look_ahead() -> Vector2:
	var body: CharacterBody2D = target as CharacterBody2D
	if body == null:
		return Vector2.ZERO
	return (body.velocity * look_ahead_time).limit_length(max_look_ahead)
