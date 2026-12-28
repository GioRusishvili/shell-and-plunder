extends Node
## What the player owns from one run to the next, and from one launch to the next.
##
## This is an autoload (Project Settings → Globals): Godot creates it once at launch, before
## the first scene, and keeps it when scenes change or reload. Any script can use it by name:
## GameState.gold. It has no class_name, because the autoload already takes that name.
##
## Only things that outlive a run belong here. The current run's score lives in main.gd.

## How many crew members the ship has room for. Each place has its own key, listed in
## OldBarnacle.CREW_ACTIONS.
const CREW_PLACES: int = 2
## How many pieces the chart to the Crab Admiral has.
const CHART_PIECES: int = 3

## All the gold the player owns. Change it with add_gold() and buy_upgrade(), which save it.
var gold: int = 0

## Whether the game makes any sound. Change it with set_sound_on(), which saves it.
var is_sound_on: bool = true

## How many pieces of the chart the player has found. Change it with add_chart_piece(), which saves it.
var chart_pieces: int = 0

## How often the player has beaten the Crab Admiral, and taken the crown. Change it with win_crown(), which saves it.
var crowns: int = 0

## How often the player has given the kraken its pearl back. Change it with calm_kraken(), which saves it.
var krakens_calmed: int = 0

# How many levels of each upgrade the player owns, by Upgrade.id. Not listed means 0.
var _upgrade_levels: Dictionary[StringName, int] = {}
# Who has which place on the ship, by CrewMember.id. An empty id is an empty place.
var _crew_ids: Array[StringName] = []
# Everyone who was brought home, by CrewMember.id. The others are still stranded somewhere.
var _rescued_ids: Array[StringName] = []


func _ready() -> void:
	_crew_ids.resize(CREW_PLACES)
	_load()
	_apply_sound()


## Adds gold to the treasure and saves it right away. From then on nothing can take it away.
func add_gold(amount: int) -> void:
	if amount <= 0:
		return
	gold += amount
	_save()


## How many levels of an upgrade the player owns.
func get_upgrade_level(upgrade: Upgrade) -> int:
	return _upgrade_levels.get(upgrade.id, 0)


## How many levels the player owns of all these upgrades together.
func get_total_level(upgrades: Array[Upgrade]) -> int:
	var total: int = 0
	for upgrade: Upgrade in upgrades:
		total += get_upgrade_level(upgrade)
	return total


## What the player's levels of an upgrade add together, e.g. 40 health.
func get_upgrade_bonus(upgrade: Upgrade) -> float:
	return upgrade.get_bonus(get_upgrade_level(upgrade))


## Whether the shop sells this upgrade already.
func is_unlocked(upgrade: Upgrade) -> bool:
	return crowns >= upgrade.crowns_needed


func can_buy(upgrade: Upgrade) -> bool:
	var level: int = get_upgrade_level(upgrade)
	return is_unlocked(upgrade) and not upgrade.is_maxed(level) and gold >= upgrade.get_price(level)


## Buys the next level and saves. Returns false, and changes nothing, if the player can't.
func buy_upgrade(upgrade: Upgrade) -> bool:
	if not can_buy(upgrade):
		return false
	var level: int = get_upgrade_level(upgrade)
	gold -= upgrade.get_price(level)
	_upgrade_levels[upgrade.id] = level + 1
	_save()
	return true


## Whether this crew member has been brought home.
func is_rescued(id: StringName) -> bool:
	return _rescued_ids.has(id)


## How many have been brought home so far.
func get_rescued_count() -> int:
	return _rescued_ids.size()


## Someone was brought home and joins the crew for good. If there is an empty place on the ship,
## the new member takes it right away.
func rescue(id: StringName) -> void:
	if is_rescued(id):
		return
	_rescued_ids.append(id)
	var free_place: int = get_crew_place(&"")
	if free_place >= 0:
		_crew_ids[free_place] = id
	_save()


## The id of whoever has this place on the ship, or an empty one.
func get_crew_id(place: int) -> StringName:
	return _crew_ids[place]


## The place of a crew member on the ship, or -1 if it stays ashore.
func get_crew_place(id: StringName) -> int:
	return _crew_ids.find(id)


## Gives a place on the ship to a crew member, or empties it with an empty id, and saves.
func set_crew(place: int, id: StringName) -> void:
	_crew_ids[place] = id
	_save()


## Another piece of the chart was found. Saved right away, so that not even a shipwreck takes it back.
func add_chart_piece() -> void:
	if is_chart_complete():
		return
	chart_pieces += 1
	_save()


## Whether the chart shows the way to the Crab Admiral.
func is_chart_complete() -> bool:
	return chart_pieces >= CHART_PIECES


## The Crab Admiral is beaten. The chart has done its duty: the next admiral hides somewhere else, so all pieces have to be
## found again.
func win_crown() -> void:
	crowns += 1
	chart_pieces = 0
	_save()


## The kraken has its pearl back.
func calm_kraken() -> void:
	krakens_calmed += 1
	_save()


## Turns all sound on or off, and remembers it for the next launch.
func set_sound_on(on: bool) -> void:
	is_sound_on = on
	_apply_sound()
	_save()


# Every sound runs through the Master bus in the end, so muting that one is enough.
func _apply_sound() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Master"), not is_sound_on)


func _load() -> void:
	var file: ConfigFile = SaveData.read()
	# The save is a text file anyone can edit, so check what comes out of it.
	var saved_gold: Variant = file.get_value("treasure", "gold", 0)
	gold = maxi(saved_gold, 0) if saved_gold is int else 0
	var saved_sound: Variant = file.get_value("settings", "sound", true)
	is_sound_on = saved_sound if saved_sound is bool else true
	# Saves from before there was a chart don't have this value: then no piece is found yet.
	var saved_pieces: Variant = file.get_value("chart", "pieces", 0)
	chart_pieces = clampi(saved_pieces, 0, CHART_PIECES) if saved_pieces is int else 0
	var saved_crowns: Variant = file.get_value("chart", "crowns", 0)
	crowns = maxi(saved_crowns, 0) if saved_crowns is int else 0
	var saved_krakens: Variant = file.get_value("kraken", "calmed", 0)
	krakens_calmed = maxi(saved_krakens, 0) if saved_krakens is int else 0
	if file.has_section("upgrades"):
		for id: String in file.get_section_keys("upgrades"):
			var level: Variant = file.get_value("upgrades", id)
			if level is int:
				_upgrade_levels[StringName(id)] = maxi(level, 0)
	# Saves from before there was a crew have no such section: then nobody is rescued yet.
	var rescued: Variant = file.get_value("crew", "rescued", [])
	if rescued is Array:
		for id: Variant in rescued:
			if id is String and not is_rescued(StringName(id)):
				_rescued_ids.append(StringName(id))
	for place: int in CREW_PLACES:
		var id: Variant = file.get_value("crew", _crew_key(place), "")
		# Only who was rescued can sail along, and nobody can be in two places.
		if id is String and is_rescued(StringName(id)) and get_crew_place(StringName(id)) < 0:
			_crew_ids[place] = StringName(id)


func _save() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("treasure", "gold", gold)
	for id: StringName in _upgrade_levels:
		file.set_value("upgrades", id, _upgrade_levels[id])
	var rescued: Array = []  # without a type, the file simply says ["boomer", "gale"]
	for id: StringName in _rescued_ids:
		rescued.append(String(id))
	file.set_value("crew", "rescued", rescued)
	for place: int in CREW_PLACES:
		file.set_value("crew", _crew_key(place), String(_crew_ids[place]))
	file.set_value("chart", "pieces", chart_pieces)
	file.set_value("chart", "crowns", crowns)
	file.set_value("kraken", "calmed", krakens_calmed)
	file.set_value("settings", "sound", is_sound_on)
	SaveData.write(file)


# What a place is called in the save file: place_1, place_2.
func _crew_key(place: int) -> String:
	return "place_%d" % (place + 1)
