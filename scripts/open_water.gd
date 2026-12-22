class_name OpenWater
extends RefCounted
## Answers one question: is there land at this spot? For anything that has to appear on water.

const LAND_LAYER: int = 16  # the `world` physics layer


## True if a circle of `clearance` pixels around `spot` touches no land. `node` can be any node
## in the scene tree; it only tells which world to look in.
static func is_at(node: Node, spot: Vector2, clearance: float) -> bool:
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = clearance
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, spot)
	query.collision_mask = LAND_LAYER
	return node.get_viewport().find_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()
