class_name DockZone
extends Area2D
## The water along a shore where a ship can dock. A ship that stays inside and moves slowly
## enough for `dock_time` seconds has docked. What that means is up to whoever listens.
##
## Its mask decides which ships it notices.

## A ship has finished docking. The zone is closed from then on.
signal docked(ship: CharacterBody2D)

## How long docking takes.
@export_range(0.0, 60.0, 0.1, "suffix:s") var dock_time: float = 3.0
## Faster than this, a ship is only passing by.
@export_range(0.0, 1000.0, 1.0, "suffix:px/s") var max_speed: float = 60.0

## How far docking has come, from 0 to 1.
var progress: float = 0.0

var _ship: CharacterBody2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


## True while a ship is inside and could dock.
func has_ship() -> bool:
	return is_instance_valid(_ship)


## Ends docking here for good.
func close() -> void:
	_ship = null
	progress = 0.0
	set_physics_process(false)
	set_deferred(&"monitoring", false)


func _physics_process(delta: float) -> void:
	if not has_ship():
		return
	# The real velocity is how far the ship actually got. A ship pressed against the beach
	# under full sail wants to go fast, but it lies still.
	var is_slow: bool = _ship.get_real_velocity().length() <= max_speed
	# Drifting off too fast loses progress bit by bit, not all at once.
	progress = clampf(progress + (delta if is_slow else -delta) / dock_time, 0.0, 1.0)
	if progress >= 1.0:
		var ship: CharacterBody2D = _ship
		close()
		docked.emit(ship)


func _on_body_entered(body: Node2D) -> void:
	_ship = body as CharacterBody2D


func _on_body_exited(body: Node2D) -> void:
	if body == _ship:
		_ship = null
		progress = 0.0
