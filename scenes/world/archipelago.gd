class_name Archipelago
extends Node2D
## Fills the sea with islands. Every run gets a new map, unless you set `map_seed`.
##
## Each new island tries a number of random spots and takes the one with the most open water
## around it. That spreads the islands out, but never as neatly as a grid.

## News from an island, e.g. what a visit brought.
signal announced(title: String, detail: String)
## A crab fort has fallen.
signal fort_destroyed
## Old Barnacle has docked in the home harbour.
signal came_home
## A castaway has climbed aboard.
signal castaway_came_aboard(member: CrewMember)
## Something useful was found: the player may choose a find.
signal find_found
## Captain Snap has gone ashore to raid a camp.
signal raid_began(snap: CaptainSnap)
## Captain Snap is back aboard.
signal raid_ended(was_knocked_out: bool)
## Captain Snap has found a piece of the sea chart.
signal chart_piece_found

enum Kind { CHEST, SHIPWRIGHT, FORT, HARBOUR, CASTAWAY, CAMP, ADMIRAL }

@export var island_scene: PackedScene
## Picks the map: the same number always gives the same islands. 0 means a new map each run.
@export var map_seed: int = 0

@export_group("Exploring")
## The ship that discovers and visits the islands. Pick it in the Inspector.
@export var explorer: OldBarnacle
## An island is discovered when its shore is closer than this: about when it comes into view.
@export_range(0.0, 5000.0, 10.0, "suffix:px") var sight_distance: float = 600.0

@export_group("Islands")
## How many islands there are to find. The home harbour comes on top.
@export_range(0, 100, 1) var island_count: int = 12
@export_range(80.0, 1000.0, 5.0, "suffix:px") var min_island_radius: float = 190.0
@export_range(80.0, 1000.0, 5.0, "suffix:px") var max_island_radius: float = 420.0

@export_group("Landmarks")
@export var chest_scene: PackedScene
@export var shipwright_scene: PackedScene
@export var fort_scene: PackedScene
## How many islands have a shipwright, and how many a crab fort. All others have a chest.
@export_range(0, 100, 1) var shipwright_count: int = 2
@export_range(0, 100, 1) var fort_count: int = 2
## Forts keep at least this far from the start.
@export_range(0.0, 20000.0, 50.0, "suffix:px") var fort_distance: float = 2200.0
## Forts stand on islands of this size: small enough for their cannons to cover all shores.
@export_range(80.0, 1000.0, 5.0, "suffix:px") var fort_island_radius: float = 210.0
@export var castaway_scene: PackedScene
## A castaway is stranded at least this far from the start.
@export_range(0.0, 20000.0, 50.0, "suffix:px") var castaway_distance: float = 1800.0
## A castaway's island has this size: small enough to see the camp from any shore.
@export_range(80.0, 1000.0, 5.0, "suffix:px") var castaway_island_radius: float = 220.0
@export var camp_scene: PackedScene
@export_range(0, 100, 1) var camp_count: int = 2
## Camps are at least this far from the start.
@export_range(0.0, 20000.0, 50.0, "suffix:px") var camp_distance: float = 1300.0
## Camps need room to walk around.
@export_range(80.0, 1000.0, 5.0, "suffix:px") var camp_island_radius: float = 360.0
## The first camp of a map has this many crab sailors, and the last one the most. So there is always a small
## camp for a careful raid and a big one for a bold one.
@export_range(0, 20, 1) var fewest_camp_sailors: int = 3
@export_range(0, 20, 1) var most_camp_sailors: int = 4
## This many more in every camp. The main scene sets it before generate(), for somebody whom the crabs have learned to fear.
var extra_camp_sailors: int = 0
## A camp's chest holds this much gold for each of its sailors.
@export_range(0, 1000, 1) var camp_treasure_per_sailor: int = 16
@export var admirals_island_scene: PackedScene
## The Crab Admiral lives at least this far from the start.
@export_range(0.0, 20000.0, 50.0, "suffix:px") var admiral_distance: float = 2600.0
@export_range(80.0, 1000.0, 5.0, "suffix:px") var admirals_island_radius: float = 380.0
## Where crab ships are. Nobody goes ashore while they are after the ship. Pick it in the Inspector.
@export var waves: WaveSpawner

@export_group("Treasure")
## Gold on an island right beside the start. Islands farther out hold more.
@export_range(0, 1000, 1) var nearest_treasure: int = 12
## Gold on an island at the edge of the map.
@export_range(0, 1000, 1) var farthest_treasure: int = 30
## Where the gold goes. Pick it in the Inspector.
@export var pickup_parent: Node
## Where cannonballs and smoke go. Pick it in the Inspector.
@export var projectile_parent: Node

@export_group("Whirlpool")
## The middle of the whirlpool is at least this far from the start...
@export_range(0.0, 20000.0, 50.0, "suffix:px") var nearest_whirlpool: float = 2400.0
## ...and at least this far from the edge of the map.
@export_range(0.0, 20000.0, 50.0, "suffix:px") var whirlpool_edge_clearance: float = 1000.0

@export_group("Home harbour")
@export var harbour_scene: PackedScene
## Beside the start, the point (0, 0), with the pier pointing at the ship.
@export var harbour_position: Vector2 = Vector2(-318.0, 0.0)
@export_range(80.0, 1000.0, 5.0, "suffix:px") var harbour_radius: float = 170.0
## Coming home should be easy, so a ship can dock farther out than at other islands.
@export_range(0.0, 1000.0, 5.0, "suffix:px") var harbour_dock_distance: float = 150.0

@export_group("Open water")
## Open water between any two shores. An island that can't keep this distance is left out.
@export_range(0.0, 3000.0, 10.0, "suffix:px") var min_channel: float = 500.0
## Open water around the start, the point (0, 0). Only the harbour is closer.
@export_range(0.0, 3000.0, 10.0, "suffix:px") var start_clearance: float = 800.0
## Open water between the islands and the edge of the map.
@export_range(0.0, 3000.0, 10.0, "suffix:px") var edge_clearance: float = 400.0
## Random spots tried for each island. More tries spread the islands more evenly.
@export_range(1, 100, 1) var tries_per_island: int = 20

var _islands: Array[Island] = []
var _castaway: CrewMember
var _is_chart_complete: bool = false
var _camps_made: int = 0
var _whirlpool_spot: Vector2 = Vector2.ZERO
var _whirlpool_radius: float = 0.0  # 0 while there is none


## Makes the islands of a round map with its middle at (0, 0). `castaway` is stranded on one of
## them; null means nobody is. With a complete sea chart, the Crab Admiral's island is on the map. Until then,
## the biggest crab camp hides a piece of the chart. With a `whirlpool_radius` above 0, the islands leave a round patch of
## this size free: see get_whirlpool_spot().
func generate(map_radius: float, castaway: CrewMember = null, is_chart_complete: bool = false, whirlpool_radius: float = 0.0) -> void:
	_castaway = castaway
	_is_chart_complete = is_chart_complete
	_camps_made = 0
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = map_seed if map_seed != 0 else randi()
	_add_harbour()
	_whirlpool_radius = whirlpool_radius
	if whirlpool_radius > 0.0:
		var farthest: float = maxf(map_radius - whirlpool_edge_clearance, nearest_whirlpool)
		_whirlpool_spot = Vector2.from_angle(random.randf() * TAU) * random.randf_range(nearest_whirlpool, farthest)
	var kinds: Array[Kind] = _list_kinds()
	for i: int in kinds.size():
		var kind: Kind = kinds[i]
		var island: Island = island_scene.instantiate() as Island
		island.radius = _pick_radius(random, kind)
		island.shape_seed = random.randi()
		island.position = _first_spot(random, island) if i == 0 else _find_spot(random, island, _get_nearest(kind), map_radius)
		if _open_water_around(island.position, island.get_reach()) < min_channel:
			island.free()  # never entered the scene tree, so no need to wait with queue_free()
			continue
		_add_island(island, _make_landmark(kind, island.position.length() / map_radius))


## All islands of this map.
func get_islands() -> Array[Island]:
	return _islands


## The patch of open water that was left free for a whirlpool.
func get_whirlpool_spot() -> Vector2:
	return _whirlpool_spot


## The island with the castaway, or null when nobody is stranded.
func get_castaway_island() -> Island:
	for island: Island in _islands:
		if island.landmark is Castaway:
			return island
	return null


## The Crab Admiral's island, or null if it isn't on this map.
func get_admirals_island() -> Island:
	for island: Island in _islands:
		if island.landmark is AdmiralsIsland:
			return island
	return null


## A spot to drop anchor, `from_shore` pixels away from an island. It lies on the side of the start if there is room for
## a ship that needs `clearance`, or else as close to that side as possible.
func find_anchorage(island: Island, from_shore: float, clearance: float) -> Vector2:
	const STEP: float = PI / 12.0
	var to_start: float = island.position.angle_to_point(Vector2.ZERO)
	var distance: float = island.get_reach() + from_shore
	for i: int in 24:
		# 0, 1, -1, 2, -2, ... steps away from the best side
		var turn: float = STEP * ceili(i / 2.0) * (1.0 if i % 2 == 1 else -1.0)
		var spot: Vector2 = island.position + Vector2.from_angle(to_start + turn) * distance
		var is_free: bool = _whirlpool_radius == 0.0 or spot.distance_to(_whirlpool_spot) > _whirlpool_radius + min_channel
		for other: Island in _islands:
			is_free = is_free and spot.distance_to(other.position) > other.get_reach() + clearance
		if is_free:
			return spot
	return island.position + Vector2.from_angle(to_start) * distance


## The island Old Barnacle is close enough to dock at, or null.
func get_nearby_island() -> Island:
	for island: Island in _islands:
		if island.get_dock_zone().has_ship():
			return island
	return null


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(explorer):
		return
	for island: Island in _islands:
		var to_shore: float = explorer.global_position.distance_to(island.position) - island.get_reach()
		if to_shore < sight_distance:
			island.is_discovered = true


func _add_island(island: Island, landmark: Landmark) -> void:
	island.landmark = landmark
	add_child(island)
	_islands.append(island)


# Home looks the same on every map, so nothing about it is random.
func _add_harbour() -> void:
	var island: Island = island_scene.instantiate() as Island
	island.radius = harbour_radius
	island.roughness = 0.1
	island.shape_seed = 1
	island.dock_distance = harbour_dock_distance
	island.position = harbour_position
	_add_island(island, _make_landmark(Kind.HARBOUR, 0.0))


# What stands on the islands, in the order they are placed. The first one, close to the start,
# always has a chest. Then come the special ones, while there is still plenty of room to choose
# from, and all the others have chests.
func _list_kinds() -> Array[Kind]:
	var kinds: Array[Kind] = [Kind.CHEST]
	if _is_chart_complete:
		kinds.append(Kind.ADMIRAL)
	if _castaway != null:
		kinds.append(Kind.CASTAWAY)
	for i: int in fort_count:
		kinds.append(Kind.FORT)
	for i: int in camp_count:
		kinds.append(Kind.CAMP)
	for i: int in shipwright_count:
		kinds.append(Kind.SHIPWRIGHT)
	while kinds.size() < island_count:
		kinds.append(Kind.CHEST)
	kinds.resize(island_count)  # in case there are fewer islands than special ones
	return kinds


func _pick_radius(random: RandomNumberGenerator, kind: Kind) -> float:
	match kind:
		Kind.FORT:
			return fort_island_radius
		Kind.CASTAWAY:
			return castaway_island_radius
		Kind.CAMP:
			return camp_island_radius
		Kind.ADMIRAL:
			return admirals_island_radius
		_:
			return random.randf_range(min_island_radius, max_island_radius)


# How close to the start an island of this kind may be.
func _get_nearest(kind: Kind) -> float:
	match kind:
		Kind.FORT:
			return fort_distance
		Kind.CASTAWAY:
			return castaway_distance
		Kind.CAMP:
			return camp_distance
		Kind.ADMIRAL:
			return admiral_distance
		_:
			return start_clearance


# Makes a landmark and hands it everything it needs before it enters the scene. `farness` is 0
# at the start and 1 at the edge of the map.
func _make_landmark(kind: Kind, farness: float) -> Landmark:
	var landmark: Landmark
	match kind:
		Kind.SHIPWRIGHT:
			landmark = shipwright_scene.instantiate() as Landmark
		Kind.FORT:
			var fort: CrabFort = fort_scene.instantiate() as CrabFort
			fort.destroyed.connect(fort_destroyed.emit)
			landmark = fort
		Kind.HARBOUR:
			var harbour: Harbour = harbour_scene.instantiate() as Harbour
			harbour.came_home.connect(came_home.emit)
			landmark = harbour
		Kind.CASTAWAY:
			var camp: Castaway = castaway_scene.instantiate() as Castaway
			camp.member = _castaway
			camp.came_aboard.connect(castaway_came_aboard.emit)
			landmark = camp
		Kind.CAMP:
			var crab_camp: CrabCamp = camp_scene.instantiate() as CrabCamp
			var share: float = float(_camps_made) / maxi(camp_count - 1, 1)  # 0 for the first camp, 1 for the last
			_camps_made += 1
			crab_camp.has_chart_piece = _camps_made == camp_count and not _is_chart_complete
			crab_camp.has_find = _camps_made == camp_count
			crab_camp.chart_piece_found.connect(chart_piece_found.emit)
			crab_camp.sailor_count = roundi(lerpf(fewest_camp_sailors, most_camp_sailors, share)) + extra_camp_sailors
			crab_camp.gold = crab_camp.sailor_count * camp_treasure_per_sailor
			crab_camp.waves = waves
			crab_camp.raid_began.connect(raid_began.emit)
			crab_camp.raid_ended.connect(raid_ended.emit)
			landmark = crab_camp
		Kind.ADMIRAL:
			var hideout: AdmiralsIsland = admirals_island_scene.instantiate() as AdmiralsIsland
			hideout.waves = waves
			hideout.raid_began.connect(raid_began.emit)
			hideout.raid_ended.connect(raid_ended.emit)
			landmark = hideout
		_:
			var chest: TreasureChest = chest_scene.instantiate() as TreasureChest
			chest.gold = roundi(lerpf(nearest_treasure, farthest_treasure, farness))
			landmark = chest
	landmark.player = explorer
	landmark.pickup_parent = pickup_parent
	landmark.projectile_parent = projectile_parent
	landmark.announced.connect(announced.emit)
	landmark.find_found.connect(find_found.emit)
	return landmark


# The first island lies just outside the clear water, more or less straight ahead of the ship,
# which starts facing up. So there is always something to find. The harbour is on the left, so
# it doesn't go as far to that side.
func _first_spot(random: RandomNumberGenerator, island: Island) -> Vector2:
	var direction: Vector2 = Vector2.UP.rotated(random.randf_range(-0.3, 0.6))
	return direction * (start_clearance + island.get_reach())


# The best of a few random spots: the one with the most open water around it. The shore stays
# at least `nearest` away from the start.
func _find_spot(random: RandomNumberGenerator, island: Island, nearest: float, map_radius: float) -> Vector2:
	var reach: float = island.get_reach()
	var nearest_to_start: float = nearest + reach
	var best_spot: Vector2 = Vector2.ZERO
	var most_water: float = -INF
	for i: int in tries_per_island:
		# There is more sea far out than near the middle. The square root makes up for that;
		# without it, the islands would crowd together around the start.
		var distance: float = sqrt(random.randf()) * (map_radius - edge_clearance - reach)
		var spot: Vector2 = Vector2.from_angle(random.randf() * TAU) * maxf(distance, nearest_to_start)
		var water: float = _open_water_around(spot, reach)
		if water > most_water:
			most_water = water
			best_spot = spot
	return best_spot


# The distance from the shore of an island at `spot` to the nearest other shore. The whirlpool counts as another island.
func _open_water_around(spot: Vector2, reach: float) -> float:
	var nearest: float = INF
	for other: Island in _islands:
		nearest = minf(nearest, spot.distance_to(other.position) - reach - other.get_reach())
	if _whirlpool_radius > 0.0:
		nearest = minf(nearest, spot.distance_to(_whirlpool_spot) - reach - _whirlpool_radius)
	return nearest
