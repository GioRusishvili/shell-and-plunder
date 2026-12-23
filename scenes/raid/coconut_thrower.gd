class_name CoconutThrower
extends CrabOnFoot
## A crab that throws coconuts. It keeps its distance, and backs off when somebody comes close.
##
## It is weaker than a sailor: a hit makes it drop its coconut. And a coconut that bounces off a shell comes
## straight back.

@export_group("Throwing")
@export var coconut_scene: PackedScene
## It backs off when its target is closer than this.
@export_range(0.0, 1000.0, 5.0, "suffix:px") var too_close: float = 120.0
## It throws from up to this far away.
@export_range(0.0, 2000.0, 5.0, "suffix:px") var throw_range: float = 270.0
@export_range(0.0, 10.0, 0.05, "suffix:s") var wind_up_time: float = 0.6
## The time from one throw until it can start the next.
@export_range(0.0, 20.0, 0.1, "suffix:s") var rest_time: float = 1.8
@export_range(1.0, 2000.0, 5.0, "suffix:px/s") var throw_speed: float = 270.0
@export_range(1, 100, 1) var damage: int = 1
## How much it allows for the way its target is walking: 0 aims at where it is, 1 at where it will be.
@export_range(0.0, 1.0, 0.05) var foresight: float = 0.5

## The coconut leaves the claws this far in front of the crab.
const REACH: float = 22.0
## A coconut that misses flies on this far.
const OVERSHOOT: float = 90.0

var _rest_left: float = 0.0

@onready var _thrower_visuals: CoconutThrowerVisuals = $Visuals
@onready var _throw_sound: EffectSound = $ThrowSound


func _physics_process(delta: float) -> void:
	_rest_left = maxf(_rest_left - delta, 0.0)
	super(delta)


func _chase(delta: float) -> void:
	var way: Vector2 = _get_way_to_target()
	var is_free: bool = not _course_finder.is_land_between(target.global_position)
	if _rest_left <= 0.0 and is_free and way.length() < throw_range:
		_enter(Phase.FIGHTING)
	elif way.length() < too_close:
		_run_to(global_position - way, 0.8, delta)
	elif not is_free or way.length() > throw_range:
		_run_to(target.global_position, 0.8, delta)
	else:
		_stand(delta)
		_face(way.angle(), delta)


func _fight(delta: float) -> void:
	_stand(delta)
	if not _has_target():
		_enter(Phase.ON_GUARD)
		return
	var aim: Vector2 = _get_aim()
	_face(aim.angle(), delta)
	if _phase_time >= wind_up_time:
		_throw(aim)
		_rest_left = rest_time
		_enter(Phase.CHASING)


func _update_visuals() -> void:
	_thrower_visuals.wind_up = minf(_phase_time / wind_up_time, 1.0) if phase == Phase.FIGHTING else 0.0
	_thrower_visuals.has_coconut = _rest_left < rest_time * 0.4  # it picks up the next one


# The way to where the target will be when the coconut gets there, more or less.
func _get_aim() -> Vector2:
	var way: Vector2 = _get_way_to_target()
	var walker: CharacterBody2D = target as CharacterBody2D
	if walker == null:
		return way
	return way + walker.velocity * foresight * way.length() / throw_speed


func _throw(aim: Vector2) -> void:
	var direction: Vector2 = aim.normalized()
	var coconut: Coconut = coconut_scene.instantiate() as Coconut
	coconut.thrower = self
	coconut.launch(direction * throw_speed, (aim.length() + OVERSHOOT) / throw_speed, damage)
	projectile_parent.add_child(coconut)
	coconut.global_position = global_position + direction * REACH
	coconut.reset_physics_interpolation()
	_throw_sound.play_varied(1.2)
