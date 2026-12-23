class_name Flagship
extends CrabShip
## The Crab Admiral's flagship: a giant among the crab ships, and the first boss.
##
## It is a CrabShip in every way. The inherited scene gives it more of everything: health, cannons, weight. This
## script adds what a boss needs. It lies at anchor near its island until Old Barnacle comes close, and it never
## goes far from there: when its enemy gets away, it sails back and the crew mends the hull.

## It has seen its enemy (again).
signal fight_began
## Its enemy got away, and it sails back to its anchorage.
signal fight_broken_off
signal health_changed(current: int, maximum: int)

@export_group("Anchorage")
## It lets an enemy go who is farther away than this.
@export_range(0.0, 10000.0, 50.0, "suffix:px") var give_up_distance: float = 1500.0
## It never chases anybody farther than this from its anchorage.
@export_range(0.0, 10000.0, 50.0, "suffix:px") var leash: float = 1800.0
## The share of its health the crew mends every second while nobody is fighting.
@export_range(0.0, 1.0, 0.01, "suffix:/s") var mending: float = 0.04

@export_group("Sinking")
## Seconds between the bangs while it goes down.
@export_range(0.05, 5.0, 0.05, "suffix:s") var bang_interval: float = 0.35

const ARRIVED_DISTANCE: float = 90.0
## It takes up a fight again only when it is this much of its leash away from home, so it doesn't change its mind at
## the very end of it.
const COME_BACK_SHARE: float = 0.75

var _anchorage: Vector2 = Vector2.ZERO
var _is_going_home: bool = false
var _mended: float = 0.0  # health is a whole number, so this collects the fractions
var _next_bang_in: float = 0.0


func _ready() -> void:
	super()
	_anchorage = global_position
	_health.health_changed.connect(health_changed.emit)


func get_health() -> int:
	return _health.current_health


func get_max_health() -> int:
	return _health.max_health


func _give_orders(delta: float) -> void:
	if _is_going_home or is_at_anchor():
		_mend(delta)
	if not _is_going_home:
		super(delta)
		if not is_at_anchor() and is_instance_valid(target) and _has_got_away():
			_is_going_home = true
			_visuals.is_puzzled = false
			fight_broken_off.emit()
		return
	_ai.head_for(_anchorage, global_position, rotation, _motor.turn_rate)
	var from_home: float = global_position.distance_to(_anchorage)
	if from_home < leash * COME_BACK_SHARE and _is_target_close() and not _has_lost_sight():
		_weigh_anchor()
	elif from_home < ARRIVED_DISTANCE:
		_is_going_home = false
		_is_at_anchor = true


func _weigh_anchor() -> void:
	super()
	_is_going_home = false
	fight_began.emit()


func _has_got_away() -> bool:
	return global_position.distance_to(target.global_position) > give_up_distance or global_position.distance_to(_anchorage) > leash


func _mend(delta: float) -> void:
	_mended += _health.max_health * mending * delta
	var whole: int = floori(_mended)
	_mended -= whole
	_health.heal(whole)


# Something that big doesn't go down with one bang.
func _sink(delta: float) -> void:
	_next_bang_in -= delta
	if _next_bang_in <= 0.0:
		_next_bang_in = bang_interval
		_burst_apart(to_global(Vector2(randf_range(-100.0, 100.0), randf_range(-60.0, 60.0))))
	super(delta)
