class_name OldBarnacle
extends CharacterBody2D
## Captain Snap's ship: a huge, sleepy sea turtle with a pirate deck on its shell.
##
## This script only turns player input into orders. The ShipMotor child does the
## sailing physics and the Visuals child does all the drawing.

## Emitted when the sails are raised or lowered. Level 0 means the sails are furled.
signal sail_level_changed(level: int, level_count: int)

## Throttle (0 to 1) for each sail level, from furled to full sail.
## Add entries to get more sail levels.
@export var sail_throttles: Array[float] = [0.0, 0.5, 1.0]
## The sail level when the game starts, counting from 0 (furled).
@export var starting_sail_level: int = 0
## The wind this ship sails in. Pick it in the Inspector; leave empty for no wind.
@export var wind: Wind

var sail_level: int = 0

@onready var _motor: ShipMotor = $ShipMotor
@onready var _visuals: OldBarnacleVisuals = $Visuals


func _ready() -> void:
	sail_level = clampi(starting_sail_level, 0, sail_throttles.size() - 1)
	_visuals.set_sail_level(sail_level, sail_throttles.size(), true)


# Raising or lowering the sails is a one-off event, so it is handled here instead
# of being checked every frame.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"sail_up"):
		_change_sail_level(1)
	elif event.is_action_pressed(&"sail_down"):
		_change_sail_level(-1)


func _physics_process(delta: float) -> void:
	_motor.throttle = sail_throttles[sail_level]
	# Steering is held down, so it is read every physics frame: -1 (left) to 1 (right).
	# A gamepad stick gives values in between.
	_motor.steer = Input.get_axis(&"steer_left", &"steer_right")
	_motor.wind = _wind_vector()
	rotation = _motor.next_heading(rotation, velocity, delta)
	velocity = _motor.next_velocity(velocity, rotation, delta)
	move_and_slide()


func _process(_delta: float) -> void:
	_visuals.speed_ratio = velocity.length() / _motor.max_speed
	# The pennant is drawn in the ship's own space, so turn the wind into that space.
	_visuals.local_wind = _wind_vector().rotated(-rotation)


func _wind_vector() -> Vector2:
	if is_instance_valid(wind):
		return wind.get_vector()
	return Vector2.ZERO


func _change_sail_level(step: int) -> void:
	var new_level: int = clampi(sail_level + step, 0, sail_throttles.size() - 1)
	if new_level == sail_level:
		return
	sail_level = new_level
	_visuals.set_sail_level(sail_level, sail_throttles.size())
	sail_level_changed.emit(sail_level, sail_throttles.size())
