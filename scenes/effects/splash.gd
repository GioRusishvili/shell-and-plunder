class_name Splash
extends Node2D
## A little splash in the sea: a ring of foam spreading out and droplets hopping away.
## It plays once, then removes itself.

## How long the splash lasts.
@export_range(0.05, 5.0, 0.05, "suffix:s") var duration: float = 0.7
## How far the foam ring spreads.
@export_range(1.0, 200.0, 1.0, "suffix:px") var ring_radius: float = 34.0
@export_range(0, 32, 1) var droplet_count: int = 7

## The ring of a cannonball's splash. The sound is made for this size.
const USUAL_RING: float = 34.0

var _age: float = 0.0
var _droplet_angles: PackedFloat32Array = []

@onready var _sound: EffectSound = $Sound


func _ready() -> void:
	_sound.play_varied(sqrt(USUAL_RING / ring_radius))  # a big splash sounds deeper
	for i: int in droplet_count:
		_droplet_angles.append(TAU * i / droplet_count + randf_range(-0.3, 0.3))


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
	var fade: float = 1.0 - t
	# The foam ring spreads fast at first, then slows down (ease out).
	var spread: float = 1.0 - pow(1.0 - t, 3.0)
	draw_circle(Vector2.ZERO, lerpf(4.0, ring_radius, spread), Color(Palette.FOAM, fade * 0.9), false, lerpf(4.0, 1.0, t), true)
	# A white burst in the middle at the very start.
	if t < 0.35:
		draw_circle(Vector2.ZERO, lerpf(9.0, 3.0, t / 0.35), Color(Palette.WHITE, 1.0 - t / 0.35))
	# Droplets fly outward and up, then fall back down (y is up on screen = negative).
	var hop: float = 16.0 * 4.0 * t * (1.0 - t)
	for angle: float in _droplet_angles:
		var p: Vector2 = Vector2.from_angle(angle) * lerpf(4.0, ring_radius * 0.85, spread) + Vector2(0.0, -hop)
		draw_circle(p, lerpf(3.0, 1.5, t), Color(Palette.FOAM, fade), true, -1.0, true)
