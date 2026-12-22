class_name TailWind
extends LastingAbility
## Gale's ability: for a few seconds the wind blows hard from right behind the ship, wherever it
## is heading.

## How hard it blows. 1 is the strongest wind the weather can make.
@export_range(0.0, 5.0, 0.1) var strength: float = 2.0
## The push it starts with.
@export_range(0.0, 500.0, 5.0, "suffix:px/s") var first_gust: float = 90.0


# With the sails down there is nothing for the wind to blow into.
func _is_useful() -> bool:
	return ship.sail_level > 0


func _begin() -> void:
	ship.tail_wind = strength
	ship.velocity += Vector2.from_angle(ship.rotation) * first_gust


func _end() -> void:
	ship.tail_wind = 0.0
