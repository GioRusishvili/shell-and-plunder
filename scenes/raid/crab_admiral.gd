class_name CrabAdmiral
extends CrabOnFoot
## The Crab Admiral, ashore: the boss of the crab navy, in a duel with Captain Snap.
##
## The admiral's shell is as hard as Snap's: blades glance off. Only while the admiral is dizzy does a blow
## count. So every attack is also a chance, for whoever has the right answer:
## - SWEEP: blow after blow, straight at Snap. Hide: a blow that glances off a shell makes the admiral dizzy. Or run,
##   until the admiral is out of breath.
## - CHARGE: a mad rush along a red lane. Step aside, and it ends dizzy at the next wall. It needs a run-up: with the
##   water or a wall right ahead, the admiral chooses something else.
## - BOMBS: they fall on red circles. Keep moving.
## - SPIN: round and round with the blade out, and after Snap. It lasts longer than anybody can stay in a shell, so run.
##   Nobody can spin like that without getting dizzy.
## With half of the health gone, the admiral is furious: a second charge follows the first, more bombs fall, and the
## breaks get shorter.

signal health_changed(current: int, maximum: int)
## A blow has glanced off the shell.
signal shrugged_off
## A charge has ended at a wall.
signal crashed

enum Attack { SWEEP, CHARGE, BOMBS, SPIN }

@export_group("Fighting")
## Between two attacks, the admiral waits for this long.
@export_range(0.0, 5.0, 0.05, "suffix:s") var rest_time: float = 0.45
## With less than this share of its health left, it is furious.
@export_range(0.0, 1.0, 0.05) var furious_below: float = 0.5

@export_group("Sweep")
@export_range(1, 10, 1) var blows: int = 3
## No two blows are alike: the wind-up takes this long at least...
@export_range(0.1, 5.0, 0.05, "suffix:s") var shortest_wind_up: float = 0.42
## ...and at most this long.
@export_range(0.1, 5.0, 0.05, "suffix:s") var longest_wind_up: float = 0.8
## For this share of the wind-up, the admiral still turns with Snap.
@export_range(0.0, 1.0, 0.05) var blow_follow_share: float = 0.5
## It starts to swing this close to its target.
@export_range(0.0, 500.0, 1.0, "suffix:px") var fight_distance: float = 100.0
## How fast it jumps forward with every blow.
@export_range(0.0, 2000.0, 10.0, "suffix:px/s") var lunge_speed: float = 330.0
## If it can't get close within this time, it charges instead.
@export_range(0.0, 20.0, 0.1, "suffix:s") var patience: float = 2.5
## Dizzy for this long when a blow glances off a shell...
@export_range(0.0, 10.0, 0.1, "suffix:s") var deflected_dizzy_time: float = 1.5
## ...and out of breath for this long when all blows have missed.
@export_range(0.0, 10.0, 0.1, "suffix:s") var tired_time: float = 1.5

@export_group("Charge")
## How long the red lane is there before the rush.
@export_range(0.1, 5.0, 0.05, "suffix:s") var aim_time: float = 1.1
## For this share of that time, the lane still follows its target.
@export_range(0.0, 1.0, 0.05) var follow_share: float = 0.45
## How well it aims ahead: 0 at where Snap is, 1 at where Snap will be.
@export_range(0.0, 1.0, 0.05) var charge_foresight: float = 0.7
@export_range(0.0, 3000.0, 10.0, "suffix:px/s") var charge_speed: float = 620.0
@export_range(0.0, 3000.0, 10.0, "suffix:px") var charge_length: float = 520.0
@export_range(0.0, 200.0, 1.0, "suffix:px") var charge_radius: float = 30.0
## A run-up shorter than this isn't worth it, and nobody gets dizzy from it.
@export_range(0.0, 3000.0, 10.0, "suffix:px") var shortest_charge: float = 230.0
## Dizzy for this long after the last charge.
@export_range(0.0, 10.0, 0.1, "suffix:s") var crash_dizzy_time: float = 1.7

@export_group("Bombs")
@export_range(1, 20, 1) var bombs: int = 3
@export_range(1, 20, 1) var furious_bombs: int = 5
## How long it stands there throwing.
@export_range(0.0, 10.0, 0.1, "suffix:s") var throwing_time: float = 1.3

@export_group("Spin")
## How long the red ring is there before it starts.
@export_range(0.1, 5.0, 0.05, "suffix:s") var spin_warning: float = 0.7
@export_range(0.1, 10.0, 0.1, "suffix:s") var spin_time: float = 2.6
@export_range(0.0, 1000.0, 5.0, "suffix:px/s") var spin_speed: float = 178.0
## How quickly it can change direction while spinning. Low values make it swing wide.
@export_range(0.0, 5000.0, 10.0, "suffix:px/s²") var spin_grip: float = 500.0
@export_range(0.0, 500.0, 1.0, "suffix:px") var spin_radius: float = 84.0
@export_range(0.0, 10.0, 0.1, "suffix:s") var spin_dizzy_time: float = 2.0

@export_group("Rematch")
## Every time it is beaten, the admiral comes back with this much more health...
@export_range(0, 100, 1) var health_per_rematch: int = 9
## ...and gets furious earlier, by this share of it.
@export_range(0.0, 1.0, 0.05) var fury_per_rematch: float = 0.15

const ON_FOOT: int = 64  # the `on_foot` physics layer
const BARRIER: int = 128  # the `barrier` physics layer

## How often the admiral has been beaten before. Set it before adding the admiral to the scene.
var rematch: int = 0

var _attack: Attack = Attack.SWEEP
var _rest_left: float = 0.0
var _blows_left: int = 0
var _charges_left: int = 0
var _charged: float = 0.0  # how far this rush has come; below 0 while still aiming
var _has_hit: bool = false  # in this attack
var _next_strike_in: float = 0.0  # while spinning

@onready var _admiral_visuals: CrabAdmiralVisuals = $Visuals
@onready var _cutlass: Cutlass = $Cutlass
@onready var _mortar: Mortar = $Mortar
@onready var _swing_sound: EffectSound = $SwingSound
@onready var _rush_sound: EffectSound = $RushSound
@onready var _crash_sound: EffectSound = $CrashSound
@onready var _bounce_sound: EffectSound = $BounceSound
@onready var _dizzy_sound: EffectSound = $DizzySound


func _ready() -> void:
	super()
	_mortar.projectile_parent = projectile_parent
	_hurtbox.is_armored = true
	_hurtbox.blocked.connect(_on_blocked.unbind(1))
	_cutlass.struck.connect(_on_struck.unbind(1))
	_cutlass.deflected.connect(_on_deflected.unbind(1))
	_health.max_health += health_per_rematch * rematch
	_health.restore()
	furious_below = minf(furious_below + fury_per_rematch * rematch, 1.0)
	_health.health_changed.connect(health_changed.emit)
	_admiral_visuals.warning_reach = CrabSailorVisuals.TIP * _admiral_visuals.bulk + lunge_speed * _cutlass.swing_time
	_admiral_visuals.lane_radius = charge_radius
	_admiral_visuals.ring_radius = spin_radius


func get_health() -> int:
	return _health.current_health


func get_max_health() -> int:
	return _health.max_health


func is_furious() -> bool:
	return _health.get_ratio() <= furious_below


## True while blows count.
func is_dizzy() -> bool:
	return phase == Phase.REELING


## The right answer to what the admiral is up to.
func get_advice() -> String:
	if is_dizzy():
		return "Strike now!"
	if phase == Phase.FIGHTING:
		match _attack:
			Attack.SWEEP:
				return "Hide in the shell, or run!"
			Attack.CHARGE:
				return "Get out of the red lane!"
			Attack.BOMBS:
				return "Keep moving!"
			Attack.SPIN:
				return "Run! It lasts longer than your shell"
	return "Wait until the admiral is dizzy"


## The duel is over, and the admiral has not lost: back to the throne, as good as new.
func recover() -> void:
	target = null
	_drop_attack()
	_health.restore()
	_attack = Attack.SWEEP
	_enter(Phase.ON_GUARD)


# Gets into place for the attack it has chosen, then attacks.
func _chase(delta: float) -> void:
	_rest_left -= delta
	var way: Vector2 = _get_way_to_target()
	if _attack == Attack.SWEEP and way.length() > fight_distance:
		if _phase_time > patience:
			_attack = Attack.CHARGE
		_run_to(target.global_position, 1.0, delta)
		return
	if _attack == Attack.CHARGE and _is_target_hidden():
		_run_to(target.global_position, 1.0, delta)
		return
	if _attack == Attack.CHARGE and _get_room(way.angle()) < shortest_charge:
		_choose_next_attack()
		return
	_stand(delta)
	_face(way.angle(), delta)
	if _rest_left <= 0.0 and absf(angle_difference(rotation, way.angle())) < 0.35:
		_begin_attack()


func _begin_attack() -> void:
	_enter(Phase.FIGHTING)
	_next_strike_in = 0.0
	_has_hit = false
	match _attack:
		Attack.SWEEP:
			_blows_left = blows
			_swing()
		Attack.CHARGE:
			_charges_left = 2 if is_furious() else 1
			_aim()
		Attack.BOMBS:
			var body: CharacterBody2D = target as CharacterBody2D
			_mortar.bombard_spot(body.global_position + body.velocity * _mortar.fall_time, furious_bombs if is_furious() else bombs)


func _fight(delta: float) -> void:
	match _attack:
		Attack.SWEEP:
			_sweep(delta)
		Attack.CHARGE:
			_charge(delta)
		Attack.BOMBS:
			_stand(delta)
			_face(_get_way_to_target().angle(), delta)
			if _phase_time >= throwing_time:
				_choose_next_attack()
		Attack.SPIN:
			_spin(delta)


func _sweep(delta: float) -> void:
	match _cutlass.phase:
		Cutlass.Phase.SWING:
			velocity = Vector2.from_angle(rotation) * lunge_speed
		Cutlass.Phase.READY:
			if _has_hit:
				_choose_next_attack()
			elif _blows_left > 0:
				_swing()
			else:
				_get_dizzy(tired_time)
		Cutlass.Phase.RECOVERY:
			if _blows_left > 0 and not _has_hit:
				_run_to(target.global_position, 1.0, delta)  # whoever only backs away is followed
			else:
				_stand(delta)
		Cutlass.Phase.WIND_UP:
			_stand(delta)
			if _cutlass.get_wind_up() < blow_follow_share:
				_face(_get_way_to_target().angle(), delta)


func _swing() -> void:
	_blows_left -= 1
	_cutlass.wind_up_time = randf_range(shortest_wind_up, longest_wind_up)
	_cutlass.swing()
	_swing_sound.play_varied(0.6)


func _aim() -> void:
	_phase_time = 0.0
	_charged = -1.0
	_charges_left -= 1


# First the lane, then the rush.
func _charge(delta: float) -> void:
	if _charged < 0.0:
		_stand(delta)
		if _phase_time < aim_time * follow_share:
			var arrives_in: float = aim_time - _phase_time + _get_way_to_target().length() / charge_speed
			_face(_get_way_ahead(arrives_in * charge_foresight).angle(), delta * 1.5)
		if _phase_time >= aim_time:
			_charged = 0.0
			_rush_sound.play_varied(1.5)
			collision_mask &= ~ON_FOOT  # nobody on foot can stop it
		return
	if _has_hit_wall():
		_crash_sound.play_varied(0.8)
		crashed.emit()
		_end_rush()
		return
	velocity = Vector2.from_angle(rotation) * charge_speed
	_charged += charge_speed * delta
	_run_down()
	if phase == Phase.FIGHTING and _charged >= charge_length:
		_end_rush()


# Whoever is in the way is hit once.
func _run_down() -> void:
	if _has_hit:
		return
	var victim: Hurtbox = Hurtbox.find_at(self, global_position, charge_radius, ON_FOOT)
	if victim == null:
		return
	_has_hit = true
	victim.take_hit(1, Vector2.from_angle(rotation))


func _end_rush() -> void:
	collision_mask |= ON_FOOT
	if _charges_left > 0:
		_has_hit = false
		_aim()
	elif _has_hit or _charged < shortest_charge:
		_choose_next_attack()
	else:
		_get_dizzy(crash_dizzy_time)


func _has_hit_wall() -> bool:
	for i: int in get_slide_collision_count():
		var struck: CollisionObject2D = get_slide_collision(i).get_collider() as CollisionObject2D
		if struck != null and struck.collision_layer & BARRIER != 0:
			return true
	return false


# The ring first, and then round and round after Snap. A shell holds, but not for that long.
func _spin(delta: float) -> void:
	if _phase_time < spin_warning:
		_stand(delta)
		return
	velocity = velocity.move_toward(_get_way_to_target().normalized() * spin_speed, spin_grip * delta)
	rotation += TAU * 2.5 * delta
	_next_strike_in -= delta
	if _next_strike_in <= 0.0:
		var victim: Hurtbox = Hurtbox.find_at(self, global_position, spin_radius, ON_FOOT)
		if victim != null:
			_next_strike_in = 0.35  # against a shell it keeps on hammering
			if victim.take_hit(1, global_position.direction_to(victim.global_position)):
				_has_hit = true
	if phase == Phase.FIGHTING and (_has_hit or _phase_time >= spin_warning + spin_time):
		if _has_hit:
			_choose_next_attack()
		else:
			_get_dizzy(spin_dizzy_time)


# Any attack but the last one.
func _choose_next_attack() -> void:
	var others: Array[Attack] = []
	for attack: Attack in [Attack.SWEEP, Attack.CHARGE, Attack.BOMBS, Attack.SPIN]:
		if attack != _attack:
			others.append(attack)
	_attack = others.pick_random()
	_rest_left = rest_time * (0.6 if is_furious() else 1.0)
	_enter(Phase.CHASING)


func _get_dizzy(seconds: float) -> void:
	_drop_attack()
	_reel_for = seconds
	velocity = Vector2.ZERO
	_dizzy_sound.play_varied(0.8)
	_enter(Phase.REELING)


func _drop_attack() -> void:
	_cutlass.stop()
	_mortar.stop()
	collision_mask |= ON_FOOT


# Nothing stops the admiral, except its own mistakes.
func _is_committed() -> bool:
	return true


# The shell protects it whenever it isn't dizzy.
func _enter(new_phase: Phase) -> void:
	if phase == Phase.REELING and new_phase == Phase.CHASING:
		_hurtbox.is_armored = true
		super(new_phase)
		_choose_next_attack()
		return
	_hurtbox.is_armored = not new_phase in [Phase.REELING, Phase.KNOCKED_OUT]
	super(new_phase)


func _on_blocked() -> void:
	_bounce_sound.play_varied(0.8)
	shrugged_off.emit()


func _on_struck() -> void:
	_has_hit = true


func _on_deflected() -> void:
	_get_dizzy(deflected_dizzy_time)


func _update_visuals() -> void:
	_admiral_visuals.wind_up = _cutlass.get_wind_up()
	_admiral_visuals.show_blade(_cutlass.get_blade_angle(), _cutlass.get_sweep_start(), _cutlass.get_trail())
	_admiral_visuals.is_dizzy = is_dizzy()
	_admiral_visuals.is_furious = is_furious()
	var is_aiming: bool = phase == Phase.FIGHTING and _attack == Attack.CHARGE and _charged < 0.0
	var is_spinning: bool = phase == Phase.FIGHTING and _attack == Attack.SPIN
	_admiral_visuals.ring = minf(_phase_time / spin_warning, 1.0) if is_spinning else 0.0
	_admiral_visuals.show_lane(minf(_phase_time / aim_time, 1.0) if is_aiming else 0.0, _get_room(rotation) if is_aiming else 0.0)


# How far a charge in this direction can go: as far as the next wall, or its full length.
func _get_room(angle: float) -> float:
	var end: Vector2 = global_position + Vector2.from_angle(angle) * charge_length
	var ray: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position, end, BARRIER)
	var found: Dictionary = get_world_2d().direct_space_state.intersect_ray(ray)
	return charge_length if found.is_empty() else global_position.distance_to(found["position"])
