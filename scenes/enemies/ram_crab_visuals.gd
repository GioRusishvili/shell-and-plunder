@tool
class_name RamCrabVisuals
extends CrabShipVisuals
## Draws a ram: a dark red crab ship with a long iron horn instead of cannons. The red lane of its rush lies on the water
## below it.

## How wide the lane is, to both sides. Set by the ship.
var lane_radius: float = 36.0
## Whether it is seeing stars. Set by the ship.
var is_dazed: bool = false

var _lane_progress: float = 0.0
var _lane_length: float = 0.0
var _is_lane_set: bool = false


## Shows where the rush will go. `progress` goes from 0 to 1; with a length of 0 there is no lane. While it isn't set, it is
## pale.
func show_lane(progress: float, length: float, is_set: bool) -> void:
	_lane_progress = progress
	_lane_length = length
	_is_lane_set = is_set


func _draw() -> void:
	if _lane_length > 0.0:
		draw_rect(Rect2(0.0, -lane_radius, _lane_length, lane_radius * 2.0), Color(Palette.PIRATE_RED, 0.25 if _is_lane_set else 0.1))
		draw_rect(Rect2(0.0, -lane_radius, _lane_length * _lane_progress, lane_radius * 2.0), Color(Palette.PIRATE_RED, 0.3))
		for side: float in [-1.0, 1.0]:
			draw_line(Vector2(0.0, lane_radius * side), Vector2(_lane_length, lane_radius * side), Color(Palette.PIRATE_RED, 1.0 if _is_lane_set else 0.45), 5.0 if _is_lane_set else 2.0, true)
	super()
	if is_dazed:
		StarArt.draw_stars(self, 70.0, 40.0, _time)


func _is_dizzy() -> bool:
	return is_dazed or super()


# No cannons: a horn, between the claws.
func _draw_cannons() -> void:
	var horn: PackedVector2Array = PackedVector2Array([Vector2(40.0, -15.0), Vector2(104.0, 0.0), Vector2(40.0, 15.0)])
	_draw_shape(horn, Palette.IRON_LIGHT, Palette.INK)
	draw_line(Vector2(46.0, -5.0), Vector2(88.0, -1.0), Palette.WHITE, 2.5, true)
	for x: float in [50.0, 64.0]:
		var half: float = 15.0 * (104.0 - x) / 64.0
		draw_line(Vector2(x, -half), Vector2(x, half), Palette.GOLD, 3.5, true)
