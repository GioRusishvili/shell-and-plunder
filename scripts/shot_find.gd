class_name ShotFind
extends Find
## A find that loads the cannons with a special shot.

## What the first one loads, what the second one loads, and so on.
@export var shots: Array[Shot] = []


# The find can't remember how often it was taken, but the ship knows what it has loaded. find() gives -1 for anything
# that isn't in the list, so a ship without this shot gets the first one.
func apply(ship: OldBarnacle) -> void:
	var next: int = mini(shots.find(ship.get_shot()) + 1, shots.size() - 1)
	ship.load_shot(shots[next])


# The rival has the same shot that is waiting for the player.
func arm(batteries: Array[CannonBattery], owned: int) -> void:
	for battery: CannonBattery in batteries:
		battery.shot = shots[mini(owned, shots.size() - 1)]
