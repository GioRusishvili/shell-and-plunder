class_name FrogRaider
extends CrabShip
## A frog pirate. It doesn't want a fight, it wants gold.
##
## It moves through these phases:
## - GREEDY: it collects the gold that floats around. If there is none, it comes alongside the ship and snatches some.
## - LEAPING: it jumps over cannonballs. Up there, nothing hits it.
## - FLEEING: its purse is full or its time is up, so it makes off.
##
## After a leap it has to rest before the next one, and the more gold it carries, the slower it is. Sunk, it drops
## everything it has taken.

## It has been beside the ship long enough to reach into the hold. Whoever counts the gold answers with snatch().
signal alongside
## It is gone, and this gold with it.
signal got_away(gold: int)

enum Phase { GREEDY, LEAPING, FLEEING }

@export_group("Gold")
## It can't carry more than this.
@export_range(1, 1000, 1) var purse_size: int = 25
## Share of its speed that a full purse costs.
@export_range(0.0, 1.0, 0.05) var load_slowdown: float = 0.4
## It sees floating gold from this far away.
@export_range(0.0, 5000.0, 10.0, "suffix:px") var sight: float = 1100.0
## To snatch gold from the ship, it has to be this close...
@export_range(0.0, 1000.0, 5.0, "suffix:px") var snatch_distance: float = 165.0
## ...for this long.
@export_range(0.0, 10.0, 0.1, "suffix:s") var snatch_time: float = 0.7
## Then it has had enough and flees, whatever it has got.
@export_range(1.0, 300.0, 1.0, "suffix:s") var longest_stay: float = 28.0
## This far from the ship, it has got away.
@export_range(0.0, 5000.0, 10.0, "suffix:px") var get_away_distance: float = 1300.0

@export_group("Leaping")
## It needs this long to notice a cannonball. From close by, that is too slow.
@export_range(0.0, 2.0, 0.01, "suffix:s") var reaction_time: float = 0.1
@export_range(0.1, 5.0, 0.05, "suffix:s") var leap_time: float = 0.85
@export_range(0.0, 2000.0, 10.0, "suffix:px/s") var leap_speed: float = 380.0
## It rests this long before it can leap again.
@export_range(0.0, 30.0, 0.1, "suffix:s") var leap_rest: float = 3.5
@export var leap_splash_scene: PackedScene

const PLAYER_LAYER: int = 1  # the `player` physics layer
## Cannonballs that pass it closer than this are worth a leap.
const DANGER_RADIUS: float = 80.0
## How often it looks around for the nearest coin.
const LOOK_INTERVAL: float = 0.25

var phase: Phase = Phase.GREEDY
## The gold it has taken so far.
var purse: int = 0

var _phase_before_leap: Phase = Phase.GREEDY
var _leap_age: float = 0.0
var _leap_rest_left: float = 0.0
var _seen_danger_for: float = 0.0
var _stay_left: float = 0.0
var _beside_ship_for: float = 0.0
var _has_snatched: bool = false
var _next_look_in: float = 0.0
var _coin: GoldCoin
var _own_layer: int = 0  # its collision layer and mask on the water
var _own_mask: int = 0
var _is_landing: bool = false  # on the water again, but not solid yet

@onready var _frog_visuals: FrogRaiderVisuals = $Visuals
@onready var _magnet: PickupMagnet = $PickupMagnet
@onready var _ball_watch: Area2D = $BallWatch
@onready var _leap_sound: EffectSound = $LeapSound


func _ready() -> void:
	super()
	_own_layer = collision_layer
	_own_mask = collision_mask
	_stay_left = longest_stay
	_magnet.gold_collected.connect(_on_gold_collected)


## How much more fits into its purse.
func get_room() -> int:
	return maxi(purse_size - purse, 0)


## How full its purse is, from 0 to 1. The last coin may be worth more than the room that was left: it is squeezed in.
func get_load() -> float:
	return minf(float(purse) / purse_size, 1.0)


## Takes this much gold from the ship: it flies over as a coin. Nothing is fine, too.
func snatch(amount: int, from: Vector2) -> void:
	_has_snatched = true
	if amount <= 0:
		return
	var coin: GoldCoin = _loot_drop.coin_scene.instantiate() as GoldCoin
	coin.toss(from, from.lerp(global_position, 0.3), amount)
	coin.collected.connect(_magnet.gold_collected.emit)
	pickup_parent.add_child(coin)
	coin.global_position = from
	coin.reset_physics_interpolation()
	coin.attract(_magnet)


func _physics_process(delta: float) -> void:
	_leap_rest_left = maxf(_leap_rest_left - delta, 0.0)
	if phase == Phase.LEAPING and is_afloat():
		_fly(delta)
		return
	if _is_landing:
		_try_to_land()
	super(delta)


func _process(delta: float) -> void:
	super(delta)
	_frog_visuals.leap_progress = _leap_age / leap_time if phase == Phase.LEAPING else 0.0
	_frog_visuals.load_share = get_load()


func _give_orders(delta: float) -> void:
	_ai.wants_fire_left = false
	_ai.wants_fire_right = false
	if not is_instance_valid(target):
		_ai.throttle = 0.0
		_ai.steer = 0.0
		return
	_seen_danger_for = _seen_danger_for + delta if _is_in_danger() else 0.0
	if _seen_danger_for >= reaction_time and _can_leap():
		_leap()
		return
	_stay_left -= delta
	if phase == Phase.FLEEING:
		_run_away()
	elif _has_had_enough():
		_flee()
	else:
		_follow_plan(delta)
	_ai.throttle *= 1.0 - load_slowdown * get_load()


# What it does as long as it isn't fleeing.
func _follow_plan(delta: float) -> void:
	_look_for_gold(delta)


func _has_had_enough() -> bool:
	return get_room() == 0 or _stay_left <= 0.0


# Floating gold first. Only without any does it dare to come close.
func _look_for_gold(delta: float) -> void:
	_next_look_in -= delta
	if _next_look_in <= 0.0 or not is_instance_valid(_coin):
		_next_look_in = LOOK_INTERVAL
		_coin = _find_coin()
	if _coin != null:
		_beside_ship_for = 0.0
		_sail_to(_coin.global_position)
		return
	if _has_snatched:
		_flee()
		return
	if _has_lost_sight():
		_ai.throttle = 0.0
		return
	_sail_to(target.global_position)
	var ship: OldBarnacle = target as OldBarnacle
	# There is nothing to snatch from a closed shell, or under water.
	if ship.get_shell_tuck().is_tucked() or ship.get_dive().is_under() or ship.is_moored:
		_beside_ship_for = 0.0
	elif global_position.distance_to(ship.global_position) < snatch_distance:
		_beside_ship_for += delta
		if _beside_ship_for >= snatch_time:
			alongside.emit()
			_has_snatched = true
	else:
		_beside_ship_for = 0.0


# Sharp turns need little speed, or it would circle around a coin forever.
func _sail_to(spot: Vector2) -> void:
	const SLOW_TURN: float = deg_to_rad(50.0)
	_ai.head_for(spot, global_position, rotation, _motor.turn_rate)
	if absf(angle_difference(rotation, global_position.angle_to_point(spot))) > SLOW_TURN:
		_ai.throttle *= 0.45


# The nearest coin that nobody has claimed, or null.
func _find_coin() -> GoldCoin:
	var nearest: GoldCoin = null
	var shortest: float = sight
	for child: Node in pickup_parent.get_children():
		var coin: GoldCoin = child as GoldCoin
		if coin == null or coin.is_claimed() or coin.phase == GoldCoin.Phase.SINKING:
			continue
		var distance: float = global_position.distance_to(coin.global_position)
		if distance < shortest and not OpenWater.is_land_at(self, coin.global_position):
			shortest = distance
			nearest = coin
	return nearest


func _flee() -> void:
	phase = Phase.FLEEING
	_magnet.set_active(false)
	sea_current = null  # the current at the edge of the map would hold it back forever


# Straight away from the ship, until nobody can see it any more.
func _run_away() -> void:
	const FAR_AHEAD: float = 1000.0
	var away: Vector2 = target.global_position.direction_to(global_position)
	_ai.head_for(global_position + away * FAR_AHEAD, global_position, rotation, _motor.turn_rate)
	if global_position.distance_to(target.global_position) > get_away_distance:
		got_away.emit(purse)
		queue_free()


# Whether a cannonball is going to pass very close by within the next second.
func _is_in_danger() -> bool:
	for area: Area2D in _ball_watch.get_overlapping_areas():
		var ball: Cannonball = area as Cannonball
		if ball == null:
			continue
		var to_ball: Vector2 = ball.global_position - global_position
		var way: Vector2 = ball.velocity - velocity
		var closest_in: float = clampf(-to_ball.dot(way) / maxf(way.length_squared(), 1.0), 0.0, 1.0)
		if (to_ball + way * closest_in).length() < DANGER_RADIUS:
			return true
	return false


# Nobody leaps in chains.
func _can_leap() -> bool:
	return _leap_rest_left <= 0.0 and not _status_effects.is_slowed()


# Out of the way, but not onto land.
func _leap() -> void:
	_jump(Vector2.from_angle(_course_finder.find_heading(rotation, leap_speed * leap_time)) * leap_speed)


# Into the air with this velocity.
func _jump(way: Vector2) -> void:
	_phase_before_leap = phase
	phase = Phase.LEAPING
	_leap_age = 0.0
	_seen_danger_for = 0.0
	_beside_ship_for = 0.0
	_leap_sound.play_varied()
	_splash(60.0)
	_hurtbox.set_active(false)
	# Up there only land is in its way.
	collision_layer = 0
	collision_mask = OpenWater.LAND_LAYER
	velocity = way
	z_index = 5


func _fly(delta: float) -> void:
	_leap_age += delta
	rotation = rotate_toward(rotation, velocity.angle(), 4.0 * delta)
	move_and_slide()
	if _leap_age >= leap_time:
		_come_down()


func _come_down() -> void:
	phase = _phase_before_leap
	z_index = 0
	_leap_rest_left = leap_rest
	velocity = velocity.limit_length(_motor.max_speed)
	_hurtbox.set_active(true)
	_splash(80.0)
	_is_landing = true


# It may have come down right on another ship. Then it slips off first and becomes solid afterwards, because two solid
# bodies in one spot would jump apart.
func _try_to_land() -> void:
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = _hull_shape.shape
	query.transform = _hull_shape.global_transform
	query.collision_mask = _own_mask & ~OpenWater.LAND_LAYER
	query.exclude = [get_rid()]
	if get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
		_is_landing = false
		collision_layer = _own_layer
		collision_mask = _own_mask


func _splash(ring_radius: float) -> void:
	if leap_splash_scene == null:
		return
	var splash: Splash = leap_splash_scene.instantiate() as Splash
	splash.ring_radius = ring_radius
	_place_effect(splash, global_position)


func _on_gold_collected(amount: int) -> void:
	if is_afloat():
		purse += amount
		return
	# This coin was still on its way when the frog sank.
	_loot_drop.gold = amount
	_loot_drop.drop(global_position)


# Everything goes back into the water. (Flames can sink it in the middle of a leap.)
func _on_died() -> void:
	phase = _phase_before_leap if phase == Phase.LEAPING else phase
	z_index = 0
	_magnet.set_active(false)
	_loot_drop.gold += purse
	purse = 0
	super()
