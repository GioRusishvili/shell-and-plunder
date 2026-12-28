class_name PearlArt
extends RefCounted
## Draws the pearl of the kraken. It is on the Crab Admiral's crown, flies through the air and shines on the kraken's
## forehead, so it is drawn in one place.


## `glow` from 0 to 1 is how brightly it shines.
static func draw_pearl(canvas: CanvasItem, middle: Vector2, radius: float, glow: float = 0.0) -> void:
	if glow > 0.0:
		canvas.draw_circle(middle, radius * (1.6 + glow), Color(Palette.PEARL, 0.18 * glow), true, -1.0, true)
		canvas.draw_circle(middle, radius * (1.2 + 0.5 * glow), Color(Palette.PEARL, 0.3 * glow), true, -1.0, true)
	canvas.draw_circle(middle, radius, Palette.PEARL, true, -1.0, true)
	canvas.draw_circle(middle + Vector2(0.15, 0.2) * radius, radius * 0.7, Palette.PEARL_SHADE, true, -1.0, true)
	canvas.draw_circle(middle + Vector2(-0.05, -0.05) * radius, radius * 0.68, Palette.PEARL, true, -1.0, true)
	canvas.draw_circle(middle + Vector2(-0.35, -0.35) * radius, radius * 0.25, Palette.WHITE, true, -1.0, true)
