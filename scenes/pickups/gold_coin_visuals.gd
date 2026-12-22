@tool
class_name GoldCoinVisuals
extends Node2D
## Draws a gold coin stamped with a turtle shell, rocking on the water.
##
## The coin talks to this node only through these properties, so a sprite could replace
## the drawing without touching the coin's logic.

@export_range(2.0, 60.0, 0.5, "suffix:px") var radius: float = 15.0:
	set(value):
		radius = value
		queue_redraw()
## How high the coin hops while it is tossed (drawn as an upward offset).
@export_range(0.0, 200.0, 1.0, "suffix:px") var toss_height: float = 46.0

## How far through its toss the coin is, from 0 (leaving the wreck) to 1 (landed).
var toss_progress: float = 1.0
## How far it has sunk, from 0 (afloat) to 1 (gone).
var sink_progress: float = 0.0
## True while it lies on the water: draws ripples around it.
var is_afloat: bool = false
## True when it is about to sink.
var is_blinking: bool = false

var _time: float = 0.0


func _ready() -> void:
	if not Engine.is_editor_hint():
		_time = randf() * 10.0  # so a handful of coins don't rock in step


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	var t: float = clampf(toss_progress, 0.0, 1.0)
	var height: float = toss_height * 4.0 * t * (1.0 - t)  # a parabola, like the cannonball's
	draw_circle(Vector2(2.0, 5.0), radius * lerpf(1.0, 0.7, height / maxf(toss_height, 1.0)), Palette.SHADOW)
	if is_afloat:
		var ripple: float = fposmod(_time * 0.6, 1.0)
		draw_circle(Vector2.ZERO, radius * lerpf(1.0, 1.9, ripple), Color(Palette.FOAM, 0.6 * (1.0 - ripple)), false, 2.0, true)
	# Rocking on the waves, drawn rather than done by moving the node. Sinking shrinks it.
	var bob: Vector2 = Vector2(0.0, 1.5 * sin(_time * 2.6) - height)
	var rock: Vector2 = Vector2(1.0 - 0.14 * (0.5 + 0.5 * sin(_time * 3.1)), 1.0) * lerpf(1.0, 0.4, sink_progress)
	draw_set_transform(bob, 0.25 * sin(_time * 1.7), rock)
	draw_coin(self, Vector2.ZERO, radius, _alpha(), _time)
	draw_set_transform(Vector2.ZERO)


func _alpha() -> float:
	if is_blinking:
		return 0.7 + 0.3 * sin(_time * 14.0)
	return 1.0 - sink_progress


## Draws the coin itself on any CanvasItem, from inside its _draw(). The HUD's gold counter
## uses it too, so the icon always matches the coins in the sea. `time` animates the glint.
static func draw_coin(canvas: CanvasItem, center: Vector2, coin_radius: float, alpha: float = 1.0, time: float = 0.0) -> void:
	canvas.draw_circle(center, coin_radius, Color(Palette.GOLD_DARK, alpha), true, -1.0, true)
	canvas.draw_circle(center, coin_radius * 0.84, Color(Palette.GOLD, alpha), true, -1.0, true)
	canvas.draw_circle(center, coin_radius * 0.62, Color(Palette.GOLD_DARK, 0.55 * alpha), false, coin_radius * 0.09, true)
	# A little turtle-shell stamp: a six-sided plate with lines running out from its corners.
	var plate: PackedVector2Array = PackedVector2Array()
	for i: int in 7:
		plate.append(center + Vector2.from_angle(TAU * i / 6.0) * coin_radius * 0.3)
	canvas.draw_polyline(plate, Color(Palette.GOLD_DARK, alpha), coin_radius * 0.12, true)
	for i: int in 6:
		var spoke: Vector2 = Vector2.from_angle(TAU * i / 6.0) * coin_radius
		canvas.draw_line(center + spoke * 0.3, center + spoke * 0.56, Color(Palette.GOLD_DARK, alpha), coin_radius * 0.1, true)
	# Light on the rim, and a four-pointed glint that twinkles now and then.
	canvas.draw_arc(center, coin_radius * 0.74, deg_to_rad(190.0), deg_to_rad(260.0), 10, Color(Palette.WHITE, 0.85 * alpha), coin_radius * 0.13, true)
	var twinkle: float = maxf(sin(time * 2.2), 0.0)
	twinkle = pow(twinkle, 6.0) * coin_radius * 0.55
	if twinkle > 0.5:
		var at: Vector2 = center + Vector2(0.45, -0.45) * coin_radius
		for arm: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
			canvas.draw_line(at - arm * twinkle, at + arm * twinkle, Color(Palette.WHITE, alpha), 2.0, true)
