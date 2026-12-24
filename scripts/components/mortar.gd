class_name Mortar
extends Node2D
## A short, fat cannon that lobs its shots over everything. It aims at where a ship is going to be, and red marks on the
## water show where the shots will land. The first one comes down right on that spot, the others around it.
##
## The owner calls bombard() and hands over `projectile_parent`.

@export var shot_scene: PackedScene
## The smoke-and-flash effect at the muzzle.
@export var muzzle_effect_scene: PackedScene
## How far it can shoot.
@export_range(0.0, 5000.0, 10.0, "suffix:px") var reach: float = 900.0
## Time to reload after a volley.
@export_range(0.1, 60.0, 0.1, "suffix:s") var cooldown: float = 7.0
## Pause between one shot of a volley and the next.
@export_range(0.0, 2.0, 0.01, "suffix:s") var shot_stagger: float = 0.18

@export_group("Shots")
## How long a shot is in the air. This is the time there is to get away.
@export_range(0.1, 10.0, 0.05, "suffix:s") var fall_time: float = 2.4
## A shot hurts everything this close to where it lands.
@export_range(1.0, 500.0, 1.0, "suffix:px") var strike_radius: float = 58.0
@export_range(0, 1000, 1) var damage: int = 18
## The shots after the first land between these two distances from it.
@export_range(0.0, 1000.0, 5.0, "suffix:px") var min_scatter: float = 130.0
@export_range(0.0, 1000.0, 5.0, "suffix:px") var max_scatter: float = 200.0
## Which physics layers a shot can hurt.
@export_flags_2d_physics var strike_mask: int = 1  # player

## Where the shots and the smoke are added. The owner hands this over.
var projectile_parent: Node

var _reload_time_left: float = 0.0
var _landing_spots: Array[Vector2] = []  # of the shots still to fire in this volley
var _next_shot_in: float = 0.0


func is_ready() -> bool:
	return _reload_time_left <= 0.0


## Makes it wait at least this long before the next volley.
func hold_fire(seconds: float) -> void:
	_reload_time_left = maxf(_reload_time_left, seconds)


## Fires a volley at a ship, if it is loaded and the ship is within reach.
func bombard(ship: OldBarnacle, shots: int) -> void:
	if not is_ready() or global_position.distance_to(ship.global_position) > reach:
		return
	bombard_spot(ship.global_position + Foresight.get_way(ship.velocity, ship.get_turn_rate(), fall_time), shots)


## Fires a volley at a spot in the world, loaded or not.
func bombard_spot(middle: Vector2, shots: int) -> void:
	_reload_time_left = cooldown
	_next_shot_in = 0.0
	_landing_spots = [middle]
	var first_angle: float = randf() * TAU
	for i: int in shots - 1:
		_landing_spots.append(middle + Vector2.from_angle(first_angle + TAU * i / (shots - 1)) * randf_range(min_scatter, max_scatter))


## Fires nothing more of this volley. What is in the air still comes down.
func stop() -> void:
	_landing_spots.clear()


func _physics_process(delta: float) -> void:
	_reload_time_left = maxf(_reload_time_left - delta, 0.0)
	_next_shot_in -= delta
	if not _landing_spots.is_empty() and _next_shot_in <= 0.0:
		_next_shot_in = shot_stagger
		_shoot(_landing_spots.pop_front())


func _shoot(landing: Vector2) -> void:
	var shot: MortarShot = shot_scene.instantiate() as MortarShot
	shot.launch(global_position - landing, fall_time, strike_radius, damage, strike_mask)
	_place(shot, landing, 0.0)
	if muzzle_effect_scene != null:
		_place(muzzle_effect_scene.instantiate() as Node2D, global_position, global_position.angle_to_point(landing))


func _place(node: Node2D, at: Vector2, angle: float) -> void:
	projectile_parent.add_child(node)
	node.global_position = at
	node.global_rotation = angle
	node.reset_physics_interpolation()
