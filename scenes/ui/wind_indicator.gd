@tool
class_name WindIndicator
extends Control
## A round compass badge with an arrow that points where the wind blows, plus a label
## naming how strong it is. Call show_wind() to update it.

const BADGE_RADIUS: float = 46.0
## A wind weaker than each limit gets the name at the same position; anything
## stronger than the last limit is a gale.
const STRENGTH_LIMITS: Array[float] = [0.4, 0.65, 0.85]
const STRENGTH_NAMES: Array[String] = ["Light breeze", "Fresh breeze", "Strong wind", "Gale!"]
const ARROW_COLOR: Color = Palette.OCEAN_DEEP

var _direction: Vector2 = Vector2.RIGHT
var _strength: float = 0.6

@onready var _label: Label = $StrengthLabel


## Shows a wind blowing toward `direction` (length 1) with `strength` from 0 to 1.
func show_wind(direction: Vector2, strength: float) -> void:
	_direction = direction
	_strength = strength
	_label.text = STRENGTH_NAMES[_strength_level(strength)]
	queue_redraw()


func _strength_level(strength: float) -> int:
	var level: int = 0
	for limit: float in STRENGTH_LIMITS:
		if strength >= limit:
			level += 1
	return level


func _draw() -> void:
	var center: Vector2 = Vector2(size.x * 0.5, BADGE_RADIUS + 4.0)
	# The badge: a cream disc with a wooden rim, like a ship's compass.
	draw_circle(center + Vector2(0.0, 3.0), BADGE_RADIUS, Color(0.0, 0.0, 0.0, 0.18))  # soft shadow
	draw_circle(center, BADGE_RADIUS, Palette.SAIL)
	draw_circle(center, BADGE_RADIUS, Palette.WOOD_DARK, false, 4.0, true)
	for i: int in 4:  # compass ticks: east, south, west, north
		var tick: Vector2 = Vector2.from_angle(i * PI / 2.0)
		draw_line(center + tick * (BADGE_RADIUS - 10.0), center + tick * (BADGE_RADIUS - 4.0), Palette.WOOD_DARK, 3.0, true)

	# The arrow points where the wind blows: longer and thicker in stronger wind.
	var half_length: float = lerpf(16.0, 26.0, _strength)
	var tip: Vector2 = center + _direction * half_length
	var tail: Vector2 = center - _direction * half_length
	var side: Vector2 = _direction.orthogonal()
	draw_line(tail, tip - _direction * 8.0, ARROW_COLOR, lerpf(4.0, 7.0, _strength), true)
	var head: PackedVector2Array = PackedVector2Array([
		tip, tip - _direction * 14.0 + side * 10.0, tip - _direction * 14.0 - side * 10.0,
	])
	draw_colored_polygon(head, ARROW_COLOR)
	head.append(tip)
	draw_polyline(head, ARROW_COLOR, 1.5, true)  # smooths the arrowhead's edges

	# Little gust lines behind the arrow: one more for each strength level.
	var gusts: int = _strength_level(_strength) + 1
	for i: int in gusts:
		var start: Vector2 = tail - _direction * 4.0 + side * (i - (gusts - 1) * 0.5) * 9.0
		draw_line(start, start - _direction * 8.0, ARROW_COLOR, 2.5, true)
