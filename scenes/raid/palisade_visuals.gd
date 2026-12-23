@tool
class_name PalisadeVisuals
extends Node2D
## Draws a row of sharpened stakes, tied together with a rope.

const STAKE: float = 7.5
const SPACING: float = 12.5

## Where the wall goes. Set by the palisade. The editor shows a short piece.
var line: PackedVector2Array = PackedVector2Array([Vector2(-50.0, 0.0), Vector2(0.0, -8.0), Vector2(50.0, 0.0)]):
	set(value):
		line = value
		queue_redraw()


func _draw() -> void:
	var stakes: PackedVector2Array = _get_stakes()
	for stake: Vector2 in stakes:
		draw_circle(stake + Vector2(6.0, 10.0), STAKE, Palette.SHADOW, true, -1.0, true)
	for stake: Vector2 in stakes:
		draw_circle(stake, STAKE, Palette.WOOD_DARK, true, -1.0, true)
		draw_circle(stake, STAKE - 2.0, Palette.WOOD, true, -1.0, true)
	draw_polyline(line, Palette.SAIL_SHADE, 2.5, true)
	for stake: Vector2 in stakes:  # the points, closer to us than the rope
		draw_circle(stake + Vector2(-1.0, -1.5), 2.6, Palette.SAIL, true, -1.0, true)


# Evenly along the line, whatever its corners.
func _get_stakes() -> PackedVector2Array:
	var stakes: PackedVector2Array = PackedVector2Array()
	var left_over: float = 0.0
	for i: int in range(1, line.size()):
		var length: float = line[i - 1].distance_to(line[i])
		while left_over <= length:
			stakes.append(line[i - 1].lerp(line[i], left_over / length))
			left_over += SPACING
		left_over -= length
	return stakes
