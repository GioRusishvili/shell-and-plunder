class_name DoubleLoad
extends CrewAbility
## Boomer's ability: both broadsides are loaded again at once.


func _is_useful() -> bool:
	return ship.get_reload_progress(-1) < 1.0 or ship.get_reload_progress(1) < 1.0


func _act() -> void:
	ship.load_cannons()
