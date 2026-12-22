class_name QuickRepair
extends LastingAbility
## Patch's ability: patches up the hull bit by bit.

## Health it gives back in total.
@export_range(1, 1000, 1) var amount: int = 25

var _given: int = 0


func _is_useful() -> bool:
	return ship.get_health() < ship.get_max_health()


func _begin() -> void:
	_given = 0


# Health is a whole number, so work out how much is due by now and give what is missing. Adding
# a fraction every frame would lose bits to rounding.
func _go_on() -> void:
	var due: int = roundi(amount * (1.0 - get_active_share()))
	ship.repair(due - _given)
	_given = due
	_effect.global_rotation = 0.0  # the plus signs stay upright however the ship turns
