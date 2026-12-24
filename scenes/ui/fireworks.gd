class_name Fireworks
extends Control
## Fireworks over the whole of this control, once start() is called: rockets rise from the lower edge, burst into sparks,
## and the sparks sink and go out.

# One rocket and its sparks. (A small class inside this script: it only bundles values.)
class Rocket:
	var from: Vector2
	var top: Vector2  # where it bursts
	var color: Color
	var sparks: PackedVector2Array  # which way each one flies, and how far
	var age: float = 0.0


@export_range(0.05, 10.0, 0.05, "suffix:s") var time_between: float = 0.4
@export_range(0.1, 10.0, 0.1, "suffix:s") var rise_time: float = 0.7
@export_range(0.1, 10.0, 0.1, "suffix:s") var glow_time: float = 1.5
@export_range(1, 200, 1) var spark_count: int = 26
@export_range(1.0, 1000.0, 1.0, "suffix:px") var spread: float = 120.0
## How far the sparks sink until they go out.
@export_range(0.0, 1000.0, 1.0, "suffix:px") var sink: float = 70.0

const COLORS: Array[Color] = [Palette.GOLD, Palette.PIRATE_RED, Palette.SHELL_LIGHT, Palette.FOAM, Palette.CRAB_LIGHT]

var _rockets: Array[Rocket] = []
var _next_in: float = 0.0


func _ready() -> void:
	set_process(false)


func start() -> void:
	set_process(true)


func _process(delta: float) -> void:
	_next_in -= delta
	if _next_in <= 0.0:
		_next_in = time_between * randf_range(0.6, 1.4)
		_rockets.append(_make_rocket())
	for rocket: Rocket in _rockets:
		rocket.age += delta
	_rockets = _rockets.filter(_is_burning)
	queue_redraw()


func _is_burning(rocket: Rocket) -> bool:
	return rocket.age < rise_time + glow_time


func _make_rocket() -> Rocket:
	var rocket: Rocket = Rocket.new()
	rocket.from = Vector2(size.x * randf_range(0.1, 0.9), size.y + 10.0)
	rocket.top = Vector2(clampf(rocket.from.x + randf_range(-90.0, 90.0), 0.0, size.x), size.y * randf_range(0.12, 0.5))
	rocket.color = COLORS.pick_random()
	for i: int in spark_count:
		rocket.sparks.append(Vector2.from_angle(TAU * i / spark_count + randf_range(-0.1, 0.1)) * spread * randf_range(0.45, 1.0))
	return rocket


func _draw() -> void:
	for rocket: Rocket in _rockets:
		if rocket.age < rise_time:
			_draw_rise(rocket, rocket.age / rise_time)
		else:
			_draw_sparks(rocket, (rocket.age - rise_time) / glow_time)


func _draw_rise(rocket: Rocket, share: float) -> void:
	var at: Vector2 = rocket.from.lerp(rocket.top, ease(share, 0.5))  # fast at first, slower toward the top
	var tail: Vector2 = rocket.from.lerp(rocket.top, ease(maxf(share - 0.08, 0.0), 0.5))
	draw_line(tail, at, Color(rocket.color, 0.6), 3.0, true)
	draw_circle(at, 3.5, Palette.WHITE, true, -1.0, true)


func _draw_sparks(rocket: Rocket, share: float) -> void:
	var fade: float = 1.0 - share * share
	draw_circle(rocket.top, 46.0 * share + 10.0, Color(Palette.WHITE, 0.5 * maxf(1.0 - share * 5.0, 0.0)), true, -1.0, true)
	for way: Vector2 in rocket.sparks:
		var at: Vector2 = rocket.top + way * ease(share, 0.35) + Vector2(0.0, sink * share * share)
		draw_circle(at, 4.0 * (1.0 - 0.6 * share), Color(rocket.color, fade), true, -1.0, true)
