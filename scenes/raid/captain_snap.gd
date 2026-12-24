class_name CaptainSnap
extends CharacterBody2D
## Captain Snap on foot: a small turtle with a big hat, who goes ashore to raid an island.
##
## At sea, the keys steer a heavy ship. Ashore they simply point: up is up on the screen, whichever way
## Snap is facing.
##
## The Cutlass swings the way Snap is facing. Snap can't turn during a swing, and walks slower.
##
## In the shell, nothing gets through: blows glance off, and coconuts fly back to whoever threw them. But a
## shell can't walk or fight, and Snap has to come out again for a while.
##
## A hit costs a heart and throws Snap back. For a moment after that nothing can hurt Snap, so that two crabs
## can't take two hearts at once. Without hearts, Snap hides in the shell and has to be hauled back aboard.
##
## The way over the gangplank goes by itself: whoever sends Snap ashore calls cross() and waits for
## `crossed`.

## Snap has reached the other end of the gangplank.
signal crossed
## A coin was picked up.
signal gold_collected(amount: int)
## The number of hearts has changed.
signal health_changed(current: int, maximum: int)
## Something has glanced off the shell.
signal blocked
## The last heart is gone.
signal knocked_out

@export_group("Walking")
@export_range(0.0, 1000.0, 1.0, "suffix:px/s") var walk_speed: float = 170.0
## How quickly Snap gets going and stops again. High values feel light on the feet.
@export_range(0.0, 10000.0, 10.0, "suffix:px/s²") var acceleration: float = 1100.0
## How quickly Snap turns to face the way ahead.
@export_range(0.1, 50.0, 0.1) var turn_speed: float = 14.0
## How far one step goes.
@export_range(1.0, 200.0, 1.0, "suffix:px") var stride: float = 30.0

@export_group("Cutlass")
## How much of the walking speed is left during a swing.
@export_range(0.0, 1.0, 0.05) var speed_while_swinging: float = 0.45

@export_group("Hearts")
## Nothing can hurt Snap for this long after a hit.
@export_range(0.0, 10.0, 0.1, "suffix:s") var safe_time: float = 1.2

@export_group("Gangplank")
@export_range(1.0, 1000.0, 1.0, "suffix:px/s") var crossing_speed: float = 130.0
## How fast the crew hauls Snap back on a rope.
@export_range(1.0, 1000.0, 1.0, "suffix:px/s") var hauling_speed: float = 260.0
## Everybody on the ship's deck is drawn this small, compared to Snap ashore.
@export_range(0.1, 1.0, 0.05) var size_on_deck: float = 0.55

## Where the player wants to go: an arrow no longer than 1. Unlike the velocity, it still points at a wall
## that Snap has run into.
var walk_direction: Vector2 = Vector2.ZERO

var _is_crossing: bool = false
var _cross_from: Vector2 = Vector2.ZERO
var _cross_to: Vector2 = Vector2.ZERO
var _is_going_ashore: bool = true
var _safe_left: float = 0.0
var _walked: float = 0.0  # all the way so far, for the steps

@onready var _visuals: CaptainSnapVisuals = $Visuals
@onready var _pickup_magnet: PickupMagnet = $PickupMagnet
@onready var _coin_sound: CoinSound = $CoinSound
@onready var _step_sound: EffectSound = $StepSound
@onready var _cutlass: Cutlass = $Cutlass
@onready var _swing_sound: EffectSound = $SwingSound
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _health: Health = $Health
@onready var _hit_flash: HitFlash = $HitFlash
@onready var _knockback: Knockback = $Knockback
@onready var _shell_tuck: ShellTuck = $ShellTuck
@onready var _tuck_sound: EffectSound = $TuckSound
@onready var _bounce_sound: EffectSound = $BounceSound
@onready var _ouch_sound: EffectSound = $OuchSound
@onready var _dizzy_sound: EffectSound = $DizzySound


func _ready() -> void:
	_pickup_magnet.gold_collected.connect(gold_collected.emit)
	_pickup_magnet.gold_collected.connect(_coin_sound.ring.unbind(1))
	_cutlass.swung.connect(_on_swung)
	_hurtbox.hit.connect(_on_hit)
	_hurtbox.blocked.connect(_on_blocked)
	_shell_tuck.tucked_in.connect(_on_tuck_changed.bind(true))
	_shell_tuck.came_out.connect(_on_tuck_changed.bind(false))
	_health.health_changed.connect(health_changed.emit)
	_health.died.connect(_on_died)


func _physics_process(delta: float) -> void:
	_safe_left = maxf(_safe_left - delta, 0.0)
	_visuals.is_safe = _safe_left > 0.0
	if _is_crossing:
		_cross(delta)
	elif _knockback.is_pushing() or is_out():
		walk_direction = Vector2.ZERO
		velocity = _knockback.get_velocity()
		move_and_slide()
	elif _shell_tuck.is_tucked():
		walk_direction = Vector2.ZERO
		velocity = velocity.move_toward(Vector2.ZERO, acceleration * delta)
		move_and_slide()
	else:
		_walk(delta)
	_make_steps(delta)
	_visuals.show_blade(_cutlass.get_blade_angle(), _cutlass.get_sweep_start(), _cutlass.get_trail())


## Walks over the gangplank from one spot to another (in the world), and grows or shrinks on the way:
## the ship's deck is drawn smaller than the beach.
func cross(from: Vector2, to: Vector2, is_going_ashore: bool) -> void:
	_is_crossing = true
	_is_going_ashore = is_going_ashore
	_cross_from = from
	_cross_to = to
	_cutlass.stop()
	_shell_tuck.stop()
	z_index = 1  # over the ship, which is drawn after the island


func get_hearts() -> int:
	return _health.current_health


func get_max_hearts() -> int:
	return _health.max_health


## The Crab Admiral's crown goes on top of the hat.
func wear_crown() -> void:
	_visuals.has_crown = true


## More hearts, all of them full.
func add_max_hearts(amount: int) -> void:
	_health.max_health += amount
	_health.restore()


## Every blow of the cutlass counts for this much more.
func sharpen_cutlass(amount: int) -> void:
	_cutlass.damage += amount


## The shell-tuck, for a display of when it is ready.
func get_shell_tuck() -> ShellTuck:
	return _shell_tuck


## True once the last heart is gone.
func is_out() -> bool:
	return _health.is_dead()


func _walk(delta: float) -> void:
	# get_vector() turns four actions into one arrow that is never longer than 1. Adding up two of them
	# by hand would make walking diagonally faster.
	walk_direction = Input.get_vector(&"walk_left", &"walk_right", &"walk_up", &"walk_down")
	if Input.is_action_just_pressed(&"tuck"):
		_shell_tuck.tuck()
		if _shell_tuck.is_tucked():
			return
	if Input.is_action_just_pressed(&"swing"):
		_cutlass.swing()
	var speed: float = walk_speed * (speed_while_swinging if _cutlass.is_swinging() else 1.0)
	velocity = velocity.move_toward(walk_direction * speed, acceleration * delta)
	move_and_slide()
	if not walk_direction.is_zero_approx() and not _cutlass.is_swinging():
		_face(walk_direction.angle(), delta)


# Straight on, without looking out for anything: the shoreline would stop Snap otherwise.
func _cross(delta: float) -> void:
	const RESIZING_WAY: float = 170.0  # a long way is only used in part to grow or shrink
	var speed: float = hauling_speed if is_out() else crossing_speed
	velocity = global_position.direction_to(_cross_to) * speed
	global_position = global_position.move_toward(_cross_to, speed * delta)
	_face((_cross_to - _cross_from).angle(), delta)
	var way: float = clampf(_cross_from.distance_to(_cross_to), 1.0, RESIZING_WAY)
	var left: float = minf(global_position.distance_to(_cross_to) / way, 1.0)
	_visuals.size = lerpf(1.0, size_on_deck, left if _is_going_ashore else 1.0 - left)
	if global_position.is_equal_approx(_cross_to):
		_is_crossing = false
		z_index = 0
		velocity = Vector2.ZERO
		crossed.emit()


# Turning takes a moment, but a swing should go where the player is pointing right now.
func _on_swung() -> void:
	if not walk_direction.is_zero_approx():
		rotation = walk_direction.angle()
	_swing_sound.play_varied()


func _on_hit(damage: int, direction: Vector2) -> void:
	if _is_crossing or _safe_left > 0.0 or is_out():
		return
	_safe_left = safe_time
	_knockback.push(direction)
	_hit_flash.flash()
	_ouch_sound.play_varied()
	_health.take_damage(damage)


# `is_tucked` was bound in _ready: true when going in, false when coming out.
func _on_tuck_changed(is_tucked: bool) -> void:
	_hurtbox.is_armored = is_tucked
	_visuals.is_tucked = is_tucked
	_tuck_sound.play_varied(1.3 if is_tucked else 1.6)  # a smaller shell than the ship's
	if is_tucked:
		_cutlass.stop()


func _on_blocked(_direction: Vector2) -> void:
	_bounce_sound.play_varied(1.3)
	_visuals.play_blocked()
	blocked.emit()


func _on_died() -> void:
	_safe_left = 0.0
	_cutlass.stop()
	_visuals.is_out = true
	_dizzy_sound.play_varied()
	knocked_out.emit()


func _face(angle: float, delta: float) -> void:
	rotation = lerp_angle(rotation, angle, 1.0 - exp(-turn_speed * delta))


# The feet follow the way that was really walked, so nobody marches on the spot in front of a wall.
func _make_steps(delta: float) -> void:
	var speed: float = velocity.length() if _is_crossing else get_real_velocity().length()
	var steps_before: int = floori(_walked / stride)
	if is_out():
		return  # sliding along inside the shell
	_walked += speed * delta
	if floori(_walked / stride) > steps_before:
		_step_sound.play_varied()
	_visuals.steps = _walked / stride
	_visuals.pace = clampf(speed / walk_speed, 0.0, 1.0)
