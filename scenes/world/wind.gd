class_name Wind
extends Node
## The wind over the sea: a direction and a strength that wander slowly.
##
## Every so often the wind picks a new direction and strength, then eases toward
## them over several seconds. Ships read get_vector() each physics frame to sail
## faster with the wind and slower against it; the HUD reads it to draw the wind
## arrow. Directions point where the wind blows *toward* (downwind).

@export_group("Strength")
## The weakest the wind gets (0 = dead calm, 1 = strongest).
@export_range(0.0, 1.0, 0.01) var min_strength: float = 0.25
## The strongest the wind gets.
@export_range(0.0, 1.0, 0.01) var max_strength: float = 1.0

@export_group("Changes")
## Shortest time between wind shifts.
@export_range(1.0, 120.0, 0.5, "suffix:s") var min_shift_interval: float = 8.0
## Longest time between wind shifts.
@export_range(1.0, 120.0, 0.5, "suffix:s") var max_shift_interval: float = 16.0
## The biggest turn the wind makes in one shift.
@export_range(0.0, 180.0, 1.0, "radians_as_degrees") var max_shift_angle: float = deg_to_rad(70.0)
## How quickly the wind eases toward a new direction and strength.
## 0.25 means it takes roughly 4 seconds to get most of the way there.
@export_range(0.01, 5.0, 0.01) var ease_rate: float = 0.25

## The direction the wind blows toward, as an angle in radians (0 = toward the right).
var angle: float = 0.0
## How strong the wind is right now, from 0 to 1.
var strength: float = 0.5

var _target_angle: float = 0.0
var _target_strength: float = 0.5
var _time_until_shift: float = 0.0


func _ready() -> void:
	angle = randf() * TAU
	strength = randf_range(min_strength, max_strength)
	_target_angle = angle
	_target_strength = strength
	_time_until_shift = randf_range(min_shift_interval, max_shift_interval)


func _physics_process(delta: float) -> void:
	_time_until_shift -= delta
	if _time_until_shift <= 0.0:
		_pick_new_target()
	var weight: float = 1.0 - exp(-ease_rate * delta)
	# lerp_angle takes the short way around the circle (e.g. 350° to 10° goes via 0°).
	angle = lerp_angle(angle, _target_angle, weight)
	strength = lerpf(strength, _target_strength, weight)


## The direction the wind blows toward, as a vector of length 1.
func get_direction() -> Vector2:
	return Vector2.from_angle(angle)


## The wind as one arrow: its direction scaled by its strength (length 0 to 1).
func get_vector() -> Vector2:
	return Vector2.from_angle(angle) * strength


func _pick_new_target() -> void:
	_target_angle = angle + randf_range(-max_shift_angle, max_shift_angle)
	_target_strength = randf_range(min_strength, max_strength)
	_time_until_shift = randf_range(min_shift_interval, max_shift_interval)
