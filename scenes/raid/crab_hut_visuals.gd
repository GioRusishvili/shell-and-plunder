@tool
class_name CrabHutVisuals
extends Node2D
## Draws a crab's hut seen from above: a round straw roof, with the door toward +X and a shell on top.

const ROOF: float = 38.0


func _draw() -> void:
	draw_circle(Vector2(8.0, 13.0).rotated(-global_rotation), ROOF, Palette.SHADOW, true, -1.0, true)
	# The mat in front of the door.
	draw_rect(Rect2(ROOF - 8.0, -11.0, 22.0, 22.0), Palette.NAVY)
	draw_rect(Rect2(ROOF - 8.0, -11.0, 22.0, 22.0), Palette.NAVY_DARK, false, 2.5)
	draw_circle(Vector2.ZERO, ROOF, Palette.GOLD_DARK, true, -1.0, true)
	draw_circle(Vector2.ZERO, ROOF - 3.0, Palette.SAIL_SHADE, true, -1.0, true)
	for i: int in 20:  # straw
		var way: Vector2 = Vector2.from_angle(TAU * i / 20.0)
		draw_line(way * 13.0, way * (ROOF - 4.0 - 5.0 * (i % 2)), Palette.GOLD_DARK, 1.8, true)
	draw_circle(Vector2.ZERO, 24.0, Palette.WOOD_DARK, false, 2.0, true)
	draw_circle(Vector2.ZERO, 10.0, Palette.CRAB_DARK, true, -1.0, true)
	draw_circle(Vector2.ZERO, 8.0, Palette.CRAB, true, -1.0, true)
	draw_circle(Vector2(-2.0, -2.0), 3.0, Palette.CRAB_LIGHT, true, -1.0, true)
