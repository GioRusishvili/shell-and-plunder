@tool
class_name HeartRow
extends Control
## Captain Snap's hearts, shown while Snap is ashore. A heart that is lost shakes and leaves an empty one.
## Call show_hearts() whenever they change.

const SPACING: float = 48.0
const HEART_SIZE: float = 19.0
const SHAKE_TIME: float = 0.4

var _current: int = 3
var _maximum: int = 3
var _shake_left: float = 0.0


func show_hearts(current: int, maximum: int) -> void:
	if current < _current and maximum == _maximum:
		_shake_left = SHAKE_TIME
	_current = current
	_maximum = maximum
	queue_redraw()


func _process(delta: float) -> void:
	if _shake_left <= 0.0:
		return
	_shake_left = maxf(_shake_left - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	for i: int in _maximum:
		var center: Vector2 = Vector2(28.0 + SPACING * i, size.y * 0.5)
		if i == _current:  # the one just lost
			center.x += 5.0 * sin(_shake_left * 60.0) * _shake_left / SHAKE_TIME
		_draw_heart(center + Vector2(0.0, 3.0), HEART_SIZE + 3.0, Color(0.0, 0.0, 0.0, 0.18))
		_draw_heart(center, HEART_SIZE + 3.0, Palette.WOOD_DARK)
		_draw_heart(center, HEART_SIZE - 1.0, Palette.PIRATE_RED if i < _current else Color(Palette.INK, 0.75))
		if i < _current:
			draw_circle(center + Vector2(-7.0, -6.0), 3.5, Color(1.0, 1.0, 1.0, 0.6), true, -1.0, true)


func _draw_heart(center: Vector2, radius: float, color: Color) -> void:
	const SEGMENTS: int = 32
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in SEGMENTS:
		var t: float = TAU * i / SEGMENTS
		# A well-known curve that looks like a heart, about 16 units wide to each side.
		var point: Vector2 = Vector2(16.0 * pow(sin(t), 3.0), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)))
		points.append(center + point * radius / 16.0)
	draw_colored_polygon(points, color)
