class_name ShipFind
extends Find
## A find that changes the ship's numbers. A new one needs no code, only a file with some of these numbers in it: what
## stays at 0 is left alone. A number below 0 makes something worse, so a card can have a catch as well.

@export_group("Cannons")
## More cannons on each side.
@export_range(-5, 5, 1) var cannons: int = 0
## Share of the damage of each cannonball: 0.4 is 40% more.
@export_range(-1.0, 5.0, 0.01) var damage_share: float = 0.0
## Share of the reload time: -0.1 is 10% faster.
@export_range(-0.9, 5.0, 0.01) var reload_share: float = 0.0
## Share of how fast the cannonballs fly, and so also of how far.
@export_range(-0.9, 5.0, 0.01) var range_share: float = 0.0

@export_group("Hull")
@export_range(-1000, 1000, 1) var max_health: int = 0
## Health it gives back right away.
@export_range(0, 1000, 1) var repair: int = 0
@export_range(-200.0, 200.0, 1.0, "suffix:px/s") var speed: float = 0.0

@export_group("Moves")
## How much longer the air lasts in a dive.
@export_range(-10.0, 60.0, 0.1, "suffix:s") var air_time: float = 0.0
## How much longer it takes to get the air back.
@export_range(-60.0, 60.0, 0.1, "suffix:s") var refill_time: float = 0.0
## How much longer the ship can stay in the shell.
@export_range(-10.0, 10.0, 0.05, "suffix:s") var tuck_time: float = 0.0
## How much longer it has to rest afterwards.
@export_range(-60.0, 60.0, 0.1, "suffix:s") var tuck_rest: float = 0.0


func apply(ship: OldBarnacle) -> void:
	if cannons != 0:
		ship.add_cannons(cannons)
	ship.scale_cannons(1.0 + damage_share, 1.0 + reload_share, 1.0 + range_share)
	if speed != 0.0:
		ship.add_speed(speed)
	ship.reinforce(max_health)
	ship.repair(repair)
	ship.get_dive().train(air_time, refill_time)
	ship.get_shell_tuck().train(tuck_time, tuck_rest)


# Only what a rival can use against Old Barnacle.
func arm(batteries: Array[CannonBattery], _owned: int) -> void:
	for battery: CannonBattery in batteries:
		battery.cannon_count += cannons
		battery.damage = roundi(battery.damage * (1.0 + damage_share))
		battery.cooldown *= 1.0 + reload_share
