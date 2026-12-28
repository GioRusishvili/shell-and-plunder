class_name Kraken
extends Node2D
## The beast at the bottom of the whirlpool. This is its brain: it has no body to steer, only arms to direct.
##
## All arms take their orders from here, so they take turns instead of all striking at once. The fewer are left, the
## faster they come. An arm that is out of reach goes under, and one comes up closer to the ship.

## The health of all arms together has changed.
signal health_changed(current: int, maximum: int)
## An arm is lost, and so many are left.
signal arm_lost(arms_left: int)
## An arm has come down hard.
signal slammed
## An arm has got hold of the ship.
signal caught
## All arms are lost.
signal beaten

@export var tentacle_scene: PackedScene
@export_range(1, 20, 1) var arm_count: int = 6
## At most this many are above the water at once.
@export_range(1, 20, 1) var most_arms_up: int = 3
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

## Where splashes go, and where the gold goes. Set these before adding it.
var effect_parent: Node
var pickup_parent: Node
## True once all arms are lost. They don't grow back on this voyage.
var is_beaten: bool = false

var _prey: OldBarnacle  # null while it sleeps
var _arms: Array[Tentacle] = []
var _next_rise_in: float = 0.0
var _next_attack_in: float = 0.0
var _last_attack: Tentacle.Attack = Tentacle.Attack.GRAB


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


func _physics_process(delta: float) -> void:
	if _prey == null:
		if not is_beaten:
			for arm: Tentacle in _arms:
				arm.mend(delta)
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


## Somebody has come too close.
func wake_up(prey: OldBarnacle) -> void:
	_prey = prey
	for arm: Tentacle in _arms:
		arm.prey = prey
	_next_rise_in = rise_interval
	_next_attack_in = slowest_attacks


## Pulls in all arms. They heal while it sleeps.
func fall_asleep() -> void:
	_prey = null
	for arm: Tentacle in _arms:
		arm.go_under()


func get_health() -> int:
	var health: int = 0
	for arm: Tentacle in _arms:
		health += arm.get_health()
	return health


func get_max_health() -> int:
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
	var ready_arms: Array[Tentacle] = _arms.filter(func(arm: Tentacle) -> bool: return arm.can_rise())
	var arms_up: int = get_arms_left() - ready_arms.size()
	if ready_arms.is_empty() or arms_up >= most_arms_up:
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
	var share: float = float(get_arms_left() - 1) / maxi(arm_count - 1, 1)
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


func _on_arm_health_changed() -> void:
	health_changed.emit(get_health(), get_max_health())


func _on_arm_lost() -> void:
	arm_lost.emit(get_arms_left())
	if get_arms_left() == 0:
		is_beaten = true
		_prey = null
		beaten.emit()
