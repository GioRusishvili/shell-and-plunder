class_name RaidSite
extends Landmark
## An island where Captain Snap goes ashore on foot. This is the base class of the crab camps and the admiral's
## island: it takes care of the way there and back, and what waits ashore is up to the script that extends it.
##
## It moves through these phases:
## - IDLE: nobody is here.
## - LANDING: Snap walks over the gangplank to the beach.
## - ASHORE: the player walks around as Snap.
## - KNOCKED_OUT: Snap has lost all hearts and lies there for a moment.
## - LEAVING: Snap walks back to the ship, or is hauled back on a rope.
##
## What a raid means for the ship, the waves, the camera and the HUD is up to the main scene, which listens to
## `raid_began` and `raid_ended`.
##
## Its scene needs the nodes Shoreline/ShorelineShape, Gangplank, Paths, Buildings, Rope and PlankSound.

## Captain Snap has left the ship.
signal raid_began(snap: CaptainSnap)
## Captain Snap is back aboard, on foot or on a rope.
signal raid_ended(was_knocked_out: bool)

enum Phase { IDLE, LANDING, ASHORE, KNOCKED_OUT, LEAVING }

@export var snap_scene: PackedScene
## Snap lies there for this long before the crew pulls.
@export_range(0.0, 10.0, 0.1, "suffix:s") var knocked_out_time: float = 1.4
## The paths of the crabs keep this far away from everything that is built.
@export_range(1.0, 100.0, 1.0, "suffix:px") var path_room: float = 22.0

@export_group("Shore")
## How far up the beach the gangplank reaches.
@export_range(0.0, 500.0, 1.0, "suffix:px") var plank_on_beach: float = 52.0
## Snap goes back aboard this close to the end of the gangplank, when walking toward the ship.
@export_range(1.0, 500.0, 1.0, "suffix:px") var plank_reach: float = 34.0
## Whoever is on foot stops this far from the water.
@export_range(0.0, 200.0, 1.0, "suffix:px") var dry_feet: float = 14.0

## Tells whether crab ships are after Old Barnacle. Whoever makes this landmark hands it over.
var waves: WaveSpawner

var phase: Phase = Phase.IDLE

var _snap: CaptainSnap
var _shore: PackedVector2Array = PackedVector2Array()
var _landing: Vector2 = Vector2.ZERO  # where the gangplank meets the beach
var _has_left_plank: bool = false
var _out_for: float = 0.0  # how long Snap has been lying there

@onready var _shore_shape: CollisionPolygon2D = $Shoreline/ShorelineShape
@onready var _gangplank: Gangplank = $Gangplank
@onready var _paths: NavigationRegion2D = $Paths
@onready var _buildings: Node2D = $Buildings
@onready var _rope: Rope = $Rope
@onready var _plank_sound: EffectSound = $PlankSound


func _ready() -> void:
	_gangplank.hide()
	_rope.hide()


# A fence along the water keeps everybody on foot on the island. The shape's Build Mode is Segments: only
# the line itself is solid, not what it surrounds.
func settle(shore: PackedVector2Array) -> void:
	_shore = shore
	var fence: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in shore:
		fence.append(point - point.normalized() * dry_feet)
	_shore_shape.polygon = fence
	_furnish()
	_find_paths(fence)


func _physics_process(delta: float) -> void:
	if phase == Phase.IDLE:
		return
	# The ship can still glide on a little after dropping anchor.
	_gangplank.lay(_landing, to_local(player.get_captain_spot()))
	_rope.span(to_local(player.get_captain_spot()), to_local(_snap.global_position))
	if phase == Phase.KNOCKED_OUT:
		_out_for += delta
		if _out_for >= knocked_out_time:
			_rope.show()
			_go_aboard()
	elif phase == Phase.ASHORE:
		var from_plank: float = to_local(_snap.global_position).distance_to(_landing)
		if from_plank > plank_reach * 2.0:
			_has_left_plank = true
		elif _has_left_plank and _can_go_aboard() and from_plank < plank_reach and _is_snap_heading_aboard():
			_go_aboard()


# Leaving the ship alone in the middle of a fight would be the end of it.
func can_visit() -> bool:
	return phase == Phase.IDLE and not is_used and waves.is_calm()


func visit() -> void:
	phase = Phase.LANDING
	_has_left_plank = false
	_landing = _find_landing()
	_gangplank.lay(_landing, to_local(player.get_captain_spot()))
	_gangplank.show()
	_plank_sound.play_varied()
	_snap = snap_scene.instantiate() as CaptainSnap
	_snap.crossed.connect(_on_snap_crossed)
	_snap.knocked_out.connect(_on_snap_knocked_out)
	_snap.position = to_local(player.get_captain_spot())
	add_child(_snap)
	_snap.reset_physics_interpolation()
	_snap.cross(player.get_captain_spot(), to_global(_landing), true)
	raid_began.emit(_snap)


# --- What each kind of island does in its own way ---

# Puts everything on the island, once its shore is known. What goes into Buildings can't be walked through.
func _furnish() -> void:
	pass


# More outlines that can't be walked through.
func _get_obstructions() -> Array[PackedVector2Array]:
	return []


# Snap has stepped off the gangplank.
func _on_ashore() -> void:
	pass


# Whether the gangplank is there to go back over.
func _can_go_aboard() -> bool:
	return true


# Snap goes back or has been knocked out, so there is nobody to fight any more.
func _on_fight_over() -> void:
	pass


# Snap has lost all hearts. Returns what the player reads about it.
func _on_lost() -> String:
	return "Your crew hauls you back"


# --- What they all do ---

# Works out where somebody on foot can walk: everywhere inside the fence, except where something is built. The
# result is a mesh of flat pieces, on which a NavigationAgent2D finds its way. Crates aren't in it.
func _find_paths(fence: PackedVector2Array) -> void:
	var ground: NavigationPolygon = NavigationPolygon.new()
	ground.agent_radius = path_room
	ground.parsed_geometry_type = NavigationPolygon.PARSED_GEOMETRY_STATIC_COLLIDERS
	var buildings: NavigationMeshSourceGeometryData2D = NavigationMeshSourceGeometryData2D.new()
	NavigationServer2D.parse_source_geometry_data(ground, buildings, _buildings)
	buildings.add_traversable_outline(fence)
	for outline: PackedVector2Array in _get_obstructions():
		buildings.add_obstruction_outline(outline)
	NavigationServer2D.bake_from_source_geometry_data(ground, buildings)
	_paths.navigation_polygon = _weld(ground)


# Baking leaves some corners less than a pixel apart, and Godot can't tell such pieces from ones that overlap.
# So every corner moves to a whole pixel, corners on the same pixel become one, and pieces that are
# narrower than a pixel disappear: their neighbours touch each other anyway.
func _weld(ground: NavigationPolygon) -> NavigationPolygon:
	var corners: PackedVector2Array = PackedVector2Array()
	var new_index: Dictionary[Vector2i, int] = {}
	var welded: NavigationPolygon = NavigationPolygon.new()
	var old_corners: PackedVector2Array = ground.vertices
	for i: int in ground.get_polygon_count():
		var piece: PackedInt32Array = PackedInt32Array()
		for old_index: int in ground.get_polygon(i):
			var pixel: Vector2i = Vector2i(old_corners[old_index].round())
			if not new_index.has(pixel):
				new_index[pixel] = corners.size()
				corners.append(Vector2(pixel))
			if not piece.has(new_index[pixel]):
				piece.append(new_index[pixel])
		if piece.size() >= 3 and _get_width(piece, corners) >= 1.0:
			welded.add_polygon(piece)
	welded.vertices = corners
	return welded


# How wide a piece is across its longest side. The area comes from the "shoelace formula", and twice the area of a
# triangle divided by a side is its height above that side.
func _get_width(piece: PackedInt32Array, corners: PackedVector2Array) -> float:
	var twice_the_area: float = 0.0
	var longest: float = 0.0
	for i: int in piece.size():
		var from: Vector2 = corners[piece[i]]
		var to: Vector2 = corners[piece[(i + 1) % piece.size()]]
		twice_the_area += from.cross(to)
		longest = maxf(longest, from.distance_to(to))
	return absf(twice_the_area) / longest


# Whoever only strolls along the beach walks past the gangplank. The dot product of two arrows of length 1
# is 1 if they point the same way, 0 at a right angle, and 0.5 at 60 degrees.
func _is_snap_heading_aboard() -> bool:
	var to_ship: Vector2 = to_global(_landing).direction_to(player.get_captain_spot())
	return _snap.walk_direction.dot(to_ship) > 0.5


func _go_aboard() -> void:
	phase = Phase.LEAVING
	_on_fight_over()
	_plank_sound.play_varied()
	_snap.cross(_snap.global_position, player.get_captain_spot(), false)


func _on_snap_crossed() -> void:
	if phase == Phase.LANDING:
		phase = Phase.ASHORE
		_on_ashore()
		return
	phase = Phase.IDLE
	_gangplank.hide()
	_rope.hide()
	raid_ended.emit(_snap.is_out())
	_snap.queue_free()
	_snap = null


func _on_snap_knocked_out() -> void:
	phase = Phase.KNOCKED_OUT
	_out_for = 0.0
	_on_fight_over()
	announced.emit("Knocked out!", _on_lost())


# The spot on the beach nearest to the ship. An island's shore goes round its middle, so toward the middle
# is always up the beach.
func _find_landing() -> Vector2:
	var ship_spot: Vector2 = to_local(player.global_position)
	var nearest: Vector2 = _shore[0]
	for i: int in _shore.size():
		var spot: Vector2 = Geometry2D.get_closest_point_to_segment(ship_spot, _shore[i - 1], _shore[i])
		if spot.distance_to(ship_spot) < nearest.distance_to(ship_spot):
			nearest = spot
	return nearest - nearest.normalized() * plank_on_beach
