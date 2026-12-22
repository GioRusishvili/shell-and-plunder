@tool
class_name HarbourVisuals
extends Node2D
## Draws the home harbour: the hut from the cove, a pier, and crates waiting beside it.

const PALMS: Array[Vector2] = [Vector2(-92.0, -76.0), Vector2(-84.0, 88.0), Vector2(62.0, 92.0)]

## The planks of the pier.
@export var pier: Rect2 = Rect2(130.0, -23.0, 108.0, 46.0):
	set(value):
		pier = value
		queue_redraw()

var _time: float = 0.0


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2(-20.0, 0.0), 90.0, Palette.SAND, true, -1.0, true)
	_draw_path()
	_draw_pier()
	HutArt.draw_hut(self, Vector2(-30.0, 0.0), _time)
	for crate: Rect2 in [Rect2(58.0, -66.0, 32.0, 32.0), Rect2(64.0, -94.0, 25.0, 25.0)]:
		draw_rect(Rect2(crate.position + Vector2(4.0, 6.0), crate.size), Palette.SHADOW)
		draw_rect(crate, Palette.WOOD)
		draw_line(crate.position, crate.end, Palette.WOOD_DARK, 3.0, true)
		draw_rect(crate, Palette.WOOD_DARK, false, 3.0)
	for i: int in PALMS.size():
		PalmArt.draw_palm(self, PALMS[i], i, _time)


# Trodden sand from the hut to the pier.
func _draw_path() -> void:
	draw_line(Vector2(0.0, 0.0), Vector2(pier.position.x + 10.0, 0.0), Palette.SAND_WET, 34.0, true)


func _draw_pier() -> void:
	draw_rect(Rect2(pier.position + Vector2(5.0, 9.0), pier.size), Palette.SHADOW)
	draw_rect(pier, Palette.WOOD)
	var x: float = pier.position.x + 18.0
	while x < pier.end.x - 6.0:
		draw_line(Vector2(x, pier.position.y), Vector2(x, pier.end.y), Palette.WOOD_DARK, 2.0)
		x += 18.0
	draw_rect(pier, Palette.WOOD_DARK, false, 4.0)
	for post_x: float in [pier.get_center().x, pier.end.x - 7.0]:
		for post_y: float in [pier.position.y, pier.end.y]:
			draw_circle(Vector2(post_x, post_y), 8.0, Palette.WOOD_DARK, true, -1.0, true)
			draw_circle(Vector2(post_x, post_y), 5.0, Palette.WOOD, true, -1.0, true)
