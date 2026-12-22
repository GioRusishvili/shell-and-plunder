@tool
class_name Gangplank
extends Node2D
## A gangplank between a ship and the beach. The ship is drawn over its far end.

const HALF_WIDTH: float = 13.0
## How far apart the cross-bars are.
const BAR_SPACING: float = 17.0

var _beach_end: Vector2 = Vector2.ZERO
var _ship_end: Vector2 = Vector2(120.0, 0.0)


## Lays the plank between two spots, in this node's own space.
func lay(beach_end: Vector2, ship_end: Vector2) -> void:
	if beach_end.is_equal_approx(_beach_end) and ship_end.is_equal_approx(_ship_end):
		return
	_beach_end = beach_end
	_ship_end = ship_end
	queue_redraw()


func _draw() -> void:
	var along: Vector2 = _beach_end.direction_to(_ship_end)
	var across: Vector2 = along.orthogonal() * HALF_WIDTH
	var plank: PackedVector2Array = PackedVector2Array([_beach_end + across, _ship_end + across, _ship_end - across, _beach_end - across])
	var shadow: PackedVector2Array = PackedVector2Array()
	for corner: Vector2 in plank:
		shadow.append(corner + Vector2(4.0, 7.0))
	draw_colored_polygon(shadow, Palette.SHADOW)
	draw_colored_polygon(plank, Palette.WOOD)
	for i: int in range(1, floori(_beach_end.distance_to(_ship_end) / BAR_SPACING)):
		var at: Vector2 = _beach_end + along * BAR_SPACING * i
		draw_line(at + across, at - across, Palette.WOOD_DARK, 3.0, true)
	plank.append(plank[0])
	draw_polyline(plank, Palette.WOOD_DARK, 3.0, true)
