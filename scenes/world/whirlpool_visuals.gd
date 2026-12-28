@tool
class_name WhirlpoolVisuals
extends Node2D
## How the whirlpool looks: the water (a shader on the Water node), bubbles, and two eyes in the deep that open when
## something down there wakes up. They follow the ship.

## The eyes sit this far left and right of the middle.
const EYE_APART: float = 74.0
const EYE_RADIUS: float = 40.0
const PUPIL_RADIUS: float = 17.0
## Seconds between two blinks.
const BLINK_EVERY: float = 4.3
const BLINK_TIME: float = 0.22

## Opens the eyes, or closes them. Tick it in the Inspector to see them in the editor.
@export var is_stirred_up: bool = false
## Seconds it takes the eyes to open.
@export_range(0.1, 10.0, 0.1, "suffix:s") var waking_time: float = 1.4

## The head has come up, so nothing is left to see in the deep.
var is_head_up: bool = false
## Where the ship is, seen from the middle. The eyes look there.
var prey_at: Vector2 = Vector2(0.0, 300.0)

var _stir: float = 0.0  # 0 = fast asleep, 1 = wide awake
var _depth: float = 0.0  # 0 = the eyes are in the deep, 1 = they are gone
var _time: float = 0.0

@onready var _water: Polygon2D = $Water


func _process(delta: float) -> void:
	_time += delta
	var goal: float = 1.0 if is_stirred_up else 0.0
	if _stir == 0.0 and goal == 0.0:
		return  # nothing to see down there
	_stir = move_toward(_stir, goal, delta / waking_time)
	_depth = move_toward(_depth, 1.0 if is_head_up else 0.0, delta * 2.0)
	(_water.material as ShaderMaterial).set_shader_parameter(&"stir", _stir)
	queue_redraw()


func _draw() -> void:
	var seen: float = _stir * (1.0 - _depth)
	if seen <= 0.0:
		return
	# The eyes drift a little, like everything under water.
	var sway: Vector2 = Vector2(sin(_time * 0.8) * 5.0, sin(_time * 1.3) * 4.0)
	var body: Color = Palette.KRAKEN_DARK
	body.a = 0.55 * seen
	draw_circle(sway + Vector2(0.0, -26.0), 158.0, body, true, -1.0, true)
	for side: int in [-1, 1]:
		_draw_eye(sway + Vector2(side * EYE_APART, 0.0), side, seen)


func _draw_eye(at: Vector2, side: int, seen: float) -> void:
	var lid: float = smoothstep(0.35, 1.0, seen)
	var blink: float = fmod(_time, BLINK_EVERY)
	if blink < BLINK_TIME:
		lid *= absf(blink / BLINK_TIME * 2.0 - 1.0)
	if lid < 0.03:
		return
	# Squashing the drawing from above and below closes the eye.
	draw_set_transform(at, 0.12 * side, Vector2(1.0, lid))
	var glow: Color = Palette.KRAKEN_EYE
	glow.a = 0.22
	draw_circle(Vector2.ZERO, EYE_RADIUS + 12.0, glow, true, -1.0, true)
	draw_circle(Vector2.ZERO, EYE_RADIUS, Palette.KRAKEN_EYE, true, -1.0, true)
	var look: Vector2 = ((prey_at - at) * 0.08).limit_length(EYE_RADIUS - PUPIL_RADIUS - 5.0)
	draw_circle(look, PUPIL_RADIUS, Palette.INK, true, -1.0, true)
	draw_circle(look + Vector2(-6.0, -6.0), 5.0, Palette.WHITE, true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
