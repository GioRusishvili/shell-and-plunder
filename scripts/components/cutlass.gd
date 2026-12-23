class_name Cutlass
extends Area2D
## A blade that sweeps through everything in front of its owner.
##
## The owner calls swing(). The blade then goes through these phases:
## - WIND_UP: it is pulled back, for a moment. Nothing is hit yet.
## - SWING: it sweeps from one side to the other. Every Hurtbox it passes is hit, once.
## - RECOVERY: it has come to rest, but isn't ready yet.
##
## The area's shape (a circle) says how far the blade reaches, its mask whom it can hit. Its +X is the way the
## owner is facing. The owner reads get_blade_angle() to draw the blade.

## A swing has begun.
signal swung
## The blade has hit something.
signal struck(target: Hurtbox)
## The blade has glanced off something armored. `direction` is the way the blow was travelling.
signal deflected(direction: Vector2)

enum Phase { READY, WIND_UP, SWING, RECOVERY }

@export_range(1, 1000, 1) var damage: int = 1
## How wide the blade sweeps, evenly to both sides.
@export_range(10.0, 360.0, 1.0, "radians_as_degrees") var arc: float = deg_to_rad(150.0)

## The blade doesn't go through these: walls. What it hits may be on one of them itself, as a crate is.
@export_flags_2d_physics var stopped_by: int = 128  # barrier

@export_group("Timing")
@export_range(0.0, 2.0, 0.01, "suffix:s") var wind_up_time: float = 0.05
@export_range(0.01, 2.0, 0.01, "suffix:s") var swing_time: float = 0.12
@export_range(0.0, 2.0, 0.01, "suffix:s") var recovery_time: float = 0.16
## The blade sticks for this long when it hits something. That makes a hit feel heavy.
@export_range(0.0, 0.5, 0.01, "suffix:s") var hit_pause: float = 0.05
## A swing asked for this shortly before the blade is ready isn't lost: it starts as soon as it can.
@export_range(0.0, 1.0, 0.01, "suffix:s") var memory: float = 0.2

## Things have a size: the blade touches them a little before it reaches their middle.
const TOUCH_ANGLE: float = 0.35
## How far the blade is pulled back in the wind-up.
const PULL_BACK: float = 0.3

var phase: Phase = Phase.READY

var _phase_time: float = 0.0  # seconds spent in the current phase
var _pause_left: float = 0.0
var _wanted_left: float = 0.0  # how long a swing that came too early is still remembered
var _way: float = 1.0  # 1 sweeps clockwise, -1 the other way
var _blade_angle: float = 0.0
var _struck: Array[Hurtbox] = []  # already hit by this swing


func _ready() -> void:
	_blade_angle = -arc * 0.5


func _physics_process(delta: float) -> void:
	_wanted_left = maxf(_wanted_left - delta, 0.0)
	if _pause_left > 0.0:
		_pause_left -= delta
		return
	_phase_time += delta
	match phase:
		Phase.READY:
			if _wanted_left > 0.0:
				_begin()
		Phase.WIND_UP:
			var pulled: float = minf(_phase_time / maxf(wind_up_time, 0.001), 1.0)
			_blade_angle = _way * (-arc * 0.5 - PULL_BACK * pulled)
			if _phase_time >= wind_up_time:
				_enter(Phase.SWING)
		Phase.SWING:
			var share: float = minf(_phase_time / swing_time, 1.0)
			_blade_angle = _way * lerpf(-arc * 0.5, arc * 0.5, share)
			_strike()
			if _phase_time >= swing_time:
				_enter(Phase.RECOVERY)
		Phase.RECOVERY:
			if _phase_time >= recovery_time:
				_way = -_way  # the blade is on the other side now, so the next swing comes back
				_enter(Phase.READY)


## Asks for a swing. It starts at once, or as soon as the blade is ready.
func swing() -> void:
	_wanted_left = memory
	if phase == Phase.READY:
		_begin()


## Puts the blade away in the middle of anything.
func stop() -> void:
	_wanted_left = 0.0
	_pause_left = 0.0
	_blade_angle = _way * -arc * 0.5
	_enter(Phase.READY)


## True from the wind-up until the blade has come to rest.
func is_swinging() -> bool:
	return phase == Phase.WIND_UP or phase == Phase.SWING


## Where the blade points: 0 is straight ahead, positive is clockwise.
func get_blade_angle() -> float:
	return _blade_angle


## How far the wind-up has come, from 0 to 1. 0 in every other phase.
func get_wind_up() -> float:
	return minf(_phase_time / maxf(wind_up_time, 0.001), 1.0) if phase == Phase.WIND_UP else 0.0


## Where this sweep began, for drawing the trail behind the blade.
func get_sweep_start() -> float:
	return _way * -arc * 0.5


## How much of the trail is left to see: 1 during the sweep, then fading to 0.
func get_trail() -> float:
	match phase:
		Phase.SWING:
			return 1.0
		Phase.RECOVERY:
			return 1.0 - minf(_phase_time / maxf(recovery_time, 0.001), 1.0)
	return 0.0


func _begin() -> void:
	_wanted_left = 0.0
	_struck.clear()
	_enter(Phase.WIND_UP)
	swung.emit()


# The physics engine knows who is close enough. Whether the blade has got to them is a matter of angles.
func _strike() -> void:
	for area: Area2D in get_overlapping_areas():
		var target: Hurtbox = area as Hurtbox
		if target == null or target in _struck:
			continue
		var angle: float = get_angle_to(target.global_position)
		if absf(angle) > arc * 0.5 + TOUCH_ANGLE or (angle - _blade_angle) * _way > TOUCH_ANGLE:
			continue  # beside or behind the owner, or the blade is still on its way there
		if _is_behind_something(target):
			continue
		_struck.append(target)
		var direction: Vector2 = global_position.direction_to(target.global_position)
		_pause_left = hit_pause
		if target.take_hit(damage, direction):
			struck.emit(target)
		else:
			deflected.emit(direction)


# Follows a line from the owner to the target, and looks at the first thing in the way.
func _is_behind_something(target: Hurtbox) -> bool:
	var ray: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position, target.global_position, stopped_by)
	var found: Dictionary = get_world_2d().direct_space_state.intersect_ray(ray)
	if found.is_empty():
		return false
	var obstacle: Node = found["collider"] as Node
	return not obstacle.is_ancestor_of(target)  # a crate isn't in its own way


func _enter(new_phase: Phase) -> void:
	phase = new_phase
	_phase_time = 0.0
