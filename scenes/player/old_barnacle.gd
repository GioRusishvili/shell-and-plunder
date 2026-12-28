class_name OldBarnacle
extends CharacterBody2D
## Captain Snap's ship: a huge, sleepy sea turtle with a pirate deck on its shell.
##
## This script only turns player input into orders and passes news along. The
## ShipMotor child does the sailing physics, the two CannonBattery children fire the
## broadsides, Hurtbox and Health take the hits, ShellTuck times the hiding, Dive counts the air
## under water, PickupMagnet pulls in gold, and the Visuals child does all the drawing.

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
## Emitted when a crab ship sinks somewhere on this sea.
signal enemy_sunk(at: Vector2)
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
## Under water the sails are no use. The flippers alone give at most this share of the top speed.
@export_range(0.0, 1.0, 0.05) var dive_throttle: float = 0.6
## How hard this ship and one right above it push each other aside when this one comes up.
@export_range(0.0, 5000.0, 10.0, "suffix:px/s²") var emerge_push: float = 700.0
## How long the sinking animation takes once health runs out.
@export_range(0.1, 10.0, 0.1, "suffix:s") var sink_time: float = 2.0
## The burst of splinters played when the ship sinks.
@export var sink_burst_scene: PackedScene
## The splash played when the ship sinks, dives or comes up.
@export var splash_scene: PackedScene

var sail_level: int = 0
## True once health has run out: the controls stop working and the ship goes under.
var is_sunk: bool = false
## True while the ship lies at anchor, in the harbour or at a beach: the controls don't work and nothing can
## hurt it.
var is_moored: bool = false
## Above 0, this much wind blows from right behind the ship instead of the weather's.
var tail_wind: float = 0.0
## True while smoke hides the ship: crabs and forts can't see it.
var is_in_smoke: bool = false

## The Input Map actions that call the crew, one for each place on the ship.
const CREW_ACTIONS: Array[StringName] = [&"crew_1", &"crew_2"]
## More cannons than this on one side don't fit on the deck.
const MOST_CANNONS: int = 5
## The first and the last cannon of a full row are this far apart.
const CANNON_ROW: float = 76.0

var _sink_age: float = 0.0
var _surface_layer: int = 0  # the collision layer and mask at the surface, filled in by _ready()
var _surface_mask: int = 0
var _is_emerging: bool = false  # up again, but not solid yet
var _crew: Array[CrewAbility] = []
var _on_deck: Array[CrewMember] = []  # the crew and maybe a passenger

@onready var _motor: ShipMotor = $ShipMotor
@onready var _visuals: OldBarnacleVisuals = $Visuals
@onready var _left_battery: CannonBattery = $LeftBattery
@onready var _right_battery: CannonBattery = $RightBattery
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _health: Health = $Health
@onready var _hit_flash: HitFlash = $HitFlash
@onready var _status_effects: StatusEffects = $StatusEffects
@onready var _shell_tuck: ShellTuck = $ShellTuck
@onready var _dive: Dive = $Dive
@onready var _air_meter: AirMeter = $AirMeter
@onready var _bubbles: CPUParticles2D = $Bubbles
@onready var _pickup_magnet: PickupMagnet = $PickupMagnet
@onready var _hull_shape: CollisionShape2D = $HullShape
@onready var _sail_sound: EffectSound = $SailSound
@onready var _coin_sound: CoinSound = $CoinSound
@onready var _tuck_sound: EffectSound = $TuckSound
@onready var _bounce_sound: EffectSound = $BounceSound
@onready var _dive_sound: EffectSound = $DiveSound


func _ready() -> void:
	_surface_layer = collision_layer
	_surface_mask = collision_mask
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
	_status_effects.health = _health
	_status_effects.motor = _motor
	_hurtbox.afflicted.connect(_status_effects.suffer)
	_shell_tuck.tucked_in.connect(_on_tuck_changed.bind(true))
	_shell_tuck.came_out.connect(_on_tuck_changed.bind(false))
	_dive.went_under.connect(_on_dive_changed.bind(true))
	_dive.surfaced.connect(_on_dive_changed.bind(false))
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
	elif event.is_action_pressed(&"dive"):
		_dive.go_under()
	for ability: CrewAbility in _crew:
		if event.is_action_pressed(ability.action):
			ability.use()


func _physics_process(delta: float) -> void:
	if is_sunk:
		_sink(delta)
	elif not is_moored:
		_read_controls()
	if _is_emerging:
		_make_room(delta)
	# The anchor holds against the wind and the current.
	_motor.wind = Vector2.ZERO if is_moored else _wind_vector()
	_motor.current = sea_current.get_current(global_position, _dive.is_under()) if is_instance_valid(sea_current) and not is_moored else Vector2.ZERO
	rotation = _motor.next_heading(rotation, velocity, delta)
	velocity = _motor.next_velocity(velocity, rotation, delta)
	move_and_slide()
	if get_slide_collision_count() > 0:
		# A bump costs speed: go on with what the collision left of it, but never gain any.
		velocity = get_real_velocity().limit_length(velocity.length())


func _read_controls() -> void:
	# Diving lasts as long as the key is held. Asking every frame also notices when it was let go
	# during a pause.
	if _dive.is_under() and not Input.is_action_pressed(&"dive"):
		_dive.surface()
	_motor.throttle = sail_throttles[sail_level]
	if _dive.is_under():
		_motor.throttle = minf(_motor.throttle, dive_throttle)
	_left_battery.carrier_velocity = velocity
	_right_battery.carrier_velocity = velocity
	if _shell_tuck.is_tucked():
		_motor.steer = 0.0  # no flippers to steer with, and everybody on deck has ducked
		return
	# Steering is held down, so it is read every physics frame: -1 (left) to 1 (right).
	# A gamepad stick gives values in between.
	_motor.steer = Input.get_axis(&"steer_left", &"steer_right")
	if _dive.is_under():
		return  # wet gunpowder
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
	_air_meter.show_air(_dive.get_air(), _dive.is_under())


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


## Puts more cannons on each side. They move closer together, so that all of them fit on the deck.
func add_cannons(amount: int) -> void:
	for battery: CannonBattery in [_left_battery, _right_battery]:
		battery.cannon_count = clampi(battery.cannon_count + amount, 1, MOST_CANNONS)
		battery.cannon_spacing = minf(CANNON_ROW / maxi(battery.cannon_count - 1, 1), CANNON_ROW * 0.5)
	_visuals.cannon_count = _left_battery.cannon_count
	_visuals.cannon_spacing = _left_battery.cannon_spacing


## Multiplies what the cannons can do; 1 leaves it as it is. Faster cannonballs also fly farther.
func scale_cannons(damage: float, reload_time: float, ball_speed: float) -> void:
	for battery: CannonBattery in [_left_battery, _right_battery]:
		battery.damage = roundi(battery.damage * damage)
		battery.cooldown *= reload_time
		battery.projectile_speed *= ball_speed


## Learns a trick. From then on, the trick looks after itself.
func learn(trick: ShipTrick) -> void:
	trick.ship = self
	add_child(trick)


## Both broadsides, left and right.
func get_batteries() -> Array[CannonBattery]:
	return [_left_battery, _right_battery]


func get_hurtbox() -> Hurtbox:
	return _hurtbox


## Loads the cannons with a special shot, instead of what they had before.
func load_shot(shot: Shot) -> void:
	_left_battery.shot = shot
	_right_battery.shot = shot


## The special shot in the cannons, or null for ordinary cannonballs.
func get_shot() -> Shot:
	return _left_battery.shot


## Raises the maximum health, and gives the ship as much on top of what it has left.
func reinforce(amount: int) -> void:
	_health.max_health += amount
	_health.heal(amount)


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


## How fast the ship is turning, in radians per second. Above 0 is to the right.
func get_turn_rate() -> float:
	return _motor.turn_rate


## Somebody holds the ship: 0 = nobody, 1 = it can't move at all.
func set_grip(amount: float) -> void:
	_motor.grip = amount


## The shell-tuck, e.g. for a display of when it is ready.
func get_shell_tuck() -> ShellTuck:
	return _shell_tuck


## The dive, e.g. for a display of the air that is left.
func get_dive() -> Dive:
	return _dive


## The abilities of everyone aboard.
func get_crew() -> Array[CrewAbility]:
	return _crew


## Patches up the hull by `amount` health, up to the maximum.
func repair(amount: int) -> void:
	_health.heal(amount)


## Drops anchor: sails down, helm loose, and out of harm's way.
func moor() -> void:
	is_moored = true
	_stop_moves()
	while sail_level > 0:
		_change_sail_level(-1)
	_motor.throttle = 0.0
	_motor.steer = 0.0
	_hurtbox.set_active(false)
	_pickup_magnet.set_active(false)


## Weighs anchor: back to sea.
func cast_off() -> void:
	is_moored = false
	_hurtbox.set_active(true)
	_pickup_magnet.set_active(true)


## Puts the ship somewhere else at once, e.g. for a scene. It lies still there.
func put_at(at: Vector2, heading: float) -> void:
	global_position = at
	rotation = heading
	velocity = Vector2.ZERO
	reset_physics_interpolation()


## Shows Captain Snap at the helm, or an empty helm while the captain is ashore.
func set_captain_aboard(is_aboard: bool) -> void:
	_visuals.is_captain_aboard = is_aboard


## Captain Snap wears the Crab Admiral's crown from now on.
func crown_captain() -> void:
	_visuals.has_crown = true


## Where Captain Snap stands on deck, in the world.
func get_captain_spot() -> Vector2:
	return to_global(OldBarnacleVisuals.CAPTAIN_SPOT)


## Tells everybody aboard that a crab ship has gone down.
func notice_sinking(at: Vector2) -> void:
	enemy_sunk.emit(at)


## How loaded a broadside is (`side` -1 = left, 1 = right): 0 just fired, 1 ready.
func get_reload_progress(side: int) -> float:
	var battery: CannonBattery = _left_battery if side < 0 else _right_battery
	return battery.get_reload_progress()


func _welcome(member: CrewMember) -> void:
	_on_deck.append(member)
	_visuals.show_crew(_on_deck)
	_visuals.play_cheer()


# The voyage is over: whatever the crew or the turtle itself is doing ends now.
func _stop_moves() -> void:
	for ability: CrewAbility in _crew:
		ability.stop()
	_shell_tuck.stop()
	_dive.surface()
	_status_effects.stop()


func _wind_vector() -> Vector2:
	if _dive.is_under():
		return Vector2.ZERO  # it only blows above the water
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
	if is_tucked:
		_dive.surface()  # one thing at a time


# `is_under` was bound in _ready: true when going under, false when coming up.
func _on_dive_changed(is_under: bool) -> void:
	# Under water the ship is on no layer, so crab ships sail over it. It still finds land itself.
	# Coming up, it stays that way until there is room.
	collision_layer = 0
	collision_mask = OpenWater.LAND_LAYER
	_is_emerging = not is_under
	_hurtbox.set_active(not is_under)
	_pickup_magnet.set_active(not is_under)
	_visuals.is_under = is_under
	_bubbles.emitting = is_under
	_splash(100.0, 0.9)
	if is_under:
		_dive_sound.play_varied()
		_shell_tuck.stop()  # one thing at a time
		_status_effects.stop()  # water puts out the flames, and the chains float off


# Coming up right under another ship: two solid bodies in one spot would jump apart at once. So they
# push each other aside first, and this ship only becomes solid again when nobody is in the way.
func _make_room(delta: float) -> void:
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = _hull_shape.shape
	query.transform = _hull_shape.global_transform
	query.collision_mask = _surface_mask & ~OpenWater.LAND_LAYER  # everything solid except land
	var in_the_way: Array[Dictionary] = get_world_2d().direct_space_state.intersect_shape(query)
	if in_the_way.is_empty():
		_is_emerging = false
		collision_layer = _surface_layer
		collision_mask = _surface_mask
		return
	for found: Dictionary in in_the_way:
		var other: Node2D = found.collider as Node2D
		var push: Vector2 = global_position.direction_to(other.global_position) * emerge_push * delta
		velocity -= push
		var other_ship: CharacterBody2D = other as CharacterBody2D
		if other_ship != null:
			other_ship.velocity += push


func _on_died() -> void:
	is_sunk = true
	_stop_moves()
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
	_splash(130.0, 1.4)
	died.emit()


func _splash(ring_radius: float, duration: float) -> void:
	if splash_scene == null:
		return
	var splash: Splash = splash_scene.instantiate() as Splash
	splash.ring_radius = ring_radius
	splash.duration = duration
	_place_effect(splash)


# Effects go in the world container, so they stay where the ship was.
func _place_effect(effect: Node2D) -> void:
	var container: Node = projectile_parent if is_instance_valid(projectile_parent) else get_tree().root
	container.add_child(effect)
	effect.global_position = global_position
	effect.reset_physics_interpolation()
