class_name CourseFinder
extends ShapeCast2D
## Finds a course past land. Ask it for a heading, and it answers with the nearest one that
## is clear.
##
## A ShapeCast2D slides a shape along a line and reports what it would hit: here a circle a
## bit wider than the ship, along the course the captain wants. It is switched off (Enabled)
## because it only needs to look when asked.

## How far ahead to look for land. Leave room to turn: a ship needs its turning circle.
@export_range(50.0, 2000.0, 10.0, "suffix:px") var look_ahead: float = 420.0
## Headings are tried in steps of this size, to both sides of the wanted one.
@export_range(1.0, 45.0, 1.0, "radians_as_degrees") var angle_step: float = deg_to_rad(12.0)
## The farthest it turns away from the wanted heading.
@export_range(10.0, 180.0, 1.0, "radians_as_degrees") var max_detour: float = deg_to_rad(144.0)

# Which way round the land we are going: -1 left, +1 right, 0 when the course is clear.
var _side: int = 0


## The clear heading nearest to `wanted` (both in radians, in the world). `distance` is how far
## the ship wants to go that way: land behind its goal doesn't matter.
func find_heading(wanted: float, distance: float = INF) -> float:
	var reach: float = minf(look_ahead, distance)
	if _is_clear(wanted, reach):
		_side = 0
		return wanted
	var most_open: float = wanted
	var farthest: float = get_closest_collision_safe_fraction()
	# Looking 0 pixels ahead asks: does the circle touch land where it is now? A cast skips
	# whatever it starts inside of, so then the other courses can't be trusted.
	if not _is_clear(wanted, 0.0):
		return _away_from_shore(wanted)
	for detour: float in _detours():
		if _is_clear(wanted + detour, reach):
			_side = signi(roundi(rad_to_deg(detour)))
			return wanted + detour
		if get_closest_collision_safe_fraction() > farthest:
			farthest = get_closest_collision_safe_fraction()
			most_open = wanted + detour
	return most_open  # land on all sides, as in a narrow bay


## Whether there is land on the straight line from here to `point`.
func is_land_between(point: Vector2) -> bool:
	var ray: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position, point, collision_mask)
	return not get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


# The turns to try, in order: a bit to each side, then a bit more. Once we go round one side,
# all of that side comes first. Changing our mind halfway would mean sailing back and forth in
# front of the island.
func _detours() -> Array[float]:
	var detours: Array[float] = []
	var steps: int = floori(max_detour / angle_step)
	if _side == 0:
		for i: int in range(1, steps + 1):
			detours.append(i * angle_step)
			detours.append(-i * angle_step)
		return detours
	for side: int in [_side, -_side]:
		for i: int in range(1, steps + 1):
			detours.append(side * i * angle_step)
	return detours


# Slides the circle `reach` pixels along a heading. True if nothing is in the way.
func _is_clear(heading: float, reach: float) -> bool:
	# target_position is in this node's own space, which turns with the ship.
	target_position = Vector2.from_angle(heading - global_rotation) * reach
	force_shapecast_update()
	return not is_colliding()


# Follows the shore in the wanted direction while moving away from it a little.
func _away_from_shore(wanted: float) -> float:
	var away: Vector2 = get_collision_normal(0)
	var course: Vector2 = Vector2.from_angle(wanted).slide(away)
	return (course.normalized() + away).angle()
