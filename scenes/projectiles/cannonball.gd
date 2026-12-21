class_name Cannonball
extends Area2D
## A cannonball skimming over the water. It flies in a straight line until it strikes
## a Hurtbox, or until its flight time is up and it drops into the sea.
##
## Either way it then becomes its own effect: the ball hides, a burst or a splash plays
## as its child, and the cannonball removes itself once that effect is gone.

## The splash shown when the ball drops into the sea.
@export var splash_scene: PackedScene
## The burst shown when the ball strikes something.
@export var hit_effect_scene: PackedScene

## Damage dealt on a hit.
var damage: int = 10
var velocity: Vector2 = Vector2.ZERO
var flight_time: float = 1.0

var _age: float = 0.0
var _stopped: bool = false

@onready var _visuals: CannonballVisuals = $Visuals


## Sets the ball up before it is added to the world.
func launch(launch_velocity: Vector2, seconds_in_flight: float, hit_damage: int) -> void:
	velocity = launch_velocity
	flight_time = seconds_in_flight
	damage = hit_damage


func _ready() -> void:
	# area_entered fires when another Area2D on a layer in our mask starts overlapping us.
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	if _stopped:
		return
	_age += delta
	position += velocity * delta
	if _age >= flight_time:
		_stop_with(_make_effect(splash_scene))


func _process(_delta: float) -> void:
	_visuals.flight_progress = clampf(_age / flight_time, 0.0, 1.0)


func _on_area_entered(area: Area2D) -> void:
	var hurtbox: Hurtbox = area as Hurtbox
	if _stopped or hurtbox == null:
		return
	var direction: Vector2 = velocity.normalized()
	hurtbox.take_hit(damage, direction)
	var burst: HitBurst = _make_effect(hit_effect_scene) as HitBurst
	if burst != null:
		burst.direction = direction
	_stop_with(burst)


func _make_effect(scene: PackedScene) -> Node2D:
	if scene == null:
		return null
	return scene.instantiate() as Node2D


# Stops the ball where it is and plays its last effect. The ball removes itself when
# that effect leaves the scene tree (effects remove themselves when they finish).
func _stop_with(effect: Node2D) -> void:
	_stopped = true
	set_deferred(&"monitoring", false)  # a stopped ball can't hit anything
	_visuals.hide()
	if effect == null:
		queue_free()
		return
	effect.tree_exiting.connect(queue_free)
	add_child(effect)
