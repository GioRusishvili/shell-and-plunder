@tool
class_name HutArt
extends RefCounted
## Draws the shipwright's hut, at the home cove and on the islands.

const HALF_SIZE: Vector2 = Vector2(58.0, 66.0)


## Draws a thatched roof seen from above, with a pirate flag on top. Call it from the `_draw()` of
## `canvas`; `time` (in seconds) makes the flag flutter.
static func draw_hut(canvas: CanvasItem, at: Vector2, time: float) -> void:
	var half: Vector2 = HALF_SIZE
	canvas.draw_rect(Rect2(at - half + Vector2(8.0, 12.0), half * 2.0), Palette.SHADOW)
	var ridge_top: Vector2 = at + Vector2(0.0, -30.0)
	var ridge_bottom: Vector2 = at + Vector2(0.0, 30.0)
	var corners: Array[Vector2] = [at - half, at + Vector2(half.x, -half.y), at + half, at + Vector2(-half.x, half.y)]
	canvas.draw_colored_polygon(PackedVector2Array([corners[0], ridge_top, ridge_bottom, corners[3]]), Palette.SAIL)
	canvas.draw_colored_polygon(PackedVector2Array([corners[1], ridge_top, ridge_bottom, corners[2]]), Palette.SAIL_SHADE)
	canvas.draw_colored_polygon(PackedVector2Array([corners[0], corners[1], ridge_top]), Palette.SAIL_SHADE)
	canvas.draw_colored_polygon(PackedVector2Array([corners[3], corners[2], ridge_bottom]), Palette.SAIL_SHADE)
	for corner: Vector2 in [corners[0], corners[1]]:
		canvas.draw_line(corner, ridge_top, Palette.WOOD, 3.0, true)
	for corner: Vector2 in [corners[2], corners[3]]:
		canvas.draw_line(corner, ridge_bottom, Palette.WOOD, 3.0, true)
	canvas.draw_line(ridge_top, ridge_bottom, Palette.WOOD, 4.0, true)
	canvas.draw_rect(Rect2(at - half, half * 2.0), Palette.WOOD_DARK, false, 4.0)
	var flutter: float = 3.0 * sin(time * 5.0)
	canvas.draw_colored_polygon(PackedVector2Array([ridge_top, ridge_top + Vector2(34.0, 4.0 + flutter), ridge_top + Vector2(0.0, 16.0)]), Palette.PIRATE_RED)
	canvas.draw_circle(ridge_top, 4.5, Palette.WOOD_DARK, true, -1.0, true)
