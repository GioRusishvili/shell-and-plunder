class_name Hurtbox
extends Area2D
## The part of something that cannonballs can hit.
##
## A hurtbox only gets *detected*: cannonballs look for hurtboxes, never the other way
## round. Put it on its owner's collision layer (player or enemy), give it a
## CollisionShape2D child, and connect `hit` in the owner, which decides what a hit
## does (usually: take damage from its Health and play some feedback).

## Emitted when something strikes this hurtbox. `direction` is the way the strike was
## travelling. Its length is how hard the shove is: 1 for an ordinary cannonball.
signal hit(damage: int, direction: Vector2)
## Emitted after a `hit` by a special shot, for what it does afterwards. `damage` is what an ordinary ball would have done.
signal afflicted(shot: Shot, damage: int)
## Emitted instead of `hit` when a strike glances off, because the hurtbox is armored.
signal blocked(direction: Vector2)

## While this is on, nothing gets through. The owner switches it.
var is_armored: bool = false
## Cannonballs that glance off fly back to whoever fired them, as if this battery had fired them. Null: they only bounce.
var thrown_back_by: CannonBattery


func _ready() -> void:
	# A hurtbox never looks for anything itself; others look for it.
	monitoring = false
	collision_mask = 0


## Called by whatever struck this hurtbox (a cannonball, later maybe a ram or a claw). Returns
## whether the strike got through.
func take_hit(damage: int, direction: Vector2) -> bool:
	if is_armored:
		blocked.emit(direction)
		return false
	hit.emit(damage, direction)
	return true


## Called after a hit by a special shot that got through.
func afflict(shot: Shot, damage: int) -> void:
	afflicted.emit(shot, damage)


## Finds an active hurtbox on the layers in `mask` that touches a circle, or null. `node` can be any node in the scene
## tree; it only tells which world to look in.
static func find_at(node: Node2D, spot: Vector2, radius: float, mask: int) -> Hurtbox:
	var all: Array[Hurtbox] = find_all_at(node, spot, radius, mask)
	return null if all.is_empty() else all[0]


## Finds all of them.
static func find_all_at(node: Node2D, spot: Vector2, radius: float, mask: int) -> Array[Hurtbox]:
	var all: Array[Hurtbox] = []
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = radius
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, spot)
	query.collision_mask = mask
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for found: Dictionary in node.get_world_2d().direct_space_state.intersect_shape(query):
		var hurtbox: Hurtbox = found.collider as Hurtbox
		if hurtbox != null and hurtbox.monitorable:
			all.append(hurtbox)
	return all


## Turns the hurtbox on or off, e.g. off while its owner is sunk. Deferred, because
## physics settings can't change while the physics engine is busy (inside a hit).
func set_active(active: bool) -> void:
	set_deferred(&"monitorable", active)
