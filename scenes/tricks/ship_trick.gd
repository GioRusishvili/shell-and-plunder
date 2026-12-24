class_name ShipTrick
extends Node
## Something Old Barnacle has learned on this voyage. This is the base class.
##
## A trick is a node that is added to the ship. It listens to what the ship reports and does its part, and the ship
## doesn't know what any of them does. Tricks don't know about each other either. They work together because they all use
## the same cannons, moves and shots.

## The ship that has learned it. Set before the trick is added.
var ship: OldBarnacle


## Damage as a share of one of the ship's cannonballs, so that whatever makes the cannons stronger helps tricks as well.
func get_damage(share: float) -> int:
	return roundi(ship.get_batteries()[0].damage * share)


## Sinking and dropping anchor also end a dive or bring the ship out of its shell. That is no time for tricks.
func is_ship_busy() -> bool:
	return ship.is_sunk or ship.is_moored


## Puts something into the world, where it stays while the ship sails on.
func place(thing: Node2D, at: Vector2) -> void:
	ship.projectile_parent.add_child(thing)
	thing.global_position = at
	thing.reset_physics_interpolation()
