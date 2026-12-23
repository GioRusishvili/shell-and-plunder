@tool
class_name CrabSailorVisuals
extends Node2D
## Draws a crab sailor seen from above: a round crab with a sailor's cap and a cutlass. It faces +X.
##
## The sailor talks to this node only through these properties and show_blade(), so a sprite could replace the
## drawing.

const BODY: Vector2 = Vector2(13.0, 17.0)
## The cutlass goes from the claw to the tip, measured from the crab's middle.
const HAND: float = 19.0
const TIP: float = 52.0
## How wide the red warning on the ground is, to both sides.
const WARNING_ARC: float = 1.05

## How far the crab has walked, in pixels. The legs follow it. Set by the sailor.
var walked: float = 0.0
## Whether it has just seen somebody. Set by the sailor.
var is_alert: bool = false
## How far it has pulled back its cutlass, from 0 to 1. Set by the sailor.
var wind_up: float = 0.0
## How far the blow will reach. Set by the sailor.
var warning_reach: float = TIP
## Whether it lies on its back. Set by the sailor.
var is_out: bool = false
## How far it has dug itself into the sand, from 0 to 1. Set by the sailor.
var sinking: float = 0.0

var _time: float = 0.0
var _blade_angle: float = -1.0
var _sweep_start: float = -1.0
var _trail: float = 0.0


func _ready() -> void:
	_time = randf() * 10.0  # so they don't all move in step


## Where the cutlass points, where its sweep began, and how much of the trail in between to show (0 to 1).
func show_blade(angle: float, sweep_start: float, trail: float) -> void:
	_blade_angle = angle
	_sweep_start = sweep_start
	_trail = trail


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	if wind_up > 0.0:
		_draw_warning()
	var size: Vector2 = Vector2.ONE * (1.0 - sinking)
	if size.x <= 0.01:
		return
	draw_set_transform(Vector2(3.0, 6.0).rotated(-global_rotation), 0.0, size)  # always to the lower right
	_draw_ellipse(Vector2.ZERO, BODY + Vector2(5.0, 5.0), Palette.SHADOW)
	if is_out:
		draw_set_transform(Vector2.ZERO, 0.12 * sin(_time * 9.0), size)
		_draw_on_its_back()
		draw_set_transform(Vector2.ZERO)
		return
	# Trembling with effort before the blow.
	var tremble: Vector2 = Vector2(-4.0 * wind_up, 1.2 * wind_up * sin(_time * 60.0))
	draw_set_transform(tremble, 0.0, size)
	_draw_legs()
	BladeArt.draw_trail(self, _sweep_start, _blade_angle, HAND, TIP, _trail)
	_draw_claw(-signf(_blade_angle))
	BladeArt.draw_blade(self, _blade_angle, HAND, TIP)
	_draw_disc(Vector2.from_angle(_blade_angle) * HAND, 6.0, Palette.CRAB)
	_draw_eyes()
	_draw_ellipse(Vector2.ZERO, BODY, Palette.CRAB)
	_draw_outline(BODY)
	_draw_cap()
	draw_set_transform(Vector2.ZERO)
	if is_alert:
		_draw_alert()


# Where the blow will land. It fills up while the crab winds up.
func _draw_warning() -> void:
	var slice: PackedVector2Array = PackedVector2Array([Vector2.ZERO])
	var filled: PackedVector2Array = PackedVector2Array([Vector2.ZERO])
	for i: int in 13:
		var way: Vector2 = Vector2.from_angle(lerpf(-WARNING_ARC, WARNING_ARC, i / 12.0))
		slice.append(way * warning_reach)
		filled.append(way * maxf(warning_reach * wind_up, 1.0))
	draw_colored_polygon(slice, Color(Palette.PIRATE_RED, 0.18))
	draw_colored_polygon(filled, Color(Palette.PIRATE_RED, 0.25))


func _draw_legs() -> void:
	for side: float in [-1.0, 1.0]:
		for i: int in 3:
			var swing: float = 4.0 * sin(walked * 0.22 + i * 2.1 + side)
			var base: Vector2 = Vector2(7.0 - 7.0 * i, 13.0 * side)
			var foot: Vector2 = Vector2(9.0 - 10.0 * i + swing, 24.0 * side)
			draw_line(base, foot, Palette.CRAB_DARK, 4.0, true)


# The free claw, snapping.
func _draw_claw(side: float) -> void:
	if side == 0.0:
		side = 1.0
	var palm: Vector2 = Vector2(15.0, 16.0 * side)
	var open: float = 0.35 + 0.2 * sin(_time * 5.0)
	draw_line(Vector2(7.0, 11.0 * side), palm, Palette.CRAB_DARK, 5.0, true)
	for tip: float in [-1.0, 1.0]:
		draw_line(palm, palm + Vector2.from_angle(open * tip) * 10.0, Palette.CRAB_DARK, 6.0, true)
		draw_line(palm, palm + Vector2.from_angle(open * tip) * 9.0, Palette.CRAB, 3.5, true)
	_draw_disc(palm, 6.0, Palette.CRAB)


func _draw_eyes() -> void:
	for side: float in [-1.0, 1.0]:
		var eye: Vector2 = Vector2(18.0, 6.0 * side)
		draw_line(Vector2(9.0, 5.0 * side), eye, Palette.CRAB_DARK, 3.5, true)
		draw_circle(eye, 4.2, Palette.WHITE, true, -1.0, true)
		draw_circle(eye, 4.2, Palette.CRAB_DARK, false, 1.4, true)
		draw_circle(eye + Vector2(1.4, 0.0), 2.0, Palette.INK, true, -1.0, true)


func _draw_cap() -> void:
	_draw_disc(Vector2(-2.0, 0.0), 10.0, Palette.WHITE)
	draw_circle(Vector2(-2.0, 0.0), 10.0, Palette.NAVY, false, 3.0, true)
	draw_circle(Vector2(-2.0, 0.0), 3.0, Palette.PIRATE_RED, true, -1.0, true)


func _draw_on_its_back() -> void:
	for side: float in [-1.0, 1.0]:
		for i: int in 3:
			var foot: Vector2 = Vector2(9.0 - 9.0 * i + 3.0 * sin(_time * 16.0 + i * 2.0), 21.0 * side)
			draw_line(Vector2(6.0 - 6.0 * i, 11.0 * side), foot, Palette.CRAB_DARK, 4.0, true)
	_draw_ellipse(Vector2.ZERO, BODY, Palette.CRAB_LIGHT)
	_draw_outline(BODY)
	for x: float in [-6.0, 0.0]:
		draw_line(Vector2(x, -10.0), Vector2(x, 10.0), Palette.CRAB, 1.8, true)
	for side: float in [-1.0, 1.0]:
		var eye: Vector2 = Vector2(17.0, 6.0 * side)
		draw_circle(eye, 5.0, Palette.WHITE, true, -1.0, true)
		draw_circle(eye, 5.0, Palette.CRAB_DARK, false, 1.4, true)
		var spiral: PackedVector2Array = PackedVector2Array()
		for i: int in 12:
			spiral.append(eye + Vector2.from_angle(_time * 7.0 + i * 0.8) * (0.32 * i))
		draw_polyline(spiral, Palette.INK, 1.2, true)


# An exclamation mark over the head: up on the screen, whichever way the crab faces.
func _draw_alert() -> void:
	var hop: float = 4.0 * absf(sin(_time * 10.0))
	draw_set_transform(Vector2(0.0, -36.0 - hop).rotated(-global_rotation), -global_rotation)
	for part: Array in [[Palette.INK, 9.0], [Palette.GOLD, 5.0]]:
		draw_line(Vector2(0.0, -14.0), Vector2(0.0, -3.0), part[0], part[1], true)
		draw_circle(Vector2(0.0, 6.0), part[1] * 0.6, part[0], true, -1.0, true)
	draw_set_transform(Vector2.ZERO)


func _draw_outline(radii: Vector2) -> void:
	var rim: PackedVector2Array = _ellipse(Vector2.ZERO, radii)
	rim.append(rim[0])
	draw_polyline(rim, Palette.CRAB_DARK, 2.0, true)


func _draw_disc(center: Vector2, radius: float, fill: Color) -> void:
	draw_circle(center, radius, fill)
	draw_circle(center, radius, Palette.CRAB_DARK, false, 1.8, true)


func _draw_ellipse(center: Vector2, radii: Vector2, fill: Color) -> void:
	draw_colored_polygon(_ellipse(center, radii), fill)


func _ellipse(center: Vector2, radii: Vector2) -> PackedVector2Array:
	const SEGMENTS: int = 24
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in SEGMENTS:
		points.append(center + Vector2.from_angle(TAU * i / SEGMENTS) * radii)
	return points
