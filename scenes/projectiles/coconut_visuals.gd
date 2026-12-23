@tool
class_name CoconutVisuals
extends CannonballVisuals
## Draws a coconut in the air: brown and hairy, spinning, with three dark dots like a face.


## Also for whoever holds one.
static func draw_coconut(canvas: CanvasItem, center: Vector2, size: float, turn: float) -> void:
	canvas.draw_circle(center, size, Palette.WOOD_DARK, true, -1.0, true)
	canvas.draw_circle(center + Vector2(-0.2, -0.25) * size, size * 0.7, Palette.WOOD, true, -1.0, true)
	for i: int in 8:  # hair
		var way: Vector2 = Vector2.from_angle(TAU * i / 8.0 + turn)
		canvas.draw_line(center + way * size * 0.8, center + way * size * 1.15, Palette.WOOD_DARK, 1.5, true)
	for i: int in 3:
		canvas.draw_circle(center + Vector2.from_angle(TAU * i / 3.0 + turn) * size * 0.36, size * 0.16, Palette.INK, true, -1.0, true)


func _draw() -> void:
	var height_ratio: float = 4.0 * flight_progress * (1.0 - flight_progress)
	draw_circle(Vector2(2.0, 4.0), radius * lerpf(1.0, 0.75, height_ratio), Palette.SHADOW, true, -1.0, true)
	draw_coconut(self, Vector2(0.0, -arc_height * height_ratio), radius * (1.0 + 0.2 * height_ratio), flight_progress * 9.0)
