class_name GameCamera
extends Camera2D
## Follows a target smoothly and looks ahead in the direction it is moving, so you
## see more of the sea in front of the ship than behind it. It can also shake: call
## add_trauma() when something hits hard.
##
## The follow runs in _physics_process, 60 times a second like the ships. With physics
## interpolation on (Project Settings), Camera2D blends between physics frames by
## itself, so the view stays smooth on monitors faster than 60 Hz. That is also why
## the scene sets Process Callback to Physics.

## The node to follow. Pick it in the Inspector.
@export var target: Node2D
## How quickly the camera catches up with the target. Higher is snappier, lower is floatier.
@export_range(0.1, 20.0, 0.1) var follow_speed: float = 3.0
## How far ahead to look, as seconds of the target's travel at its current speed.
@export_range(0.0, 3.0, 0.05, "suffix:s") var look_ahead_time: float = 0.8
## The look-ahead never goes further than this.
@export_range(0.0, 1000.0, 1.0, "suffix:px") var max_look_ahead: float = 240.0

@export_group("Ashore")
## The zoom while the camera follows somebody on foot, who is much smaller than a ship.
@export_range(0.1, 5.0, 0.05) var ashore_zoom: float = 1.5
## Somebody on foot turns around in no time, so the camera should look ahead less.
@export_range(0.0, 3.0, 0.05, "suffix:s") var ashore_look_ahead_time: float = 0.25
## How quickly the zoom changes. Higher is snappier.
@export_range(0.1, 20.0, 0.1) var zoom_speed: float = 2.5

@export_group("Shake")
## How far the view is thrown off at the strongest shake.
@export_range(0.0, 100.0, 0.5, "suffix:px") var max_shake_offset: float = 28.0
## How fast a shake calms down: trauma lost per second (trauma goes from 0 to 1).
@export_range(0.1, 10.0, 0.1, "suffix:/s") var shake_decay: float = 1.6
## How quickly the view wobbles back and forth while shaking.
@export_range(1.0, 100.0, 1.0) var shake_speed: float = 22.0

## How much of every shake is left, from 0 to 1. Some people get sick from it.
var shake_scale: float = 1.0

var _is_ashore: bool = false
var _zoom_at_sea: float = 1.0  # filled in by _ready()
var _trauma: float = 0.0  # 0 = calm, 1 = the strongest shake
var _shake_time: float = 0.0
var _noise: FastNoiseLite = FastNoiseLite.new()


func _ready() -> void:
	# Run after the ships have moved each physics frame, so we follow where they are now.
	process_physics_priority = 100
	_zoom_at_sea = zoom.x
	# Smooth random wobble: noise drifts gently between values, unlike randf().
	_noise.seed = randi()
	_noise.frequency = 1.0
	_noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	snap_to_target()


## Shakes the view. Amounts add up, to at most 1 (the strongest shake).
func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


## Glides over to somebody else. For someone on foot, it also comes closer.
func follow(new_target: Node2D, is_ashore: bool) -> void:
	target = new_target
	_is_ashore = is_ashore


## Jumps straight to the target without smoothing, e.g. at the start or after a respawn.
func snap_to_target() -> void:
	if not is_instance_valid(target):
		return
	global_position = target.global_position
	# This is a jump, not movement: tell physics interpolation not to glide here.
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_update_shake(delta)
	zoom = zoom.lerp(Vector2.ONE * (ashore_zoom if _is_ashore else _zoom_at_sea), 1.0 - exp(-zoom_speed * delta))
	if not is_instance_valid(target):
		return  # The target is gone (e.g. sunk): stay where we are.
	var goal: Vector2 = target.global_position + _look_ahead()
	# Close the same share of the remaining gap every second: fast when far, gentle when near.
	global_position = global_position.lerp(goal, 1.0 - exp(-follow_speed * delta))


func _look_ahead() -> Vector2:
	var body: CharacterBody2D = target as CharacterBody2D
	if body == null:
		return Vector2.ZERO
	var time: float = ashore_look_ahead_time if _is_ashore else look_ahead_time
	return (body.velocity * time).limit_length(max_look_ahead)


func _update_shake(delta: float) -> void:
	_trauma = maxf(_trauma - shake_decay * delta, 0.0)
	_shake_time += shake_speed * delta
	# Squared, so small knocks stay gentle while hits that add up shake hard.
	var strength: float = _trauma * _trauma * max_shake_offset * shake_scale
	# `offset` shifts the view without moving the camera node, so following isn't disturbed.
	offset = Vector2(_noise.get_noise_2d(_shake_time, 0.0), _noise.get_noise_2d(_shake_time, 100.0)) * strength
