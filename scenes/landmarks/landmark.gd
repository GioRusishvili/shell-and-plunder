class_name Landmark
extends Node2D
## What stands in the middle of an island and makes it worth a visit: a treasure chest, a
## shipwright, a crab fort, a castaway, a crab camp, the admiral's hideout.
##
## This is the base class. The island and the map ask every landmark the same questions, and
## each kind answers in its own way by overriding the functions below.

## News for the player, e.g. what a visit brought.
signal announced(title: String, detail: String)

## There was something useful here: the player may choose a find.
signal find_found

## How the map shows it.
enum Symbol { NONE, TREASURE, REPAIR, FORT, HOME, CASTAWAY, CAMP, ADMIRAL }

## Room it needs in the middle of the island, free of palms.
@export_range(0.0, 1000.0, 5.0, "suffix:px") var clearing: float = 80.0
## What the sign says when Old Barnacle could dock here.
@export var dock_hint: String = "Slow down to dock"
## What the sign says while Old Barnacle is docking.
@export var docking_hint: String = "Docking..."

## Old Barnacle. Whoever makes the landmark hands these over before adding it.
var player: OldBarnacle
## Where gold goes.
var pickup_parent: Node
## Where cannonballs and smoke go.
var projectile_parent: Node
## True once it has given what it had. Every landmark gives only once per run.
var is_used: bool = false


## Called by the island once its shoreline (points around the landmark) is known.
func settle(_shore: PackedVector2Array) -> void:
	pass


## Whether docking here is worth it right now.
func can_visit() -> bool:
	return not is_used


## Old Barnacle has docked.
func visit() -> void:
	is_used = true


## What the sign says while Old Barnacle is here but can't dock. Empty for no sign.
func get_hint() -> String:
	return ""


## Everybody who is walking around on the island because of this landmark.
func get_walkers() -> Array[Node2D]:
	return []


func get_symbol() -> Symbol:
	return Symbol.NONE
