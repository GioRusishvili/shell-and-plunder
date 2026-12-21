class_name Cannonball
extends Area2D
## A cannonball skimming over the water. It flies in a straight line for its flight
## time, then splashes into the sea. (Step 5 makes it hurt what it hits.)
##
## When it lands it becomes its own splash: the ball hides, a splash effect plays as
## a child, and the cannonball removes itself when the splash says it has finished.

## The splash shown when the ball drops into the sea.
@export var splash_scene: PackedScene

## Damage dealt on a hit.
var damage: int = 10
var velocity: Vector2 = Vector2.ZERO
var flight_time: float = 1.0

var _age: float = 0.0
var _landed: bool = false

@onready var _visuals: CannonballVisuals = $Visuals


## Sets the ball up before it is added to the world.
func launch(launch_velocity: Vector2, seconds_in_flight: float, hit_damage: int) -> void:
	velocity = launch_velocity
	flight_time = seconds_in_flight
	damage = hit_damage


func _physics_process(delta: float) -> void:
	if _landed:
		return
	_age += delta
	position += velocity * delta
	if _age >= flight_time:
		_land_in_water()


func _process(_delta: float) -> void:
	_visuals.flight_progress = clampf(_age / flight_time, 0.0, 1.0)


func _land_in_water() -> void:
	_landed = true
	set_deferred(&"monitoring", false)  # a landed ball can't hit anything
	_visuals.hide()
	if splash_scene == null:
		queue_free()
		return
	var splash: Splash = splash_scene.instantiate() as Splash
	splash.finished.connect(queue_free)
	add_child(splash)
