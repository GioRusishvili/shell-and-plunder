class_name BombKetch
extends CrabShip
## A crab ship that keeps its distance and lobs bombs with a mortar. Red circles show where they will land. Its cannons
## are only for those who come close, and that is the way to beat it.

## Bombs in one volley.
@export_range(1, 20, 1) var bombs: int = 3
## The first volley comes this long after it has appeared.
@export_range(0.0, 30.0, 0.1, "suffix:s") var first_volley_after: float = 3.0

@onready var _mortar: Mortar = $Mortar


func _ready() -> void:
	super()
	_mortar.projectile_parent = projectile_parent
	_mortar.damage = roundi(_mortar.damage * damage_scale)
	_mortar.hold_fire(first_volley_after)


func _give_orders(delta: float) -> void:
	super(delta)
	if is_instance_valid(_ai.target):  # it has none while it can't see anybody
		_mortar.bombard(target as OldBarnacle, bombs)


func _on_died() -> void:
	_mortar.stop()
	super()
