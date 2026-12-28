class_name ArmChain
extends RefCounted
## A row of links that reaches for something, like an arm, a tail or a rope. The first point stays at (0, 0), the last one
## goes where you want it, and all the others follow by themselves.
##
## The method is called FABRIK, and it needs no angles at all: pull the chain by its tip, then by its base, and do both
## again. Every time, the links get their right length back, and the chain gets closer to touching both ends.

## Where the links meet. One more than there are links.
var points: PackedVector2Array = PackedVector2Array()
## How long a link is.
var link_length: float = 20.0


## The chain begins as a straight line along `way`.
func _init(links: int, length: float, way: Vector2) -> void:
	link_length = length / links
	for i: int in links + 1:
		points.append(way.normalized() * link_length * i)


## Moves the tip to `goal`, or as close as the chain is long. More passes make it more exact.
func reach_for(goal: Vector2, passes: int = 4) -> void:
	var last: int = points.size() - 1
	for i: int in passes:
		points[last] = goal
		for k: int in range(last - 1, -1, -1):  # from the tip to the base
			points[k] = _keep_length(points[k + 1], points[k])
		points[0] = Vector2.ZERO
		for k: int in range(1, last + 1):  # and back again
			points[k] = _keep_length(points[k - 1], points[k])


## Bends the chain: its middle moves this way, and the ends stay. Call it before reach_for().
func bend(way: Vector2) -> void:
	var last: int = points.size() - 1
	for i: int in range(1, last):
		points[i] += way * sin(PI * i / last)


# Where `to` has to be so that it is one link away from `from`, in the same direction as before.
func _keep_length(from: Vector2, to: Vector2) -> Vector2:
	var way: Vector2 = from.direction_to(to)
	return from + (way if way != Vector2.ZERO else Vector2.UP) * link_length
