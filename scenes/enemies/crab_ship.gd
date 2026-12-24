class_name CrabShip
extends CharacterBody2D
## A crab-navy warship: a big crab carrying a gun deck on its back.
##
## Built from the same components as Old Barnacle. The only difference is who holds
## the controls: here a BroadsideAI fills in the ShipMotor's throttle and steer, and
## decides when to fire, instead of the keyboard.

## Emitted when the crab's health runs out and it starts to sink.
signal sunk(at: Vector2)

## The ship to hunt. Whoever spawns the crab hands this over.
@export var target: Node2D
## The wind this ship sails in.
@export var wind: Wind
## The current this ship sails in.
@export var sea_current: SeaCurrent
## Where this ship's cannonballs and muzzle smoke go.
@export var projectile_parent: Node
## Where the gold it drops goes.
@export var pickup_parent: Node
## Multiplies the crab's health; above 1 is tougher. Set it before adding the crab.
@export_range(0.1, 20.0, 0.05) var health_scale: float = 1.0
## Multiplies the time its cannons take to reload; below 1 fires more often.
@export_range(0.1, 5.0, 0.05) var reload_scale: float = 1.0
## Multiplies the damage of everything it fires.
@export_range(0.1, 20.0, 0.05) var damage_scale: float = 1.0
## A guard lies at anchor until its target comes this close or hits it. From then on it hunts like
## any other crab. 0 means it is no guard and hunts right away. Set it before adding the crab.
@export_range(0.0, 5000.0, 10.0, "suffix:px") var guard_distance: float = 0.0
@export_range(0.0, 200.0, 1.0, "suffix:px/s") var broadside_recoil: float = 20.0
@export_range(0.0, 200.0, 1.0, "suffix:px/s") var hit_knockback: float = 40.0
## How long the sinking animation plays before the crab is removed.
@export_range(0.1, 10.0, 0.1, "suffix:s") var sink_time: float = 1.6
## The burst of splinters played when the crab is sunk.
@export var sink_burst_scene: PackedScene
## The splash played when the crab is sunk.
@export var sink_splash_scene: PackedScene

var _sinking_time_left: float = -1.0  # below 0 while afloat
var _is_at_anchor: bool = false

@onready var _motor: ShipMotor = $ShipMotor
@onready var _ai: BroadsideAI = $BroadsideAI
@onready var _visuals: CrabShipVisuals = $Visuals
@onready var _left_battery: CannonBattery = $LeftBattery
@onready var _right_battery: CannonBattery = $RightBattery
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _health: Health = $Health
@onready var _hit_flash: HitFlash = $HitFlash
@onready var _status_effects: StatusEffects = $StatusEffects
@onready var _loot_drop: LootDrop = $LootDrop
@onready var _course_finder: CourseFinder = $CourseFinder
@onready var _hull_shape: CollisionShape2D = $HullShape
@onready var _lookout: Area2D = $Lookout
@onready var _lookout_shape: CollisionShape2D = $Lookout/LookoutShape


func _ready() -> void:
	_is_at_anchor = guard_distance > 0.0
	# Call down: hand the components what they need.
	_ai.course_finder = _course_finder
	_ai.set_cannons(_left_battery.projectile_speed, _left_battery.projectile_speed * _left_battery.flight_time, _left_battery.inherit_velocity)
	for battery: CannonBattery in [_left_battery, _right_battery]:
		battery.projectile_parent = projectile_parent
		battery.cooldown *= reload_scale
		battery.damage = roundi(battery.damage * damage_scale)
	# Health filled itself up in its own _ready(), which ran before this one (children
	# first), so fill it again after raising the maximum.
	_health.max_health = roundi(_health.max_health * health_scale)
	_health.restore()
	_loot_drop.pickup_parent = pickup_parent
	(_lookout_shape.shape as CircleShape2D).radius = _ai.avoid_distance
	# Signal up: hear what they report.
	_left_battery.fired.connect(_on_broadside_fired.bind(-1))
	_right_battery.fired.connect(_on_broadside_fired.bind(1))
	_status_effects.health = _health
	_status_effects.motor = _motor
	_hurtbox.hit.connect(_on_hurtbox_hit)
	_hurtbox.afflicted.connect(_status_effects.suffer)
	_health.died.connect(_status_effects.stop)
	_health.died.connect(_on_died)


## Changes who this crab hunts. With no target (null) it lowers its sails and idles.
func set_target(new_target: Node2D) -> void:
	target = new_target


## True for a guard who hasn't seen its target yet.
func is_at_anchor() -> bool:
	return _is_at_anchor


## False once it has started to sink.
func is_afloat() -> bool:
	return _sinking_time_left < 0.0


func _physics_process(delta: float) -> void:
	if _sinking_time_left >= 0.0:
		_sink(delta)
	else:
		_ai.left_loaded = _left_battery.is_ready()
		_ai.right_loaded = _right_battery.is_ready()
		_ai.neighbours = _find_neighbours()
		_give_orders(delta)
		_motor.throttle = _ai.throttle
		_motor.steer = _ai.steer
		_left_battery.carrier_velocity = velocity
		_right_battery.carrier_velocity = velocity
		if _ai.wants_fire_left:
			_left_battery.fire()
		if _ai.wants_fire_right:
			_right_battery.fire()
	# An anchor holds against the wind.
	_motor.wind = wind.get_vector() if is_instance_valid(wind) and not _is_at_anchor else Vector2.ZERO
	_motor.current = sea_current.get_current(global_position) if is_instance_valid(sea_current) else Vector2.ZERO
	rotation = _motor.next_heading(rotation, velocity, delta)
	velocity = _motor.next_velocity(velocity, rotation, delta)
	move_and_slide()
	if get_slide_collision_count() > 0:
		# A bump costs speed: go on with what the collision left of it, but never gain any.
		velocity = get_real_velocity().limit_length(velocity.length())


func _process(_delta: float) -> void:
	_visuals.speed_ratio = velocity.length() / _motor.max_speed
	_visuals.sail_amount = _motor.throttle
	_visuals.left_reload = _left_battery.get_reload_progress()
	_visuals.right_reload = _right_battery.get_reload_progress()


# What the captain decides this frame. The AI turns it into throttle, helm and broadsides.
func _give_orders(delta: float) -> void:
	# A captain who can't see the target has none: sails down, and wait.
	var is_puzzled: bool = _has_lost_sight()
	if _is_at_anchor and not is_puzzled and _is_target_close():
		_weigh_anchor()
	_ai.target = null if is_puzzled or _is_at_anchor else target
	_visuals.is_puzzled = is_puzzled and not _is_at_anchor
	_ai.think(global_position, rotation, velocity, _motor.turn_rate, delta)


# Whether the target is hidden in smoke.
func _has_lost_sight() -> bool:
	if not is_instance_valid(target):
		return false
	var ship: OldBarnacle = target as OldBarnacle
	return ship != null and ship.is_in_smoke


func _is_target_close() -> bool:
	return is_instance_valid(target) and global_position.distance_to(target.global_position) < guard_distance


# The guard has seen its target.
func _weigh_anchor() -> void:
	_is_at_anchor = false
	_visuals.play_alarm()


# Everything the lookout sees on the enemy layer (other crabs, barrels), except ourselves.
func _find_neighbours() -> Array[Node2D]:
	var found: Array[Node2D] = _lookout.get_overlapping_bodies()
	found.erase(self)
	return found


# Sinking: the sails are down, the crab coasts to a stop, and the visuals go under.
func _sink(delta: float) -> void:
	_motor.throttle = 0.0
	_motor.steer = 0.0
	_sinking_time_left -= delta
	_visuals.sink_progress = 1.0 - _sinking_time_left / sink_time
	if _sinking_time_left <= 0.0:
		queue_free()


func _on_broadside_fired(direction: Vector2, side: int) -> void:
	velocity -= direction * broadside_recoil
	_visuals.play_recoil(side)


func _on_hurtbox_hit(damage: int, direction: Vector2) -> void:
	if _health.is_dead():
		return
	_health.take_damage(damage)
	if _is_at_anchor:
		_weigh_anchor()
	velocity += direction * hit_knockback
	_hit_flash.flash()
	_visuals.play_hit()


func _on_died() -> void:
	_sinking_time_left = sink_time
	# Physics settings can't change mid-hit, so these wait for the end of the frame.
	_hull_shape.set_deferred(&"disabled", true)
	_hurtbox.set_active(false)
	_burst_apart(global_position)
	if sink_splash_scene != null:
		var splash: Splash = sink_splash_scene.instantiate() as Splash
		splash.ring_radius = 90.0
		splash.duration = 1.2
		_place_effect(splash, global_position)
	_loot_drop.drop(global_position)
	sunk.emit(global_position)


# Splinters fly at this spot.
func _burst_apart(at: Vector2) -> void:
	if sink_burst_scene == null:
		return
	var burst: HitBurst = sink_burst_scene.instantiate() as HitBurst
	burst.power = 2.6
	burst.splinter_count = 18
	burst.splinter_colors = PackedColorArray([Palette.WOOD, Palette.WOOD_DARK, Palette.CRAB, Palette.NAVY])
	_place_effect(burst, at)


# Sinking effects go in the world container, so they stay where the crab went down
# instead of drifting along with it.
func _place_effect(effect: Node2D, at: Vector2) -> void:
	var container: Node = projectile_parent if is_instance_valid(projectile_parent) else get_tree().root
	container.add_child(effect)
	effect.global_position = at
	effect.reset_physics_interpolation()
