class_name TreasureChest
extends Landmark
## A chest full of gold. A visit empties it: the coins fly over to the ship.

## How much gold is in it.
@export_range(1, 10000, 1) var gold: int = 20
## Whether it is in chains. This only shows it: whoever chained the chest decides when it opens.
@export var is_locked: bool = false:
	set(value):
		is_locked = value
		if is_node_ready():
			_visuals.is_locked = value

@onready var _visuals: TreasureChestVisuals = $Visuals
@onready var _loot_drop: LootDrop = $LootDrop
@onready var _open_sound: EffectSound = $OpenSound


func _ready() -> void:
	_visuals.is_locked = is_locked


func visit() -> void:
	open(player.global_position)


## Opens the chest and throws the coins around a spot: on the water, or on land for somebody on foot.
func open(around: Vector2, is_on_land: bool = false) -> void:
	is_used = true
	_visuals.is_open = true
	_open_sound.play_varied()
	_loot_drop.gold = gold
	_loot_drop.pickup_parent = pickup_parent
	_loot_drop.is_on_land = is_on_land
	_loot_drop.throw(global_position, around)
	announced.emit("Treasure!", "%d gold" % gold)


func get_symbol() -> Symbol:
	return Symbol.NONE if is_used else Symbol.TREASURE
