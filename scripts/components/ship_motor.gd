class_name ShipMotor
extends Node
## Momentum-based sailing, shared by every ship (the player's and, later, enemies').
##
## The motor does not move anything itself. Every physics frame its owner sets
## `throttle` and `steer`, then asks for the next heading and velocity and applies
## them. A player script fills in the inputs from the keyboard; an AI script will
## fill them in from its own decisions, so both get exactly the same physics.
##
## A ship's nose points along its local +X axis (rotation 0 = facing right).

## What holds a ship back also stops it faster than the water does.
const HOLD_BRAKE: float = 5.0

@export_group("Speed")
## Top speed at full throttle, in pixels per second.
@export_range(0.0, 1000.0, 1.0, "suffix:px/s") var max_speed: float = 250.0
## How quickly the ship picks up speed when the throttle asks for more.
@export_range(0.0, 1000.0, 1.0, "suffix:px/s²") var acceleration: float = 95.0
## How quickly water drag slows the ship when it is faster than the throttle wants.
@export_range(0.0, 1000.0, 1.0, "suffix:px/s²") var deceleration: float = 65.0
## How strongly the keel stops sideways sliding after a turn.
## Low values make the ship drift wide through turns; high values make it grip.
@export_range(0.0, 20.0, 0.1) var keel_grip: float = 3.0

@export_group("Turning")
## Fastest turn rate, reached at full speed with the helm hard over.
@export_range(0.0, 360.0, 1.0, "radians_as_degrees") var max_turn_rate: float = deg_to_rad(75.0)
## How quickly the turn rate builds up and dies down. Lower values = more turning inertia.
@export_range(0.0, 720.0, 1.0, "radians_as_degrees") var turn_acceleration: float = deg_to_rad(180.0)
## Share of the turn rate left when the ship is stopped: a turtle can still paddle around.
@export_range(0.0, 1.0, 0.05) var stationary_turn_factor: float = 0.4

@export_group("Wind")
## How much full-strength wind changes the sailing speed. 0.3 means up to 30% faster
## with the wind straight behind, and 30% slower sailing straight into it.
@export_range(0.0, 1.0, 0.01) var wind_speed_effect: float = 0.3
## How fast full-strength wind pushes the ship downwind, even with the sails furled.
@export_range(0.0, 200.0, 1.0, "suffix:px/s") var wind_drift_speed: float = 18.0

## How much sail the owner wants, from 0 (none) to 1 (full). Set every frame.
var throttle: float = 0.0
## Helm input from -1 (hard left) to 1 (hard right). Set every frame.
var steer: float = 0.0
## The wind as one arrow: direction it blows toward, length 0 (calm) to 1 (strongest).
## Set every frame; leave at zero for no wind.
var wind: Vector2 = Vector2.ZERO
## The current in the water around the ship, in pixels per second. Set every frame; leave at
## zero for still water.
var current: Vector2 = Vector2.ZERO
## How much something holds the ship back, from 0 (nothing) to 1 (it can't move): a chain, for example. It then sails and
## turns that much slower.
var hold: float = 0.0
## The same for somebody who holds the ship by force, and holds it against the current as well. The stronger of the two counts.
var grip: float = 0.0
## The current turn rate in radians per second. The owner can read it but should not set it.
var turn_rate: float = 0.0


## Raises the top speed by `amount`, e.g. for a sail upgrade. Everything else grows by the
## same share. Otherwise a faster ship would take longer to get going and to stop, and turn
## in a wider circle (turn radius = speed / turn rate), and could feel worse to sail.
func add_speed(amount: float) -> void:
	var growth: float = (max_speed + amount) / max_speed
	max_speed *= growth
	acceleration *= growth
	deceleration *= growth
	max_turn_rate *= growth
	turn_acceleration *= growth


## Returns the ship's new heading (rotation in radians) after this frame's turning.
func next_heading(heading: float, current_velocity: Vector2, delta: float) -> float:
	# Water flowing past the hull helps a ship turn, so faster = sharper turning.
	var speed_ratio: float = clampf(current_velocity.length() / max_speed, 0.0, 1.0)
	var turn_factor: float = lerpf(stationary_turn_factor, 1.0, speed_ratio)
	var target_turn_rate: float = steer * max_turn_rate * turn_factor * (1.0 - maxf(hold, grip))
	# Turning inertia: the turn rate eases toward the target instead of jumping there.
	turn_rate = move_toward(turn_rate, target_turn_rate, turn_acceleration * delta)
	return heading + turn_rate * delta


## Returns the ship's new velocity for a ship facing `heading` that currently moves
## at `current_velocity`.
func next_velocity(current_velocity: Vector2, heading: float, delta: float) -> Vector2:
	var forward: Vector2 = Vector2.from_angle(heading)
	# The current carries the ship along, and so does the wind, a little. Work out the
	# motion through the water first, then add the drift back on at the end.
	var held_back: float = maxf(hold, grip)
	var drift: Vector2 = (current + wind * wind_drift_speed) * (1.0 - grip)
	var through_water: Vector2 = current_velocity - drift
	# Split the motion into "along the nose" and "sliding sideways".
	var forward_speed: float = through_water.dot(forward)
	var sideways: Vector2 = through_water - forward * forward_speed

	# The sails catch more wind when it blows from behind. wind.dot(forward) is
	# +strength with the wind straight behind, -strength sailing straight into it.
	var wind_factor: float = 1.0 + wind_speed_effect * wind.dot(forward)
	# Momentum: forward speed eases toward the throttle's target speed.
	var target_speed: float = throttle * max_speed * wind_factor * (1.0 - held_back)
	var rate: float = acceleration if forward_speed < target_speed else deceleration * (1.0 + HOLD_BRAKE * held_back)
	forward_speed = move_toward(forward_speed, target_speed, rate * delta)

	# The keel bleeds off sideways sliding a little every frame. exp() keeps this
	# the same at any frame rate.
	sideways *= exp(-keel_grip * delta)

	return forward * forward_speed + sideways + drift
