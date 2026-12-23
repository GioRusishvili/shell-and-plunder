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
## Crab sailors and coconut throwers guard the chest. Crates and barrels stand around, for Snap to smash. Whoever is knocked out
## doesn't get a second try: the camp's treasure is lost.
##
## The camp only runs the raid itself. What it means for the ship, the waves, the camera and the HUD is up
## to the main scene, which listens to `raid_began` and `raid_ended`.

## Captain Snap has left the ship.
signal raid_began(snap: CaptainSnap)
## Captain Snap is back aboard, on foot or on a rope.
signal raid_ended(was_knocked_out: bool)

enum Phase { IDLE, LANDING, ASHORE, KNOCKED_OUT, LEAVING }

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
@export_range(0.0, 1000.0, 1.0, "suffix:px") var farthest_post: float = 140.0
## Snap lies there for this long before the crew pulls.
@export_range(0.0, 10.0, 0.1, "suffix:s") var knocked_out_time: float = 1.4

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

var phase: Phase = Phase.IDLE

var _snap: CaptainSnap
var _shore: PackedVector2Array = PackedVector2Array()
var _landing: Vector2 = Vector2.ZERO  # where the gangplank meets the beach
var _has_left_plank: bool = false
var _taken_spots: PackedVector2Array = PackedVector2Array()  # by crates and crabs
var _out_for: float = 0.0  # how long Snap has been lying there

@onready var _chest: TreasureChest = $TreasureChest
@onready var _chest_zone: Area2D = $TreasureChest/ChestZone
@onready var _shore_shape: CollisionPolygon2D = $Shoreline/ShorelineShape
@onready var _gangplank: Gangplank = $Gangplank
@onready var _supplies: Node2D = $Supplies
@onready var _crabs: Node2D = $Crabs
@onready var _rope: Rope = $Rope
@onready var _plank_sound: EffectSound = $PlankSound


func _ready() -> void:
	# The chest is a landmark of its own. Here nobody visits it from the sea: Snap has to walk up to it.
	_chest.player = player
	_chest.pickup_parent = pickup_parent
	_chest.gold = gold
	_chest.announced.connect(announced.emit)
	_chest_zone.body_entered.connect(_on_chest_reached)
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
	_post_crabs(random)
	_put_down_supplies(random)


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
			return "Cross the gangplank to go aboard" if is_used else "Get to the treasure chest"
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


func _post_crabs(random: RandomNumberGenerator) -> void:
	for i: int in sailor_count + thrower_count:
		var spot: Vector2 = _find_spot(random, farthest_post)
		if spot == Vector2.ZERO:
			return  # the island is full
		_taken_spots.append(spot)
		var scene: PackedScene = sailor_scene if i < sailor_count else thrower_scene
		var crab: CrabOnFoot = scene.instantiate() as CrabOnFoot
		crab.pickup_parent = pickup_parent
		crab.projectile_parent = projectile_parent
		crab.position = spot
		crab.rotation = spot.angle()  # looking out to sea
		crab.saw_target.connect(_call_crabs_to_arms)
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
		_taken_spots.append(spot)
		var scene: PackedScene = crate_scene if i < crate_count else barrel_scene
		var crate: Crate = scene.instantiate() as Crate
		crate.pickup_parent = pickup_parent
		crate.projectile_parent = projectile_parent
		crate.position = spot
		crate.rotation = random.randf_range(-0.4, 0.4)
		_supplies.add_child(crate)


# Tries spots until one has room on all sides. Vector2.ZERO, where the chest stands, means there is none.
func _find_spot(random: RandomNumberGenerator, farthest: float = INF) -> Vector2:
	const MAX_TRIES: int = 60
	for i: int in MAX_TRIES:
		var toward: Vector2 = _shore[random.randi() % _shore.size()]
		var spot: Vector2 = toward.normalized() * random.randf_range(chest_room, clampf(toward.length() - beach_room, chest_room, farthest))
		if _has_room(spot):
			return spot
	return Vector2.ZERO


func _has_room(spot: Vector2) -> bool:
	for taken: Vector2 in CrabCampVisuals.TAKEN:
		if spot.distance_to(taken) < CrabCampVisuals.TAKEN_ROOM:
			return false
	for other: Vector2 in _taken_spots:
		if spot.distance_to(other) < supply_spacing:
			return false
	for i: int in _shore.size():
		if spot.distance_to(Geometry2D.get_closest_point_to_segment(spot, _shore[i - 1], _shore[i])) < beach_room:
			return false
	return true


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
	if is_used or body != _snap:
		return
	is_used = true
	_chest.open(_snap.global_position, true)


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
