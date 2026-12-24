@tool
class_name BombKetchVisuals
extends CrabShipVisuals
## Draws a bomb ketch: a navy-blue crab ship with a fat mortar on its bow.

const MORTAR: Vector2 = Vector2(30.0, 0.0)


# The mortar comes last, so that the sail doesn't hide it.
func _draw_sail() -> void:
	super()
	draw_circle(MORTAR, 17.0, Palette.WOOD_DARK, true, -1.0, true)
	draw_circle(MORTAR, 13.0, Palette.IRON, true, -1.0, true)
	draw_circle(MORTAR, 13.0, Palette.GOLD, false, 2.5, true)
	draw_circle(MORTAR, 7.0, Palette.INK, true, -1.0, true)
