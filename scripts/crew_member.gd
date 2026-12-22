class_name CrewMember
extends Resource
## One turtle of the crew: who it is and what it can do.
##
## Like an Upgrade, this only holds the description, one file per turtle in data/crew/. What the
## ability really does is in its own scene, so a new crew member needs no change anywhere else.

## The name used in the save file. Never change it once players have saves.
@export var id: StringName = &""
@export var name: String = ""
## What it does on board, e.g. "Gunner".
@export var job: String = ""
@export var portrait: Texture2D

@export_group("Ability")
@export var ability_name: String = ""
@export_multiline var description: String = ""
## What it shouts when the ability is used.
@export var shout: String = ""
## A scene with a CrewAbility at the top.
@export var ability_scene: PackedScene
