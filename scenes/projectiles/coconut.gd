class_name Coconut
extends Cannonball
## A coconut, thrown by a crab. It flies like a cannonball, only slower. But when it bounces off a shell, it
## goes straight back to whoever threw it, and hurts any crab in its way.

## Whom it can hurt after it has bounced.
@export_flags_2d_physics var returned_hits: int = 256  # enemy_on_foot
@export_range(1, 100, 1) var returned_damage: int = 2
## How fast it comes back, compared to how fast it came.
@export_range(0.1, 5.0, 0.05) var returned_speed: float = 1.4
## It flies on this far past the thrower.
@export_range(0.0, 1000.0, 5.0, "suffix:px") var returned_overshoot: float = 60.0

## Whoever threw it.
var thrower: Node2D


# This replaces the way a cannonball bounces off.
func _bounce_off(_middle: Vector2) -> void:
	var way_back: Vector2 = -velocity * 0.5
	if is_instance_valid(thrower):
		way_back = thrower.global_position - global_position
	velocity = way_back.normalized() * velocity.length() * returned_speed
	flight_time = (way_back.length() + returned_overshoot) / velocity.length()
	_age = 0.0
	damage = returned_damage
	set_deferred(&"collision_mask", returned_hits | blocked_by)
