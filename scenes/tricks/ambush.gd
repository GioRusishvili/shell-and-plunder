class_name Ambush
extends ShipTrick
## Out of the shell or up from a dive, the cannons are loaded, and the next volley on each side hits harder.

## How much harder, as a share.
@export_range(0.0, 5.0, 0.05) var bonus: float = 0.75


func _ready() -> void:
	ship.get_dive().surfaced.connect(_get_ready)
	ship.get_shell_tuck().came_out.connect(_get_ready)


func _get_ready() -> void:
	if is_ship_busy():
		return
	ship.load_cannons()
	for battery: CannonBattery in ship.get_batteries():
		battery.next_volley_bonus = bonus
