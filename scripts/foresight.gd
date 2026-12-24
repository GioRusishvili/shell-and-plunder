class_name Foresight
extends RefCounted
## Tells where a ship will be in a moment, for everybody who aims at a spot on the water.


## How far a ship gets in `time` seconds, if nobody touches the helm. A ship that keeps turning sails along a piece of
## a circle: it ends up half the turn to that side, and a bit nearer than the way it sailed.
static func get_way(velocity: Vector2, turn_rate: float, time: float) -> Vector2:
	var half_turn: float = turn_rate * time * 0.5
	var shortcut: float = 1.0 if is_zero_approx(half_turn) else sin(half_turn) / half_turn
	return velocity.rotated(half_turn) * time * shortcut
