class_name SeaCurrent
extends Node
## The current around the edge of the map. Inside `radius` the sea is calm. Beyond it, the
## water runs back toward the middle, faster the farther out you go, until no ship can sail
## against it. It works like a wall, but a soft one.
##
## Ships read get_current() each physics frame, just as they read the wind.

## Distance from the middle, the point (0, 0), at which the current begins.
@export_range(0.0, 20000.0, 10.0, "suffix:px") var radius: float = 4400.0
## How much farther out it reaches its full speed.
@export_range(1.0, 5000.0, 10.0, "suffix:px") var width: float = 800.0
## Full speed. Keep it above the fastest ship: a fully upgraded one with the wind behind it
## makes about 440 px/s.
@export_range(0.0, 2000.0, 10.0, "suffix:px/s") var max_speed: float = 550.0


## The current at a spot in the world, in pixels per second.
func get_current(at: Vector2) -> Vector2:
	var strength: float = clampf((at.length() - radius) / width, 0.0, 1.0)
	return -at.normalized() * strength * max_speed
