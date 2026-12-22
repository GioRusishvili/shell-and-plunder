class_name DockZone
extends Area2D
## The water along a shore where a ship can dock. A ship that stays inside and moves slowly
## enough for `dock_time` seconds has docked. What that means is up to whoever listens. To dock again,
## it has to sail out first.
##
## Its mask decides which ships it notices.

## A ship has finished docking.
signal docked

## How long docking takes.
@export_range(0.0, 60.0, 0.1, "suffix:s") var dock_time: float = 3.0
## Faster than this, a ship is only passing by.
@export_range(0.0, 1000.0, 1.0, "suffix:px/s") var max_speed: float = 60.0

## Whether a ship can dock here now. Set by the owner.
var is_open: bool = true
## How far docking has come, from 0 to 1.
var progress: float = 0.0

var _ship: CharacterBody2D
var _has_docked: bool = false  # since the ship sailed in


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


## Whether a ship that is inside could dock now.
func can_dock() -> bool:
	return is_open and not _has_docked


## True while a ship is inside, whether it can dock or not.
func has_ship() -> bool:
	return is_instance_valid(_ship)


func _physics_process(delta: float) -> void:
	if not can_dock() or not has_ship():
		progress = 0.0
		return
	# The real velocity is how far the ship actually got. A ship pressed against the beach
	# under full sail wants to go fast, but it lies still.
	var is_slow: bool = _ship.get_real_velocity().length() <= max_speed
	# Drifting off too fast loses progress bit by bit, not all at once.
	progress = clampf(progress + (delta if is_slow else -delta) / dock_time, 0.0, 1.0)
	if progress >= 1.0:
		progress = 0.0
		_has_docked = true
		docked.emit()


func _on_body_entered(body: Node2D) -> void:
	_ship = body as CharacterBody2D


func _on_body_exited(body: Node2D) -> void:
	if body == _ship:
		_ship = null
		_has_docked = false
