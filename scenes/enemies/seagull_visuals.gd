@tool
class_name SeagullVisuals
extends Node2D
## Draws a seagull seen from above, with flying goggles and a red scarf. It faces +X.
##
## The bird is drawn `height` pixels further up the screen than its shadow, which stays on the water.
## The gull talks to this node only through these properties, so a sprite could replace the drawing.

const SPREAD_WING: Array[Vector2] = [Vector2(12.0, 6.0), Vector2(10.0, 34.0), Vector2(-4.0, 64.0), Vector2(-12.0, 38.0), Vector2(-10.0, 6.0)]
const FOLDED_WING: Array[Vector2] = [Vector2(12.0, 6.0), Vector2(0.0, 22.0), Vector2(-36.0, 28.0), Vector2(-24.0, 14.0), Vector2(-10.0, 6.0)]

## How high it flies, in pixels on the screen. Set by the gull.
var height: float = 90.0
## Coming down: the wings are folded back.
var is_swooping: bool = false
## It has found its spot: an exclamation mark.
var is_alarmed: bool = false
## It has bumped its head: spirals in its eyes.
var is_dizzy: bool = false
## It floats on the water, with stars around its head.
var is_afloat: bool = false:
	set(value):
		is_afloat = value
		z_index = -1 if value else 0  # below ships and coins

var _time: float = 0.0
var _fold: float = 0.0  # 0 = wings spread, 1 = folded back


func _ready() -> void:
	_time = randf() * 10.0


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	_fold = move_toward(_fold, 1.0 if is_swooping else 0.0, 7.0 * delta)
	queue_redraw()


func _draw() -> void:
	# Flapping, seen from above: the wings get shorter and longer.
	var flap: float = lerpf(0.82 + 0.18 * sin(_time * 11.0), 1.0, _fold)
	if is_afloat:
		flap = 0.7 + 0.05 * sin(_time * 3.0)  # hanging limp in the water
	# The higher the bird, the smaller and paler its shadow.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * lerpf(1.0, 0.75, clampf(height / 160.0, 0.0, 1.0)))
	for side: float in [-1.0, 1.0]:
		draw_colored_polygon(_wing_points(side, flap), Palette.SHADOW)
	draw_colored_polygon(_ellipse_points(Vector2(2.0, 0.0), Vector2(30.0, 10.0)), Palette.SHADOW)
	# "Up the screen" is the same direction for every gull, however it is turned.
	var up: Vector2 = Vector2(0.0, -height).rotated(-global_rotation)
	draw_set_transform(up, 0.0, Vector2.ONE * (1.0 + height / 600.0))
	_draw_tail()
	for side: float in [-1.0, 1.0]:
		_draw_wing(side, flap)
	_draw_shape(_ellipse_points(Vector2.ZERO, Vector2(25.0, 12.0)), Palette.GULL)
	_draw_scarf()
	_draw_head()
	draw_set_transform(Vector2.ZERO)
	if is_afloat:
		_draw_stars()
	if is_alarmed:
		MarkArt.draw_mark(self, "!", height + 45.0, _time)


func _draw_tail() -> void:
	_draw_shape(PackedVector2Array([Vector2(-20.0, -5.0), Vector2(-40.0, -11.0), Vector2(-37.0, 0.0), Vector2(-40.0, 11.0), Vector2(-20.0, 5.0)]), Palette.GULL)


func _draw_wing(side: float, flap: float) -> void:
	var wing: PackedVector2Array = _wing_points(side, flap)
	_draw_shape(wing, Palette.GULL_WING)
	# The dark tip: the outer half of the wing's outermost corner.
	draw_colored_polygon(PackedVector2Array([wing[2], wing[2].lerp(wing[1], 0.45), wing[2].lerp(wing[3], 0.6)]), Palette.INK)


# A scarf streaming behind its neck.
func _draw_scarf() -> void:
	var flutter: float = 4.0 * sin(_time * 14.0)
	draw_colored_polygon(PackedVector2Array([Vector2(12.0, -4.0), Vector2(-14.0, flutter - 5.0), Vector2(-10.0, flutter + 3.0), Vector2(12.0, 4.0)]), Palette.PIRATE_RED)
	draw_line(Vector2(14.0, -9.0), Vector2(14.0, 9.0), Palette.PIRATE_RED, 6.0, true)


func _draw_head() -> void:
	const HEAD: Vector2 = Vector2(25.0, 0.0)
	_draw_shape(PackedVector2Array([HEAD + Vector2(8.0, -4.5), HEAD + Vector2(25.0, 0.0), HEAD + Vector2(8.0, 4.5)]), Palette.GOLD, Palette.GOLD_DARK)
	_draw_shape(_ellipse_points(HEAD, Vector2(11.0, 10.5)), Palette.GULL)
	draw_line(HEAD + Vector2(1.0, -10.0), HEAD + Vector2(1.0, 10.0), Palette.WOOD_DARK, 3.0, true)  # the strap of the goggles
	for side: float in [-1.0, 1.0]:
		var eye: Vector2 = HEAD + Vector2(4.0, 5.0 * side)
		draw_circle(eye, 4.6, Palette.WHITE)
		draw_circle(eye, 4.6, Palette.WOOD_DARK, false, 2.0, true)
		if is_dizzy:
			var spiral: PackedVector2Array = PackedVector2Array()
			for i: int in 12:
				spiral.append(eye + Vector2.from_angle(i * 0.9 + _time * 9.0 * side) * (0.33 * i))
			draw_polyline(spiral, Palette.INK, 1.2, true)
		else:
			draw_circle(eye + Vector2(1.4, 0.0), 2.0, Palette.INK)


# Three stars going round over its head.
func _draw_stars() -> void:
	const HEAD: Vector2 = Vector2(25.0, 0.0)
	var up: Vector2 = Vector2(0.0, -16.0).rotated(-global_rotation)
	for i: int in 3:
		var angle: float = _time * 4.0 + TAU * i / 3.0
		var at: Vector2 = HEAD + up + Vector2(cos(angle) * 24.0, sin(angle) * 9.0).rotated(-global_rotation)
		var star: PackedVector2Array = PackedVector2Array()
		for corner: int in 10:
			star.append(at + Vector2.from_angle(TAU * corner / 10.0 - PI / 2.0 - global_rotation) * (8.0 if corner % 2 == 0 else 3.5))
		_draw_shape(star, Palette.GOLD, Palette.GOLD_DARK)


func _wing_points(side: float, flap: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in SPREAD_WING.size():
		points.append(SPREAD_WING[i].lerp(FOLDED_WING[i], _fold) * Vector2(1.0, side * flap))
	return points


func _draw_shape(points: PackedVector2Array, fill: Color, outline: Color = Palette.GULL_DARK) -> void:
	draw_colored_polygon(points, fill)
	var closed: PackedVector2Array = points.duplicate()
	closed.append(points[0])
	draw_polyline(closed, outline, 2.5, true)


func _ellipse_points(center: Vector2, radii: Vector2, segments: int = 24) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in segments:
		points.append(center + Vector2.from_angle(TAU * i / segments) * radii)
	return points
