class_name BroadsideAI
extends Node
## A captain's brain for ships that fight with broadsides.
##
## It works like a player holding the controls: every physics frame the ship calls
## think() with where it is, and the brain answers by filling in `throttle` and
## `steer` (for the ShipMotor) and `wants_fire_left` / `wants_fire_right`.
##
## It is a small state machine with three states:
## - APPROACH: far from the target or no clear view of it, sail to cut it off.
## - CIRCLE: within reach, sail round it at cannon range while the guns reload.
## - ATTACK: loaded and in range, turn exactly side-on to the target and fire.

enum State { APPROACH, CIRCLE, ATTACK }

## The ship to hunt. The ship hands this over (it gets it from whoever spawned it).
var target: Node2D
## Whether each broadside is loaded. Set by the ship every physics frame.
var left_loaded: bool = true
var right_loaded: bool = true
## Ships and obstacles close by that it should steer clear of. Set by the ship every
## physics frame.
var neighbours: Array[Node2D] = []
## Finds the way around islands. The ship hands this over; without it, land is ignored.
var course_finder: CourseFinder

@export_group("Sailing")
## Closer than this, stop heading straight in and start circling.
@export_range(0.0, 3000.0, 10.0, "suffix:px") var engage_distance: float = 600.0
## The distance to keep from the target while circling: inside cannon range.
@export_range(0.0, 2000.0, 10.0, "suffix:px") var circle_distance: float = 290.0
## How far off the circle (in or out) counts as "way off", turning the most toward it.
@export_range(10.0, 1000.0, 10.0, "suffix:px") var distance_tolerance: float = 100.0
## The sharpest the ship angles in or out to get back to its circle.
@export_range(0.0, 90.0, 1.0, "radians_as_degrees") var max_correction: float = deg_to_rad(60.0)
## While approaching, head for where the target will be this far in the future, to cut
## it off instead of trailing behind it.
@export_range(0.0, 5.0, 0.1, "suffix:s") var intercept_time: float = 1.5
@export_range(0.0, 1.0, 0.05) var approach_throttle: float = 1.0
@export_range(0.0, 1.0, 0.05) var circle_throttle: float = 0.7
@export_range(0.0, 1.0, 0.05) var attack_throttle: float = 0.8
## After circling this long with loaded guns but no shot, charge straight in until the
## target is within circle_distance. Without it, two ships can circle each other forever.
@export_range(0.5, 60.0, 0.5, "suffix:s") var patience: float = 4.0

@export_group("Keeping apart")
## Starts steering away from neighbours closer than this.
@export_range(0.0, 1000.0, 10.0, "suffix:px") var avoid_distance: float = 240.0
## How strongly neighbours push the ship off its course. 0 ignores them.
@export_range(0.0, 5.0, 0.1) var avoid_strength: float = 1.5

@export_group("Gunnery")
## How far from exactly side-on the target can be for a broadside to fire.
@export_range(0.0, 90.0, 1.0, "radians_as_degrees") var fire_arc: float = deg_to_rad(18.0)
## How long the target must stay lined up before firing: a moment's warning for the player.
@export_range(0.0, 3.0, 0.05, "suffix:s") var aim_time: float = 0.2
## How well it aims ahead of a moving target: 0 aims at where the target is now,
## 1 at exactly where it will be if it keeps going. Below 1 leaves room to dodge.
@export_range(0.0, 1.0, 0.05) var lead_accuracy: float = 0.6

## Throttle for the ShipMotor, 0 to 1. Read by the ship every physics frame.
var throttle: float = 0.0
## Helm for the ShipMotor, -1 (hard left) to 1 (hard right).
var steer: float = 0.0
## True while that broadside should fire (the battery itself waits for its reload).
var wants_fire_left: bool = false
var wants_fire_right: bool = false

var state: State = State.APPROACH

var _circle_direction: int = 1  # +1: circle with the target on our left; -1: on our right
var _lined_up_time: float = 0.0
var _waiting_time: float = 0.0  # circling, loaded, but not getting a shot
var _target_is_hidden: bool = false  # there is land between us
var _is_charging: bool = false  # approaching because it lost patience, so go in closer
# The ship's cannons, for aiming. Handed over by the ship through set_cannons().
var _shot_speed: float = 500.0
var _shot_range: float = 400.0
var _shot_inherit: float = 0.0


## Tells the brain how the ship's cannonballs fly, so it knows its range and can aim
## ahead of a moving target.
func set_cannons(shot_speed: float, shot_range: float, inherit_velocity: float) -> void:
	_shot_speed = shot_speed
	_shot_range = shot_range
	_shot_inherit = inherit_velocity


## Decides this frame's orders. `heading` is the ship's rotation and `turn_rate` the
## motor's current turn rate (to steer smoothly despite turning inertia).
func think(position: Vector2, heading: float, velocity: Vector2, turn_rate: float, delta: float) -> void:
	wants_fire_left = false
	wants_fire_right = false
	if not is_instance_valid(target):
		throttle = 0.0
		steer = 0.0
		_lined_up_time = 0.0  # it has to aim again when it finds a target
		return
	var to_target: Vector2 = target.global_position - position
	var to_aim: Vector2 = _aim_point(position, velocity) - position
	_target_is_hidden = course_finder != null and course_finder.is_land_between(target.global_position)
	_update_state(heading, to_target, to_aim, delta)

	var desired_heading: float
	match state:
		State.APPROACH:
			throttle = approach_throttle
			desired_heading = (to_target + _target_velocity() * intercept_time).angle()
		State.CIRCLE:
			throttle = circle_throttle
			# Side-on to the target is 90° away from pointing at it. Angle in a bit when
			# too far out, and out a bit when too close.
			var off_circle: float = clampf((to_target.length() - circle_distance) / distance_tolerance, -1.0, 1.0)
			desired_heading = to_target.angle() + _circle_direction * (PI / 2.0 - off_circle * max_correction)
		State.ATTACK:
			throttle = attack_throttle
			# Exactly side-on to the spot we're aiming at, whatever the distance.
			desired_heading = to_aim.angle() + _circle_direction * PI / 2.0
	desired_heading = _steer_clear(position, desired_heading)
	if course_finder != null:
		# Heading straight for the target, only land in front of it is in the way.
		var distance: float = to_target.length() if state == State.APPROACH else INF
		desired_heading = course_finder.find_heading(desired_heading, distance)
	steer = _steer_toward(heading, desired_heading, turn_rate)
	_decide_fire(heading, to_aim, delta)


## Sails to a spot instead of fighting: call it in place of think().
func head_for(spot: Vector2, position: Vector2, heading: float, turn_rate: float) -> void:
	wants_fire_left = false
	wants_fire_right = false
	_lined_up_time = 0.0
	state = State.APPROACH
	throttle = approach_throttle
	var desired_heading: float = _steer_clear(position, position.angle_to_point(spot))
	if course_finder != null:
		desired_heading = course_finder.find_heading(desired_heading, position.distance_to(spot))
	steer = _steer_toward(heading, desired_heading, turn_rate)


## Sails straight at a spot, whatever is in the way.
func steer_straight_for(spot: Vector2, position: Vector2, heading: float, turn_rate: float) -> void:
	wants_fire_left = false
	wants_fire_right = false
	throttle = approach_throttle
	steer = _steer_toward(heading, position.angle_to_point(spot), turn_rate)


# Switches states. Each way in is stricter than the way out (hysteresis), which stops the
# brain flickering between two states when the target sits right at the edge.
func _update_state(heading: float, to_target: Vector2, to_aim: Vector2, delta: float) -> void:
	var distance: float = to_target.length()
	if _target_is_hidden:
		state = State.APPROACH  # no shot from here: sail round the land first
		return
	match state:
		State.APPROACH:
			if distance < (circle_distance if _is_charging else engage_distance):
				state = State.CIRCLE
				_is_charging = false
				_circle_direction = _easier_circle_direction(heading, to_target)
		State.CIRCLE:
			var facing: int = _easier_circle_direction(heading, to_aim)
			if distance > engage_distance * 1.3:
				state = State.APPROACH
			elif to_aim.length() < _shot_range * 0.9 and _is_loaded(facing):
				state = State.ATTACK
				_circle_direction = facing
				_waiting_time = 0.0
			elif _is_loaded(_circle_direction):
				_waiting_time += delta
				if _waiting_time >= patience:
					_waiting_time = 0.0
					_is_charging = true
					state = State.APPROACH
		State.ATTACK:
			if to_aim.length() > _shot_range or not _is_loaded(_circle_direction):
				state = State.CIRCLE


# Whether the broadside facing the target is loaded when circling in `direction`
# (+1 keeps the target on our left, -1 on our right).
func _is_loaded(direction: int) -> bool:
	return left_loaded if direction > 0 else right_loaded


func _target_velocity() -> Vector2:
	var body: CharacterBody2D = target as CharacterBody2D
	return body.velocity if body != null else Vector2.ZERO


# Leads the target: where will it be when the ball gets there? The ball also keeps some
# of our own speed, so aim from where that carries it.
func _aim_point(position: Vector2, velocity: Vector2) -> Vector2:
	var flight: float = position.distance_to(target.global_position) / _shot_speed
	return target.global_position + (_target_velocity() - velocity * _shot_inherit) * flight * lead_accuracy


# Fires the broadside that faces the target once it has stayed lined up for aim_time.
func _decide_fire(heading: float, to_aim: Vector2, delta: float) -> void:
	# Port (left) is local -Y, starboard (right) is +Y: 90° either side of the nose.
	var left_off: float = absf(angle_difference(heading - PI / 2.0, to_aim.angle()))
	var right_off: float = absf(angle_difference(heading + PI / 2.0, to_aim.angle()))
	var in_range: bool = to_aim.length() < _shot_range * 0.95
	if in_range and not _target_is_hidden and minf(left_off, right_off) < fire_arc:
		_lined_up_time += delta
	else:
		_lined_up_time = 0.0
	if _lined_up_time >= aim_time:
		wants_fire_left = left_off < right_off
		wants_fire_right = not wants_fire_left


# Bends a heading away from the neighbours. Each one adds a push straight away from it:
# nothing at avoid_distance, growing to full strength up close.
func _steer_clear(position: Vector2, desired: float) -> float:
	var push: Vector2 = Vector2.ZERO
	for neighbour: Node2D in neighbours:
		var away: Vector2 = position - neighbour.global_position
		push += away.normalized() * clampf(1.0 - away.length() / avoid_distance, 0.0, 1.0)
	return (Vector2.from_angle(desired) + push * avoid_strength).angle()


# Steers toward a heading, easing off early because the turn keeps going for a moment
# after the helm is centred (the motor's turning inertia).
func _steer_toward(heading: float, desired: float, turn_rate: float) -> float:
	const FULL_HELM_ANGLE: float = deg_to_rad(25.0)  # this far off: helm hard over
	const ANTICIPATION: float = 0.15  # seconds of the current turn to allow for
	var error: float = angle_difference(heading + turn_rate * ANTICIPATION, desired)
	return clampf(error / FULL_HELM_ANGLE, -1.0, 1.0)


# Circle whichever way needs the smaller turn from where we're heading now.
func _easier_circle_direction(heading: float, to_target: Vector2) -> int:
	var turn_for_left: float = absf(angle_difference(heading, to_target.angle() + PI / 2.0))
	var turn_for_right: float = absf(angle_difference(heading, to_target.angle() - PI / 2.0))
	return 1 if turn_for_left <= turn_for_right else -1
