@tool
class_name PalmArt
extends RefCounted
## Draws the palm trees that grow at the home cove and on the islands.

const LEAF_COUNT: int = 7
const LEAF_LENGTH: float = 64.0


## Draws one palm seen from above. Call it from the `_draw()` of `canvas`. `index` makes each
## palm look a little different, and `time` (in seconds) makes the leaves sway. With an `opacity`
## below 1 you can see what is under it.
static func draw_palm(canvas: CanvasItem, at: Vector2, index: int, time: float, opacity: float = 1.0) -> void:
	var sway: float = 0.06 * sin(time * 0.8 + index * 1.7)
	for layer: int in 2:  # a shadow first, then the leaves
		for i: int in LEAF_COUNT:
			var angle: float = TAU * i / LEAF_COUNT + index * 0.9 + sway
			var leaf: PackedVector2Array = _leaf(at + (Vector2(10.0, 14.0) if layer == 0 else Vector2.ZERO), angle)
			if layer == 0:
				canvas.draw_colored_polygon(leaf, Color(Palette.SHADOW, Palette.SHADOW.a * opacity))
				continue
			canvas.draw_colored_polygon(leaf, Color(Palette.LEAF if i % 2 == 0 else Palette.SHELL, opacity))
			leaf.append(leaf[0])
			canvas.draw_polyline(leaf, Color(Palette.TURTLE_OUTLINE, opacity), 2.0, true)
			canvas.draw_line(at, at + Vector2.from_angle(angle) * 54.0, Color(Palette.TURTLE_OUTLINE, opacity), 1.5, true)
	for i: int in 3:
		canvas.draw_circle(at + Vector2.from_angle(TAU * i / 3.0) * 6.0, 6.0, Color(Palette.WOOD_DARK, opacity), true, -1.0, true)


# A pointed leaf growing out of `at`.
static func _leaf(at: Vector2, angle: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in 9:
		var t: float = i / 8.0
		points.append(at + Vector2(LEAF_LENGTH * t, -11.0 * sin(PI * pow(t, 0.8))).rotated(angle))
	for i: int in range(7, 0, -1):
		var t: float = i / 8.0
		points.append(at + Vector2(LEAF_LENGTH * t, 11.0 * sin(PI * pow(t, 0.8))).rotated(angle))
	return points
