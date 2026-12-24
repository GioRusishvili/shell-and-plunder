class_name TrickFind
extends Find
## A find that teaches the ship a trick: something that follows new rules and not only new numbers.

## A scene with a ShipTrick at the top.
@export var trick_scene: PackedScene


func apply(ship: OldBarnacle) -> void:
	ship.learn(trick_scene.instantiate() as ShipTrick)
