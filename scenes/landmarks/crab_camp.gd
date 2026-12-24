class_name CrabCamp
extends RaidSite
## A camp of the crab navy with a treasure in it. A visit doesn't bring the treasure: it sends Captain
## Snap ashore to get it, on foot.
##
## Crab sailors and coconut throwers guard the chest, which stays in chains until all of them are beaten.
## Crates and barrels stand around, for Snap to smash. Whoever is knocked out doesn't get a second try: the
## camp's treasure is lost.
##
## Palisades and huts make every camp different. Its island decides which plan it is built after.

## There was a piece of the sea chart in the chest.
signal chart_piece_found

## FORT: a ring of palisades with two or three gates. HALF_WALL: one long palisade, open on the other side.
## SCREENS: a few short pieces to hide behind.
enum Plan { FORT, HALF_WALL, SCREENS }

## How much gold is in the chest.
@export_range(1, 10000, 1) var gold: int = 40

@export_group("Guards")
@export var sailor_scene: PackedScene
@export_range(0, 50, 1) var sailor_count: int = 3
@export var thrower_scene: PackedScene
@export_range(0, 50, 1) var thrower_count: int = 1
## Their posts are at most this far from the chest.
@export_range(0.0, 1000.0, 1.0, "suffix:px") var farthest_post: float = 300.0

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

## Whether a piece of the sea chart lies in the chest, besides the gold.
var has_chart_piece: bool = false
## Whether there is a find in the chest as well.
var has_find: bool = false

var plan: Plan = Plan.FORT

var _taken: Array[Vector3] = []  # what stands here already: x, y, and how much room it needs

@onready var _chest: TreasureChest = $TreasureChest
@onready var _chest_zone: Area2D = $TreasureChest/ChestZone
@onready var _chest_box: RectangleShape2D = ($TreasureChest/Box/BoxShape as CollisionShape2D).shape as RectangleShape2D
@onready var _supplies: Node2D = $Supplies
@onready var _crabs: Node2D = $Crabs
@onready var _unlock_sound: EffectSound = $UnlockSound


func _ready() -> void:
	super()
	# The chest is a landmark of its own. Here nobody visits it from the sea: Snap has to walk up to it.
	_chest.player = player
	_chest.pickup_parent = pickup_parent
	_chest.gold = gold
	_chest.announced.connect(announced.emit)
	_chest_zone.body_entered.connect(_on_chest_reached)
	for spot: Vector2 in CrabCampVisuals.TAKEN:
		_take(spot, CrabCampVisuals.TAKEN_ROOM)


func _furnish() -> void:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = hash(_shore)  # the same island always gets the same camp
	plan = (random.randi() % Plan.size()) as Plan
	_build_palisades(random)
	_post_crabs(random)  # before the huts: a camp can do without a hut, but not without crabs
	_build_huts(random)
	_chest.is_locked = not _get_standing_crabs().is_empty()
	_update_dock_hint()
	_put_down_supplies(random)


# The chest isn't one of the Buildings.
func _get_obstructions() -> Array[PackedVector2Array]:
	var box: Rect2 = Rect2(-_chest_box.size * 0.5, _chest_box.size)
	return [PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])]


func _on_ashore() -> void:
	_send_crabs_after(_snap)


func _on_fight_over() -> void:
	_send_crabs_after(null)


# Nobody gets a second try.
func _on_lost() -> String:
	var news: String = "Your crew hauls you back" if is_used else "Your crew hauls you back, but the treasure is lost"
	is_used = true
	return news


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
	elif has_find:
		dock_hint += ", and a find"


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
	if has_find:
		find_found.emit()
