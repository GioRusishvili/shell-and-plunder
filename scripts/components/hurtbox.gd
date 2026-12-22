class_name Hurtbox
extends Area2D
## The part of something that cannonballs can hit.
##
## A hurtbox only gets *detected*: cannonballs look for hurtboxes, never the other way
## round. Put it on its owner's collision layer (player or enemy), give it a
## CollisionShape2D child, and connect `hit` in the owner, which decides what a hit
## does (usually: take damage from its Health and play some feedback).

## Emitted when something strikes this hurtbox. `direction` is the way the strike was
## travelling (length 1).
signal hit(damage: int, direction: Vector2)
## Emitted instead of `hit` when a strike glances off, because the hurtbox is armored.
signal blocked(direction: Vector2)

## While this is on, nothing gets through. The owner switches it.
var is_armored: bool = false


func _ready() -> void:
	# A hurtbox never looks for anything itself; others look for it.
	monitoring = false
	collision_mask = 0


## Called by whatever struck this hurtbox (a cannonball, later maybe a ram or a claw). Returns
## whether the strike got through.
func take_hit(damage: int, direction: Vector2) -> bool:
	if is_armored:
		blocked.emit(direction)
		return false
	hit.emit(damage, direction)
	return true


## Turns the hurtbox on or off, e.g. off while its owner is sunk. Deferred, because
## physics settings can't change while the physics engine is busy (inside a hit).
func set_active(active: bool) -> void:
	set_deferred(&"monitorable", active)
