@tool
class_name Rope
extends Node2D
## The rope the crew hauls Captain Snap back with.

var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2(120.0, 0.0)


## Spans the rope between two spots, in this node's own space.
func span(from: Vector2, to: Vector2) -> void:
	_from = from
	_to = to
	queue_redraw()


func _draw() -> void:
	draw_line(_from, _to, Palette.WOOD_DARK, 5.0, true)
	draw_line(_from, _to, Palette.SAIL_SHADE, 2.5, true)
