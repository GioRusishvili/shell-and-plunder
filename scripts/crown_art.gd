class_name CrownArt
extends RefCounted
## Draws the Crab Admiral's crown. The sea chart, the minimap and the admiral's island all show it, so it is
## drawn in one place.


## `size` is about half of the crown's width.
static func draw_crown(canvas: CanvasItem, middle: Vector2, size: float) -> void:
	var outline: PackedVector2Array = PackedVector2Array()
	for corner: Vector2 in [Vector2(-1.0, 0.7), Vector2(-1.0, -0.6), Vector2(-0.45, 0.0), Vector2(0.0, -0.85), Vector2(0.45, 0.0), Vector2(1.0, -0.6), Vector2(1.0, 0.7)]:
		outline.append(middle + corner * size)
	canvas.draw_colored_polygon(outline, Palette.GOLD)
	outline.append(outline[0])
	canvas.draw_polyline(outline, Palette.WOOD_DARK, maxf(size * 0.2, 1.5), true)
	canvas.draw_circle(middle + Vector2(0.0, 0.25) * size, size * 0.33, Palette.WOOD_DARK, true, -1.0, true)
	PearlArt.draw_pearl(canvas, middle + Vector2(0.0, 0.25) * size, size * 0.25)
