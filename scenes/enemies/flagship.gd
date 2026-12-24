class_name Flagship
extends CrabShip
## The Crab Admiral's flagship: a giant among the crab ships, and the first boss.
##
## It is a CrabShip in every way. The inherited scene gives it more of everything: health, cannons, weight. This
## script adds what a boss needs. It lies at anchor near its island until Old Barnacle comes close, and it never
## goes far from there: when its enemy gets away, it sails back and the crew mends the hull.
##
## It doesn't sink: when it is beaten, it limps to the island and runs aground there.

## It has seen its enemy (again).
signal fight_began
## Its enemy got away, and it sails back to its anchorage.
signal fight_broken_off
signal health_changed(current: int, maximum: int)
## From now on it fires its mortar, too.
signal mortar_loaded
## It is in trouble and wants this many crab ships to help.
signal escorts_called(count: int)
## Beaten, it has reached the shore and will never sail again.
signal ran_aground

## CALM: only broadsides. ANGRY: the mortar as well. FURIOUS: bigger volleys, and escorts.
enum Mood { CALM, ANGRY, FURIOUS }

@export_group("Anchorage")
## It lets an enemy go who is farther away than this.
@export_range(0.0, 10000.0, 50.0, "suffix:px") var give_up_distance: float = 1500.0
## It never chases anybody farther than this from its anchorage.
@export_range(0.0, 10000.0, 50.0, "suffix:px") var leash: float = 1800.0
## The share of its health the crew mends every second while nobody is fighting.
@export_range(0.0, 1.0, 0.01, "suffix:/s") var mending: float = 0.04

@export_group("Tricks")
## With less than this share of its health left, it gets angry.
@export_range(0.0, 1.0, 0.01) var angry_below: float = 0.67
## With less than this share of its health left, it gets furious.
@export_range(0.0, 1.0, 0.01) var furious_below: float = 0.34
## Mortar shots in a volley when it is angry.
@export_range(1, 20, 1) var angry_shots: int = 3
## Mortar shots in a volley when it is furious.
@export_range(1, 20, 1) var furious_shots: int = 5
## Seconds between getting angry and the first mortar shot, so there is time to see what is new.
@export_range(0.0, 10.0, 0.1, "suffix:s") var mortar_delay: float = 1.5
## The crab ships it calls, once in a run.
@export_range(0, 10, 1) var escorts: int = 2

@export_group("Beaten")
## It gives up looking for the shore after this long, and stays where it is.
@export_range(1.0, 120.0, 1.0, "suffix:s") var longest_limp: float = 35.0
## Seconds between the bangs on its last way.
@export_range(0.05, 5.0, 0.05, "suffix:s") var bang_interval: float = 0.5

const ARRIVED_DISTANCE: float = 90.0
## It takes up a fight again only when it is this much of its leash away from home, so it doesn't change its mind at
## the very end of it.
const COME_BACK_SHARE: float = 0.75

## The middle of the island it guards. Whoever puts it on the water hands this over.
var island_middle: Vector2 = Vector2.ZERO

var mood: Mood = Mood.CALM

var _has_called_escorts: bool = false
var _anchorage: Vector2 = Vector2.ZERO
var _is_going_home: bool = false
var _mended: float = 0.0  # health is a whole number, so this collects the fractions
var _next_bang_in: float = 0.0
var _is_beaten: bool = false
var _limping_for: float = 0.0

@onready var _mortar: Mortar = $Mortar
@onready var _flagship_visuals: FlagshipVisuals = $Visuals


func _ready() -> void:
	super()
	_anchorage = global_position
	_mortar.projectile_parent = projectile_parent
	_health.health_changed.connect(health_changed.emit)
	_health.damaged.connect(_on_damaged.unbind(1))


func get_health() -> int:
	return _health.current_health


func get_max_health() -> int:
	return _health.max_health


## The shares of its health at which something new happens.
func get_turning_points() -> Array[float]:
	return [angry_below, furious_below]


## False once it is beaten, although it doesn't sink.
func is_afloat() -> bool:
	return not _is_beaten


func _give_orders(delta: float) -> void:
	if _is_beaten:
		_limp_ashore(delta)
		return
	if _is_going_home or is_at_anchor():
		_mend(delta)
	if not _is_going_home:
		super(delta)
		if not is_at_anchor() and is_instance_valid(target) and _has_got_away():
			_is_going_home = true
			_visuals.is_puzzled = false
			_mortar.stop()
			fight_broken_off.emit()
		elif mood != Mood.CALM and is_instance_valid(_ai.target):  # it has none while it can't see anybody
			_mortar.bombard(target as OldBarnacle, angry_shots if mood == Mood.ANGRY else furious_shots)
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


func _get_mood_for(health_left: float) -> Mood:
	if health_left < furious_below:
		return Mood.FURIOUS
	return Mood.ANGRY if health_left < angry_below else Mood.CALM


func _set_mood(new_mood: Mood) -> void:
	mood = new_mood
	_flagship_visuals.damage_shown = mood


# Every hit can be the one that changes how it fights.
func _on_damaged() -> void:
	var new_mood: Mood = _get_mood_for(_health.get_ratio())
	if new_mood <= mood or _health.is_dead():
		return
	_set_mood(new_mood)
	_visuals.play_alarm()
	_mortar.hold_fire(mortar_delay)
	if mood == Mood.FURIOUS and not _has_called_escorts:
		_has_called_escorts = true
		escorts_called.emit(escorts)
	else:
		mortar_loaded.emit()


func _on_died() -> void:
	_mortar.stop()
	_is_beaten = true
	_is_going_home = false
	_visuals.is_puzzled = false
	_flagship_visuals.damage_shown = Mood.FURIOUS
	_hurtbox.set_active(false)
	_burst_apart(global_position)
	_loot_drop.drop(global_position)
	sunk.emit(global_position)


func _has_got_away() -> bool:
	return global_position.distance_to(target.global_position) > give_up_distance or global_position.distance_to(_anchorage) > leash


func _mend(delta: float) -> void:
	_mended += _health.max_health * mending * delta
	var whole: int = floori(_mended)
	_mended -= whole
	_health.heal(whole)
	if whole > 0:
		_set_mood(_get_mood_for(_health.get_ratio()))  # and it calms down again


# Back to the anchorage first, where the way to the shore is clear, and then straight at the island.
func _limp_ashore(delta: float) -> void:
	const CLOSE_ENOUGH: float = 250.0
	_limping_for += delta
	_next_bang_in -= delta
	if _next_bang_in <= 0.0:
		_next_bang_in = bang_interval
		_burst_apart(to_global(Vector2(randf_range(-100.0, 100.0), randf_range(-60.0, 60.0))))
	var to_island: float = global_position.distance_to(island_middle)
	if to_island > _anchorage.distance_to(island_middle) + CLOSE_ENOUGH:
		_ai.head_for(_anchorage, global_position, rotation, _motor.turn_rate)
	else:
		_ai.steer_straight_for(island_middle, global_position, rotation, _motor.turn_rate)
		if _has_struck_land():
			_run_aground()
			return
	if _limping_for > longest_limp:
		_run_aground()


func _has_struck_land() -> bool:
	for i: int in get_slide_collision_count():
		var struck: CollisionObject2D = get_slide_collision(i).get_collider() as CollisionObject2D
		if struck != null and struck.collision_layer & OpenWater.LAND_LAYER != 0:
			return true
	return false


# From now on it is a wreck: it lies there and burns.
func _run_aground() -> void:
	velocity = Vector2.ZERO
	_motor.throttle = 0.0
	set_physics_process(false)
	_flagship_visuals.is_abandoned = true
	_burst_apart(to_global(Vector2(100.0, 0.0)))
	ran_aground.emit()
