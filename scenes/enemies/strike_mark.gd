class_name StrikeMark
extends Node2D
## Shows on the water where a seagull or a mortar shot will come down: a shadow that gets darker, and a ring that closes
## in on it. White: somebody is still taking aim. Red: the spot is fixed, get out of there!
##
## A gull's mark is Top Level (see the Inspector), so it stays where it is put, wherever its gull flies.

## Everything inside this circle gets hit. When the ring has closed in on it, it is too late.
var radius: float = 24.0
## How big the ring is at first, compared with the circle.
var ring_scale: float = 4.0

var _countdown: float = 0.0
var _is_locked: bool = false
var _time: float = 0.0


## `countdown` goes from 0 to 1.
func show_countdown(countdown: float, is_locked: bool) -> void:
	_countdown = countdown
	_is_locked = is_locked


func _process(delta: float) -> void:
	_time += delta
	if visible:
		queue_redraw()


func _draw() -> void:
	const DASHES: int = 6
	var color: Color = Palette.PIRATE_RED if _is_locked else Palette.WHITE
	draw_circle(Vector2.ZERO, radius, Color(Palette.INK, lerpf(0.1, 0.45, _countdown)))
	draw_circle(Vector2.ZERO, radius, Color(color, 0.9), false, 3.0, true)
	var ring: float = radius * lerpf(ring_scale, 1.0, _countdown)
	for i: int in DASHES:
		var start: float = TAU * i / DASHES + _time * 1.5
		draw_arc(Vector2.ZERO, ring, start, start + TAU / DASHES * 0.6, 10, color, 5.0, true)
