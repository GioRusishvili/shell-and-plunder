class_name AirMeter
extends Node2D
## The air that is left under water, as a row of bubbles over the ship. They shrink and pop one after
## another, and the last one trembles. At the surface there is nothing to see.

const BUBBLES: int = 5
const BUBBLE_RADIUS: float = 9.0
const SPACING: float = 24.0
const HEIGHT: float = 112.0

var _air: float = 1.0
var _time: float = 0.0


## `air` goes from 0 to 1. Call it every frame.
func show_air(air: float, is_under: bool) -> void:
	_air = air
	visible = is_under


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	# Turned back by as much as the ship is turned, so the row is always upright.
	draw_set_transform(Vector2.ZERO, -global_rotation)
	var bubbles_left: float = _air * BUBBLES
	for i: int in BUBBLES:
		var at: Vector2 = Vector2((i - (BUBBLES - 1) * 0.5) * SPACING, -HEIGHT + 2.0 * sin(_time * 4.0 + i))
		draw_circle(at, BUBBLE_RADIUS, Color(Palette.INK, 0.18))
		var fill: float = clampf(bubbles_left - i, 0.0, 1.0)
		if fill <= 0.0:
			continue
		if bubbles_left < 1.0:
			at.x += 2.5 * sin(_time * 40.0)
		var radius: float = BUBBLE_RADIUS * sqrt(fill)  # sqrt: half the air is half the area
		draw_circle(at, radius, Palette.FOAM, true, -1.0, true)
		draw_circle(at, radius, Palette.PIRATE_RED if bubbles_left < 1.0 else Palette.OCEAN_DEEP, false, 2.5, true)
		draw_circle(at + Vector2(-0.35, -0.35) * radius, radius * 0.25, Palette.WHITE)
