@tool
class_name FrogRaiderVisuals
extends CrabShipVisuals
## Draws a frog pirate seen from above: a big purple frog with a red bandana, kicking along with a raft on its back. The
## chest on the raft fills up with the gold it has taken.

## How far through a leap it is, from 0 to 1. 0 on the water. Set by the ship.
var leap_progress: float = 0.0
## How full its purse is, from 0 to 1. Set by the ship.
var load_share: float = 0.0

## What color the frog is. A variant can look different.
var skin: Color = Palette.FROG
var skin_light: Color = Palette.FROG_LIGHT
var skin_dark: Color = Palette.FROG_DARK
## How big it is drawn.
var body_scale: float = 1.0

const BODY_RADII: Vector2 = Vector2(50.0, 40.0)
const LEAP_HEIGHT: float = 70.0


func _draw() -> void:
	var height: float = 4.0 * leap_progress * (1.0 - leap_progress)  # a parabola: 0, 1 in the middle, 0
	var sink: float = sink_progress * sink_progress
	# The shadow stays on the water while the frog goes up.
	draw_set_transform(Vector2.ZERO, sink * 1.5, Vector2.ONE * body_scale * lerpf(1.0, 0.75, height) * lerpf(1.0, 0.45, sink))
	draw_colored_polygon(_ellipse(Vector2(2.0, 8.0), BODY_RADII + Vector2(14.0, 16.0)), Palette.SHADOW)
	# "Up" is up on the screen, whichever way the frog is facing.
	var up: Vector2 = Vector2.UP.rotated(-global_rotation) * LEAP_HEIGHT * height
	var size: float = body_scale * (1.0 + 0.015 * sin(_time * 2.4)) * lerpf(1.0, 1.25, height) * lerpf(1.0, 0.45, sink)
	draw_set_transform(up, sink * 1.5, Vector2.ONE * size)
	_draw_frog_legs(height)
	_draw_shape(_ellipse(Vector2.ZERO, BODY_RADII), skin, skin_dark)
	for spot: Vector2 in [Vector2(-38.0, -12.0), Vector2(-36.0, 14.0), Vector2(8.0, -33.0), Vector2(4.0, 33.0)]:
		draw_circle(spot, 5.0, skin_light)
	_draw_raft()
	_draw_head()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if sink_progress > 0.0:
		_draw_bubbles()
	elif is_puzzled:
		MarkArt.draw_mark(self, "?", 75.0, _time)


# On the water it kicks; in the air everything is stretched out.
func _draw_frog_legs(height: float) -> void:
	var kick: float = lerpf(0.5 + 0.5 * sin(_paddle_phase), 1.0, height)
	for side: float in [-1.0, 1.0]:
		var hip: Vector2 = Vector2(-26.0, 28.0 * side)
		var knee: Vector2 = hip + Vector2(lerpf(14.0, -20.0, kick), lerpf(24.0, 16.0, kick) * side)
		var foot: Vector2 = knee + Vector2(lerpf(-34.0, -36.0, kick), lerpf(6.0, -2.0, kick) * side)
		_draw_frog_limb(hip, knee, foot, 15.0)
		var shoulder: Vector2 = Vector2(28.0, 26.0 * side)
		var elbow: Vector2 = shoulder + Vector2(lerpf(2.0, 14.0, height), 18.0 * side)
		var hand: Vector2 = elbow + Vector2(lerpf(16.0, 24.0, height), lerpf(4.0, -4.0, height) * side)
		_draw_frog_limb(shoulder, elbow, hand, 10.0)


func _draw_frog_limb(from: Vector2, bend: Vector2, to: Vector2, width: float) -> void:
	var line: PackedVector2Array = PackedVector2Array([from, bend, to])
	_draw_limb(line, width, skin_dark)
	_draw_limb(line, width - 5.0, skin)
	var way: Vector2 = bend.direction_to(to)
	for toe: float in [-0.7, 0.0, 0.7]:
		draw_line(to, to + way.rotated(toe) * 13.0, skin_dark, 6.0, true)
		draw_circle(to + way.rotated(toe) * 14.0, 4.5, skin_light)


# A raft with a chest. The gold in it grows with the purse.
func _draw_raft() -> void:
	_draw_shape(_rounded_rect(Rect2(-34.0, -21.0, 44.0, 42.0), 6.0), Palette.WOOD, Palette.WOOD_DARK)
	for y: float in [-7.0, 7.0]:
		draw_line(Vector2(-32.0, y), Vector2(8.0, y), Palette.WOOD_DARK, 1.5, true)
	_draw_shape(_rounded_rect(Rect2(-27.0, -15.0, 26.0, 30.0), 5.0), Palette.WOOD_DARK, Palette.INK, 2.5)
	draw_rect(Rect2(-23.0, -11.0, 18.0, 22.0), Palette.INK)
	const COINS: Array[Vector2] = [Vector2(-14.0, 0.0), Vector2(-17.0, -8.0), Vector2(-11.0, 8.0), Vector2(-9.0, -7.0), Vector2(-19.0, 5.0), Vector2(-14.0, -14.0), Vector2(-6.0, 1.0), Vector2(-16.0, 14.0), Vector2(-24.0, -3.0)]
	for i: int in ceili(load_share * COINS.size()):
		draw_circle(COINS[i], 6.5, Palette.GOLD)
		draw_circle(COINS[i], 6.5, Palette.GOLD_DARK, false, 2.0, true)


func _draw_head() -> void:
	_draw_hat()
	_draw_face()


# The bandana, with its knot fluttering at one side.
func _draw_hat() -> void:
	draw_colored_polygon(_ellipse(Vector2(24.0, 0.0), Vector2(13.0, 32.0)), Palette.PIRATE_RED)
	draw_polyline(_ellipse(Vector2(24.0, 0.0), Vector2(13.0, 32.0)), Palette.PIRATE_RED_DARK, 2.5, true)
	for y: float in [-18.0, 0.0, 18.0]:
		draw_circle(Vector2(24.0, y), 3.0, Palette.SAIL)
	var flutter: float = sin(_time * 7.0) * 4.0
	draw_line(Vector2(20.0, 31.0), Vector2(4.0, 42.0 + flutter), Palette.PIRATE_RED, 6.0, true)
	draw_line(Vector2(22.0, 31.0), Vector2(12.0, 47.0 - flutter), Palette.PIRATE_RED, 6.0, true)


# Two bulging eyes and a very wide grin.
func _draw_face() -> void:
	for side: float in [-1.0, 1.0]:
		var eye: Vector2 = Vector2(37.0, 19.0 * side)
		draw_circle(eye, 12.0, skin_dark, true, -1.0, true)
		draw_circle(eye, 9.5, Palette.WHITE, true, -1.0, true)
		if _flinch_time_left > 0.0 or sink_progress > 0.0:
			draw_line(eye + Vector2(-5.0, -5.0), eye + Vector2(5.0, 5.0), Palette.INK, 2.5, true)
			draw_line(eye + Vector2(-5.0, 5.0), eye + Vector2(5.0, -5.0), Palette.INK, 2.5, true)
		else:
			draw_line(eye + Vector2(2.0, -5.0), eye + Vector2(2.0, 5.0), Palette.INK, 5.0, true)
			draw_circle(eye + Vector2(4.0, -2.5), 1.6, Palette.WHITE)
	draw_arc(Vector2(34.0, 0.0), 13.0, deg_to_rad(-55.0), deg_to_rad(55.0), 14, skin_dark, 3.0, true)
