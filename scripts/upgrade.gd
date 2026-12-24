class_name Upgrade
extends Resource
## One permanent upgrade the shop sells: what it is called, what each level costs and how
## much each level adds.
##
## This is a custom Resource: a bundle of data with its own Inspector. Every upgrade is a
## file in data/upgrades/, so prices and strengths can be changed there without any code.
## It holds only the description. How many levels the player owns is in GameState.

## The name used in the save file. Never change it once players have saves.
@export var id: StringName = &""
@export var title: String = ""
@export_multiline var description: String = ""
@export var icon: Texture2D
## The price of each level, in order. The number of prices is the number of levels.
@export var prices: Array[int] = []
## What each level adds, e.g. 20 health.
@export var bonus_per_level: float = 0.0
## How to write a bonus. %d is a whole number, %.1f has one decimal.
@export var bonus_format: String = "+%d"
## It is only for sale once the Crab Admiral has been beaten this often.
@export_range(0, 100, 1) var crowns_needed: int = 0


func get_max_level() -> int:
	return prices.size()


func is_maxed(level: int) -> bool:
	return level >= get_max_level()


## What it costs to go from `level` to the next one. 0 when there is no next one.
func get_price(level: int) -> int:
	return 0 if is_maxed(level) else prices[level]


## Everything the first `level` levels add together. Levels past the last add nothing.
func get_bonus(level: int) -> float:
	return bonus_per_level * clampi(level, 0, get_max_level())


## The bonus as text, e.g. "+40 health".
func describe_bonus(level: int) -> String:
	return bonus_format % get_bonus(level)
