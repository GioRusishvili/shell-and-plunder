class_name CrabCamp
extends Landmark
## A camp of the crab navy with a treasure in it. A visit doesn't bring the treasure: it sends Captain
## Snap ashore to get it, on foot.
##
## It moves through these phases:
## - IDLE: nobody is here.
## - LANDING: Snap walks over the gangplank to the beach.
## - ASHORE: the player walks around as Snap.
## - KNOCKED_OUT: Snap has lost all hearts and lies there for a moment.
## - LEAVING: Snap walks back to the ship, or is hauled back on a rope.
##
## Crab sailors and coconut throwers guard the chest, which stays in chains until all of them are beaten.
## Crates and barrels stand around, for Snap to smash. Whoever is knocked out doesn't get a second try: the
## camp's treasure is lost.
##
## Palisades and huts make every camp different. Its island decides which plan it is built after.
##
## The camp only runs the raid itself. What it means for the ship, the waves, the camera and the HUD is up
## to the main scene, which listens to `raid_began` and `raid_ended`.

## Captain Snap has left the ship.
signal raid_began(snap: CaptainSnap)
## Captain Snap is back aboard, on foot or on a rope.
signal raid_ended(was_knocked_out: bool)
## There was a piece of the sea chart in the chest.
signal chart_piece_found

enum Phase { IDLE, LANDING, ASHORE, KNOCKED_OUT, LEAVING }
## FORT: a ring of palisades with two or three gates. HALF_WALL: one long palisade, open on the other side.
## SCREENS: a few short pieces to hide behind.
enum Plan { FORT, HALF_WALL, SCREENS }

@export var snap_scene: PackedScene
## How much gold is in the chest.
@export_range(1, 10000, 1) var gold: int = 40

@export_group("Shore")
## How far up the beach the gangplank reaches.
@export_range(0.0, 500.0, 1.0, "suffix:px") var plank_on_beach: float = 52.0
## Snap goes back aboard this close to the end of the gangplank, when walking toward the ship.
@export_range(1.0, 500.0, 1.0, "suffix:px") var plank_reach: float = 34.0
## Whoever is on foot stops this far from the water.
@export_range(0.0, 200.0, 1.0, "suffix:px") var dry_feet: float = 14.0

@export_group("Guards")
@export var sailor_scene: PackedScene
@export_range(0, 50, 1) var sailor_count: int = 3
@export var thrower_scene: PackedScene
@export_range(0, 50, 1) var thrower_count: int = 1
## Their posts are at most this far from the chest.
@export_range(0.0, 1000.0, 1.0, "suffix:px") var farthest_post: float = 300.0
## Snap lies there for this long before the crew pulls.
@export_range(0.0, 10.0, 0.1, "suffix:s") var knocked_out_time: float = 1.4

@export_group("Buildings")
@export var palisade_scene: PackedScene
## The palisades follow the shore: this share of the way from the chest to the water...
@export_range(0.1, 0.9, 0.01) var palisade_share: float = 0.48
## ...but never closer to the chest than this.
@export_range(0.0, 500.0, 1.0, "suffix:px") var palisade_nearest: float = 134.0
@export_range(0.0, 500.0, 1.0, "suffix:px") var gate_width: float = 90.0
## Everything else stands at least this far from a palisade, so that a crab fits in between.
@export_range(0.0, 500.0, 1.0, "suffix:px") var palisade_room: float = 62.0
@export var hut_scene: PackedScene
@export_range(0, 20, 1) var hut_count: int = 2
## How much more room a hut needs on all sides than a crate does.
@export_range(0.0, 200.0, 1.0, "suffix:px") var hut_extra_room: float = 20.0
## The paths of the crabs keep this far away from everything that is built.
@export_range(1.0, 100.0, 1.0, "suffix:px") var path_room: float = 22.0

@export_group("Supplies")
@export var crate_scene: PackedScene
@export_range(0, 50, 1) var crate_count: int = 5
@export var barrel_scene: PackedScene
@export_range(0, 50, 1) var barrel_count: int = 2
## They stand at least this far from the chest, from each other and from the water. The last one leaves
## room for the gangplank.
@export_range(0.0, 500.0, 1.0, "suffix:px") var chest_room: float = 95.0
@export_range(0.0, 500.0, 1.0, "suffix:px") var supply_spacing: float = 80.0
@export_range(0.0, 500.0, 1.0, "suffix:px") var beach_room: float = 100.0

## Tells whether crab ships are after Old Barnacle. Whoever makes the camp hands this over.
var waves: WaveSpawner
## Whether a piece of the sea chart lies in the chest, besides the gold.
var has_chart_piece: bool = false

var phase: Phase = Phase.IDLE
var plan: Plan = Plan.FORT

var _snap: CaptainSnap
var _shore: PackedVector2Array = PackedVector2Array()
var _landing: Vector2 = Vector2.ZERO  # where the gangplank meets the beach
var _has_left_plank: bool = false
var _taken: Array[Vector3] = []  # what stands here already: x, y, and how much room it needs
var _out_for: float = 0.0  # how long Snap has been lying there

@onready var _chest: TreasureChest = $TreasureChest
@onready var _chest_zone: Area2D = $TreasureChest/ChestZone
@onready var _chest_box: RectangleShape2D = ($TreasureChest/Box/BoxShape as CollisionShape2D).shape as RectangleShape2D
@onready var _shore_shape: CollisionPolygon2D = $Shoreline/ShorelineShape
@onready var _gangplank: Gangplank = $Gangplank
@onready var _paths: NavigationRegion2D = $Paths
@onready var _buildings: Node2D = $Buildings
@onready var _supplies: Node2D = $Supplies
@onready var _crabs: Node2D = $Crabs
@onready var _rope: Rope = $Rope
@onready var _plank_sound: EffectSound = $PlankSound
@onready var _unlock_sound: EffectSound = $UnlockSound


func _ready() -> void:
	# The chest is a landmark of its own. Here nobody visits it from the sea: Snap has to walk up to it.
	_chest.player = player
	_chest.pickup_parent = pickup_parent
	_chest.gold = gold
	_chest.announced.connect(announced.emit)
	_chest_zone.body_entered.connect(_on_chest_reached)
	for spot: Vector2 in CrabCampVisuals.TAKEN:
		_take(spot, CrabCampVisuals.TAKEN_ROOM)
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
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = hash(shore)  # the same island always gets the same camp
	plan = (random.randi() % Plan.size()) as Plan
	_build_palisades(random)
	_post_crabs(random)  # before the huts: a camp can do without a hut, but not without crabs
	_build_huts(random)
	_chest.is_locked = not _get_standing_crabs().is_empty()
	_update_dock_hint()
	_put_down_supplies(random)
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
		elif _has_left_plank and from_plank < plank_reach and _is_snap_heading_aboard():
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


func get_hint() -> String:
	match phase:
		Phase.IDLE:
			return "" if is_used or waves.is_calm() else "Too dangerous: crab ships are near"
		Phase.ASHORE:
			if is_used:
				return "Cross the gangplank to go aboard"
			var crabs_left: int = _get_standing_crabs().size()
			return "Get to the treasure chest" if crabs_left == 0 else "Beat the crabs to open the chest: %d left" % crabs_left
	return ""


func get_walkers() -> Array[Node2D]:
	var walkers: Array[Node2D] = []
	if _snap == null:
		return walkers
	walkers.append(_snap)
	for crab: CrabOnFoot in _get_standing_crabs():
		walkers.append(crab)
	return walkers


func get_symbol() -> Symbol:
	return Symbol.NONE if is_used else Symbol.CAMP


func _build_palisades(random: RandomNumberGenerator) -> void:
	var turn: float = random.randf() * TAU
	match plan:
		Plan.FORT:
			var gates: int = random.randi_range(2, 3)
			for i: int in gates:
				var from: float = turn + TAU * i / gates
				var gate: Vector2 = _get_palisade_spot(from)
				var half_gate: float = gate_width * 0.5 / gate.length()  # as an angle, seen from the chest
				_take(gate, gate_width)
				_build_palisade(from + half_gate, from + TAU / gates - half_gate)
		Plan.HALF_WALL:
			_build_palisade(turn, turn + deg_to_rad(random.randf_range(160.0, 210.0)))
		Plan.SCREENS:
			var screens: int = random.randi_range(3, 4)
			for i: int in screens:
				var from: float = turn + TAU * i / screens
				_build_palisade(from, from + deg_to_rad(random.randf_range(35.0, 50.0)))


# Builds a palisade from one direction to another, seen from the chest.
func _build_palisade(from: float, to: float) -> void:
	const PIECE: float = deg_to_rad(8.0)
	var line: PackedVector2Array = PackedVector2Array()
	var pieces: int = ceili((to - from) / PIECE)
	for i: int in pieces + 1:
		var spot: Vector2 = _get_palisade_spot(lerpf(from, to, float(i) / pieces))
		line.append(spot)
		_take(spot, palisade_room)
	var palisade: Palisade = palisade_scene.instantiate() as Palisade
	_buildings.add_child(palisade)
	palisade.build(line)


# Where a palisade would stand in this direction from the chest.
func _get_palisade_spot(angle: float) -> Vector2:
	var way: Vector2 = Vector2.from_angle(angle)
	for i: int in _shore.size():
		var meets: Variant = Geometry2D.segment_intersects_segment(Vector2.ZERO, way * 5000.0, _shore[i - 1], _shore[i])
		if meets != null:
			var to_water: float = (meets as Vector2).length()
			return way * maxf(to_water * palisade_share, palisade_nearest)
	return way * palisade_nearest


func _build_huts(random: RandomNumberGenerator) -> void:
	for i: int in hut_count:
		var spot: Vector2 = _find_spot(random, INF, hut_extra_room)
		if spot == Vector2.ZERO:
			return  # the island is full
		_take(spot, supply_spacing + hut_extra_room)
		var hut: Node2D = hut_scene.instantiate() as Node2D
		hut.position = spot
		hut.rotation = (-spot).angle()  # the door toward the chest
		_buildings.add_child(hut)


# Works out where somebody on foot can walk: everywhere inside the fence, except where something is built. The
# result is a mesh of flat pieces, on which a NavigationAgent2D finds its way. Crates aren't in it.
func _find_paths(fence: PackedVector2Array) -> void:
	var ground: NavigationPolygon = NavigationPolygon.new()
	ground.agent_radius = path_room
	ground.parsed_geometry_type = NavigationPolygon.PARSED_GEOMETRY_STATIC_COLLIDERS
	var buildings: NavigationMeshSourceGeometryData2D = NavigationMeshSourceGeometryData2D.new()
	NavigationServer2D.parse_source_geometry_data(ground, buildings, _buildings)
	buildings.add_traversable_outline(fence)
	var box: Rect2 = Rect2(-_chest_box.size * 0.5, _chest_box.size)
	buildings.add_obstruction_outline(PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]))
	NavigationServer2D.bake_from_source_geometry_data(ground, buildings)
	_paths.navigation_polygon = _weld(ground)


# Baking leaves some corners less than a pixel apart, and Godot can't tell such pieces from ones that overlap.
# So every corner moves to a whole pixel, corners on the same pixel become one, and pieces that have shrunk to
# a line disappear.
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
		if piece.size() >= 3:
			welded.add_polygon(piece)
	welded.vertices = corners
	return welded


func _post_crabs(random: RandomNumberGenerator) -> void:
	for i: int in sailor_count + thrower_count:
		var spot: Vector2 = _find_spot(random, farthest_post)
		if spot == Vector2.ZERO:
			return  # the island is full
		_take(spot, supply_spacing)
		var scene: PackedScene = sailor_scene if i < sailor_count else thrower_scene
		var crab: CrabOnFoot = scene.instantiate() as CrabOnFoot
		crab.pickup_parent = pickup_parent
		crab.projectile_parent = projectile_parent
		crab.position = spot
		crab.rotation = spot.angle()  # looking out to sea
		crab.saw_target.connect(_call_crabs_to_arms)
		crab.knocked_out.connect(_on_crab_beaten)
		_crabs.add_child(crab)


func _get_standing_crabs() -> Array[CrabOnFoot]:
	var standing: Array[CrabOnFoot] = []
	for child: Node in _crabs.get_children():
		var crab: CrabOnFoot = child as CrabOnFoot
		if crab.is_standing():
			standing.append(crab)
	return standing


func _send_crabs_after(target: Node2D) -> void:
	for crab: CrabOnFoot in _get_standing_crabs():
		crab.target = target


func _call_crabs_to_arms() -> void:
	for crab: CrabOnFoot in _get_standing_crabs():
		crab.call_to_arms()


func _put_down_supplies(random: RandomNumberGenerator) -> void:
	for i: int in crate_count + barrel_count:
		var spot: Vector2 = _find_spot(random)
		if spot == Vector2.ZERO:
			return  # the island is full
		_take(spot, supply_spacing)
		var scene: PackedScene = crate_scene if i < crate_count else barrel_scene
		var crate: Crate = scene.instantiate() as Crate
		crate.pickup_parent = pickup_parent
		crate.projectile_parent = projectile_parent
		crate.position = spot
		crate.rotation = random.randf_range(-0.4, 0.4)
		_supplies.add_child(crate)


# Tries spots until one has room on all sides. Vector2.ZERO, where the chest stands, means there is none.
func _find_spot(random: RandomNumberGenerator, farthest: float = INF, extra_room: float = 0.0) -> Vector2:
	const MAX_TRIES: int = 200
	for i: int in MAX_TRIES:
		var toward: Vector2 = _shore[random.randi() % _shore.size()]
		var spot: Vector2 = toward.normalized() * random.randf_range(chest_room, clampf(toward.length() - beach_room, chest_room, farthest))
		if _has_room(spot, extra_room):
			return spot
	return Vector2.ZERO


func _has_room(spot: Vector2, extra_room: float) -> bool:
	for taken: Vector3 in _taken:
		if spot.distance_to(Vector2(taken.x, taken.y)) < taken.z + extra_room:
			return false
	for i: int in _shore.size():
		if spot.distance_to(Geometry2D.get_closest_point_to_segment(spot, _shore[i - 1], _shore[i])) < beach_room:
			return false
	return true


func _take(spot: Vector2, room: float) -> void:
	_taken.append(Vector3(spot.x, spot.y, room))


# Whoever only strolls along the beach walks past the gangplank. The dot product of two arrows of length 1
# is 1 if they point the same way, 0 at a right angle, and 0.5 at 60 degrees.
func _is_snap_heading_aboard() -> bool:
	var to_ship: Vector2 = to_global(_landing).direction_to(player.get_captain_spot())
	return _snap.walk_direction.dot(to_ship) > 0.5


func _go_aboard() -> void:
	phase = Phase.LEAVING
	_send_crabs_after(null)
	_plank_sound.play_varied()
	_snap.cross(_snap.global_position, player.get_captain_spot(), false)


func _on_snap_crossed() -> void:
	if phase == Phase.LANDING:
		phase = Phase.ASHORE
		_send_crabs_after(_snap)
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
	_send_crabs_after(null)
	announced.emit("Knocked out!", "Your crew hauls you back" if is_used else "Your crew hauls you back, but the treasure is lost")
	is_used = true


# The mask of the chest's zone lets nobody in but those on foot.
func _on_chest_reached(body: Node2D) -> void:
	if body == _snap:
		_open_chest()


# Whoever thinks about going ashore should know what is waiting there.
func _update_dock_hint() -> void:
	var crabs_left: int = _get_standing_crabs().size()
	if crabs_left == 0:
		dock_hint = "Slow down to go ashore: no crabs left"
	else:
		dock_hint = "Slow down to go ashore: %d %s" % [crabs_left, "crab" if crabs_left == 1 else "crabs"]
	if has_chart_piece:
		dock_hint += ", and a piece of the chart"


func _on_crab_beaten() -> void:
	_update_dock_hint()
	if not _get_standing_crabs().is_empty():
		return
	_chest.is_locked = false
	_unlock_sound.play_varied()
	if is_used:
		return
	if _snap != null and _chest_zone.overlaps_body(_snap):
		_open_chest()  # Snap is standing beside it already
	else:
		announced.emit("Camp beaten!", "The chains fall off the chest")


func _open_chest() -> void:
	if is_used or not _get_standing_crabs().is_empty():
		return
	is_used = true
	_chest.open(_snap.global_position, true)
	if has_chart_piece:
		chart_piece_found.emit()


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
