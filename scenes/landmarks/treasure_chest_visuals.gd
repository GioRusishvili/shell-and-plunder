@tool
class_name TreasureChestVisuals
extends Node2D
## Draws a wooden chest with gold bands on a patch of sand. Open, it shows an empty inside.

@export var is_open: bool = false:
	set(value):
		is_open = value
		queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 50.0, Palette.SAND, true, -1.0, true)
	draw_rect(Rect2(-25.0, -13.0, 60.0, 42.0), Palette.SHADOW)
	var box: Rect2 = Rect2(-30.0, -20.0, 60.0, 40.0)
	draw_rect(box, Palette.WOOD)
	if is_open:
		draw_rect(box.grow(-6.0), Palette.WOOD_DARK)
		draw_rect(Rect2(-30.0, -38.0, 60.0, 16.0), Palette.WOOD)  # the lid, tipped back
		draw_rect(Rect2(-30.0, -38.0, 60.0, 16.0), Palette.WOOD_DARK, false, 3.0)
	else:
		draw_line(Vector2(-30.0, -2.0), Vector2(30.0, -2.0), Palette.WOOD_DARK, 3.0)
		for x: float in [-18.0, 18.0]:
			draw_line(Vector2(x, -20.0), Vector2(x, 20.0), Palette.GOLD, 6.0)
		draw_circle(Vector2(0.0, -1.0), 7.0, Palette.GOLD, true, -1.0, true)
		draw_circle(Vector2(0.0, -1.0), 7.0, Palette.GOLD_DARK, false, 2.0, true)
	draw_rect(box, Palette.WOOD_DARK, false, 3.0)
