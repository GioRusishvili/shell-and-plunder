class_name Shot
extends Resource
## What a cannon is loaded with, if it isn't an ordinary cannonball. Every kind is a file in data/shots/.
##
## The battery reads how many balls to fire, the ball how hard it hits and what it looks like, and the StatusEffects of
## whoever is hit what happens afterwards.

enum Look { BALL, CHAIN, GRAPE, FIRE }
## What holds a slowed ship.
enum Bond { CHAIN, ARMS }

@export var look: Look = Look.BALL

@export_group("Flight")
@export_range(1, 12, 1) var balls_per_cannon: int = 1
## Aim error on top of the battery's own, to either side.
@export_range(0.0, 45.0, 0.5, "radians_as_degrees") var extra_spread: float = 0.0
## How far it flies, as a share of an ordinary cannonball's flight.
@export_range(0.1, 3.0, 0.05) var flight_share: float = 1.0

## How much faster or slower a ball can be than the others, as a share. It turns a few balls into a loose cloud.
@export_range(0.0, 0.9, 0.01) var speed_error: float = 0.0

@export_group("Hit")
## Share of an ordinary cannonball's damage right in front of the muzzle...
@export_range(0.0, 10.0, 0.05) var near_damage: float = 1.0
## ...and at the end of the flight.
@export_range(0.0, 10.0, 0.05) var far_damage: float = 1.0
## How hard it shoves a ship, as a share of an ordinary cannonball.
@export_range(0.0, 5.0, 0.05) var push: float = 1.0

@export_group("Afterwards")
## How much of its speed a ship loses: 0.5 is half.
@export_range(0.0, 0.95, 0.05) var slowdown: float = 0.0
@export_range(0.0, 60.0, 0.1, "suffix:s") var slow_time: float = 0.0
@export var bond: Bond = Bond.CHAIN
## Burning costs this share of a cannonball's damage every second.
@export_range(0.0, 5.0, 0.01) var burn_share: float = 0.0
@export_range(0.0, 60.0, 0.1, "suffix:s") var burn_time: float = 0.0


## The damage of one ball after this share of its flight (0 to 1). `ordinary` is what a cannonball would do.
func get_damage(ordinary: int, flight_progress: float) -> int:
	return maxi(roundi(ordinary * lerpf(near_damage, far_damage, clampf(flight_progress, 0.0, 1.0))), 1)
