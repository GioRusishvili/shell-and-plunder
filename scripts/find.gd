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


## Puts it to use. Called once every time it is taken.
func apply(_ship: OldBarnacle) -> void:
	pass
