@tool
class_name BladeArt
extends RefCounted
## Draws a cutlass and the trail behind it, for everybody who has one. Call it from the `_draw()` of
## `canvas`. The blade goes round the canvas's origin: `hand` and `tip` are how far away it begins and ends.


static func draw_blade(canvas: CanvasItem, angle: float, hand: float, tip: float) -> void:
	var way: Vector2 = Vector2.from_angle(angle)
	var across: Vector2 = way.orthogonal()
	var hilt: float = hand + 5.0
	var blade: PackedVector2Array = PackedVector2Array([
		way * hilt - across * 2.5,
		way * lerpf(hilt, tip, 0.5) - across * 1.5,
		way * tip + across * 4.0,
		way * lerpf(hilt, tip, 0.57) + across * 5.0,
		way * hilt + across * 3.0,
	])
	canvas.draw_colored_polygon(blade, Palette.GULL)
	blade.append(blade[0])
	canvas.draw_polyline(blade, Palette.IRON, 1.5, true)
	canvas.draw_line(way * (hand - 5.0), way * hilt, Palette.WOOD_DARK, 4.5, true)
	canvas.draw_line(way * hilt - across * 6.0, way * hilt + across * 6.0, Palette.GOLD, 3.5, true)


## The air the blade has just cut: a crescent, thin where the sweep began and wide at the blade.
static func draw_trail(canvas: CanvasItem, from: float, to: float, hand: float, tip: float, opacity: float) -> void:
	const SEGMENTS: int = 14
	if opacity <= 0.0 or absf(to - from) < 0.05:
		return
	var outer: PackedVector2Array = PackedVector2Array()
	var inner: PackedVector2Array = PackedVector2Array()
	for i: int in SEGMENTS + 1:
		var share: float = float(i) / SEGMENTS
		var way: Vector2 = Vector2.from_angle(lerpf(from, to, share))
		outer.append(way * tip)
		inner.append(way * lerpf(tip - 1.0, hand + 12.0, share))
	inner.reverse()
	outer.append_array(inner)
	canvas.draw_colored_polygon(outer, Color(Palette.WHITE, 0.55 * opacity))
