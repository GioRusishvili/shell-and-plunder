class_name InkCloud
extends Node2D
## A blob of ink that flies over, bursts on the water and spreads into a cloud. It hurts nobody, but it lies on top of the
## marks of the arms, so nobody sees where they are going to strike. The current carries it along.
##
## The node is the spot on the water. Only the flying blob is drawn somewhere else.

@export_range(0.05, 10.0, 0.05, "suffix:s") var flight_time: float = 0.9
## How high the blob flies, on the screen.
@export_range(0.0, 1000.0, 10.0, "suffix:px") var flight_height: float = 150.0
@export_range(10.0, 1000.0, 5.0, "suffix:px") var radius: float = 135.0
@export_range(0.05, 10.0, 0.05, "suffix:s") var spread_time: float = 0.7
## How long it stays, and how long it takes to fade after that.
@export_range(0.1, 60.0, 0.1, "suffix:s") var stay_time: float = 6.0
@export_range(0.05, 10.0, 0.05, "suffix:s") var fade_time: float = 1.5

const PUFFS: int = 9
const ON_THE_WATER: int = -1  # like the marks of the arms; the cloud comes later in the tree, so it covers them
const IN_THE_AIR: int = 3

## Tells how the water runs at a spot in the world: a function that takes a Vector2 and returns one.
var flow: Callable

var _from: Vector2 = Vector2.ZERO  # where it comes from, seen from the landing spot
var _age: float = 0.0
var _seed: float = 0.0

@onready var _splat: EffectSound = $SplatSound


## Sets it up before it is added. `from` is where it was spat, seen from the landing spot.
func launch(from: Vector2) -> void:
	_from = from


func _ready() -> void:
	_seed = randf() * TAU
	z_as_relative = false
	z_index = IN_THE_AIR


func _physics_process(delta: float) -> void:
	var was_flying: bool = is_flying()
	_age += delta
	if is_flying():
		return
	if was_flying:
		z_index = ON_THE_WATER
		_splat.play_varied(0.6)
	if flow.is_valid():
		var current: Vector2 = flow.call(global_position)
		global_position += current * delta
	if _age >= flight_time + stay_time + fade_time:
		queue_free()


func _process(_delta: float) -> void:
	queue_redraw()


func is_flying() -> bool:
	return _age < flight_time


## Pulls itself apart early, when whoever spat it is gone.
func fade() -> void:
	_age = maxf(_age, flight_time + stay_time)


## How far it reaches right now.
func get_radius() -> float:
	if is_flying():
		return 0.0
	return radius * lerpf(0.25, 1.0, ease(minf((_age - flight_time) / spread_time, 1.0), 0.3))


func _draw() -> void:
	if is_flying():
		_draw_blob(_age / flight_time)
		return
	var size: float = get_radius()
	var strength: float = 1.0 - clampf((_age - flight_time - stay_time) / fade_time, 0.0, 1.0)
	var ink: Color = Palette.KRAKEN_INK
	ink.a = 0.93 * strength
	# One circle in the middle and a ring of smaller ones that swell and shrink, each in its own rhythm.
	draw_circle(Vector2.ZERO, size * 0.72, ink)
	for i: int in PUFFS:
		var angle: float = _seed + TAU * i / PUFFS
		var swell: float = 1.0 + 0.12 * sin(_age * 1.7 + i * 2.3)
		draw_circle(Vector2.from_angle(angle) * size * 0.66, size * 0.34 * swell, ink)
	for i: int in 4:
		var spot: Vector2 = Vector2.from_angle(_seed * 2.0 + i * 1.9 + _age * 0.2) * size * 0.45
		draw_circle(spot, size * 0.13, Color(Palette.KRAKEN_DARK.lightened(0.18), 0.8 * strength))


func _draw_blob(progress: float) -> void:
	var at: Vector2 = _from * (1.0 - progress)
	draw_circle(at, 14.0, Color(Palette.INK, 0.25))
	at.y -= sin(progress * PI) * flight_height
	draw_circle(at, 20.0, Palette.KRAKEN_INK)
	draw_circle(at + Vector2(-6.0, -7.0), 5.0, Color(Palette.WHITE, 0.5))
