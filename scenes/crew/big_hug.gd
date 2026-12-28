class_name BigHug
extends CrewAbility
## Inky's ability: a baby kraken reaches out under water and hugs the nearest ships, so that they can hardly move.
##
## What the arms do to a ship is written down as a Shot, just like for chain shot. So the ships need nothing new: their
## StatusEffects know what to do, and the flagship shrugs half of it off, as always.

## What happens to those who are hugged.
@export var hug: Shot
@export_range(10.0, 2000.0, 10.0, "suffix:px") var reach: float = 430.0
## Even a kraken runs out of arms.
@export_range(1, 20, 1) var most_ships: int = 3
## The physics layers of the hurtboxes to look for.
@export_flags_2d_physics var enemy_mask: int = 2  # enemy
## How long the arms are to be seen on their way.
@export_range(0.05, 5.0, 0.05, "suffix:s") var reaching_time: float = 0.7

var _hugged: Array[Hurtbox] = []
var _reaching_left: float = 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	if _reaching_left > 0.0:
		_reaching_left = maxf(_reaching_left - delta, 0.0)
		queue_redraw()


func _is_useful() -> bool:
	return not _find_ships().is_empty()


func _act() -> void:
	_hugged = _find_ships()
	_reaching_left = reaching_time
	for hurtbox: Hurtbox in _hugged:
		hurtbox.afflict(hug, 0)


# The nearest ships of the enemy. Forts, gulls and the arms of a big kraken can't be hugged.
func _find_ships() -> Array[Hurtbox]:
	var ships: Array[Hurtbox] = []
	for hurtbox: Hurtbox in Hurtbox.find_all_at(ship, ship.global_position, reach, enemy_mask):
		var crab: CrabShip = hurtbox.owner as CrabShip
		if crab != null and crab.is_afloat():
			ships.append(hurtbox)
	ships.sort_custom(func(a: Hurtbox, b: Hurtbox) -> bool: return _get_distance(a) < _get_distance(b))
	return ships.slice(0, most_ships)


func _get_distance(hurtbox: Hurtbox) -> float:
	return ship.global_position.distance_to(hurtbox.global_position)


# An arm to every ship. It shoots out and fades while it dives below the hull.
func _draw() -> void:
	const POINTS: int = 16
	if _reaching_left <= 0.0:
		return
	var progress: float = 1.0 - _reaching_left / reaching_time
	var length: float = ease(minf(progress * 2.0, 1.0), 0.4)
	var strength: float = 1.0 - smoothstep(0.5, 1.0, progress)
	for hurtbox: Variant in _hugged:  # one of them may be gone by now
		if not is_instance_valid(hurtbox):
			continue
		var goal: Vector2 = to_local((hurtbox as Hurtbox).global_position)
		var arm: PackedVector2Array = PackedVector2Array()
		for i: int in POINTS + 1:
			var share: float = float(i) / POINTS
			var bend: Vector2 = goal.normalized().orthogonal() * sin(share * TAU * 1.5 + progress * 9.0) * 16.0 * (1.0 - share)
			arm.append(goal * share * length + bend)
		draw_polyline(arm, Color(Palette.KRAKEN_OUTLINE, strength), 17.0, true)
		draw_polyline(arm, Color(Palette.KRAKEN, strength), 11.0, true)
