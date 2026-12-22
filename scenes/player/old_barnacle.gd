class_name OldBarnacle
extends CharacterBody2D
## Captain Snap's ship: a huge, sleepy sea turtle with a pirate deck on its shell.
##
## This script only turns player input into orders and passes news along. The
## ShipMotor child does the sailing physics, the two CannonBattery children fire the
## broadsides, Hurtbox and Health take the hits, ShellTuck times the hiding, PickupMagnet pulls in
## gold, and the Visuals child does all the drawing.

## Emitted when the sails are raised or lowered. Level 0 means the sails are furled.
signal sail_level_changed(level: int, level_count: int)
## Emitted each time the ship takes damage.
signal damaged(amount: int)
## Emitted each time a cannonball bounces off the shell.
signal blocked
## Emitted whenever the ship's health changes (for health bars).
signal health_changed(current: int, maximum: int)
## Emitted each time a gold coin comes aboard.
signal gold_collected(amount: int)
## Emitted each time a broadside goes off.
signal fired
## Emitted once, when the ship's health runs out and it starts to sink.
signal died

## Throttle (0 to 1) for each sail level, from furled to full sail.
## Add entries to get more sail levels.
@export var sail_throttles: Array[float] = [0.0, 0.5, 1.0]
## The sail level when the game starts, counting from 0 (furled).
@export var starting_sail_level: int = 0
## The wind this ship sails in. Pick it in the Inspector; leave empty for no wind.
@export var wind: Wind
## The current this ship sails in. Pick it in the Inspector; leave empty for still water.
@export var sea_current: SeaCurrent
## Where this ship's cannonballs and muzzle smoke go. Pick it in the Inspector.
@export var projectile_parent: Node
## How hard a broadside shoves the ship sideways, away from the shot.
@export_range(0.0, 200.0, 1.0, "suffix:px/s") var broadside_recoil: float = 25.0
## How hard a cannonball hit shoves the ship along the shot's path.
@export_range(0.0, 200.0, 1.0, "suffix:px/s") var hit_knockback: float = 30.0
## How long the sinking animation takes once health runs out.
@export_range(0.1, 10.0, 0.1, "suffix:s") var sink_time: float = 2.0
## The burst of splinters played when the ship sinks.
@export var sink_burst_scene: PackedScene
## The splash played when the ship sinks.
@export var sink_splash_scene: PackedScene

var sail_level: int = 0
## True once health has run out: the controls stop working and the ship goes under.
var is_sunk: bool = false
## True once the ship lies safe in the harbour: the controls stop working and nothing can hurt it.
var is_moored: bool = false
## Above 0, this much wind blows from right behind the ship instead of the weather's.
var tail_wind: float = 0.0
## True while smoke hides the ship: crabs and forts can't see it.
var is_in_smoke: bool = false

## The Input Map actions that call the crew, one for each place on the ship.
const CREW_ACTIONS: Array[StringName] = [&"crew_1", &"crew_2"]

var _sink_age: float = 0.0
var _crew: Array[CrewAbility] = []
var _on_deck: Array[CrewMember] = []  # the crew and maybe a passenger

@onready var _motor: ShipMotor = $ShipMotor
@onready var _visuals: OldBarnacleVisuals = $Visuals
@onready var _left_battery: CannonBattery = $LeftBattery
@onready var _right_battery: CannonBattery = $RightBattery
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _health: Health = $Health
@onready var _hit_flash: HitFlash = $HitFlash
@onready var _shell_tuck: ShellTuck = $ShellTuck
@onready var _pickup_magnet: PickupMagnet = $PickupMagnet
@onready var _hull_shape: CollisionShape2D = $HullShape
@onready var _sail_sound: EffectSound = $SailSound
@onready var _coin_sound: CoinSound = $CoinSound
@onready var _tuck_sound: EffectSound = $TuckSound
@onready var _bounce_sound: EffectSound = $BounceSound


func _ready() -> void:
	sail_level = clampi(starting_sail_level, 0, sail_throttles.size() - 1)
	_visuals.set_sail_level(sail_level, sail_throttles.size(), true)
	# Call down: hand the batteries what they need. Signal up: hear when they fire.
	# bind() adds an extra argument to the call, so one handler serves both sides.
	for battery: CannonBattery in [_left_battery, _right_battery]:
		battery.projectile_parent = projectile_parent
	_left_battery.fired.connect(_on_broadside_fired.bind(-1))
	_right_battery.fired.connect(_on_broadside_fired.bind(1))
	_hurtbox.hit.connect(_on_hurtbox_hit)
	_hurtbox.blocked.connect(_on_hurtbox_blocked)
	_shell_tuck.tucked_in.connect(_on_tuck_changed.bind(true))
	_shell_tuck.came_out.connect(_on_tuck_changed.bind(false))
	# A signal can be connected straight to another signal's emit(): when Health
	# reports, the ship passes the same news on up to whoever listens to the ship.
	_health.damaged.connect(damaged.emit)
	_health.health_changed.connect(health_changed.emit)
	_health.died.connect(_on_died)
	_pickup_magnet.gold_collected.connect(gold_collected.emit)
	_pickup_magnet.gold_collected.connect(_coin_sound.ring.unbind(1))  # it needs no amount


# Raising or lowering the sails is a one-off event, so it is handled here instead
# of being checked every frame.
func _unhandled_input(event: InputEvent) -> void:
	if is_sunk or is_moored:
		return
	if event.is_action_pressed(&"sail_up"):
		_change_sail_level(1)
	elif event.is_action_pressed(&"sail_down"):
		_change_sail_level(-1)
	elif event.is_action_pressed(&"tuck"):
		_shell_tuck.tuck()
	for ability: CrewAbility in _crew:
		if event.is_action_pressed(ability.action):
			ability.use()


func _physics_process(delta: float) -> void:
	if is_sunk:
		_sink(delta)
	elif not is_moored:
		_read_controls()
	_motor.wind = _wind_vector()
	_motor.current = sea_current.get_current(global_position) if is_instance_valid(sea_current) else Vector2.ZERO
	rotation = _motor.next_heading(rotation, velocity, delta)
	velocity = _motor.next_velocity(velocity, rotation, delta)
	move_and_slide()
	if get_slide_collision_count() > 0:
		# A bump costs speed: go on with what the collision left of it, but never gain any.
		velocity = get_real_velocity().limit_length(velocity.length())


func _read_controls() -> void:
	_motor.throttle = sail_throttles[sail_level]
	_left_battery.carrier_velocity = velocity
	_right_battery.carrier_velocity = velocity
	if _shell_tuck.is_tucked():
		_motor.steer = 0.0  # no flippers to steer with, and everybody on deck has ducked
		return
	# Steering is held down, so it is read every physics frame: -1 (left) to 1 (right).
	# A gamepad stick gives values in between.
	_motor.steer = Input.get_axis(&"steer_left", &"steer_right")
	# Fire whenever a side is loaded while its button is held. Tapping works too.
	if Input.is_action_pressed(&"fire_left"):
		_left_battery.fire()
	if Input.is_action_pressed(&"fire_right"):
		_right_battery.fire()


# Sinking: sails down, helm loose, coasting to a stop while the visuals go under.
func _sink(delta: float) -> void:
	_motor.throttle = 0.0
	_motor.steer = 0.0
	_sink_age += delta
	_visuals.sink_progress = minf(_sink_age / sink_time, 1.0)


func _process(_delta: float) -> void:
	_visuals.speed_ratio = velocity.length() / _motor.max_speed
	# The pennant is drawn in the ship's own space, so turn the wind into that space.
	_visuals.local_wind = _wind_vector().rotated(-rotation)
	_visuals.left_reload = _left_battery.get_reload_progress()
	_visuals.right_reload = _right_battery.get_reload_progress()


## Current health, e.g. for a display that starts up after the ship.
func get_health() -> int:
	return _health.current_health


func get_max_health() -> int:
	return _health.max_health


## Raises the maximum health by `amount` and fills it up, e.g. for a hull upgrade.
func add_max_health(amount: int) -> void:
	_health.max_health += amount
	_health.restore()


## Makes the ship faster and more nimble, e.g. for a sail upgrade.
func add_speed(amount: float) -> void:
	_motor.add_speed(amount)


## Takes `seconds` off the reload of both broadsides.
func shorten_reload(seconds: float) -> void:
	for battery: CannonBattery in [_left_battery, _right_battery]:
		battery.cooldown = maxf(battery.cooldown - seconds, 0.1)


## Makes every cannonball hit harder.
func add_cannon_damage(amount: int) -> void:
	for battery: CannonBattery in [_left_battery, _right_battery]:
		battery.damage += amount


## Loads both broadsides at once.
func load_cannons() -> void:
	_left_battery.load_now()
	_right_battery.load_now()


## Takes a crew member aboard. From then on it answers to `action`.
func take_aboard(member: CrewMember, action: StringName) -> void:
	var ability: CrewAbility = member.ability_scene.instantiate() as CrewAbility
	ability.member = member
	ability.action = action
	ability.ship = self
	ability.used.connect(_visuals.play_work.bind(member))
	add_child(ability)
	_crew.append(ability)
	_welcome(member)


## Takes a castaway along. A passenger only stands on deck and has no key.
func take_passenger(member: CrewMember) -> void:
	_welcome(member)


## Good news: the crew jumps for joy.
func cheer() -> void:
	_visuals.play_cheer()


## The shell-tuck, e.g. for a display of when it is ready.
func get_shell_tuck() -> ShellTuck:
	return _shell_tuck


## The abilities of everyone aboard.
func get_crew() -> Array[CrewAbility]:
	return _crew


## Patches up the hull by `amount` health, up to the maximum.
func repair(amount: int) -> void:
	_health.heal(amount)


## Ends the voyage in the harbour: sails down, helm loose, and out of harm's way.
func moor() -> void:
	is_moored = true
	_stop_crew()
	_shell_tuck.stop()
	while sail_level > 0:
		_change_sail_level(-1)
	_motor.throttle = 0.0
	_motor.steer = 0.0
	_hurtbox.set_active(false)
	_pickup_magnet.set_active(false)


## How loaded a broadside is (`side` -1 = left, 1 = right): 0 just fired, 1 ready.
func get_reload_progress(side: int) -> float:
	var battery: CannonBattery = _left_battery if side < 0 else _right_battery
	return battery.get_reload_progress()


func _welcome(member: CrewMember) -> void:
	_on_deck.append(member)
	_visuals.show_crew(_on_deck)
	_visuals.play_cheer()


func _stop_crew() -> void:
	for ability: CrewAbility in _crew:
		ability.stop()


func _wind_vector() -> Vector2:
	if tail_wind > 0.0:
		return Vector2.from_angle(rotation) * tail_wind
	if is_instance_valid(wind):
		return wind.get_vector()
	return Vector2.ZERO


func _change_sail_level(step: int) -> void:
	var new_level: int = clampi(sail_level + step, 0, sail_throttles.size() - 1)
	if new_level == sail_level:
		return
	sail_level = new_level
	_sail_sound.play_varied(1.15 if step > 0 else 0.85)
	_visuals.set_sail_level(sail_level, sail_throttles.size())
	sail_level_changed.emit(sail_level, sail_throttles.size())


# `side` is -1 for the left battery and +1 for the right one (bound in _ready).
func _on_broadside_fired(direction: Vector2, side: int) -> void:
	velocity -= direction * broadside_recoil  # the kick pushes us away from the shot
	_visuals.play_recoil(side)
	fired.emit()


func _on_hurtbox_hit(damage: int, direction: Vector2) -> void:
	_health.take_damage(damage)
	velocity += direction * hit_knockback
	_hit_flash.flash()
	_visuals.play_hit()


# The cannonball does the bouncing. The ship only feels a knock.
func _on_hurtbox_blocked(direction: Vector2) -> void:
	_visuals.play_block(direction.rotated(-rotation))
	_bounce_sound.play_varied()
	blocked.emit()


# `is_tucked` was bound in _ready: true when going in, false when coming out.
func _on_tuck_changed(is_tucked: bool) -> void:
	_hurtbox.is_armored = is_tucked
	_visuals.is_tucked = is_tucked
	_tuck_sound.play_varied(1.0 if is_tucked else 1.3)


func _on_died() -> void:
	is_sunk = true
	_stop_crew()
	_shell_tuck.stop()
	# Physics settings can't change mid-hit, so these wait for the end of the frame.
	_hull_shape.set_deferred(&"disabled", true)
	_hurtbox.set_active(false)
	_pickup_magnet.set_active(false)
	_visuals.set_sail_level(0, sail_throttles.size())
	if sink_burst_scene != null:
		var burst: HitBurst = sink_burst_scene.instantiate() as HitBurst
		burst.power = 3.0
		burst.splinter_count = 22
		burst.splinter_colors = PackedColorArray([Palette.WOOD, Palette.WOOD_DARK, Palette.SHELL, Palette.SAIL])
		_place_effect(burst)
	if sink_splash_scene != null:
		var splash: Splash = sink_splash_scene.instantiate() as Splash
		splash.ring_radius = 130.0
		splash.duration = 1.4
		_place_effect(splash)
	died.emit()


# Sinking effects go in the world container, so they stay where the ship went down.
func _place_effect(effect: Node2D) -> void:
	var container: Node = projectile_parent if is_instance_valid(projectile_parent) else get_tree().root
	container.add_child(effect)
	effect.global_position = global_position
	effect.reset_physics_interpolation()
