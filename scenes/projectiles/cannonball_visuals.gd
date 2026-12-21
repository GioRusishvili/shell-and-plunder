@tool
class_name CannonballVisuals
extends Node2D
## Draws a cannonball seen from above: a round shadow on the water, and the iron ball
## raised above it. The ball rises and falls in an arc during its flight, so it looks
## like it is flying through the air even though the game is flat.

## Radius of the iron ball.
@export_range(1.0, 40.0, 0.5, "suffix:px") var radius: float = 8.5:
	set(value):
		radius = value
		queue_redraw()
## How high the ball gets at the top of its arc (drawn as an upward offset).
@export_range(0.0, 100.0, 1.0, "suffix:px") var arc_height: float = 16.0:
	set(value):
		arc_height = value
		queue_redraw()

## How far through its flight the ball is, from 0 (just fired) to 1 (landing).
var flight_progress: float = 0.0:
	set(value):
		flight_progress = value
		queue_redraw()


func _draw() -> void:
	# A parabola: 0 at both ends, 1 in the middle of the flight.
	var height_ratio: float = 4.0 * flight_progress * (1.0 - flight_progress)
	var height: float = arc_height * height_ratio
	# The shadow stays on the water and gets smaller and fainter as the ball rises.
	var shadow_scale: float = lerpf(1.0, 0.7, height_ratio)
	var shadow: PackedVector2Array = PackedVector2Array()
	for i: int in 16:
		var a: float = TAU * i / 16.0
		shadow.append(Vector2(cos(a) * radius, sin(a) * radius * 0.55) * shadow_scale + Vector2(0.0, 2.0))
	draw_colored_polygon(shadow, Color(Palette.SHADOW, lerpf(0.35, 0.2, height_ratio)))
	# The ball, lifted by its height and a little bigger when closer to the camera.
	var center: Vector2 = Vector2(0.0, -height)
	var r: float = radius * (1.0 + 0.15 * height_ratio)
	draw_circle(center, r, Palette.IRON)
	draw_circle(center, r, Palette.INK, false, 1.5, true)
	draw_circle(center + Vector2(-0.35, -0.35) * r, r * 0.35, Palette.IRON_LIGHT)
