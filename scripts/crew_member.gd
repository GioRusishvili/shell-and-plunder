class_name CrewMember
extends Resource
## One member of the crew: who it is and what it can do. Nearly all of them are turtles.
##
## Like an Upgrade, this only holds the description, one file per turtle in data/crew/. What the
## ability really does is in its own scene, so a new crew member needs no change anywhere else.

enum Kind { TURTLE, KRAKEN }

## The name used in the save file. Never change it once players have saves.
@export var id: StringName = &""
@export var name: String = ""
## What it does on board, e.g. "Gunner".
@export var job: String = ""
@export var portrait: Texture2D
## What it looks like on deck.
@export var kind: Kind = Kind.TURTLE
## Whether it can be found stranded on an island. The others join in their own way.
@export var is_castaway: bool = true
## The color of its hat, to tell the crew apart from above, on deck.
@export var hat_color: Color = Color.WHITE
## What it says when a wave is beaten.
@export var cheer: String = ""

## Written on its card in the cove as long as it isn't in the crew.
@export var before_joining: String = ""

@export_group("Ability")
@export var ability_name: String = ""
@export_multiline var description: String = ""
## What it shouts when the ability is used.
@export var shout: String = ""
## A scene with a CrewAbility at the top.
@export var ability_scene: PackedScene


## Seconds until the ability can be used again. The number is in the ability's scene, so make one
## to look at it. Writing it down here as well would mean two numbers that can disagree.
func get_cooldown() -> float:
	var ability: CrewAbility = ability_scene.instantiate() as CrewAbility
	var seconds: float = ability.cooldown
	ability.free()
	return seconds
