@tool
class_name Island
extends StaticBody2D
## A sandy island. Ships bump into it and slide along its shore, and cannonballs stop at it.
##
## The island works out its own shoreline from a seed: the same seed always gives the same
## island. One outline serves for both the collision shape and the drawing, so what you see is
## exactly what you bump into. (@tool makes it appear in the editor too.)
##
## A ship that docks here takes the treasure, once.

## The treasure was taken: this much gold is on its way to the ship.
signal plundered(gold: int)

## Average distance from the middle to the shore.
@export_range(80.0, 1000.0, 5.0, "suffix:px") var radius: float = 280.0:
	set(value):
		radius = value
		_rebuild()
## How far the shore strays from a perfect circle: 0.25 means up to 25% in or out.
@export_range(0.0, 0.5, 0.01) var roughness: float = 0.25:
	set(value):
		roughness = value
		_rebuild()
## Picks which island you get. Every number gives a different one.
@export var shape_seed: int = 1:
	set(value):
		shape_seed = value
		_rebuild()

## Gold in the chest. 0 means there is no chest.
@export_range(0, 10000, 1) var treasure: int = 0:
	set(value):
		treasure = value
		if is_node_ready():
			_visuals.has_chest = treasure > 0
## How far from the shore a ship can dock, measured to its hull.
@export_range(0.0, 1000.0, 5.0, "suffix:px") var dock_distance: float = 70.0

## Where the gold goes. Whoever makes the island hands this over.
var pickup_parent: Node
## True once the treasure has been taken.
var is_plundered: bool = false
## True once Old Barnacle has been close enough to see it. Set by the Archipelago.
var is_discovered: bool = false

const SHORE_POINTS: int = 72
## How many bumps each wave makes on its way round the island.
const WAVES: Array[int] = [2, 3, 4, 5, 7]

@onready var _shore_shape: CollisionPolygon2D = $ShoreShape
@onready var _visuals: IslandVisuals = $Visuals
@onready var _dock_zone: DockZone = $DockZone
@onready var _dock_shape: CollisionPolygon2D = $DockZone/DockShape
@onready var _loot_drop: LootDrop = $LootDrop


func _ready() -> void:
	_rebuild()
	if Engine.is_editor_hint():
		return
	_dock_zone.docked.connect(_on_docked)
	if treasure == 0:
		_dock_zone.close()  # nothing to dock for


## The farthest the shore can be from the middle.
func get_reach() -> float:
	return radius * (1.0 + roughness)


## The water where a ship can dock.
func get_dock_zone() -> DockZone:
	return _dock_zone


## True while there is a treasure to fetch.
func has_treasure() -> bool:
	return treasure > 0 and not is_plundered


## The shoreline: points around the island's own middle.
func get_shore() -> PackedVector2Array:
	return _shore_shape.polygon


# The setters above also run while the scene is still loading, before the children exist.
func _rebuild() -> void:
	if not is_node_ready():
		return
	var shore: PackedVector2Array = _make_shore()
	_shore_shape.polygon = shore
	_visuals.show_island(shore, shape_seed)
	_visuals.has_chest = treasure > 0
	var dock_outline: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in shore:
		dock_outline.append(point + point.normalized() * dock_distance)
	_dock_shape.polygon = dock_outline


func _on_docked(ship: CharacterBody2D) -> void:
	is_plundered = true
	_visuals.is_chest_open = true
	_loot_drop.gold = treasure
	_loot_drop.pickup_parent = pickup_parent
	_loot_drop.throw(global_position, ship.global_position)
	plundered.emit(treasure)


# Walks once round a circle and pushes each point in or out by a few waves added together.
# Every wave fits a whole number of times into the circle, so the end meets the start.
func _make_shore() -> PackedVector2Array:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = shape_seed
	var heights: Array[float] = []
	var offsets: Array[float] = []
	var total_height: float = 0.0
	for bumps: int in WAVES:
		var height: float = random.randf_range(0.4, 1.0) / bumps  # many bumps: small ones
		heights.append(height)
		offsets.append(random.randf() * TAU)
		total_height += height
	var shore: PackedVector2Array = PackedVector2Array()
	for i: int in SHORE_POINTS:
		var angle: float = TAU * i / SHORE_POINTS
		var bump: float = 0.0
		for wave: int in WAVES.size():
			bump += heights[wave] * sin(WAVES[wave] * angle + offsets[wave])
		shore.append(Vector2.from_angle(angle) * radius * (1.0 + roughness * bump / total_height))
	return shore
