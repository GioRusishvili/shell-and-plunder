class_name Find
extends Resource
## Something found at sea that makes Old Barnacle better until the voyage ends.
##
## Like an Upgrade, every find is a file, in data/finds/. This is the base class: it only knows what a find looks like
## on its card. What it does is up to the script that extends it.

## Never two finds with the same id.
@export var id: StringName = &""
@export var title: String = ""
@export_multiline var description: String = ""
@export var icon: Texture2D
## How often it can be taken on one voyage.
@export_range(1, 10, 1) var most: int = 2
## Finds of the same group rule each other out: with one aboard, the others don't turn up any more. Empty for a find that
## goes with everything.
@export var group: StringName = &""
## Small print at the bottom of the card.
@export var note: String = ""
## A rival who has it makes bigger waves when landing: 0.5 is half as big again.
@export_range(0.0, 5.0, 0.05) var rival_pounce_growth: float = 0.0


## Puts it to use. Called once every time it is taken.
func apply(_ship: OldBarnacle) -> void:
	pass


## Puts it to use in the cannons of a rival. `owned` is how many of them Old Barnacle has already.
func arm(_cannons: Array[CannonBattery], _owned: int) -> void:
	pass
