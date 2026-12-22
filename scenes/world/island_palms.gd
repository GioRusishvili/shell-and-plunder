@tool
class_name IslandPalms
extends Node2D
## Draws the palms of an island. It comes last in the island, so it is drawn over everything that
## stands or walks there. A palm with somebody under it becomes see-through.

## How much of a palm is left to see while somebody is under it.
const SEE_THROUGH: float = 0.35
## Somebody this close to the trunk is under the leaves.
const LEAF_REACH: float = 80.0
## How fast a palm fades and comes back (all the way, per second).
const FADE_SPEED: float = 4.0

## Whoever walks around on the island, or null.
var visitor: Node2D

var _time: float = 0.0
var _palms: PackedVector2Array = PackedVector2Array()
var _opacity: PackedFloat32Array = PackedFloat32Array()  # one for each palm

# Switches this node's _process() off while the island is off the screen.
@onready var _on_screen: VisibleOnScreenEnabler2D = $OnScreen


## Lets palms grow at these spots, around the island's middle.
func show_palms(palms: PackedVector2Array) -> void:
	_palms = palms
	_opacity.resize(palms.size())
	_opacity.fill(1.0)
	var area: Rect2 = Rect2()
	for palm: Vector2 in palms:
		area = area.expand(palm)
	_on_screen.rect = area.grow(LEAF_REACH)
	queue_redraw()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	for i: int in _palms.size():
		var is_in_the_way: bool = is_instance_valid(visitor) and to_local(visitor.global_position).distance_to(_palms[i]) < LEAF_REACH
		_opacity[i] = move_toward(_opacity[i], SEE_THROUGH if is_in_the_way else 1.0, FADE_SPEED * delta)
	queue_redraw()


func _draw() -> void:
	for i: int in _palms.size():
		PalmArt.draw_palm(self, _palms[i], i, _time, _opacity[i])
