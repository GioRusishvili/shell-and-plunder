@tool
class_name PuzzledArt
extends RefCounted
## Draws a question mark hopping up and down, for crabs that have lost sight of you.


## Call it from the `_draw()` of `canvas`. It is always upright, however the canvas is turned.
static func draw_question_mark(canvas: CanvasItem, height: float, time: float) -> void:
	const FONT_SIZE: int = 46
	var font: Font = ThemeDB.fallback_font
	var at: Vector2 = Vector2(-font.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x * 0.5, -height - 7.0 * absf(sin(time * 5.0)))
	canvas.draw_set_transform(Vector2.ZERO, -canvas.get_global_transform().get_rotation())
	canvas.draw_string_outline(font, at, "?", HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, 12, Palette.INK)
	canvas.draw_string(font, at, "?", HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, Palette.GOLD)
	canvas.draw_set_transform(Vector2.ZERO)
