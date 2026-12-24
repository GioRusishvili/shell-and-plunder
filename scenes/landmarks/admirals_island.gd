class_name AdmiralsIsland
extends RaidSite
## The hideout of the Crab Admiral, who rules the crab navy. It is only on the map once the sea chart is
## complete, and then everybody can see from the start where it is.
##
## Nobody can land while the flagship guards it. When that has run aground, the admiral flees ashore and waits in the
## arena: a duel, one against one. Until it is decided, the crew pulls in the gangplank, so that nobody walks away by
## accident in the middle of a dodge. Whoever is knocked out can land again, but by then the admiral has recovered.

## Captain Snap is ashore, and the admiral gets ready.
signal duel_began(admiral: CrabAdmiral)
## The admiral lies on the back.
signal duel_won

@export var admiral_scene: PackedScene
## Where the admiral waits, seen from the middle of the island.
@export var admiral_post: Vector2 = Vector2(0.0, -70.0)

## Whether the flagship still guards the island. See let_admiral_ashore().
var is_guarded: bool = true
## How often this admiral has been beaten before: it comes back stronger. Set it before let_admiral_ashore().
var rematch: int = 0

var _admiral: CrabAdmiral

@onready var _crown: FlyingCrown = $Crown


func _ready() -> void:
	super()
	_crown.caught.connect(_on_crown_caught)


## The flagship is beaten, and the admiral flees to the island.
func let_admiral_ashore() -> CrabAdmiral:
	is_guarded = false
	_admiral = admiral_scene.instantiate() as CrabAdmiral
	_admiral.rematch = rematch
	_admiral.pickup_parent = pickup_parent
	_admiral.projectile_parent = projectile_parent
	_admiral.position = admiral_post
	_admiral.rotation = PI / 2.0
	_admiral.knocked_out.connect(_on_admiral_beaten)
	add_child(_admiral)
	_admiral.reset_physics_interpolation()
	return _admiral


func can_visit() -> bool:
	return not is_guarded and super()


func get_hint() -> String:
	if phase == Phase.IDLE and is_guarded:
		return "The flagship guards this island"
	if phase == Phase.IDLE and not is_used and not waves.is_calm():
		return "Too dangerous: crab ships are near"
	if phase == Phase.ASHORE:
		return "Cross the gangplank to go aboard" if is_used else _admiral.get_advice()
	return ""


func get_symbol() -> Symbol:
	return Symbol.NONE if is_used else Symbol.ADMIRAL


func get_walkers() -> Array[Node2D]:
	var walkers: Array[Node2D] = []
	if _snap != null:
		walkers.append(_snap)
	if is_instance_valid(_admiral):
		walkers.append(_admiral)
	return walkers


func _on_ashore() -> void:
	if is_used:
		return
	_gangplank.hide()
	_admiral.target = _snap
	_admiral.call_to_arms()
	duel_began.emit(_admiral)


func _can_go_aboard() -> bool:
	return is_used


func _on_fight_over() -> void:
	if not is_used:
		_admiral.recover()


func _on_lost() -> String:
	return "Your crew hauls you back" if is_used else "Your crew hauls you back, and the admiral recovers"


func _on_admiral_beaten() -> void:
	is_used = true
	_gangplank.show()
	_plank_sound.play_varied()
	_crown.fly(_admiral.global_position, _snap)
	duel_won.emit()
	announced.emit("The Crab Admiral is beaten!", "The crab navy gives up. Bring the crown home!")


# By then, Snap may already be back aboard.
func _on_crown_caught() -> void:
	if _snap != null:
		_snap.wear_crown()
