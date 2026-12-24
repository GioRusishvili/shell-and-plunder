class_name CannonBattery
extends Node2D
## One broadside: a row of cannons that fire together, then reload.
##
## Place it on a ship and rotate it so its +X axis points out of that side of the
## ship: that is the firing direction. The cannons sit in a row along its Y axis.
## The owner calls fire() and sets `carrier_velocity` every physics frame; the HUD
## can read get_reload_progress().

## Emitted when a volley starts. `direction` is the firing direction (length 1).
signal fired(direction: Vector2)
## Emitted when the battery has reloaded and can fire again.
signal reloaded

@export_group("Cannons")
## How many cannons fire in one volley.
@export_range(1, 12, 1) var cannon_count: int = 3
## Distance between neighbouring cannons along the row.
@export_range(0.0, 200.0, 1.0, "suffix:px") var cannon_spacing: float = 26.0
## How far out from the battery the cannonballs appear (just past the muzzles).
@export_range(0.0, 200.0, 1.0, "suffix:px") var muzzle_distance: float = 44.0
## Pause between one cannon and the next, for a rolling "boom-boom-boom".
@export_range(0.0, 0.5, 0.01, "suffix:s") var shot_stagger: float = 0.07
## Time to reload after a volley.
@export_range(0.1, 20.0, 0.1, "suffix:s") var cooldown: float = 2.2

@export_group("Cannonballs")
## The scene fired from each cannon.
@export var projectile_scene: PackedScene
## The smoke-and-flash effect shown at each muzzle.
@export var muzzle_effect_scene: PackedScene
@export_range(0.0, 2000.0, 1.0, "suffix:px/s") var projectile_speed: float = 500.0
## How long a cannonball flies before it drops into the sea. Range = speed × flight time.
@export_range(0.05, 5.0, 0.05, "suffix:s") var flight_time: float = 0.75
## Damage each cannonball deals on a hit.
@export_range(0, 1000, 1) var damage: int = 10
## Random aim error for each cannon, to either side.
@export_range(0.0, 30.0, 0.5, "radians_as_degrees") var spread: float = deg_to_rad(4.0)
## Share of the ship's own velocity the cannonballs keep when fired.
@export_range(0.0, 1.0, 0.05) var inherit_velocity: float = 0.6
## Which physics layer the cannonballs are on (what they *are*).
@export_flags_2d_physics var projectile_layer: int = 4  # player_projectile
## Which physics layers the cannonballs detect (what they can *hit*).
@export_flags_2d_physics var projectile_mask: int = 2  # enemy
## What stops the cannonballs without being hurt: islands. Empty for guns that fire over land.
@export_flags_2d_physics var projectile_blocked_by: int = 16  # world

## What the cannons are loaded with. Null for ordinary cannonballs.
var shot: Shot
## The next volley hits harder by this share, and only that one.
var next_volley_bonus: float = 0.0
## Where fired cannonballs and muzzle smoke are added. The ship hands this over.
var projectile_parent: Node
## The velocity of the ship carrying this battery. Set by the ship every physics frame.
var carrier_velocity: Vector2 = Vector2.ZERO

var _reload_time_left: float = 0.0
var _queued_cannons: Array[int] = []  # cannons still to fire in the current volley
var _next_shot_in: float = 0.0
var _volley_damage: int = 0


## Starts a volley if the battery is loaded. Returns true if it fired.
func fire() -> bool:
	if not is_ready():
		return false
	_reload_time_left = cooldown
	_volley_damage = roundi(damage * (1.0 + next_volley_bonus))
	next_volley_bonus = 0.0
	var volley: Array[int] = []
	for i: int in cannon_count:
		volley.append(i)
	volley.shuffle()  # cannons go off in a random order, like a real crew
	if _queued_cannons.is_empty():
		_next_shot_in = 0.0
	# After load_now() the last volley may still be going off; this one then follows it.
	_queued_cannons.append_array(volley)
	_fire_queued_shots()
	fired.emit(global_transform.x.normalized())
	return true


## Finishes the reload at once.
func load_now() -> void:
	if is_ready():
		return
	_reload_time_left = 0.0
	reloaded.emit()


## True when the battery is loaded and can fire.
func is_ready() -> bool:
	return _reload_time_left <= 0.0


## How far the reload has got: 0 just after firing, 1 when ready to fire.
func get_reload_progress() -> float:
	if cooldown <= 0.0:
		return 1.0
	return 1.0 - _reload_time_left / cooldown


func _physics_process(delta: float) -> void:
	if _reload_time_left > 0.0:
		_reload_time_left -= delta
		if _reload_time_left <= 0.0:
			_reload_time_left = 0.0
			reloaded.emit()
	if not _queued_cannons.is_empty():
		_next_shot_in -= delta
		_fire_queued_shots()


func _fire_queued_shots() -> void:
	while not _queued_cannons.is_empty() and _next_shot_in <= 0.0:
		_shoot_cannon(_queued_cannons.pop_front())
		_next_shot_in += shot_stagger


func _shoot_cannon(index: int) -> void:
	var container: Node = _container()
	# The cannon's spot in the row, in the battery's own space, then in the world.
	var row_offset: float = (index - (cannon_count - 1) * 0.5) * cannon_spacing
	var muzzle: Vector2 = global_transform * Vector2(muzzle_distance, row_offset)
	var direction: Vector2 = Vector2.ZERO
	var error: float = spread + (shot.extra_spread if shot != null else 0.0)
	var speed_error: float = shot.speed_error if shot != null else 0.0
	for i: int in (shot.balls_per_cannon if shot != null else 1):
		direction = global_transform.x.normalized().rotated(randf_range(-error, error))
		if projectile_scene == null:
			continue
		var ball: Cannonball = projectile_scene.instantiate() as Cannonball
		ball.launch(direction * projectile_speed * randf_range(1.0 - speed_error, 1.0 + speed_error) + carrier_velocity * inherit_velocity, flight_time * (shot.flight_share if shot != null else 1.0), _volley_damage)
		ball.shot = shot
		ball.fired_by = self
		ball.collision_layer = projectile_layer
		ball.collision_mask = projectile_mask
		ball.blocked_by = projectile_blocked_by
		_place(ball, container, muzzle, 0.0)
	if muzzle_effect_scene != null:
		_place(muzzle_effect_scene.instantiate() as Node2D, container, muzzle, direction.angle())


# Adds a freshly made node to the world at a spot. Physics interpolation is reset so
# it appears right there instead of gliding in from wherever it was "before".
func _place(node: Node2D, container: Node, at: Vector2, angle: float) -> void:
	container.add_child(node)
	node.global_position = at
	node.global_rotation = angle
	node.reset_physics_interpolation()


func _container() -> Node:
	if is_instance_valid(projectile_parent):
		return projectile_parent
	# Not handed one (e.g. the ship scene run on its own with F6): use the root of the
	# scene tree, so cannonballs still fly free instead of moving with the ship.
	push_warning("CannonBattery: no projectile_parent was handed over; using the tree root.")
	projectile_parent = get_tree().root
	return projectile_parent
