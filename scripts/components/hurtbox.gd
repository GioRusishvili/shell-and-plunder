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


func _ready() -> void:
	# A hurtbox never looks for anything itself; others look for it.
	monitoring = false
	collision_mask = 0


## Called by whatever struck this hurtbox (a cannonball, later maybe a ram or a claw).
func take_hit(damage: int, direction: Vector2) -> void:
	hit.emit(damage, direction)


## Turns the hurtbox on or off, e.g. off while its owner is sunk. Deferred, because
## physics settings can't change while the physics engine is busy (inside a hit).
func set_active(active: bool) -> void:
	set_deferred(&"monitorable", active)
