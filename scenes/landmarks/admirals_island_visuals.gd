@tool
class_name AdmiralsIslandVisuals
extends Node2D
## Draws the hideout of the Crab Admiral: a wide arena of trampled sand with torches around it, and a throne on a
## red carpet at its upper end, between two banners.

const ARENA: float = 190.0
const THRONE: Vector2 = Vector2(0.0, -138.0)
const TORCHES: int = 8

var _time: float = 0.0


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, ARENA + 14.0, Palette.SAND_WET, true, -1.0, true)
	draw_circle(Vector2.ZERO, ARENA, Palette.SAND, true, -1.0, true)
	draw_circle(Vector2.ZERO, ARENA * 0.45, Palette.SAND_WET, false, 5.0, true)
	CrownArt.draw_crown(self, Vector2.ZERO, 30.0)
	for i: int in TORCHES:
		_draw_torch(Vector2.from_angle(TAU * (i + 0.5) / TORCHES) * (ARENA + 6.0), i)
	_draw_throne()
	for side: float in [-1.0, 1.0]:
		_draw_banner(THRONE + Vector2(74.0 * side, -34.0))


func _draw_torch(at: Vector2, number: int) -> void:
	var flicker: float = 1.0 + 0.15 * sin(_time * 11.0 + number * 2.1)
	draw_circle(at, 24.0 * flicker, Color(Palette.GOLD, 0.2), true, -1.0, true)
	draw_circle(at, 9.0, Palette.WOOD_DARK, true, -1.0, true)
	draw_circle(at, 6.5 * flicker, Palette.PIRATE_RED, true, -1.0, true)
	draw_circle(at, 3.5 * flicker, Palette.GOLD, true, -1.0, true)


func _draw_throne() -> void:
	draw_rect(Rect2(THRONE + Vector2(-18.0, 20.0), Vector2(36.0, 50.0)), Palette.PIRATE_RED)
	draw_rect(Rect2(THRONE + Vector2(-18.0, 20.0), Vector2(36.0, 50.0)), Palette.PIRATE_RED_DARK, false, 3.0)
	draw_rect(Rect2(THRONE + Vector2(-32.0, -24.0), Vector2(74.0, 62.0)), Palette.SHADOW)
	draw_rect(Rect2(THRONE + Vector2(-38.0, -32.0), Vector2(76.0, 62.0)), Palette.WOOD)
	draw_rect(Rect2(THRONE + Vector2(-38.0, -32.0), Vector2(76.0, 62.0)), Palette.WOOD_DARK, false, 4.0)
	draw_rect(Rect2(THRONE + Vector2(-25.0, -14.0), Vector2(50.0, 42.0)), Palette.NAVY)
	draw_rect(Rect2(THRONE + Vector2(-25.0, -14.0), Vector2(50.0, 42.0)), Palette.NAVY_DARK, false, 3.0)
	CrownArt.draw_crown(self, THRONE + Vector2(0.0, -30.0), 17.0)


# Navy-blue cloth on a pole, moving in the wind.
func _draw_banner(top: Vector2) -> void:
	var sway: float = 4.0 * sin(_time * 2.5 + top.x)
	var cloth: PackedVector2Array = PackedVector2Array([top + Vector2(-16.0, 0.0), top + Vector2(16.0, 0.0), top + Vector2(16.0 + sway, 56.0), top + Vector2(sway, 46.0), top + Vector2(-16.0 + sway, 56.0)])
	draw_colored_polygon(cloth, Palette.NAVY)
	cloth.append(cloth[0])
	draw_polyline(cloth, Palette.NAVY_DARK, 2.5, true)
	draw_circle(top + Vector2(sway * 0.5, 23.0), 8.0, Palette.CRAB, true, -1.0, true)
	draw_line(top + Vector2(-21.0, 0.0), top + Vector2(21.0, 0.0), Palette.WOOD_DARK, 5.0, true)
