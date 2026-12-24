class_name CrabOnFoot
extends CharacterBody2D
## What all crabs who guard a camp have in common. How they fight is up to the kind of crab: a script that
## extends this one overrides _chase(), _fight(), _drop_attack(), _is_committed() and _update_visuals().
##
## A crab moves through these phases:
## - ON_GUARD: at its post, looking around. It goes back there when it has lost its target.
## - ALERT: it has seen its target, and needs a moment to believe it.
## - CHASING: it wants to get to where it can attack.
## - FIGHTING: it attacks.
## - REELING: it was hit, and can't do anything for a moment.
## - KNOCKED_OUT: on its back, seeing spirals. Then it digs itself into the sand.
##
## The camp puts it down and tells it whom to chase.

## The crab has just seen its target.
signal saw_target
## The crab has just been beaten.
signal knocked_out

enum Phase { ON_GUARD, ALERT, CHASING, FIGHTING, REELING, KNOCKED_OUT }

@export_group("Walking")
@export_range(0.0, 1000.0, 1.0, "suffix:px/s") var run_speed: float = 112.0
@export_range(0.0, 10000.0, 10.0, "suffix:px/s²") var acceleration: float = 700.0
@export_range(0.1, 50.0, 0.1) var turn_speed: float = 8.0

@export_group("Senses")
## It sees its target this far away.
@export_range(0.0, 2000.0, 5.0, "suffix:px") var sight: float = 190.0
## It gives up when its target is this far away.
@export_range(0.0, 2000.0, 5.0, "suffix:px") var lose_sight: float = 330.0
@export_range(0.0, 5.0, 0.05, "suffix:s") var alert_time: float = 0.45

@export_group("Getting hit")
@export_range(0.0, 5.0, 0.05, "suffix:s") var reel_time: float = 0.45
## How long it lies there before it is gone.
@export_range(0.1, 10.0, 0.1, "suffix:s") var dizzy_time: float = 1.6

## Whom to chase, or null. Set by the camp.
var target: Node2D
## Where the coins are added. Set by the camp.
var pickup_parent: Node
## Where anything it throws is added. Set by the camp.
var projectile_parent: Node

var phase: Phase = Phase.ON_GUARD

var _phase_time: float = 0.0  # seconds spent in the current phase
var _reel_for: float = 0.0  # how long it reels this time
var _post: Vector2 = Vector2.ZERO
var _look: float = 0.0  # where it looks while on guard
var _look_left: float = 0.0
var _walked: float = 0.0

@onready var _visuals: CrabOnFootVisuals = $Visuals
@onready var _body_shape: CollisionShape2D = $BodyShape
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _health: Health = $Health
@onready var _hit_flash: HitFlash = $HitFlash
@onready var _knockback: Knockback = $Knockback
@onready var _path_finder: NavigationAgent2D = $PathFinder
@onready var _course_finder: CourseFinder = $CourseFinder
@onready var _loot_drop: LootDrop = $LootDrop
@onready var _alert_sound: EffectSound = $AlertSound
@onready var _clack_sound: EffectSound = $ClackSound


func _ready() -> void:
	_post = global_position
	_look = rotation
	_hurtbox.hit.connect(_on_hit)
	_health.died.connect(_on_died)


func _physics_process(delta: float) -> void:
	_phase_time += delta
	match phase:
		Phase.ON_GUARD:
			_guard(delta)
		Phase.ALERT:
			_stand(delta)
			_face(_get_way_to_target().angle(), delta)
			if not _has_target():
				_enter(Phase.ON_GUARD)
			elif _phase_time >= alert_time:
				_enter(Phase.CHASING)
		Phase.CHASING:
			if _has_target() and _get_way_to_target().length() < lose_sight:
				_chase(delta)
			else:
				_enter(Phase.ON_GUARD)
		Phase.FIGHTING:
			_fight(delta)
		Phase.REELING:
			velocity = _knockback.get_velocity()
			if _phase_time >= _reel_for:
				_enter(Phase.CHASING)
		Phase.KNOCKED_OUT:
			velocity = _knockback.get_velocity()
			_visuals.sinking = clampf(_phase_time / dizzy_time * 3.0 - 2.0, 0.0, 1.0)  # in the last third
			if _phase_time >= dizzy_time:
				queue_free()
	move_and_slide()
	_walked += get_real_velocity().length() * delta
	_visuals.walked = _walked
	_visuals.is_alert = phase == Phase.ALERT
	_update_visuals()


## Somebody else has seen the target: come and help.
func call_to_arms() -> void:
	if phase == Phase.ON_GUARD and _has_target():
		_enter(Phase.ALERT)


## False once it is beaten.
func is_standing() -> bool:
	return phase != Phase.KNOCKED_OUT


# --- What each kind of crab does in its own way ---

# Gets to where it can attack, then enters FIGHTING. There is a target, and it is in sight.
func _chase(_delta: float) -> void:
	pass


# Attacks, then enters CHASING again.
func _fight(_delta: float) -> void:
	_enter(Phase.CHASING)


# Breaks off whatever it was doing.
func _drop_attack() -> void:
	pass


# Whether it goes on with its attack even when it is hit.
func _is_committed() -> bool:
	return false


func _update_visuals() -> void:
	pass


# --- What they all do ---

func _guard(delta: float) -> void:
	const AT_POST: float = 12.0
	if _has_target() and _get_way_to_target().length() < sight and not _is_target_hidden():
		_enter(Phase.ALERT)
		_alert_sound.play_varied()
		saw_target.emit()
		return
	if global_position.distance_to(_post) > AT_POST:
		_run_to(_post, 0.6, delta)
		return
	_stand(delta)
	_look_left -= delta
	if _look_left <= 0.0:
		_look_left = randf_range(1.0, 3.0)
		_look = randf() * TAU
	_face(_look, delta * 0.4)


# Two helpers find the way. The path finder knows the whole camp and leads around palisades and huts, from
# corner to corner. The course finder only sees what is right ahead, such as a crate, which could be smashed
# at any time.
func _run_to(goal: Vector2, share: float, delta: float) -> void:
	const WORTH_A_NEW_PATH: float = 12.0
	if _path_finder.target_position.distance_to(goal) > WORTH_A_NEW_PATH:
		_path_finder.target_position = goal
	var next_corner: Vector2 = _path_finder.get_next_path_position()
	var way: Vector2 = (goal if _path_finder.is_navigation_finished() else next_corner) - global_position
	var heading: float = _course_finder.find_heading(way.angle(), way.length())
	velocity = velocity.move_toward(Vector2.from_angle(heading) * run_speed * share, acceleration * delta)
	_face(heading, delta)


func _stand(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, acceleration * 2.0 * delta)


func _has_target() -> bool:
	return is_instance_valid(target)


# Behind a wall, a hut or a crate.
func _is_target_hidden() -> bool:
	return _course_finder.is_land_between(target.global_position)


func _get_way_to_target() -> Vector2:
	return target.global_position - global_position if _has_target() else Vector2.ZERO


# The way to where the target will be in a moment, if it walks on like this.
func _get_way_ahead(seconds: float) -> Vector2:
	var walker: CharacterBody2D = target as CharacterBody2D if _has_target() else null
	return _get_way_to_target() + (walker.velocity * seconds if walker != null else Vector2.ZERO)


func _face(angle: float, delta: float) -> void:
	rotation = lerp_angle(rotation, angle, 1.0 - exp(-turn_speed * delta))


func _on_hit(damage: int, direction: Vector2) -> void:
	if not is_standing():
		return
	_hit_flash.flash()
	_clack_sound.play_varied()
	if not _is_committed():
		_reel(direction, reel_time)
	_health.take_damage(damage)


# Thrown back, and unable to do anything for a while.
func _reel(direction: Vector2, time: float) -> void:
	_drop_attack()
	_knockback.push(direction)
	_reel_for = time
	_enter(Phase.REELING)


func _on_died() -> void:
	_drop_attack()
	_enter(Phase.KNOCKED_OUT)
	_visuals.is_out = true
	_hurtbox.set_active(false)
	_body_shape.set_deferred(&"disabled", true)
	_loot_drop.pickup_parent = pickup_parent
	_loot_drop.drop(global_position)
	knocked_out.emit()


func _enter(new_phase: Phase) -> void:
	phase = new_phase
	_phase_time = 0.0
