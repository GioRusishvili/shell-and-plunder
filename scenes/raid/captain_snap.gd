class_name CaptainSnap
extends CharacterBody2D
## Captain Snap on foot: a small turtle with a big hat, who goes ashore to raid an island.
##
## At sea, the keys steer a heavy ship. Ashore they simply point: up is up on the screen, whichever way
## Snap is facing.
##
## The way over the gangplank goes by itself: whoever sends Snap ashore calls cross() and waits for
## `crossed`.

## Snap has reached the other end of the gangplank.
signal crossed
## A coin was picked up.
signal gold_collected(amount: int)

@export_group("Walking")
@export_range(0.0, 1000.0, 1.0, "suffix:px/s") var walk_speed: float = 170.0
## How quickly Snap gets going and stops again. High values feel light on the feet.
@export_range(0.0, 10000.0, 10.0, "suffix:px/s²") var acceleration: float = 1100.0
## How quickly Snap turns to face the way ahead.
@export_range(0.1, 50.0, 0.1) var turn_speed: float = 14.0
## How far one step goes.
@export_range(1.0, 200.0, 1.0, "suffix:px") var stride: float = 30.0

@export_group("Gangplank")
@export_range(1.0, 1000.0, 1.0, "suffix:px/s") var crossing_speed: float = 130.0
## Everybody on the ship's deck is drawn this small, compared to Snap ashore.
@export_range(0.1, 1.0, 0.05) var size_on_deck: float = 0.55

## Where the player wants to go: an arrow no longer than 1. Unlike the velocity, it still points at a wall
## that Snap has run into.
var walk_direction: Vector2 = Vector2.ZERO

var _is_crossing: bool = false
var _cross_from: Vector2 = Vector2.ZERO
var _cross_to: Vector2 = Vector2.ZERO
var _is_going_ashore: bool = true
var _walked: float = 0.0  # all the way so far, for the steps

@onready var _visuals: CaptainSnapVisuals = $Visuals
@onready var _pickup_magnet: PickupMagnet = $PickupMagnet
@onready var _coin_sound: CoinSound = $CoinSound
@onready var _step_sound: EffectSound = $StepSound


func _ready() -> void:
	_pickup_magnet.gold_collected.connect(gold_collected.emit)
	_pickup_magnet.gold_collected.connect(_coin_sound.ring.unbind(1))


func _physics_process(delta: float) -> void:
	if _is_crossing:
		_cross(delta)
	else:
		_walk(delta)
	_make_steps(delta)


## Walks over the gangplank from one spot to another (in the world), and grows or shrinks on the way:
## the ship's deck is drawn smaller than the beach.
func cross(from: Vector2, to: Vector2, is_going_ashore: bool) -> void:
	_is_crossing = true
	_is_going_ashore = is_going_ashore
	_cross_from = from
	_cross_to = to
	z_index = 1  # over the ship, which is drawn after the island


func _walk(delta: float) -> void:
	# get_vector() turns four actions into one arrow that is never longer than 1. Adding up two of them
	# by hand would make walking diagonally faster.
	walk_direction = Input.get_vector(&"walk_left", &"walk_right", &"walk_up", &"walk_down")
	velocity = velocity.move_toward(walk_direction * walk_speed, acceleration * delta)
	move_and_slide()
	if not walk_direction.is_zero_approx():
		_face(walk_direction.angle(), delta)


# Straight on, without looking out for anything: the shoreline would stop Snap otherwise.
func _cross(delta: float) -> void:
	velocity = global_position.direction_to(_cross_to) * crossing_speed
	global_position = global_position.move_toward(_cross_to, crossing_speed * delta)
	_face((_cross_to - _cross_from).angle(), delta)
	var left: float = global_position.distance_to(_cross_to) / maxf(_cross_from.distance_to(_cross_to), 1.0)
	_visuals.size = lerpf(1.0, size_on_deck, left if _is_going_ashore else 1.0 - left)
	if global_position.is_equal_approx(_cross_to):
		_is_crossing = false
		z_index = 0
		velocity = Vector2.ZERO
		crossed.emit()


func _face(angle: float, delta: float) -> void:
	rotation = lerp_angle(rotation, angle, 1.0 - exp(-turn_speed * delta))


# The feet follow the way that was really walked, so nobody marches on the spot in front of a wall.
func _make_steps(delta: float) -> void:
	var speed: float = velocity.length() if _is_crossing else get_real_velocity().length()
	var steps_before: int = floori(_walked / stride)
	_walked += speed * delta
	if floori(_walked / stride) > steps_before:
		_step_sound.play_varied()
	_visuals.steps = _walked / stride
	_visuals.pace = clampf(speed / walk_speed, 0.0, 1.0)
