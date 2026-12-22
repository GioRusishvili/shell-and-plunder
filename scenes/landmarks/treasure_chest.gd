class_name TreasureChest
extends Landmark
## A chest full of gold. A visit empties it: the coins fly over to the ship.

## How much gold is in it.
@export_range(1, 10000, 1) var gold: int = 20

@onready var _visuals: TreasureChestVisuals = $Visuals
@onready var _loot_drop: LootDrop = $LootDrop
@onready var _open_sound: EffectSound = $OpenSound


func visit() -> void:
	is_used = true
	_visuals.is_open = true
	_open_sound.play_varied()
	_loot_drop.gold = gold
	_loot_drop.pickup_parent = pickup_parent
	_loot_drop.throw(global_position, player.global_position)
	announced.emit("Treasure!", "%d gold" % gold)


func get_symbol() -> Symbol:
	return Symbol.NONE if is_used else Symbol.TREASURE
