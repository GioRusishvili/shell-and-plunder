class_name Kraken
extends Node2D
## The beast at the bottom of the whirlpool. This is its brain: it has no body to steer, only arms and a head to direct.
##
## All arms take their orders from here, so they take turns instead of all striking at once. The fewer are left, the
## faster they come. An arm that is out of reach goes under, and one comes up closer to the ship.
##
## The fight has two parts, each with a health bar of its own. First there are only the arms. When they have lost enough,
## the head comes up in the middle, and only that counts from then on. The arms go on as long as there are any.

## The health that counts in this part of the fight has changed: that of all arms together, or that of the head.
signal health_changed(current: int, maximum: int)
## The head has come up, and the second part begins.
signal head_rose
## It has got furious, and so many lost arms have grown back.
signal enraged(arms_back: int)
## An arm is lost, and so many are left.
signal arm_lost(arms_left: int)
## An arm has come down hard, or a wave has broken loose.
signal slammed
## An arm has got hold of the ship.
signal caught
## The head has had enough.
signal beaten

@export var tentacle_scene: PackedScene
@export_range(1, 20, 1) var arm_count: int = 6
## At most this many are above the water at once...
@export_range(0, 20, 1) var most_arms_up: int = 3
## ...and beside the head, until it gets furious.
@export_range(0, 20, 1) var most_arms_beside_head: int = 2
## Arms come up inside this circle.
@export_range(0.0, 2000.0, 10.0, "suffix:px") var den_radius: float = 760.0

@export_group("Rising")
## Seconds between one arm coming up and the next.
@export_range(0.0, 30.0, 0.1, "suffix:s") var rise_interval: float = 0.9
## An arm comes up between these two distances from where the ship is going to be.
@export_range(0.0, 2000.0, 10.0, "suffix:px") var nearest_rise: float = 190.0
@export_range(0.0, 2000.0, 10.0, "suffix:px") var farthest_rise: float = 270.0
## Room between two arms.
@export_range(0.0, 1000.0, 10.0, "suffix:px") var arm_distance: float = 190.0
## An arm that is farther than this from the ship has to move.
@export_range(0.0, 2000.0, 10.0, "suffix:px") var too_far: float = 420.0
## How long it waits before it does.
@export_range(0.0, 30.0, 0.1, "suffix:s") var patience: float = 1.2

@export_group("Attacking")
## Seconds between two attacks while it has all of its arms...
@export_range(0.0, 30.0, 0.1, "suffix:s") var slowest_attacks: float = 2.4
## ...and with the last one.
@export_range(0.0, 30.0, 0.1, "suffix:s") var fastest_attacks: float = 1.1

@export_group("Head")
## The head comes up when the arms have only this share of their health left.
@export_range(0.0, 1.0, 0.05) var head_rises_at: float = 0.5
## Arms keep this far away from it.
@export_range(0.0, 1000.0, 10.0, "suffix:px") var head_room: float = 200.0
## Seconds between two moves of the head at first...
@export_range(0.0, 60.0, 0.1, "suffix:s") var slowest_head_moves: float = 6.5
## ...and when it is furious.
@export_range(0.0, 60.0, 0.1, "suffix:s") var fastest_head_moves: float = 4.0
## No arm strikes for this long after the head has started a wave: one thing at a time.
@export_range(0.0, 30.0, 0.1, "suffix:s") var truce_for_wave: float = 2.4
## So many lost arms grow back when it gets furious.
@export_range(0, 20, 1) var arms_growing_back: int = 2

@export_group("Rematch")
## For every time it has been calmed before, it has this much more health, as a share...
@export_range(0.0, 1.0, 0.01) var health_per_rematch: float = 0.08
## ...and strikes this much faster.
@export_range(0.0, 0.3, 0.01) var haste_per_rematch: float = 0.04
## The extra gold it gives as a thank you when nobody comes along any more.
@export_range(0, 10000, 5) var gift: int = 140

## How often it has been calmed before. Set it before adding the kraken.
var rematch: int = 0
## How strong it is, compared to the numbers in the Inspector: 1.5 is 50% more health and damage. Set it before adding
## the kraken, too.
var toughness: float = 1.0
## Where splashes go, and where the gold goes. Set these before adding it.
var effect_parent: Node
var pickup_parent: Node
## How the water runs around it, for the ink: a function that takes a spot in the world and returns an arrow.
var flow: Callable
## True once the head has had enough. Then nothing grows back on this voyage.
var is_beaten: bool = false

var _prey: OldBarnacle  # null while it sleeps
var _arms: Array[Tentacle] = []
var _next_rise_in: float = 0.0
var _next_attack_in: float = 0.0
var _last_attack: Tentacle.Attack = Tentacle.Attack.GRAB
var _is_head_out: bool = false  # the second part of the fight
var _next_head_move_in: float = 0.0
var _was_wave: bool = true  # the head takes turns, and begins with ink

@onready var _head: KrakenHead = $Head
@onready var _ink: Node2D = $Ink


func _ready() -> void:
	for i: int in arm_count:
		var arm: Tentacle = tentacle_scene.instantiate() as Tentacle
		arm.effect_parent = effect_parent
		arm.pickup_parent = pickup_parent
		arm.health_changed.connect(_on_arm_health_changed)
		arm.lost.connect(_on_arm_lost)
		arm.slammed.connect(slammed.emit)
		arm.caught.connect(caught.emit)
		add_child(arm)
		_arms.append(arm)
	move_child(_ink, -1)  # after the arms, so that it covers their marks
	_head.effect_parent = effect_parent
	_head.pickup_parent = pickup_parent
	_head.ink_parent = _ink
	_head.health_changed.connect(_on_head_health_changed)
	_head.enraged.connect(_on_head_enraged)
	_head.waved.connect(slammed.emit)
	_head.beaten.connect(_on_head_beaten)
	var health: float = toughness * (1.0 + health_per_rematch * rematch)
	_head.scale_health(health)
	_head.scale_damage(toughness)
	for arm: Tentacle in _arms:
		arm.scale_health(health)
		arm.scale_damage(toughness)
	for pause: StringName in [&"slowest_attacks", &"fastest_attacks", &"slowest_head_moves", &"fastest_head_moves"]:
		set(pause, get(pause) * (1.0 - haste_per_rematch * rematch))


func _physics_process(delta: float) -> void:
	if _prey == null:
		if not is_beaten:
			for arm: Tentacle in _arms:
				arm.mend(delta)
			_head.mend(delta)
		return
	if not is_instance_valid(_prey) or _prey.is_sunk or _prey.is_moored:
		fall_asleep()
		return
	_next_rise_in -= delta
	_next_attack_in -= delta
	for arm: Tentacle in _arms:
		if arm.get_waiting_time() > patience and _get_distance(arm) > too_far:
			arm.go_under()
	if _next_rise_in <= 0.0:
		_send_up_arm()
	if _next_attack_in <= 0.0:
		_send_attack()
	if _is_head_out:
		_next_head_move_in -= delta
		if _next_head_move_in <= 0.0:
			_send_head_move()
	elif _is_head_due():
		_send_up_head()


## Somebody has come too close. If the kraken hasn't healed yet, the fight goes on where it stopped.
func wake_up(prey: OldBarnacle) -> void:
	_prey = prey
	_head.prey = prey
	_head.flow = flow
	_is_head_out = _is_head_due()
	if _is_head_out:
		_head.rise()
		_next_head_move_in = _head.rise_time + 1.0
	for arm: Tentacle in _arms:
		arm.prey = prey
	_next_rise_in = rise_interval
	_next_attack_in = slowest_attacks


## Pulls in the head and all arms. They heal while it sleeps. A calm head stays: see say_goodbye().
func fall_asleep() -> void:
	_prey = null
	if not is_beaten:
		_head.go_under()
	for arm: Tentacle in _arms:
		arm.go_under()
	for cloud: InkCloud in _ink.get_children():
		cloud.fade()


## The pearl is back where it belongs.
func take_pearl() -> void:
	_head.take_pearl()


## The calm head throws gold to the ship and sinks back into the deep, for the rest of the voyage.
func say_goodbye() -> void:
	_head.give_gift(gift if rematch > 0 else 0)
	_head.go_under()


## Whether the head is above the water.
func is_head_up() -> bool:
	return _head.is_up()


## The health that counts in this part of the fight.
func get_health() -> int:
	return _head.get_health() if _is_head_out else _get_arm_health()


func get_max_health() -> int:
	return _head.get_max_health() if _is_head_out else _get_max_arm_health()


## The shares of that health at which something new begins.
func get_turning_points() -> Array[float]:
	return [_head.furious_below if _is_head_out else head_rises_at]


func _get_arm_health() -> int:
	var health: int = 0
	for arm: Tentacle in _arms:
		health += arm.get_health()
	return health


func _get_max_arm_health() -> int:
	var health: int = 0
	for arm: Tentacle in _arms:
		health += arm.get_max_health()
	return health


func get_arms_left() -> int:
	var count: int = 0
	for arm: Tentacle in _arms:
		count += 1 if arm.get_health() > 0 else 0
	return count


func _get_distance(arm: Tentacle) -> float:
	return arm.global_position.distance_to(_prey.global_position)


func _send_up_arm() -> void:
	var most: int = most_arms_up
	if _is_head_out and not _head.is_furious():
		most = mini(most, most_arms_beside_head)
	var ready_arms: Array[Tentacle] = _arms.filter(func(arm: Tentacle) -> bool: return arm.can_rise())
	var arms_up: int = get_arms_left() - ready_arms.size()
	if ready_arms.is_empty() or arms_up >= most:
		return
	_next_rise_in = rise_interval
	var arm: Tentacle = ready_arms.pick_random()
	arm.rise(_find_spot(arm))


# A spot beside the ship's way: not under it, not on top of another arm, and inside the den. If none is perfect, the best one.
func _find_spot(rising: Tentacle) -> Vector2:
	const TRIES: int = 20
	var way: Vector2 = Foresight.get_way(_prey.velocity, _prey.get_turn_rate(), rising.rise_time + rising.aim_time)
	var best_spot: Vector2 = global_position
	var least_trouble: float = INF
	for i: int in TRIES:
		var spot: Vector2 = _prey.global_position + way + Vector2.from_angle(randf() * TAU) * randf_range(nearest_rise, farthest_rise)
		var trouble: float = maxf(spot.distance_to(global_position) - den_radius, 0.0)
		trouble += maxf(nearest_rise * 0.8 - spot.distance_to(_prey.global_position), 0.0) * 3.0
		if _is_head_out:
			trouble += maxf(head_room - spot.distance_to(global_position), 0.0) * 2.0
		for arm: Tentacle in _arms:
			if arm != rising and arm.phase != Tentacle.Phase.UNDER:
				trouble += maxf(arm_distance - spot.distance_to(arm.global_position), 0.0)
		if trouble < least_trouble:
			least_trouble = trouble
			best_spot = spot
	return best_spot


# Whoever has waited longest is next. Nobody strikes while another one holds the ship, or it would be helpless, and nobody
# strikes at what it can't see.
func _send_attack() -> void:
	var next: Tentacle = null
	for arm: Tentacle in _arms:
		if arm.is_holding():
			return
		if arm.can_attack() and _get_distance(arm) < arm.reach and (next == null or arm.get_waiting_time() > next.get_waiting_time()):
			next = arm
	if next == null or _prey.is_in_smoke:
		return
	var share: float = 0.0 if _head.is_furious() else float(get_arms_left() - 1) / maxi(arm_count - 1, 1)
	_next_attack_in = lerpf(fastest_attacks, slowest_attacks, share)
	_last_attack = _pick_attack(_get_distance(next) < next.sweep_reach)
	next.attack(_last_attack)


# Slams are the most common. The others never come twice in a row.
func _pick_attack(can_sweep: bool) -> Tentacle.Attack:
	var attacks: Array[Tentacle.Attack] = [Tentacle.Attack.SLAM, Tentacle.Attack.SLAM]
	if can_sweep:
		attacks.append(Tentacle.Attack.SWEEP)
	attacks.append(Tentacle.Attack.GRAB)
	if _last_attack != Tentacle.Attack.SLAM:
		attacks.erase(_last_attack)
	return attacks.pick_random()


# The arms have lost enough, or the head hasn't healed yet.
func _is_head_due() -> bool:
	return _head.is_hurt() or _get_arm_health() <= _get_max_arm_health() * head_rises_at


# All arms are pulled in to make room for it. That gives the ship a moment to breathe, too.
func _send_up_head() -> void:
	_is_head_out = true
	for arm: Tentacle in _arms:
		arm.go_under()
	_head.rise()
	_next_rise_in = _head.rise_time + rise_interval
	_next_attack_in = maxf(_next_attack_in, _head.rise_time)
	_next_head_move_in = _head.rise_time + 1.0
	head_rose.emit()


# Ink and waves take turns. No wave while an arm is busy with the ship, and no ink into smoke: it can't see where to spit.
func _send_head_move() -> void:
	if not _head.can_act():
		return
	if _was_wave:
		if _prey.is_in_smoke:
			return
		_head.spit_ink()
	else:
		for arm: Tentacle in _arms:
			if arm.is_attacking():
				return
		_head.make_wave()
		_next_attack_in = maxf(_next_attack_in, truce_for_wave)
	_was_wave = not _was_wave
	_next_head_move_in = fastest_head_moves if _head.is_furious() else slowest_head_moves


func _on_arm_health_changed() -> void:
	if not _is_head_out:
		health_changed.emit(get_health(), get_max_health())


func _on_arm_lost() -> void:
	arm_lost.emit(get_arms_left())


func _on_head_health_changed() -> void:
	if _is_head_out:
		health_changed.emit(get_health(), get_max_health())


func _on_head_enraged() -> void:
	var arms_back: int = 0
	for arm: Tentacle in _arms:
		if arms_back < arms_growing_back and arm.get_health() <= 0:
			arm.grow_back()
			arms_back += 1
	enraged.emit(arms_back)


func _on_head_beaten() -> void:
	is_beaten = true
	fall_asleep()
	beaten.emit()
