@tool
class_name MarkArt
extends RefCounted
## Draws a sign hopping up and down over somebody's head: "?" for a crab that has lost sight of you,
## "!" for one that has just seen you.


## Call it from the `_draw()` of `canvas`. It is always upright, however the canvas is turned.
static func draw_mark(canvas: CanvasItem, mark: String, height: float, time: float) -> void:
	const FONT_SIZE: int = 46
	var font: Font = ThemeDB.fallback_font
	var at: Vector2 = Vector2(-font.get_string_size(mark, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x * 0.5, -height - 7.0 * absf(sin(time * 5.0)))
	canvas.draw_set_transform(Vector2.ZERO, -canvas.get_global_transform().get_rotation())
	canvas.draw_string_outline(font, at, mark, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, 12, Palette.INK)
	canvas.draw_string(font, at, mark, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, Palette.GOLD)
	canvas.draw_set_transform(Vector2.ZERO)
