@tool
class_name KrakenHeadVisuals
extends Node2D
## Draws the head of the kraken: round, pink and very cross. The head only sets the values below.
##
## On its forehead is an empty hollow. Something is missing there.

const WIDTH: float = 104.0
const HEIGHT: float = 100.0
const WATERLINE: float = 84.0
const EYE_AT: Vector2 = Vector2(39.0, -88.0)
const EYE_RADIUS: float = 27.0
const PUPIL_RADIUS: float = 12.0
const BLINK_EVERY: float = 3.7
const BLINK_TIME: float = 0.2

## How much of it is above the water, from 0 to 1.
@export_range(0.0, 1.0, 0.01) var emerged: float = 1.0
## How much air it has in its cheeks, from 0 to 1.
@export_range(0.0, 1.0, 0.01) var puff: float = 0.0
@export var is_furious: bool = false
## It has had enough, and is only sad.
@export var is_calm: bool = false
## And with its pearl, it is happy.
@export var has_pearl: bool = false

## Where the ship is, seen from the head.
var prey_at: Vector2 = Vector2(0.0, 300.0)

var _time: float = 0.0
var _anger: float = 0.0  # follows is_furious, so that it doesn't turn red from one frame to the next
var _joy: float = 0.0  # the same for has_pearl
var _shape: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	_shape = _make_shape()


func _process(delta: float) -> void:
	if emerged <= 0.0:
		return
	_time += delta
	_anger = move_toward(_anger, 1.0 if is_furious and not is_calm else 0.0, delta)
	_joy = move_toward(_joy, 1.0 if has_pearl else 0.0, delta * 2.0)
	queue_redraw()


# From the waterline on the right around the front to the left, and back over the top.
func _make_shape() -> PackedVector2Array:
	const OVERHANG: float = 0.5
	var shape: PackedVector2Array = PackedVector2Array()
	for i: int in 13:
		var angle: float = PI * i / 12.0
		shape.append(Vector2(cos(angle) * WATERLINE, sin(angle) * 30.0))
	for i: int in 33:
		var angle: float = lerpf(PI - OVERHANG, TAU + OVERHANG, i / 32.0)
		shape.append(Vector2(cos(angle) * WIDTH, sin(angle) * HEIGHT - 84.0))
	return shape


func _draw() -> void:
	if emerged <= 0.02 or _shape.is_empty():
		return
	draw_set_transform(Vector2(0.0, 6.0), 0.0, Vector2(1.0, 0.45) * minf(emerged * 2.0, 1.0))
	draw_circle(Vector2.ZERO, 118.0 + 4.0 * sin(_time * 3.0), Color(Palette.FOAM, 0.7))
	draw_circle(Vector2.ZERO, 100.0, Palette.WHIRLPOOL_DEEP)
	# Squashed flat at the waterline, it seems to be under water. It breathes, and trembles when it is furious.
	var breath: float = 0.02 * sin(_time * 2.2)
	var tremble: float = sin(_time * 47.0) * 1.6 * maxf(_anger, puff)
	draw_set_transform(Vector2(tremble, 0.0), 0.0, Vector2(1.0 + 0.16 * puff - breath, (1.0 + breath + 0.05 * puff) * emerged))
	var skin: Color = Palette.KRAKEN.lerp(Palette.PIRATE_RED, 0.55 * _anger)
	draw_colored_polygon(_shape, skin)
	var outline: PackedVector2Array = _shape.duplicate()
	outline.append(outline[0])
	draw_polyline(outline, Palette.KRAKEN_OUTLINE, 5.0, true)
	_draw_marks(skin)
	for side: int in [-1, 1]:
		_draw_eye(Vector2(EYE_AT.x * side, EYE_AT.y), side, skin)
	_draw_mouth()


func _draw_marks(skin: Color) -> void:
	for spot: Vector3 in [Vector3(-62.0, -134.0, 11.0), Vector3(64.0, -128.0, 13.0), Vector3(-80.0, -108.0, 7.0), Vector3(46.0, -152.0, 7.0)]:
		draw_circle(Vector2(spot.x, spot.y), spot.z, skin.darkened(0.14))
	for side: int in [-1, 1]:
		draw_circle(Vector2(74.0 * side, -50.0), 14.0 + 9.0 * puff, Color(Palette.KRAKEN_LIGHT, 0.65))
	# The hollow where the pearl belongs.
	draw_circle(Vector2(0.0, -146.0), 17.0, Palette.KRAKEN_LIGHT)
	draw_circle(Vector2(0.0, -146.0), 13.0, Palette.KRAKEN_OUTLINE)
	draw_circle(Vector2(0.0, -143.0), 9.0, Palette.KRAKEN_DARK)
	if has_pearl:
		PearlArt.draw_pearl(self, Vector2(0.0, -146.0), 13.0, 0.6 + 0.4 * sin(_time * 2.5))


func _draw_eye(at: Vector2, side: int, skin: Color) -> void:
	draw_circle(at, EYE_RADIUS, Palette.KRAKEN_EYE)
	var look: Vector2 = ((prey_at - at) * 0.08).limit_length(EYE_RADIUS - PUPIL_RADIUS - 3.0)
	draw_circle(at + look, PUPIL_RADIUS, Palette.INK)
	draw_circle(at + look + Vector2(-4.0, -4.0), 3.5, Palette.WHITE)
	# The lid is a piece of a circle that hangs down over the eye, lower on the inside: a frown.
	var frown: float = 0.28 + 0.3 * _anger
	var low: float = 0.38 + 0.1 * _anger
	if is_calm:  # lower on the outside, and wide open once it is happy
		frown = lerpf(-0.42, -0.1, _joy)
		low = lerpf(0.42, 0.08, _joy)
	if fmod(_time, BLINK_EVERY) < BLINK_TIME:
		low = 1.0
		frown = 0.0
	var edge: float = acos(clampf(1.0 - 2.0 * low, -1.0, 1.0))
	var lid: PackedVector2Array = PackedVector2Array()
	for i: int in 17:
		lid.append(at + Vector2.from_angle(-PI / 2.0 + frown * side * -1.0 + lerpf(-edge, edge, i / 16.0)) * (EYE_RADIUS + 1.0))
	draw_colored_polygon(lid, skin.darkened(0.1))
	draw_line(lid[0], lid[-1], Palette.KRAKEN_OUTLINE, 5.0, true)
	draw_arc(at, EYE_RADIUS, 0.0, TAU, 32, Palette.KRAKEN_OUTLINE, 3.5, true)


func _draw_mouth() -> void:
	var at: Vector2 = Vector2(0.0, -40.0)
	if puff > 0.05:  # a round hole that air goes in and out of
		draw_circle(at, 8.0 + 12.0 * puff, Palette.KRAKEN_DARK)
		draw_arc(at, 8.0 + 12.0 * puff, 0.0, TAU, 24, Palette.KRAKEN_OUTLINE, 3.0, true)
		return
	if has_pearl:
		draw_arc(at + Vector2(0.0, -12.0), 22.0, PI * 0.18, PI * 0.82, 16, Palette.KRAKEN_OUTLINE, 4.5, true)
		return
	draw_arc(at + Vector2(0.0, 14.0), 20.0, PI * 1.2, PI * 1.8, 14, Palette.KRAKEN_OUTLINE, 4.5, true)
