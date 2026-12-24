@tool
class_name CrabShipVisuals
extends Node2D
## Draws a crab-navy warship seen from above: a big orange crab paddling along with a
## gun deck and a navy-blue sail on its back, eyes up on stalks and claws out front.
##
## The ship talks to this node only through these properties and play_*() methods,
## so a sprite could replace the drawing without touching the ship's logic.

## Shell color. Change it for tougher crab variants later.
@export var shell_color: Color = Palette.CRAB:
	set(value):
		shell_color = value
		queue_redraw()

const SHELL_RADII: Vector2 = Vector2(48.0, 56.0)  # wider than long, like a real crab
const DECK_RECT: Rect2 = Rect2(-30.0, -28.0, 56.0, 56.0)
const CANNON_XS: Array[float] = [-12.0, 12.0]  # keep in step with the batteries' spacing
const MAST_X: float = 2.0
const SAIL_HALF_WIDTH: float = 36.0
const OUTLINE_WIDTH: float = 3.0
const FLINCH_TIME: float = 0.45
const ALARM_TIME: float = 1.2

## How fast the ship moves, from 0 (stopped) to 1 (top speed). Set by the ship.
var speed_ratio: float = 0.0
## How much sail is set, from 0 (furled) to 1 (full). Set by the ship.
var sail_amount: float = 0.0
## How loaded each broadside is, from 0 (just fired) to 1 (ready). Set by the ship.
var left_reload: float = 1.0
var right_reload: float = 1.0
## Whether it has lost sight of its target. Set by the ship.
var is_puzzled: bool = false
## How far it has sunk, from 0 (afloat) to 1 (gone). Set by the ship while sinking.
var sink_progress: float = 0.0:
	set(value):
		sink_progress = value
		# Color and see-through-ness aren't transforms, so they can change any frame.
		var p: float = clampf(value, 0.0, 1.0)
		modulate = Color.WHITE.lerp(Color(0.45, 0.7, 0.95), p)
		modulate.a = 1.0 - p * p

var _time: float = 0.0
var _paddle_phase: float = 0.0
var _kick: Vector2 = Vector2.ZERO
var _flinch_time_left: float = 0.0
var _alarm_time_left: float = 0.0


func _ready() -> void:
	_time = randf() * 10.0


## Kicks the drawing sideways, away from a broadside on `side` (-1 left, +1 right).
func play_recoil(side: int) -> void:
	_kick = Vector2(0.0, -side * 5.0)


## Flinches: eyes squeezed shut for a moment.
func play_hit() -> void:
	_flinch_time_left = FLINCH_TIME


## It has just seen its target: an exclamation mark for a moment.
func play_alarm() -> void:
	_alarm_time_left = ALARM_TIME


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	_paddle_phase += lerpf(2.0, 9.0, speed_ratio) * delta
	_flinch_time_left = maxf(_flinch_time_left - delta, 0.0)
	_alarm_time_left = maxf(_alarm_time_left - delta, 0.0)
	_kick = _kick.lerp(Vector2.ZERO, 1.0 - exp(-10.0 * delta))
	queue_redraw()


func _draw() -> void:
	# Breathing bob, recoil kick and sinking (shrink and spin) are all drawn, not
	# done by moving the node (physics interpolation rule).
	var sink: float = sink_progress * sink_progress
	var size: float = (1.0 + 0.015 * sin(_time * 2.4)) * lerpf(1.0, 0.45, sink)
	draw_set_transform(_kick, sink * 1.5, Vector2.ONE * size)
	draw_colored_polygon(_ellipse(Vector2(4.0, 8.0), SHELL_RADII + Vector2(22.0, 26.0)), Palette.SHADOW)
	_draw_legs()
	_draw_claws()
	_draw_shape(_ellipse(Vector2.ZERO, SHELL_RADII), shell_color, Palette.CRAB_DARK)
	for spot: Vector2 in [Vector2(-36.0, -22.0), Vector2(-38.0, 20.0), Vector2(-10.0, 46.0), Vector2(-12.0, -47.0), Vector2(26.0, 40.0), Vector2(24.0, -42.0)]:
		draw_circle(spot, 4.0, Palette.CRAB_LIGHT)
	_draw_deck()
	_draw_cannons()
	_draw_eyes()
	_draw_sail()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if sink_progress > 0.0:
		_draw_bubbles()
	elif is_puzzled:
		MarkArt.draw_mark(self, "?", 75.0, _time)
	elif _alarm_time_left > 0.0:
		MarkArt.draw_mark(self, "!", 75.0, _time)


func _draw_legs() -> void:
	# Three legs a side, paddling in a ripple from front to back.
	for side: float in [-1.0, 1.0]:
		for i: int in 3:
			var base: Vector2 = Vector2(18.0 - i * 18.0, 42.0 * side)
			var swing: float = sin(_paddle_phase + i * 1.2) * lerpf(0.15, 0.45, speed_ratio)
			var knee: Vector2 = base + Vector2(-0.25, side).normalized().rotated(swing * side) * 24.0
			var foot: Vector2 = knee + Vector2(-0.9, side * 0.5).normalized().rotated(swing * side) * 18.0
			_draw_limb(PackedVector2Array([base, knee, foot]), 10.0, Palette.CRAB_DARK)
			_draw_limb(PackedVector2Array([base, knee, foot]), 6.0, shell_color)


# A bent line with rounded joints and ends.
func _draw_limb(points: PackedVector2Array, width: float, color: Color) -> void:
	draw_polyline(points, color, width, true)
	for point: Vector2 in points:
		draw_circle(point, width * 0.5, color)


func _draw_claws() -> void:
	# Big claws held out front, slowly snapping open and shut.
	var snap: float = 0.25 + 0.2 * sin(_time * 3.0)
	for side: float in [-1.0, 1.0]:
		var shoulder: Vector2 = Vector2(28.0, 30.0 * side)
		var wrist: Vector2 = Vector2(58.0, 42.0 * side)
		draw_line(shoulder, wrist, Palette.CRAB_DARK, 12.0, true)
		draw_line(shoulder, wrist, shell_color, 7.0, true)
		var palm: Vector2 = wrist + Vector2(10.0, -3.0 * side)
		_draw_shape(_ellipse(palm, Vector2(15.0, 12.0)), shell_color, Palette.CRAB_DARK)
		# The two pincer fingers, opening by `snap`.
		for finger: float in [-1.0, 1.0]:
			var angle: float = finger * snap * side
			var tip: PackedVector2Array = _ellipse(palm + Vector2.from_angle(angle) * 17.0, Vector2(11.0, 5.0), angle, 16)
			_draw_shape(tip, shell_color, Palette.CRAB_DARK, 2.5)


func _draw_deck() -> void:
	var deck: PackedVector2Array = _rounded_rect(DECK_RECT, 12.0)
	_draw_shape(deck, Palette.WOOD, Palette.WOOD_DARK)
	for y: float in [-14.0, 0.0, 14.0]:
		draw_line(Vector2(DECK_RECT.position.x + 4.0, y), Vector2(DECK_RECT.end.x - 4.0, y), Palette.WOOD_DARK, 1.5, true)


func _draw_cannons() -> void:
	for side: float in [-1.0, 1.0]:
		var reload: float = left_reload if side < 0.0 else right_reload
		var muzzle_y: float = (44.0 - 8.0 * (1.0 - reload)) * side  # pulled in while reloading
		for x: float in CANNON_XS:
			draw_line(Vector2(x, 20.0 * side), Vector2(x, muzzle_y), Palette.IRON, 7.0, true)
			draw_circle(Vector2(x, muzzle_y), 4.5, Palette.IRON, true, -1.0, true)
			draw_circle(Vector2(x, muzzle_y), 2.2, Palette.INK)


func _draw_eyes() -> void:
	for side: float in [-1.0, 1.0]:
		var stalk_base: Vector2 = Vector2(38.0, 12.0 * side)
		var eye: Vector2 = Vector2(52.0, 15.0 * side)
		draw_line(stalk_base, eye, Palette.CRAB_DARK, 6.0, true)
		draw_line(stalk_base, eye, shell_color, 3.0, true)
		draw_circle(eye, 7.5, Palette.WHITE)
		draw_circle(eye, 7.5, Palette.CRAB_DARK, false, 2.0, true)
		if _is_dizzy():
			# Dizzy spiral eyes while sinking.
			var spiral: PackedVector2Array = PackedVector2Array()
			for i: int in 16:
				var a: float = i * 0.8 + _time * 8.0 * side
				spiral.append(eye + Vector2.from_angle(a) * (0.4 * i))
			draw_polyline(spiral, Palette.INK, 1.5, true)
		elif _flinch_time_left > 0.0:
			# Squeezed shut:  > <
			var p: float = -side  # point toward the middle
			draw_polyline(PackedVector2Array([eye + Vector2(-3.5, -3.5 * p), eye + Vector2(0.0, 1.5 * p), eye + Vector2(3.5, -3.5 * p)]), Palette.INK, 2.0, true)
		else:
			draw_circle(eye + Vector2(2.5, 0.0), 3.6, Palette.INK)  # pupil, looking ahead
			draw_circle(eye + Vector2(3.5, -1.3), 1.2, Palette.WHITE)
			# A stern little eyebrow, slanting in toward the middle: "on patrol!"
			draw_line(eye + Vector2(-4.0, 7.0 * side), eye + Vector2(5.0, 2.5 * side), Palette.INK, 2.5, true)
	# A small smile on the front of the shell: stern, but friendly.
	draw_arc(Vector2(40.0, 0.0), 6.0, deg_to_rad(-60.0), deg_to_rad(60.0), 10, Palette.CRAB_DARK, 2.0, true)


func _draw_sail() -> void:
	draw_line(Vector2(MAST_X, -SAIL_HALF_WIDTH - 4.0), Vector2(MAST_X, SAIL_HALF_WIDTH + 4.0), Palette.WOOD_DARK, 4.0, true)
	if sail_amount < 0.1:
		# Furled: the sail is rolled up along the yard.
		draw_line(Vector2(MAST_X + 2.0, -SAIL_HALF_WIDTH), Vector2(MAST_X + 2.0, SAIL_HALF_WIDTH), Palette.NAVY_DARK, 7.0, true)
	else:
		# Seen from above, a full sail is a thick crescent bulging forward in the wind.
		var billow: float = 8.0 + 16.0 * sail_amount
		var front: PackedVector2Array = PackedVector2Array()
		var back: PackedVector2Array = PackedVector2Array()
		var stripe: PackedVector2Array = PackedVector2Array()
		for i: int in 13:
			var t: float = i / 12.0
			var y: float = lerpf(-SAIL_HALF_WIDTH, SAIL_HALF_WIDTH, t)
			var bulge: float = sin(PI * t)
			front.append(Vector2(MAST_X + billow * bulge, y))
			back.append(Vector2(MAST_X + billow * 0.25 * bulge, y))
			stripe.append(Vector2(MAST_X + billow * 0.62 * bulge, y))
		back.reverse()
		_draw_shape(front + back, Palette.NAVY, Palette.NAVY_DARK, 2.5)
		draw_polyline(stripe.slice(1, 12), Color(Palette.WHITE, 0.85), 2.5, true)
	# The mast top with a little navy pennant streaming back.
	var flutter: float = sin(_time * 9.0) * 2.0
	draw_colored_polygon(PackedVector2Array([Vector2(MAST_X, -3.0), Vector2(MAST_X - 18.0, flutter - 1.0), Vector2(MAST_X, 3.0)]), Palette.NAVY_DARK)
	draw_circle(Vector2(MAST_X, 0.0), 4.0, Palette.GOLD)


func _is_dizzy() -> bool:
	return sink_progress > 0.0


func _draw_bubbles() -> void:
	# Rings of foam spreading over the spot where the crab goes under.
	for i: int in 3:
		var t: float = fposmod(sink_progress * 1.6 - i * 0.3, 1.0)
		draw_circle(Vector2.ZERO, lerpf(20.0, 75.0, t), Color(Palette.FOAM, (1.0 - t) * 0.7), false, 3.0, true)
	for i: int in 6:
		var angle: float = i * 1.1 + _time
		var at: Vector2 = Vector2.from_angle(angle) * (25.0 + 10.0 * sin(_time * 3.0 + i))
		draw_circle(at, 4.0 + 2.0 * sin(_time * 5.0 + i), Color(Palette.FOAM, 0.8))


func _draw_shape(points: PackedVector2Array, fill: Color, outline: Color, width: float = OUTLINE_WIDTH) -> void:
	draw_colored_polygon(points, fill)
	var closed: PackedVector2Array = points.duplicate()
	closed.append(points[0])
	draw_polyline(closed, outline, width, true)


func _ellipse(center: Vector2, radii: Vector2, angle: float = 0.0, segments: int = 32) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in segments:
		var a: float = TAU * i / segments
		points.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y).rotated(angle))
	return points


func _rounded_rect(rect: Rect2, radius: float, corner_segments: int = 6) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	var corners: Array[Vector2] = [
		Vector2(rect.end.x - radius, rect.end.y - radius),
		Vector2(rect.position.x + radius, rect.end.y - radius),
		Vector2(rect.position.x + radius, rect.position.y + radius),
		Vector2(rect.end.x - radius, rect.position.y + radius),
	]
	for c: int in 4:
		for i: int in corner_segments + 1:
			var a: float = PI / 2.0 * c + PI / 2.0 * i / corner_segments
			points.append(corners[c] + Vector2(cos(a), sin(a)) * radius)
	return points
