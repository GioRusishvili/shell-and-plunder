@tool
class_name CrownRow
extends Control
## A row of crowns, one for every time the Crab Admiral was beaten. It makes itself as wide as it needs to be.

const SPACING: float = 40.0
const CROWN_SIZE: float = 16.0
## More than this many don't fit. The number beside the row tells the rest.
const MOST: int = 6

@export_range(0, 100, 1) var crowns: int = 1:
	set(value):
		crowns = value
		custom_minimum_size = Vector2(SPACING * mini(crowns, MOST), 40.0)
		queue_redraw()


func _draw() -> void:
	for i: int in mini(crowns, MOST):
		CrownArt.draw_crown(self, Vector2(SPACING * (i + 0.5), size.y * 0.5), CROWN_SIZE)
