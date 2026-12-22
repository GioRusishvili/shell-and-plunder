@tool
class_name ShipwrightVisuals
extends Node2D
## Draws the shipwright's yard: the hut from the home cove, planks and a half-built boat.

var _time: float = 0.0


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 118.0, Palette.SAND, true, -1.0, true)
	HutArt.draw_hut(self, Vector2(-34.0, 0.0), _time)
	# A little boat on the stocks.
	var hull: PackedVector2Array = PackedVector2Array()
	for i: int in 24:
		var angle: float = TAU * i / 24.0
		hull.append(Vector2(68.0, -14.0) + Vector2(20.0 * cos(angle), 42.0 * sin(angle)))
	draw_colored_polygon(hull, Palette.WOOD)
	for y: float in [-36.0, -14.0, 8.0]:
		draw_line(Vector2(52.0, y), Vector2(84.0, y), Palette.WOOD_DARK, 4.0, true)
	hull.append(hull[0])
	draw_polyline(hull, Palette.WOOD_DARK, 4.0, true)
	# Planks waiting to be used.
	for i: int in 3:
		var plank: Rect2 = Rect2(38.0 + 3.0 * i, 46.0 + 11.0 * i, 56.0, 8.0)
		draw_rect(plank, Palette.WOOD)
		draw_rect(plank, Palette.WOOD_DARK, false, 2.0)
