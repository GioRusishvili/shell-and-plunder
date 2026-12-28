class_name SweepMark
extends Node2D
## Shows on the water what an arm is about to sweep over: a red fan that fills up from the side where the arm starts.

const POINTS: int = 24

## How long the arm is.
var reach: float = 330.0
## The arm starts here and ends there, in radians.
var from_angle: float = 0.0
var to_angle: float = 1.0

var _countdown: float = 0.0


## `countdown` goes from 0 to 1. At 1, here it comes.
func show_countdown(countdown: float) -> void:
	_countdown = countdown
	queue_redraw()


func _draw() -> void:
	var outline: PackedVector2Array = _make_fan(to_angle)
	draw_colored_polygon(outline, Color(Palette.PIRATE_RED, 0.16))
	if _countdown > 0.02:
		draw_colored_polygon(_make_fan(lerpf(from_angle, to_angle, _countdown)), Color(Palette.PIRATE_RED, 0.22))
	outline.append(outline[0])
	draw_polyline(outline, Color(Palette.PIRATE_RED, 0.9), 3.0, true)


# A piece of a cake.
func _make_fan(end: float) -> PackedVector2Array:
	var fan: PackedVector2Array = PackedVector2Array([Vector2.ZERO])
	for i: int in POINTS + 1:
		fan.append(Vector2.from_angle(lerpf(from_angle, end, float(i) / POINTS)) * reach)
	return fan
