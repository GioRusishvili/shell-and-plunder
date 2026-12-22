class_name Shipwright
extends Landmark
## A friendly shipwright who patches up the hull, once.

## How much gets repaired, as a share of the ship's full health.
@export_range(0.0, 1.0, 0.05) var repair_share: float = 0.5

@onready var _repair_sound: EffectSound = $RepairSound


# Coming here with a whole ship would waste the only repair, so that doesn't count as a visit.
func can_visit() -> bool:
	return not is_used and player.get_health() < player.get_max_health()


func visit() -> void:
	is_used = true
	_repair_sound.play_varied()
	var health_before: int = player.get_health()
	player.repair(ceili(player.get_max_health() * repair_share))
	announced.emit("Good as new!", "Hull repaired: +%d" % (player.get_health() - health_before))


func get_hint() -> String:
	return "" if is_used else "Nothing to repair"


func get_symbol() -> Symbol:
	return Symbol.NONE if is_used else Symbol.REPAIR
