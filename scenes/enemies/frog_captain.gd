class_name FrogCaptain
extends FrogRaider
## Captain Longleap: a rival who has been looking for treasure, too, and fights with one of the finds. Sunk, it is yours.
##
## The captain fires broadsides like a crab ship and leaps over cannonballs like any frog. On top of that comes the pounce,
## which goes through these steps:
## - CROUCHING: the captain lies still and a mark shows where it will land. White, it follows the ship; red, it stays.
## - POUNCING: up in the air, on the way to the mark.
## - DIZZY: it has landed on a closed shell, and that hurts.
## A leap and a pounce cost the same breath. After either of them, the captain can't dodge for a while.

## The captain's health, for the bar at the top of the screen.
signal health_changed(current: int, maximum: int)

enum Move { NONE, CROUCHING, POUNCING, DIZZY }

@export_group("Pouncing")
## The first pounce comes this long after the captain does, and the next ones follow at the same pace.
@export_range(0.5, 60.0, 0.1, "suffix:s") var pounce_interval: float = 6.0
## It pounces on a ship that is closer than this...
@export_range(0.0, 2000.0, 10.0, "suffix:px") var pounce_range: float = 480.0
## ...and farther away than this.
@export_range(0.0, 2000.0, 10.0, "suffix:px") var pounce_from: float = 130.0
@export_range(0.1, 10.0, 0.05, "suffix:s") var crouch_time: float = 1.5
## For this share of that time the mark follows the ship. Then it stays where it is.
@export_range(0.0, 1.0, 0.05) var follow_share: float = 0.4
## Everybody this close to the landing spot gets hurt.
@export_range(1.0, 1000.0, 5.0, "suffix:px") var pounce_radius: float = 105.0
## Damage of a landing, as a share of a cannonball.
@export_range(0.0, 20.0, 0.1) var pounce_share: float = 2.2
@export_range(0.0, 20.0, 0.1, "suffix:s") var dizzy_time: float = 3.5
@export var blast_scene: PackedScene

## What it fights with. Set it before adding the captain.
var find: Find
## How many of them Old Barnacle has already.
var owned: int = 0

var _move: Move = Move.NONE
var _move_age: float = 0.0
var _next_pounce_in: float = 0.0

@onready var _captain_visuals: FrogCaptainVisuals = $Visuals
@onready var _mark: StrikeMark = $StrikeMark


func _ready() -> void:
	super()
	_next_pounce_in = pounce_interval
	_health.health_changed.connect(health_changed.emit)
	if find != null:
		find.arm([_left_battery, _right_battery], owned)
		pounce_radius *= 1.0 + find.rival_pounce_growth
		_captain_visuals.find_icon = find.icon
	_mark.radius = pounce_radius
	_mark.ring_scale = 2.0


func get_health() -> int:
	return _health.current_health


func get_max_health() -> int:
	return _health.max_health


## True while there is a red mark to get away from.
func is_pouncing() -> bool:
	return is_afloat() and (_move == Move.POUNCING or _move == Move.CROUCHING and _is_mark_set())


## Seconds until it lands, while is_pouncing().
func get_landing_time() -> float:
	return leap_time - _leap_age if _move == Move.POUNCING else crouch_time - _move_age + leap_time


## Where it is going to land, while is_pouncing().
func get_landing_spot() -> Vector2:
	return _mark.global_position


func is_dizzy() -> bool:
	return _move == Move.DIZZY


## Breaks off the fight and sails away.
func withdraw() -> void:
	_stay_left = 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	_mark.visible = is_afloat() and _move in [Move.CROUCHING, Move.POUNCING]
	if _mark.visible:
		_mark.show_countdown(1.0 - get_landing_time() / (crouch_time + leap_time), is_pouncing())


func _process(delta: float) -> void:
	super(delta)
	_captain_visuals.is_dizzy = is_dizzy() and is_afloat()
	_captain_visuals.is_crouching = _move == Move.CROUCHING


func _follow_plan(delta: float) -> void:
	_move_age += delta
	match _move:
		Move.CROUCHING:
			_crouch()
			return
		Move.DIZZY:
			_lie_still()
			if _move_age >= dizzy_time:
				_enter(Move.NONE)
			return
	_next_pounce_in -= delta
	if _next_pounce_in <= 0.0 and _can_pounce():
		_enter(Move.CROUCHING)
		return
	var is_puzzled: bool = _has_lost_sight()
	_visuals.is_puzzled = is_puzzled
	_ai.target = null if is_puzzled else target
	_ai.think(global_position, rotation, velocity, _motor.turn_rate, delta)


# Only time makes the captain leave. A full purse doesn't.
func _has_had_enough() -> bool:
	return _stay_left <= 0.0


# Someone who gathers strength for a pounce, or sees stars, doesn't dodge.
func _can_leap() -> bool:
	return super() and _move == Move.NONE


func _can_pounce() -> bool:
	var distance: float = global_position.distance_to(target.global_position)
	return _can_leap() and distance > pounce_from and distance < pounce_range and not _has_lost_sight() and not _is_target_under() and not _course_finder.is_land_between(target.global_position)


func _is_target_under() -> bool:
	return (target as OldBarnacle).get_dive().is_under()


func _is_mark_set() -> bool:
	return _move_age >= crouch_time * follow_share


func _lie_still() -> void:
	_ai.throttle = 0.0
	_ai.steer = 0.0


func _crouch() -> void:
	_lie_still()
	if _status_effects.is_slowed():
		_enter(Move.NONE)  # a chain spoils it
		return
	if not _is_mark_set():
		var ship: OldBarnacle = target as OldBarnacle
		_mark.global_position = ship.global_position + Foresight.get_way(ship.velocity, ship.get_turn_rate(), get_landing_time())
		_mark.reset_physics_interpolation()
	rotation = rotate_toward(rotation, global_position.angle_to_point(_mark.global_position), 4.0 * get_physics_process_delta_time())
	if _move_age >= crouch_time:
		_enter(Move.POUNCING)
		_jump((_mark.global_position - global_position) / leap_time)


func _come_down() -> void:
	super()
	if _move != Move.POUNCING:
		return
	_next_pounce_in = pounce_interval
	# Look before the blast goes off: a shell that is closed now has stopped it.
	var victim: Hurtbox = Hurtbox.find_at(self, global_position, pounce_radius, PLAYER_LAYER)
	_enter(Move.DIZZY if victim != null and victim.is_armored else Move.NONE)
	var blast: Blast = blast_scene.instantiate() as Blast
	blast.radius = pounce_radius
	blast.strike_mask = PLAYER_LAYER
	blast.damage = roundi(_left_battery.damage * pounce_share)
	var splash: Splash = leap_splash_scene.instantiate() as Splash
	splash.ring_radius = pounce_radius
	splash.droplet_count = 24
	splash.duration = 0.9
	blast.effect = splash
	_place_effect(blast, global_position)


func _flee() -> void:
	super()
	_enter(Move.NONE)
	_visuals.is_puzzled = false


func _on_died() -> void:
	_enter(Move.NONE)
	super()


func _enter(new_move: Move) -> void:
	_move = new_move
	_move_age = 0.0
