class_name SmokeScreen
extends LastingAbility
## Misty's ability: smoke all around the ship. Crabs and forts lose sight of it, until the smoke
## is gone or the ship gives itself away by firing.

## The smoke comes out this far ahead of the ship, measured in seconds of sailing. A puff needs a
## moment to grow, and without this a fast ship would leave its own cloud behind.
@export_range(0.0, 2.0, 0.05, "suffix:s") var lead_time: float = 0.45


func _ready() -> void:
	ship.fired.connect(stop)


func _begin() -> void:
	ship.is_in_smoke = true


func _go_on() -> void:
	_effect.global_position = ship.global_position + ship.velocity * lead_time


func _end() -> void:
	ship.is_in_smoke = false
