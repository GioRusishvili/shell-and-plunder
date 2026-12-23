@tool
class_name CrateVisuals
extends Node2D
## Draws a crate or a barrel seen from above, and the planks that are left of it.

enum Look { CRATE, BARREL }

const HALF: float = 18.0
const KICK: float = 5.0

@export var look: Look = Look.CRATE:
	set(value):
		look = value
		queue_redraw()

## Whether only planks are left. Set by the crate.
var is_smashed: bool = false:
	set(value):
		is_smashed = value
		queue_redraw()

var _kick: Vector2 = Vector2.ZERO


func _ready() -> void:
	set_process(false)  # nothing moves until somebody hits it


## Gets knocked a little along `direction` (in the world), the way the strike went.
func play_hit(direction: Vector2) -> void:
	_kick = direction.rotated(-global_rotation) * KICK
	set_process(true)


func _process(delta: float) -> void:
	_kick = _kick.lerp(Vector2.ZERO, 1.0 - exp(-14.0 * delta))
	if _kick.length() < 0.1:
		_kick = Vector2.ZERO
		set_process(false)
	queue_redraw()


func _draw() -> void:
	if is_smashed:
		_draw_planks()
		return
	var shadow_offset: Vector2 = Vector2(5.0, 8.0).rotated(-global_rotation)  # always to the lower right
	draw_set_transform(_kick)
	if look == Look.BARREL:
		draw_circle(shadow_offset, HALF, Palette.SHADOW, true, -1.0, true)
		_draw_barrel()
	else:
		draw_set_transform(_kick + shadow_offset)
		draw_rect(_square(HALF), Palette.SHADOW)
		draw_set_transform(_kick)
		_draw_crate()
	draw_set_transform(Vector2.ZERO)


func _draw_crate() -> void:
	draw_rect(_square(HALF), Palette.WOOD)
	for x: float in [-6.0, 6.0]:
		draw_line(Vector2(x, -HALF), Vector2(x, HALF), Palette.WOOD_DARK, 1.5, true)
	draw_line(Vector2(-13.0, 13.0), Vector2(13.0, -13.0), Palette.WOOD_DARK, 7.0, true)
	draw_line(Vector2(-13.0, 13.0), Vector2(13.0, -13.0), Palette.WOOD, 4.0, true)
	draw_rect(_square(HALF - 2.5), Palette.WOOD_DARK, false, 5.0)
	draw_rect(_square(HALF - 2.5), Palette.WOOD, false, 2.5)
	for corner: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)]:
		draw_circle(corner * (HALF - 2.5), 1.6, Palette.IRON, true, -1.0, true)


func _draw_barrel() -> void:
	draw_circle(Vector2.ZERO, HALF, Palette.WOOD, true, -1.0, true)
	for x: float in [-6.0, 6.0]:
		var half: float = sqrt(HALF * HALF - x * x)
		draw_line(Vector2(x, -half), Vector2(x, half), Palette.WOOD_DARK, 1.8, true)
	draw_circle(Vector2.ZERO, HALF - 1.5, Palette.IRON, false, 3.5, true)
	draw_circle(Vector2(4.0, 5.0), 3.2, Palette.WOOD_DARK, true, -1.0, true)  # the bung


func _draw_planks() -> void:
	for plank: Vector3 in [Vector3(-9.0, -7.0, 0.5), Vector3(8.0, -3.0, 2.2), Vector3(-2.0, 9.0, 1.2), Vector3(13.0, 11.0, 0.1)]:
		var middle: Vector2 = Vector2(plank.x, plank.y)
		var along: Vector2 = Vector2.from_angle(plank.z) * 8.0
		draw_line(middle - along, middle + along, Palette.WOOD_DARK, 6.0, true)
		draw_line(middle - along * 0.85, middle + along * 0.85, Palette.WOOD, 3.5, true)


func _square(half: float) -> Rect2:
	return Rect2(-half, -half, half * 2.0, half * 2.0)
