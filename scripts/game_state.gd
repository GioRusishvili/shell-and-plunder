extends Node
## What the player owns from one run to the next, and from one launch to the next.
##
## This is an autoload (Project Settings → Globals): Godot creates it once at launch, before
## the first scene, and keeps it when scenes change or reload. Any script can use it by name:
## GameState.gold. It has no class_name, because the autoload already takes that name.
##
## Only things that outlive a run belong here. The current run's score lives in main.gd.

## All the gold the player owns. Change it with add_gold() and buy_upgrade(), which save it.
var gold: int = 0

# How many levels of each upgrade the player owns, by Upgrade.id. Not listed means 0.
var _upgrade_levels: Dictionary[StringName, int] = {}


func _ready() -> void:
	_load()


## Adds gold to the treasure and saves it right away, so it can't be lost however the run
## or the game ends.
func add_gold(amount: int) -> void:
	if amount <= 0:
		return
	gold += amount
	_save()


## How many levels of an upgrade the player owns.
func get_upgrade_level(upgrade: Upgrade) -> int:
	return _upgrade_levels.get(upgrade.id, 0)


## What the player's levels of an upgrade add together, e.g. 40 health.
func get_upgrade_bonus(upgrade: Upgrade) -> float:
	return upgrade.get_bonus(get_upgrade_level(upgrade))


func can_buy(upgrade: Upgrade) -> bool:
	var level: int = get_upgrade_level(upgrade)
	return not upgrade.is_maxed(level) and gold >= upgrade.get_price(level)


## Buys the next level and saves. Returns false, and changes nothing, if the player can't.
func buy_upgrade(upgrade: Upgrade) -> bool:
	if not can_buy(upgrade):
		return false
	var level: int = get_upgrade_level(upgrade)
	gold -= upgrade.get_price(level)
	_upgrade_levels[upgrade.id] = level + 1
	_save()
	return true


func _load() -> void:
	var file: ConfigFile = SaveData.read()
	# The save is a text file anyone can edit, so check what comes out of it.
	var saved_gold: Variant = file.get_value("treasure", "gold", 0)
	gold = maxi(saved_gold, 0) if saved_gold is int else 0
	if file.has_section("upgrades"):
		for id: String in file.get_section_keys("upgrades"):
			var level: Variant = file.get_value("upgrades", id)
			if level is int:
				_upgrade_levels[StringName(id)] = maxi(level, 0)


func _save() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("treasure", "gold", gold)
	for id: StringName in _upgrade_levels:
		file.set_value("upgrades", id, _upgrade_levels[id])
	SaveData.write(file)
