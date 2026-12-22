@tool
class_name LevelPips
extends Control
## A row of dots showing how many levels of something are owned: gold for owned, hollow for
## still to buy. Call show_level().

const PIP_RADIUS: float = 7.0
const PIP_SPACING: float = 22.0

var _level: int = 2  # these two are what the editor shows
var _max_level: int = 5


func show_level(level: int, max_level: int) -> void:
	_level = level
	_max_level = max_level
	custom_minimum_size = Vector2(PIP_SPACING * max_level, PIP_RADIUS * 2.0 + 6.0)
	queue_redraw()


func _draw() -> void:
	for i: int in _max_level:
		var center: Vector2 = Vector2(PIP_SPACING * (i + 0.5), size.y * 0.5)
		if i < _level:
			draw_circle(center, PIP_RADIUS, Palette.GOLD, true, -1.0, true)
			draw_circle(center, PIP_RADIUS, Palette.GOLD_DARK, false, 2.5, true)
		else:
			draw_circle(center, PIP_RADIUS, Color(Palette.INK, 0.12), true, -1.0, true)
			draw_circle(center, PIP_RADIUS, Color(Palette.INK, 0.35), false, 2.0, true)
