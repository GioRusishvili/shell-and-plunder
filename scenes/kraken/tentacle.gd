class_name Tentacle
extends Node2D
## One arm of the kraken. The node is the spot where the arm comes out of the water.
##
## It never decides anything: the Kraken says where to rise(), when to attack() and when to go_under(). It has three attacks:
## - SLAM: a mark on the water follows the ship, turns red, and the arm comes down on it. Afterwards the arm lies on the
##   water for a moment, and every cannonball finds it.
## - SWEEP: it lies down flat and sweeps over a red fan.
## - GRAB: like a slam, but where it hits it holds on and squeezes. A dive or the shell slips out of it, and enough
##   damage makes it let go.
##
## Whatever it does, it goes through the same phases:
## UNDER → RISING → SWAYING → AIMING → LOCKED → STRIKING → HOLDING or SPENT → SWAYING ... → SINKING → UNDER.
## An arm that has lost all its health is LOST, until it has grown back.

## Its health has changed.
signal health_changed
## It has lost all its health.
signal lost
## It has come down on the water, or on somebody.
signal slammed
## It has got hold of the ship.
signal caught

enum Phase { UNDER, RISING, SWAYING, AIMING, LOCKED, STRIKING, HOLDING, SPENT, SINKING, LOST }
enum Attack { SLAM, SWEEP, GRAB }

@export_group("Moving")
@export_range(0.1, 10.0, 0.1, "suffix:s") var rise_time: float = 1.0
@export_range(0.1, 10.0, 0.1, "suffix:s") var sink_time: float = 0.7
## How far from its base the tip gets.
@export_range(10.0, 1000.0, 5.0, "suffix:px") var reach: float = 400.0
## How high it raises its tip, on the screen.
@export_range(0.0, 500.0, 5.0, "suffix:px") var height: float = 190.0

@export_group("Attack")
## How long the mark follows the ship.
@export_range(0.05, 10.0, 0.05, "suffix:s") var aim_time: float = 0.8
## How long the mark stays in one place before the arm comes down: the time to get away.
@export_range(0.05, 10.0, 0.05, "suffix:s") var lock_time: float = 1.1
@export_range(0.05, 10.0, 0.05, "suffix:s") var strike_time: float = 0.3
## Whoever is this close to the middle of the mark gets hit.
@export_range(1.0, 500.0, 1.0, "suffix:px") var slam_radius: float = 50.0
@export_range(0, 1000, 1) var slam_damage: int = 18
## How long it lies on the water afterwards...
@export_range(0.05, 10.0, 0.05, "suffix:s") var spent_time: float = 1.8
## ...and how long if it has hit a closed shell.
@export_range(0.05, 20.0, 0.05, "suffix:s") var dizzy_time: float = 3.6

@export_group("Sweep")
@export_range(10.0, 1000.0, 5.0, "suffix:px") var sweep_reach: float = 330.0
## How wide the fan is.
@export_range(10.0, 360.0, 1.0, "radians_as_degrees") var sweep_angle: float = deg_to_rad(125.0)
@export_range(0.05, 10.0, 0.05, "suffix:s") var sweep_time: float = 0.8
@export_range(0, 1000, 1) var sweep_damage: int = 15
## How hard it shoves, compared with a cannonball.
@export_range(0.0, 20.0, 0.1) var sweep_push: float = 6.0

@export_group("Grab")
@export_range(1.0, 500.0, 1.0, "suffix:px") var grab_radius: float = 36.0
## How much it holds the ship back: 1 = it can't move at all. A bit of turning has to be left, for the cannons.
@export_range(0.0, 1.0, 0.05) var grip: float = 0.8
@export_range(0.1, 20.0, 0.1, "suffix:s") var hold_time: float = 3.0
## It squeezes this often...
@export_range(0.05, 10.0, 0.05, "suffix:s") var squeeze_interval: float = 0.6
## ...and this hard.
@export_range(0, 1000, 1) var squeeze_damage: int = 5
## This share of its full health as damage makes it let go.
@export_range(0.0, 1.0, 0.05) var grip_breaks_at: float = 0.3

@export_group("Health")
## The share of its health that grows back every second while the kraken sleeps. A lost arm takes as long as all of it.
@export_range(0.0, 1.0, 0.01, "suffix:/s") var mending: float = 0.04

@export_group("Effects")
@export var splash_scene: PackedScene
@export var hit_effect_scene: PackedScene
## The physics layers of the hurtboxes it can hit.
@export_flags_2d_physics var strike_mask: int = 1  # player

## The ship it is after. The kraken hands these three over.
var prey: OldBarnacle
## Where its splashes go.
var effect_parent: Node
## Where its gold goes.
var pickup_parent: Node

var phase: Phase = Phase.UNDER

var _attack: Attack = Attack.SLAM
var _phase_left: float = 0.0
var _phase_time: float = 1.0  # how long this phase takes in all
var _tip: Vector2 = Vector2.ZERO  # where the tip is, seen from the base, on the water
var _lift: float = 0.0  # and how high above it
var _strike_from: Vector2 = Vector2.ZERO
var _lift_from: float = 0.0
var _spot: Vector2 = Vector2.ZERO  # where it is going to strike, seen from the base
var _has_swept: bool = false  # a sweep hits only once
var _is_holding: bool = false
var _next_squeeze_in: float = 0.0
var _grip_left: int = 0  # damage it can take before it lets go
var _mended: float = 0.0  # health is a whole number, so this collects the fractions
var _time: float = 0.0

@onready var _visuals: TentacleVisuals = $Visuals
@onready var _mark: StrikeMark = $StrikeMark
@onready var _sweep_mark: SweepMark = $SweepMark
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _base_shape: CollisionShape2D = $Hurtbox/BaseShape
@onready var _lying_shape: CollisionShape2D = $Hurtbox/LyingShape
@onready var _body_shape: CollisionShape2D = $Body/BodyShape
@onready var _health: Health = $Health
@onready var _hit_flash: HitFlash = $HitFlash
@onready var _status_effects: StatusEffects = $StatusEffects
@onready var _loot_drop: LootDrop = $LootDrop
@onready var _swoop_sound: EffectSound = $SwoopSound
@onready var _squelch_sound: EffectSound = $SquelchSound


func _ready() -> void:
	_time = randf() * 10.0
	_loot_drop.pickup_parent = pickup_parent
	_status_effects.health = _health
	_hurtbox.hit.connect(_on_hurtbox_hit)
	_hurtbox.afflicted.connect(_status_effects.suffer)
	_health.health_changed.connect(health_changed.emit.unbind(2))
	_health.died.connect(_on_died)
	_enter(Phase.UNDER, 0.0)


func _physics_process(delta: float) -> void:
	_time += delta
	_phase_left -= delta
	if phase == Phase.UNDER:
		return
	var progress: float = clampf(1.0 - _phase_left / _phase_time, 0.0, 1.0)
	match phase:
		Phase.RISING:
			_visuals.emerged = smoothstep(0.0, 1.0, progress)
			_sway(delta)
		Phase.SWAYING:
			_sway(delta)
		Phase.AIMING:
			_spot = _predict_prey()
			_mark.position = _spot
			_raise(_spot * 0.35, height * 1.15, delta)
		Phase.LOCKED:
			if _attack == Attack.SWEEP:
				_raise(Vector2.from_angle(_sweep_mark.from_angle) * sweep_reach, height * 0.3 * (1.0 - progress), delta)
			else:
				_raise(_spot * 0.2, height * 1.35, delta)
		Phase.STRIKING:
			_strike(progress)
		Phase.HOLDING:
			_hold(delta)
		Phase.SINKING, Phase.LOST:
			_visuals.emerged = 1.0 - smoothstep(0.0, 1.0, progress)
	_mark.show_countdown(progress if phase == Phase.LOCKED else (1.0 if phase == Phase.STRIKING else 0.0), phase != Phase.AIMING)
	_sweep_mark.show_countdown(progress if phase == Phase.LOCKED else 1.0)
	_visuals.tip = _tip
	_visuals.lift = _lift
	if _phase_left <= 0.0:
		_end_phase()


## Comes up at a spot in the world.
func rise(at: Vector2) -> void:
	global_position = at
	reset_physics_interpolation()
	_tip = Vector2(30.0, 0.0)
	_lift = height
	_visuals.reset()
	_enter(Phase.RISING, rise_time)
	_splash(global_position, 70.0)
	_squelch_sound.play_varied()


## Starts an attack, if it can.
func attack(kind: Attack) -> void:
	if not can_attack():
		return
	_attack = kind
	if kind == Attack.SWEEP:
		_plan_sweep()
		_enter(Phase.LOCKED, lock_time)
	else:
		_mark.radius = grab_radius if kind == Attack.GRAB else slam_radius
		_spot = _predict_prey()
		_enter(Phase.AIMING, aim_time)


## Lets go of everything and disappears.
func go_under() -> void:
	if phase in [Phase.UNDER, Phase.SINKING, Phase.LOST]:
		return
	_enter(Phase.SINKING, sink_time)


## Whether it stands there and has nothing to do.
func can_attack() -> bool:
	return phase == Phase.SWAYING


func is_attacking() -> bool:
	return phase in [Phase.AIMING, Phase.LOCKED, Phase.STRIKING, Phase.HOLDING]


func is_holding() -> bool:
	return _is_holding


## Whether it is below, and healthy enough to come up.
func can_rise() -> bool:
	return phase == Phase.UNDER and not _health.is_dead()


## How long it has been waiting for its turn.
func get_waiting_time() -> float:
	return -_phase_left if phase == Phase.SWAYING else 0.0


func get_health() -> int:
	return _health.current_health


func get_max_health() -> int:
	return _health.max_health


## Heals for a moment. A lost arm grows back.
func mend(delta: float) -> void:
	_mended += _health.max_health * mending * delta
	if _health.is_dead():
		if _mended >= _health.max_health:
			_mended = 0.0
			_health.restore()
		return
	var whole: int = floori(_mended)
	_mended -= whole
	_health.heal(whole)


## Makes it tougher: 1.15 is 15% more health.
func scale_health(share: float) -> void:
	_health.max_health = roundi(_health.max_health * share)
	_health.restore()


## Makes it hit harder: 1.15 is 15% more damage.
func scale_damage(share: float) -> void:
	slam_damage = roundi(slam_damage * share)
	sweep_damage = roundi(sweep_damage * share)
	squeeze_damage = roundi(squeeze_damage * share)


## A lost arm is as good as new at once.
func grow_back() -> void:
	_mended = 0.0
	_health.restore()


func _enter(new_phase: Phase, time: float) -> void:
	if _is_holding and new_phase != Phase.HOLDING:
		_let_go()
	phase = new_phase
	_phase_left = time
	_phase_time = maxf(time, 0.001)
	_strike_from = _tip
	_lift_from = _lift
	visible = phase != Phase.UNDER
	_mark.visible = phase in [Phase.AIMING, Phase.LOCKED, Phase.STRIKING] and _attack != Attack.SWEEP
	_mark.position = _spot
	_sweep_mark.visible = phase in [Phase.LOCKED, Phase.STRIKING] and _attack == Attack.SWEEP
	_visuals.is_tense = phase == Phase.LOCKED
	_visuals.agility = 90.0 if phase in [Phase.STRIKING, Phase.HOLDING] else 7.0
	_visuals.is_dizzy = false
	_visuals.is_taut = phase == Phase.SPENT or (phase in [Phase.LOCKED, Phase.STRIKING] and _attack == Attack.SWEEP)
	var is_up: bool = phase not in [Phase.UNDER, Phase.SINKING, Phase.LOST]
	_hurtbox.set_active(is_up)
	# An arm can be lost in the middle of a hit, and physics settings can't change then.
	_body_shape.set_deferred(&"disabled", not is_up)
	_lying_shape.set_deferred(&"disabled", phase != Phase.SPENT)
	if phase == Phase.STRIKING:
		_swoop_sound.play_varied(0.7)


# What comes after a phase whose time is up.
func _end_phase() -> void:
	match phase:
		Phase.RISING, Phase.SPENT, Phase.HOLDING:
			_enter(Phase.SWAYING, 0.0)
		Phase.AIMING:
			_enter(Phase.LOCKED, lock_time)
		Phase.LOCKED:
			_has_swept = false
			_enter(Phase.STRIKING, sweep_time if _attack == Attack.SWEEP else strike_time)
		Phase.STRIKING:
			_land()
		Phase.SINKING, Phase.LOST:
			_enter(Phase.UNDER, 0.0)


# Swings to and fro above its base, a little toward the ship.
func _sway(delta: float) -> void:
	var toward: Vector2 = to_local(prey.global_position).limit_length(70.0) if is_instance_valid(prey) else Vector2.ZERO
	_raise(toward + Vector2(sin(_time * 1.1) * 46.0, sin(_time * 2.2) * 16.0), height, delta)


func _raise(to: Vector2, to_height: float, delta: float) -> void:
	var share: float = 1.0 - exp(-5.0 * delta)
	_tip = _tip.lerp(to, share)
	_lift = lerpf(_lift, to_height, share)


# Where the ship will be when the arm comes down, if nobody touches the helm. Seen from the base, and within reach.
func _predict_prey() -> Vector2:
	var way: Vector2 = Foresight.get_way(prey.velocity, prey.get_turn_rate(), lock_time + strike_time)
	return to_local(prey.global_position + way).limit_length(reach)


# The middle of the fan is where the ship will be halfway through the sweep. Which way it goes is up to chance.
func _plan_sweep() -> void:
	var way: Vector2 = Foresight.get_way(prey.velocity, prey.get_turn_rate(), lock_time + sweep_time * 0.5)
	var middle: float = to_local(prey.global_position + way).angle()
	var half: float = sweep_angle * 0.5 * (1.0 if randf() < 0.5 else -1.0)
	_sweep_mark.reach = sweep_reach
	_sweep_mark.from_angle = middle - half
	_sweep_mark.to_angle = middle + half


func _strike(progress: float) -> void:
	if _attack == Attack.SWEEP:
		var angle: float = lerpf(_sweep_mark.from_angle, _sweep_mark.to_angle, progress)
		_tip = Vector2.from_angle(angle) * sweep_reach
		_lift = 0.0
		if not _has_swept:
			_sweep_over()
		return
	var share: float = progress * progress  # slow at first, then faster and faster
	_tip = _strike_from.lerp(_spot, share)
	_lift = _lift_from * (1.0 - share)


# Hits the ship if any part of the arm touches it.
func _sweep_over() -> void:
	const ARM_WIDTH: float = 16.0
	if not is_instance_valid(prey):
		return
	var closest: Vector2 = Geometry2D.get_closest_point_to_segment(to_local(prey.global_position), Vector2.ZERO, _tip)
	var hurtbox: Hurtbox = Hurtbox.find_at(self, to_global(closest), ARM_WIDTH, strike_mask)
	if hurtbox == null:
		return
	_has_swept = true
	var onward: Vector2 = _tip.normalized().orthogonal() * -signf(_sweep_mark.to_angle - _sweep_mark.from_angle)
	if hurtbox.take_hit(sweep_damage, onward * sweep_push):
		_place_effect(hit_effect_scene.instantiate() as Node2D, to_global(closest))
	else:
		_become_spent(true)


# The arm has arrived.
func _land() -> void:
	if _attack == Attack.SWEEP:
		_splash(to_global(_tip), 60.0)
		_become_spent(false)
		return
	_tip = _spot
	_lift = 0.0
	var at: Vector2 = to_global(_spot)
	var hurtbox: Hurtbox = Hurtbox.find_at(self, at, _mark.radius, strike_mask)
	slammed.emit()
	if hurtbox == null:
		_splash(at, 90.0)
		_become_spent(false)
	elif hurtbox.is_armored:
		hurtbox.take_hit(0, global_position.direction_to(at))
		_become_spent(true)
	elif _attack == Attack.GRAB:
		_grab()
	else:
		hurtbox.take_hit(slam_damage, global_position.direction_to(at) * 2.0)
		_place_effect(hit_effect_scene.instantiate() as Node2D, at)
		_become_spent(false)


# It lies on the water, from its base to its tip, and every cannonball finds it.
func _become_spent(is_dizzy: bool) -> void:
	_enter(Phase.SPENT, dizzy_time if is_dizzy else spent_time)
	_visuals.is_dizzy = is_dizzy
	var capsule: CapsuleShape2D = _lying_shape.shape as CapsuleShape2D
	capsule.height = maxf(_tip.length(), capsule.radius * 2.0)
	_lying_shape.position = _tip * 0.5
	_lying_shape.rotation = _tip.angle() + PI / 2.0  # a capsule stands upright


func _grab() -> void:
	_enter(Phase.HOLDING, hold_time)
	_is_holding = true
	_grip_left = ceili(_health.max_health * grip_breaks_at)
	_next_squeeze_in = squeeze_interval
	_visuals.grip_radius = 58.0
	prey.set_grip(grip)
	_squelch_sound.play_varied(0.8)
	caught.emit()


func _hold(delta: float) -> void:
	if not is_instance_valid(prey) or prey.is_sunk or prey.is_moored:
		go_under()
		return
	_tip = to_local(prey.global_position)
	_lift = 0.0
	if prey.get_dive().is_under() or prey.get_shell_tuck().is_tucked() or _tip.length() > reach * 1.1:
		_enter(Phase.SWAYING, 0.0)
		return
	_next_squeeze_in -= delta
	if _next_squeeze_in <= 0.0:
		_next_squeeze_in = squeeze_interval
		prey.get_hurtbox().take_hit(squeeze_damage, Vector2.ZERO)


func _let_go() -> void:
	_is_holding = false
	_visuals.grip_radius = 0.0
	if is_instance_valid(prey):
		prey.set_grip(0.0)


func _on_hurtbox_hit(damage: int, _direction: Vector2) -> void:
	if _health.is_dead():
		return
	_hit_flash.flash()
	_health.take_damage(damage)
	if _is_holding:
		_grip_left -= damage
		if _grip_left <= 0:
			_enter(Phase.SWAYING, 0.0)


func _on_died() -> void:
	_mended = 0.0
	_status_effects.stop()
	_enter(Phase.LOST, sink_time * 1.6)
	_splash(global_position, 110.0)
	_loot_drop.drop(global_position)
	lost.emit()


func _splash(at: Vector2, ring_radius: float) -> void:
	var splash: Splash = splash_scene.instantiate() as Splash
	splash.ring_radius = ring_radius
	_place_effect(splash, at)


# Effects go in the world container, so they stay where they happened.
func _place_effect(effect: Node2D, at: Vector2) -> void:
	effect_parent.add_child(effect)
	effect.global_position = at
	effect.reset_physics_interpolation()
