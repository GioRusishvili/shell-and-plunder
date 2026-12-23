@tool
class_name CaptainSnapVisuals
extends Node2D
## Draws Captain Snap seen from above: a small turtle with a black tricorn hat and a cutlass. Snap faces +X.
##
## The captain talks to this node only through these properties and show_blade(), so a sprite could replace the drawing.

const SHELL_RADII: Vector2 = Vector2(17.0, 15.0)
const OUTLINE: Color = Palette.TURTLE_OUTLINE
## Where the feet are when Snap stands still, on one side.
const FRONT_FOOT: Vector2 = Vector2(10.0, 14.0)
const BACK_FOOT: Vector2 = Vector2(-12.0, 12.0)
## How far the feet swing to the front and back.
const SWING: float = 7.0
## The cutlass goes from the hand to the tip, measured from Snap's middle.
const HAND: float = 20.0
const TIP: float = 60.0

## 1 is as big as Snap is ashore. Set by the captain.
var size: float = 1.0
## How many steps Snap has made so far. Set by the captain; the feet follow it.
var steps: float = 0.0
## How fast Snap goes, from 0 (standing) to 1 (top speed). Set by the captain.
var pace: float = 0.0

var _time: float = 0.0
var _blade_angle: float = -1.3
var _sweep_start: float = -1.3
var _trail: float = 0.0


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
	var swing: float = sin(steps * PI) * pace
	# The body sways from side to side while walking, and breathes while standing.
	var sway: float = 0.09 * swing
	var breath: float = 1.0 + 0.025 * sin(_time * 2.6) * (1.0 - pace)
	var shadow_offset: Vector2 = Vector2(3.0, 6.0).rotated(-global_rotation)  # always to the lower right
	draw_set_transform(shadow_offset, 0.0, Vector2.ONE * size)
	_draw_ellipse(Vector2(2.0, 0.0), SHELL_RADII + Vector2(5.0, 3.0), Palette.SHADOW)
	draw_set_transform(Vector2.ZERO, sway, Vector2.ONE * size * breath)
	for side: float in [-1.0, 1.0]:
		# Like all turtles, Snap moves the front foot of one side together with the back foot of the other.
		_draw_disc(FRONT_FOOT * Vector2(1.0, side) + Vector2(SWING * swing * side, 0.0), 5.5, Palette.TURTLE_SKIN)
		_draw_disc(BACK_FOOT * Vector2(1.0, side) - Vector2(SWING * swing * side, 0.0), 5.0, Palette.TURTLE_SKIN)
	draw_colored_polygon(PackedVector2Array([Vector2(-15.0, -4.0), Vector2(-24.0, 2.0 * swing), Vector2(-15.0, 4.0)]), Palette.TURTLE_SKIN)
	_draw_trail()
	_draw_cutlass()
	_draw_head()
	_draw_shell()
	_draw_hat()
	draw_set_transform(Vector2.ZERO)


# The air the blade has just cut: a crescent, thin where the sweep began and wide at the blade.
func _draw_trail() -> void:
	const SEGMENTS: int = 14
	if _trail <= 0.0 or absf(_blade_angle - _sweep_start) < 0.05:
		return
	var outer: PackedVector2Array = PackedVector2Array()
	var inner: PackedVector2Array = PackedVector2Array()
	for i: int in SEGMENTS + 1:
		var share: float = float(i) / SEGMENTS
		var way: Vector2 = Vector2.from_angle(lerpf(_sweep_start, _blade_angle, share))
		outer.append(way * TIP)
		inner.append(way * lerpf(TIP - 1.0, HAND + 12.0, share))
	inner.reverse()
	outer.append_array(inner)
	draw_colored_polygon(outer, Color(Palette.WHITE, 0.55 * _trail))


func _draw_cutlass() -> void:
	var way: Vector2 = Vector2.from_angle(_blade_angle)
	var across: Vector2 = way.orthogonal()
	var hilt: float = HAND + 5.0
	var blade: PackedVector2Array = PackedVector2Array([
		way * hilt - across * 2.5,
		way * (hilt + 18.0) - across * 1.5,
		way * TIP + across * 4.0,
		way * (hilt + 20.0) + across * 5.0,
		way * hilt + across * 3.0,
	])
	draw_colored_polygon(blade, Palette.GULL)
	blade.append(blade[0])
	draw_polyline(blade, Palette.IRON, 1.5, true)
	draw_line(way * (HAND - 5.0), way * hilt, Palette.WOOD_DARK, 4.5, true)
	draw_line(way * hilt - across * 6.0, way * hilt + across * 6.0, Palette.GOLD, 3.5, true)
	_draw_disc(way * HAND, 5.0, Palette.TURTLE_SKIN)


func _draw_head() -> void:
	var center: Vector2 = Vector2(19.0, 0.0)
	_draw_disc(center, 10.0, Palette.TURTLE_SKIN)
	for side: float in [-1.0, 1.0]:
		draw_circle(center + Vector2(4.0, 6.5 * side), 2.2, Palette.BLUSH, true, -1.0, true)
		draw_circle(center + Vector2(4.5, 3.6 * side), 2.6, Palette.WHITE, true, -1.0, true)
		draw_circle(center + Vector2(5.4, 3.6 * side), 1.5, Palette.INK, true, -1.0, true)


func _draw_shell() -> void:
	_draw_ellipse(Vector2(-2.0, 0.0), SHELL_RADII, Palette.SHELL)
	for i: int in 6:
		var spot: Vector2 = Vector2(-2.0, 0.0) + Vector2.from_angle(TAU * i / 6.0) * SHELL_RADII * 0.62
		draw_circle(spot, 3.4, Palette.SHELL_LIGHT, true, -1.0, true)
	draw_circle(Vector2(-2.0, 0.0), 4.0, Palette.SHELL_LIGHT, true, -1.0, true)
	var rim: PackedVector2Array = _ellipse(Vector2(-2.0, 0.0), SHELL_RADII)
	rim.append(rim[0])
	draw_polyline(rim, OUTLINE, 2.0, true)


# A tricorn: three corners, a golden rim and a feather. The front corner points where Snap is looking.
func _draw_hat() -> void:
	var middle: Vector2 = Vector2(13.0, 0.0)
	var hat: PackedVector2Array = PackedVector2Array()
	for i: int in 3:
		var corner: float = TAU * i / 3.0
		hat.append(middle + Vector2.from_angle(corner) * 13.0)
		hat.append(middle + Vector2.from_angle(corner + PI / 3.0) * 7.5)  # the brim is folded up in between
	draw_colored_polygon(hat, Palette.INK)
	hat.append(hat[0])
	draw_polyline(hat, Palette.GOLD, 1.6, true)
	draw_circle(middle, 5.0, Palette.IRON, true, -1.0, true)
	draw_line(middle + Vector2(-2.0, 4.0), middle + Vector2(-13.0, 9.0), Palette.PIRATE_RED, 3.0, true)


func _draw_disc(center: Vector2, radius: float, fill: Color) -> void:
	draw_circle(center, radius, fill)
	draw_circle(center, radius, OUTLINE, false, 1.8, true)


func _draw_ellipse(center: Vector2, radii: Vector2, fill: Color) -> void:
	draw_colored_polygon(_ellipse(center, radii), fill)


func _ellipse(center: Vector2, radii: Vector2) -> PackedVector2Array:
	const SEGMENTS: int = 28
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in SEGMENTS:
		points.append(center + Vector2.from_angle(TAU * i / SEGMENTS) * radii)
	return points
