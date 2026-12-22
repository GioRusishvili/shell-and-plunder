extends Node
## What the player owns from one run to the next, and from one launch to the next.
##
## This is an autoload (Project Settings → Globals): Godot creates it once at launch, before
## the first scene, and keeps it when scenes change or reload. Any script can use it by name:
## GameState.gold. It has no class_name, because the autoload already takes that name.
##
## Only things that outlive a run belong here. The current run's score lives in main.gd.

## The player's treasure has changed.
signal gold_changed(total: int)

## All the gold the player owns. Change it with add_gold(), so it is saved as well.
var gold: int = 0


func _ready() -> void:
	_load()


## Adds gold to the treasure and saves it right away, so it can't be lost however the run
## or the game ends.
func add_gold(amount: int) -> void:
	if amount <= 0:
		return
	gold += amount
	_save()
	gold_changed.emit(gold)


func _load() -> void:
	var file: ConfigFile = SaveData.read()
	# The save is a text file anyone can edit, so check what comes out of it.
	var saved_gold: Variant = file.get_value("treasure", "gold", 0)
	gold = maxi(saved_gold, 0) if saved_gold is int else 0


func _save() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("treasure", "gold", gold)
	SaveData.write(file)
