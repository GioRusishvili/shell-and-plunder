class_name HitBurst
extends Node2D
## A cannonball strike: a bright flash, a ring of spray and splinters flying out,
## mostly the way the ball was travelling. Plays once, then removes itself.

## One splinter of the burst. (A small class inside this script: it only bundles values.)
class Splinter:
	var direction: Vector2
	var distance: float
	var spin: float
	var length: float
	var color: Color


@export_range(0.05, 5.0, 0.05, "suffix:s") var duration: float = 0.6
## Size of the whole burst: 1 for a cannonball hit, bigger for something breaking apart.
@export_range(0.1, 5.0, 0.05) var power: float = 1.0
@export_range(0, 40, 1) var splinter_count: int = 7
## The splinters' colors are picked from these.
@export var splinter_colors: PackedColorArray = PackedColorArray([Palette.WOOD, Palette.WOOD_DARK])

## Which way the ball was travelling (length 1), or zero to burst evenly all round.
## Set it before adding the burst to the scene tree.
var direction: Vector2 = Vector2.ZERO

const FLASH_TIME: float = 0.12

var _age: float = 0.0
var _splinters: Array[Splinter] = []

@onready var _sound: EffectSound = $Sound


func _ready() -> void:
	# The bigger the burst, the deeper and louder.
	_sound.volume_db += linear_to_db(sqrt(power))
	_sound.play_varied(1.0 / sqrt(power))
	for i: int in splinter_count:
		var splinter: Splinter = Splinter.new()
		var angle: float = randf() * TAU
		# Most splinters fly on through, the way the ball was going.
		if direction != Vector2.ZERO and randf() < 0.7:
			angle = direction.angle() + randf_range(-1.1, 1.1)
		splinter.direction = Vector2.from_angle(angle)
		splinter.distance = randf_range(25.0, 60.0) * power
		splinter.spin = randf_range(-10.0, 10.0)
		splinter.length = randf_range(6.0, 11.0) * sqrt(power)
		splinter.color = splinter_colors[randi() % splinter_colors.size()]
		_splinters.append(splinter)


func _process(delta: float) -> void:
	_age += delta
	if _age >= duration:
		hide()  # nothing left to see, but the sound may still be going
		if _age >= _sound.get_play_time():
			queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t: float = _age / duration  # 0 at the start, 1 at the end
	var travel: float = 1.0 - pow(1.0 - t, 3.0)  # fast at first, then slowing (ease out)
	if _age < FLASH_TIME:
		var flash: float = 1.0 - _age / FLASH_TIME
		draw_colored_polygon(_star_points(22.0 * power * (0.6 + 0.4 * flash), 8), Color(Palette.GOLD, flash))
		draw_circle(Vector2.ZERO, 9.0 * power * flash, Color(Palette.WHITE, flash))
	draw_circle(Vector2.ZERO, lerpf(6.0, 26.0 * power, travel), Color(Palette.FOAM, (1.0 - t) * 0.8), false, 3.0 * (1.0 - t) + 1.0, true)
	var fade: float = 1.0 - t * t  # splinters stay solid most of the way, then fade
	for splinter: Splinter in _splinters:
		var at: Vector2 = splinter.direction * splinter.distance * travel
		# draw_set_transform moves and turns everything drawn after it, until it is reset.
		draw_set_transform(at, splinter.spin * travel, Vector2.ONE)
		draw_rect(Rect2(-splinter.length * 0.5, -2.0, splinter.length, 4.0), Color(splinter.color, fade))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _star_points(radius: float, tips: int) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in tips * 2:
		var r: float = radius if i % 2 == 0 else radius * 0.45
		points.append(Vector2.from_angle(TAU * i / (tips * 2.0)) * r)
	return points
