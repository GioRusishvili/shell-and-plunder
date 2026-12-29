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
## Whoever starts from the beginning finds the old game here.
const OTHER_PATH: String = "user://save_other.cfg"

## All the gold the player owns. Change it with add_gold() and buy_upgrade(), which save it.
var gold: int = 0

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
	_load()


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


## Whether there is a second game that has been set aside.
func has_other_game() -> bool:
	return FileAccess.file_exists(OTHER_PATH)


## Whether start_over() would set this game aside. If not, the other one has come further, and stays there instead.
func would_be_kept() -> bool:
	return not has_other_game() or _get_progress(_to_file()) >= _get_progress(SaveData.read(OTHER_PATH))


## Begins a new game. The game that has come further is kept, and switch_game() brings it back. Returns false, and changes
## nothing, if it can't be put in a safe place.
func start_over() -> bool:
	if would_be_kept() and SaveData.write(_to_file(), OTHER_PATH) != OK:
		return false
	_take_from(ConfigFile.new())
	_save()
	return true


## Changes places with the other game. Nothing is lost.
func switch_game() -> bool:
	var other: ConfigFile = SaveData.read(OTHER_PATH)
	if not has_other_game() or SaveData.write(_to_file(), OTHER_PATH) != OK:
		return false
	_take_from(other)
	_save()
	return true


## In a few words, what is in this game or in the other one: "637 gold, 1 crown".
func describe(is_other: bool) -> String:
	var file: ConfigFile = SaveData.read(OTHER_PATH) if is_other else _to_file()
	var words: PackedStringArray = ["%d gold" % _read_count(file, "treasure", "gold")]
	var levels: int = _count_levels(file)
	if levels > 0:
		words.append("%d upgrade%s" % [levels, "" if levels == 1 else "s"])
	var crowns_won: int = _read_count(file, "chart", "crowns")
	if crowns_won > 0:
		words.append("%d crown%s" % [crowns_won, "" if crowns_won == 1 else "s"])
	return ", ".join(words)


# How far a game has come. Only good for comparing two of them.
func _get_progress(file: ConfigFile) -> int:
	const BIG_STEP: int = 20
	var rescued: Variant = file.get_value("crew", "rescued", [])
	var friends: int = (rescued as Array).size() if rescued is Array else 0
	return _count_levels(file) + friends + BIG_STEP * (_read_count(file, "chart", "crowns") + _read_count(file, "kraken", "calmed"))


func _count_levels(file: ConfigFile) -> int:
	var levels: int = 0
	if file.has_section("upgrades"):
		for id: String in file.get_section_keys("upgrades"):
			levels += _read_count(file, "upgrades", id)
	return levels


# The save is a text file anyone can edit, so check what comes out of it.
func _read_count(file: ConfigFile, section: String, key: String) -> int:
	var value: Variant = file.get_value(section, key, 0)
	return maxi(value, 0) if value is int else 0


func _load() -> void:
	_take_from(SaveData.read())


# Everything that isn't in the file is as in a new game.
func _take_from(file: ConfigFile) -> void:
	gold = _read_count(file, "treasure", "gold")
	# Older saves don't have all of these values: then nothing is found or won yet.
	chart_pieces = mini(_read_count(file, "chart", "pieces"), CHART_PIECES)
	crowns = _read_count(file, "chart", "crowns")
	krakens_calmed = _read_count(file, "kraken", "calmed")
	_upgrade_levels.clear()
	if file.has_section("upgrades"):
		for id: String in file.get_section_keys("upgrades"):
			_upgrade_levels[StringName(id)] = _read_count(file, "upgrades", id)
	_rescued_ids.clear()
	_crew_ids.clear()
	_crew_ids.resize(CREW_PLACES)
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
	SaveData.write(_to_file())


func _to_file() -> ConfigFile:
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
	return file


# What a place is called in the save file: place_1, place_2.
func _crew_key(place: int) -> String:
	return "place_%d" % (place + 1)
