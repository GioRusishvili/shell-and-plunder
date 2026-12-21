@tool
class_name TargetBarrelVisuals
extends Node2D
## Draws a practice barrel bobbing in the sea, seen from above: a wooden lid with an
## iron hoop, a painted bullseye and a cheeky face that pulls its tongue at you.
## It flinches when hit, cracks as it takes damage and pops up when it respawns.

const LID_RADIUS: float = 26.0
const FLINCH_TIME: float = 0.45
const POP_IN_TIME: float = 0.5

## How damaged the barrel is, from 0 (whole) to 1 (about to break). Set by the barrel.
var damage: float = 0.0:
	set(value):
		damage = value
		queue_redraw()

var _time: float = 0.0
var _flinch_time_left: float = 0.0
var _kick: Vector2 = Vector2.ZERO
var _pop_in_age: float = POP_IN_TIME


func _ready() -> void:
	_time = randf() * 10.0  # so several barrels don't bob in step


## Flinches and gets knocked a little along `direction`, the way the shot travelled.
func play_hit(direction: Vector2) -> void:
	_flinch_time_left = FLINCH_TIME
	_kick = direction * 7.0


## Pops up out of the water, e.g. after respawning.
func play_pop_in() -> void:
	_pop_in_age = 0.0


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	_flinch_time_left = maxf(_flinch_time_left - delta, 0.0)
	_pop_in_age = minf(_pop_in_age + delta, POP_IN_TIME)
	_kick = _kick.lerp(Vector2.ZERO, 1.0 - exp(-9.0 * delta))
	queue_redraw()


func _draw() -> void:
	# Bobbing, tilting and popping in are all drawn, not done by moving the node.
	var pop: float = _pop_in_scale(_pop_in_age / POP_IN_TIME)
	var bob: float = 1.0 + 0.03 * sin(_time * 2.6)
	var squash: Vector2 = Vector2(1.0 + 0.12 * _flinch_ratio(), 1.0 - 0.12 * _flinch_ratio())
	draw_set_transform(_kick, 0.12 * sin(_time * 1.7), squash * bob * pop)
	draw_colored_polygon(_ellipse(Vector2(4.0, 6.0), Vector2(LID_RADIUS + 6.0, LID_RADIUS + 3.0)), Palette.SHADOW)
	# The lid: wooden planks inside an iron hoop.
	draw_circle(Vector2.ZERO, LID_RADIUS, Palette.WOOD)
	for x: float in [-10.0, 10.0]:
		var half: float = sqrt(LID_RADIUS * LID_RADIUS - x * x)
		draw_line(Vector2(x, -half), Vector2(x, half), Palette.WOOD_DARK, 2.0, true)
	draw_circle(Vector2.ZERO, LID_RADIUS - 2.0, Palette.IRON, false, 4.0, true)
	draw_circle(Vector2.ZERO, LID_RADIUS + 1.0, Palette.WOOD_DARK, false, 2.0, true)
	# The bullseye, with the face in the middle.
	draw_circle(Vector2.ZERO, 17.0, Palette.PIRATE_RED)
	draw_circle(Vector2.ZERO, 12.0, Palette.WHITE)
	_draw_face()
	_draw_cracks()


func _draw_face() -> void:
	if _flinch_time_left > 0.0:
		# Squeezed-shut eyes  > <  and a little "o" mouth.
		for side: float in [-1.0, 1.0]:
			var c: Vector2 = Vector2(4.5 * side, -3.0)
			draw_polyline(PackedVector2Array([c + Vector2(-2.0 * side, -2.5), c + Vector2(1.5 * side, 0.0), c + Vector2(-2.0 * side, 2.5)]), Palette.INK, 1.8, true)
		draw_circle(Vector2(0.0, 4.5), 2.3, Palette.INK, false, 1.5, true)
		return
	for side: float in [-1.0, 1.0]:
		draw_circle(Vector2(4.5 * side, -3.0), 2.2, Palette.INK)
		draw_circle(Vector2(4.5 * side + 0.7, -3.8), 0.7, Palette.WHITE)
	# A wide grin with the tongue sticking out.
	draw_arc(Vector2(0.0, 2.0), 5.0, deg_to_rad(20.0), deg_to_rad(160.0), 10, Palette.INK, 1.6, true)
	draw_circle(Vector2(1.5, 7.0), 2.4, Palette.BLUSH)


func _draw_cracks() -> void:
	# Cracks appear as the barrel loses health: one at a third, a second at two thirds.
	if damage > 0.3:
		draw_polyline(PackedVector2Array([Vector2(-24.0, -8.0), Vector2(-17.0, -5.0), Vector2(-14.0, -11.0), Vector2(-8.0, -9.0)]), Palette.INK, 2.0, true)
	if damage > 0.6:
		draw_polyline(PackedVector2Array([Vector2(22.0, 12.0), Vector2(16.0, 9.0), Vector2(14.0, 15.0), Vector2(7.0, 13.0), Vector2(5.0, 18.0)]), Palette.INK, 2.0, true)


func _flinch_ratio() -> float:
	return _flinch_time_left / FLINCH_TIME


# Grows from nothing to a bit too big, then settles at full size (an "overshoot").
func _pop_in_scale(t: float) -> float:
	if t >= 1.0:
		return 1.0
	const OVERSHOOT: float = 1.70158  # the classic "ease out back" curve: about 10% too big
	return maxf(1.0 + (OVERSHOOT + 1.0) * pow(t - 1.0, 3.0) + OVERSHOOT * pow(t - 1.0, 2.0), 0.01)


func _ellipse(center: Vector2, radii: Vector2) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in 24:
		var a: float = TAU * i / 24.0
		points.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	return points
