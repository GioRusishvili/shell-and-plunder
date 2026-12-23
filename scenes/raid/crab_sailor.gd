class_name CrabSailor
extends CharacterBody2D
## A sailor of the crab navy on foot, who guards a camp with a cutlass.
##
## It moves through these phases:
## - ON_GUARD: at its post, looking around. It goes back there when it has lost its target.
## - ALERT: it has seen its target, and needs a moment to believe it.
## - CHASING: it runs after its target, around whatever is in the way.
## - FIGHTING: it stops, winds up and lunges at where its target was. The long wind-up is the player's chance
##   to get out of the way. A hit doesn't stop it any more: whoever only hammers the key gets hurt.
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

@export_group("Fighting")
## It starts to swing this close to its target.
@export_range(0.0, 500.0, 1.0, "suffix:px") var fight_distance: float = 72.0
## How fast it jumps forward with the blow.
@export_range(0.0, 2000.0, 10.0, "suffix:px/s") var lunge_speed: float = 240.0
@export_range(0.0, 5.0, 0.05, "suffix:s") var reel_time: float = 0.45
## How long it lies there before it is gone.
@export_range(0.1, 10.0, 0.1, "suffix:s") var dizzy_time: float = 1.6

## Whom to chase, or null. Set by the camp.
var target: Node2D
## Where the coins are added. Set by the camp.
var pickup_parent: Node

var phase: Phase = Phase.ON_GUARD

var _phase_time: float = 0.0  # seconds spent in the current phase
var _post: Vector2 = Vector2.ZERO
var _look: float = 0.0  # where it looks while on guard
var _look_left: float = 0.0
var _walked: float = 0.0

@onready var _visuals: CrabSailorVisuals = $Visuals
@onready var _body_shape: CollisionShape2D = $BodyShape
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _health: Health = $Health
@onready var _hit_flash: HitFlash = $HitFlash
@onready var _knockback: Knockback = $Knockback
@onready var _cutlass: Cutlass = $Cutlass
@onready var _course_finder: CourseFinder = $CourseFinder
@onready var _loot_drop: LootDrop = $LootDrop
@onready var _alert_sound: EffectSound = $AlertSound
@onready var _swing_sound: EffectSound = $SwingSound
@onready var _clack_sound: EffectSound = $ClackSound


func _ready() -> void:
	_post = global_position
	_look = rotation
	_hurtbox.hit.connect(_on_hit)
	_health.died.connect(_on_died)
	_visuals.warning_reach = CrabSailorVisuals.TIP + lunge_speed * _cutlass.swing_time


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
			_chase(delta)
		Phase.FIGHTING:
			if _cutlass.phase == Cutlass.Phase.SWING:
				velocity = Vector2.from_angle(rotation) * lunge_speed
			else:
				_stand(delta)
			if _cutlass.phase == Cutlass.Phase.READY:
				_enter(Phase.CHASING)
		Phase.REELING:
			velocity = _knockback.get_velocity()
			if _phase_time >= reel_time:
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
	_visuals.wind_up = _cutlass.get_wind_up()
	_visuals.show_blade(_cutlass.get_blade_angle(), _cutlass.get_sweep_start(), _cutlass.get_trail())


## Somebody else has seen the target: come and help.
func call_to_arms() -> void:
	if phase == Phase.ON_GUARD and _has_target():
		_enter(Phase.ALERT)


## False once it is beaten.
func is_standing() -> bool:
	return phase != Phase.KNOCKED_OUT


func _guard(delta: float) -> void:
	const AT_POST: float = 12.0
	if _has_target() and _get_way_to_target().length() < sight:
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


func _chase(delta: float) -> void:
	var way: Vector2 = _get_way_to_target()
	if not _has_target() or way.length() > lose_sight:
		_enter(Phase.ON_GUARD)
	elif way.length() < fight_distance:
		_face(way.angle(), delta)
		if absf(angle_difference(rotation, way.angle())) < 0.35:
			_enter(Phase.FIGHTING)
			_cutlass.swing()
			_swing_sound.play_varied(0.75)
		else:
			_stand(delta)
	else:
		_run_to(target.global_position, 1.0, delta)


# The course finder was made for ships and islands, but it only knows "a circle" and "what is in its way".
func _run_to(goal: Vector2, share: float, delta: float) -> void:
	var way: Vector2 = goal - global_position
	var heading: float = _course_finder.find_heading(way.angle(), way.length())
	velocity = velocity.move_toward(Vector2.from_angle(heading) * run_speed * share, acceleration * delta)
	_face(heading, delta)


func _stand(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, acceleration * 2.0 * delta)


func _has_target() -> bool:
	return is_instance_valid(target)


func _get_way_to_target() -> Vector2:
	return target.global_position - global_position if _has_target() else Vector2.ZERO


func _face(angle: float, delta: float) -> void:
	rotation = lerp_angle(rotation, angle, 1.0 - exp(-turn_speed * delta))


func _on_hit(damage: int, direction: Vector2) -> void:
	if not is_standing():
		return
	_hit_flash.flash()
	_clack_sound.play_varied()
	if not _cutlass.is_swinging():
		_cutlass.stop()
		_knockback.push(direction)
		_enter(Phase.REELING)
	_health.take_damage(damage)


func _on_died() -> void:
	_cutlass.stop()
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
