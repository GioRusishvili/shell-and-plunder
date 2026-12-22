class_name GoldCoin
extends Area2D
## A gold coin from a sunken ship. It is tossed out of the wreck, floats on the water for
## a while, and sinks if nobody picks it up.
##
## A PickupMagnet that comes near calls attract(); the coin then flies to it, reports
## `collected` and removes itself. The coin never looks for anything on its own: it sits on
## the `pickup` layer with an empty mask, waiting to be found.

## The coin reached whoever attracted it. Emitted once, just before the coin is removed.
signal collected(value: int)

enum Phase { TOSSED, FLOATING, FLYING, SINKING }

## How long the toss out of the wreck takes.
@export_range(0.05, 5.0, 0.05, "suffix:s") var toss_time: float = 0.55
## How long the coin floats before it sinks.
@export_range(1.0, 300.0, 0.5, "suffix:s") var float_time: float = 30.0
## It blinks for this long before it sinks, as a warning.
@export_range(0.0, 60.0, 0.5, "suffix:s") var warning_time: float = 6.0
@export_range(0.05, 5.0, 0.05, "suffix:s") var sink_time: float = 0.7
## How quickly it speeds up when flying to a magnet.
@export_range(0.0, 10000.0, 10.0, "suffix:px/s²") var fly_acceleration: float = 1100.0
## It counts as collected this close to the magnet.
@export_range(1.0, 200.0, 1.0, "suffix:px") var collect_distance: float = 24.0

## How much gold the coin is worth.
var value: int = 1
var phase: Phase = Phase.TOSSED

var _phase_time: float = 0.0  # seconds spent in the current phase
var _toss_from: Vector2 = Vector2.ZERO
var _toss_to: Vector2 = Vector2.ZERO
var _collector: Node2D
var _fly_speed: float = 0.0

@onready var _visuals: GoldCoinVisuals = $Visuals


## Sets the coin up, before it is added to the world: worth `amount`, tossed between two
## spots (in world coordinates).
func toss(from: Vector2, to: Vector2, amount: int) -> void:
	_toss_from = from
	_toss_to = to
	value = amount


## Makes the coin fly to `collector`. A coin still in the air lands first.
func attract(collector: Node2D) -> void:
	_collector = collector
	if phase != Phase.TOSSED:
		_enter(Phase.FLYING)


## True once something has attracted the coin, so nobody else can claim it.
func is_claimed() -> bool:
	return is_instance_valid(_collector)


func _physics_process(delta: float) -> void:
	_phase_time += delta
	match phase:
		Phase.TOSSED:
			var t: float = minf(_phase_time / toss_time, 1.0)
			# Ease out: quick at first, slowing down toward the landing spot.
			global_position = _toss_from.lerp(_toss_to, 1.0 - (1.0 - t) * (1.0 - t))
			if t >= 1.0:
				_enter(Phase.FLYING if is_claimed() else Phase.FLOATING)
		Phase.FLOATING:
			if _phase_time >= float_time:
				_enter(Phase.SINKING)
		Phase.FLYING:
			_fly(delta)
		Phase.SINKING:
			if _phase_time >= sink_time:
				queue_free()


func _process(_delta: float) -> void:
	_visuals.toss_progress = _phase_time / toss_time if phase == Phase.TOSSED else 1.0
	_visuals.sink_progress = _phase_time / sink_time if phase == Phase.SINKING else 0.0
	_visuals.is_afloat = phase == Phase.FLOATING
	_visuals.is_blinking = phase == Phase.FLOATING and _phase_time > float_time - warning_time


# Speeds up all the way, so it always catches a ship that is sailing away from it.
func _fly(delta: float) -> void:
	if not is_claimed():
		_enter(Phase.FLOATING)  # the collector is gone
		return
	_fly_speed += fly_acceleration * delta
	global_position = global_position.move_toward(_collector.global_position, _fly_speed * delta)
	if global_position.distance_to(_collector.global_position) <= collect_distance:
		collected.emit(value)
		queue_free()


func _enter(new_phase: Phase) -> void:
	phase = new_phase
	_phase_time = 0.0
	_fly_speed = 0.0
	# Coins float under the ships, but hop on deck over the top of everything.
	z_index = 10 if phase == Phase.FLYING else 0
