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

## Which kind of shot to draw.
var look: Shot.Look = Shot.Look.BALL:
	set(value):
		look = value
		queue_redraw()

const GRAPE_SIZE: float = 0.6

## How far through its flight the ball is, from 0 (just fired) to 1 (landing).
var flight_progress: float = 0.0:
	set(value):
		flight_progress = value
		queue_redraw()


## How big it is, compared with an ordinary cannonball.
func get_size() -> float:
	return GRAPE_SIZE if look == Shot.Look.GRAPE else 1.0


func _draw() -> void:
	if look == Shot.Look.CHAIN:
		_draw_chain_shot()
	else:
		_draw_ball(Vector2.ZERO, radius * get_size(), look == Shot.Look.FIRE)


# Two smaller balls that spin around each other on a chain.
func _draw_chain_shot() -> void:
	const TURNS: float = 2.5
	const LINKS: int = 5
	var arm: Vector2 = Vector2.from_angle(flight_progress * TURNS * TAU) * radius * 1.7
	_draw_ball(-arm, radius * 0.75, false)
	_draw_ball(arm, radius * 0.75, false)
	var lift: Vector2 = Vector2(0.0, -arc_height * 4.0 * flight_progress * (1.0 - flight_progress))
	for i: int in LINKS:
		var at: Vector2 = arm * lerpf(-0.6, 0.6, float(i) / (LINKS - 1)) + lift
		draw_circle(at, 3.0, Palette.IRON_LIGHT, false, 2.0, true)


# `at` is its place on the water; the arc lifts the ball above it.
func _draw_ball(at: Vector2, size: float, is_on_fire: bool) -> void:
	# A parabola: 0 at both ends, 1 in the middle of the flight.
	var height_ratio: float = 4.0 * flight_progress * (1.0 - flight_progress)
	var height: float = arc_height * height_ratio
	# The shadow stays on the water and gets smaller and fainter as the ball rises.
	var shadow_scale: float = lerpf(1.0, 0.7, height_ratio)
	var shadow: PackedVector2Array = PackedVector2Array()
	for i: int in 16:
		var a: float = TAU * i / 16.0
		shadow.append(at + Vector2(cos(a) * size, sin(a) * size * 0.55) * shadow_scale + Vector2(0.0, 2.0))
	draw_colored_polygon(shadow, Color(Palette.SHADOW, lerpf(0.35, 0.2, height_ratio)))
	# The ball, lifted by its height and a little bigger when closer to the camera.
	var center: Vector2 = at + Vector2(0.0, -height)
	var r: float = size * (1.0 + 0.15 * height_ratio)
	if is_on_fire:
		var flicker: float = 0.15 * sin(flight_progress * 60.0)
		draw_circle(center, r * (1.9 + flicker), Color(Palette.PIRATE_RED, 0.55))
		draw_circle(center, r * (1.45 - flicker), Palette.CRAB)
		draw_circle(center, r * 1.1, Palette.GOLD)
		draw_circle(center, r * 0.6, Palette.IRON)
		return
	draw_circle(center, r, Palette.IRON)
	draw_circle(center, r, Palette.INK, false, 1.5, true)
	draw_circle(center + Vector2(-0.35, -0.35) * r, r * 0.35, Palette.IRON_LIGHT)
