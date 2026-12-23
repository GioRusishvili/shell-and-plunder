class_name Knockback
extends Node
## Throws its owner back when it is hit. The owner calls push(), and while is_pushing(), it moves with
## get_velocity() instead of its own.

## How fast the push is at first. It fades to nothing.
@export_range(0.0, 2000.0, 10.0, "suffix:px/s") var speed: float = 380.0
@export_range(0.01, 2.0, 0.01, "suffix:s") var duration: float = 0.2

var _direction: Vector2 = Vector2.ZERO
var _time_left: float = 0.0


func _physics_process(delta: float) -> void:
	_time_left = maxf(_time_left - delta, 0.0)


func push(direction: Vector2) -> void:
	_direction = direction
	_time_left = duration


func is_pushing() -> bool:
	return _time_left > 0.0


func get_velocity() -> Vector2:
	return _direction * speed * _time_left / duration
