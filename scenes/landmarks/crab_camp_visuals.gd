@tool
class_name CrabCampVisuals
extends Node2D
## Draws the ground of a crab camp: trampled sand, a campfire and the flag of the crab navy.

const FIRE: Vector2 = Vector2(-86.0, 34.0)
const FLAGPOLE: Vector2 = Vector2(64.0, -52.0)
## Nothing else should stand this close to the fire and the flag.
const TAKEN: Array[Vector2] = [FIRE, FLAGPOLE + Vector2(27.0, 16.0)]
const TAKEN_ROOM: float = 62.0

var _time: float = 0.0


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	# Trampled sand: a few big round patches run into one another.
	for patch: Vector3 in [Vector3(0.0, 0.0, 96.0), Vector3(-78.0, 26.0, 62.0), Vector3(58.0, -40.0, 58.0), Vector3(34.0, 58.0, 52.0)]:
		draw_circle(Vector2(patch.x, patch.y), patch.z, Palette.SAND, true, -1.0, true)
	_draw_fire()
	_draw_flag()


func _draw_fire() -> void:
	for i: int in 8:
		draw_circle(FIRE + Vector2.from_angle(TAU * i / 8.0) * 22.0, 6.5, Palette.IRON_LIGHT, true, -1.0, true)
	for angle: float in [0.5, 2.1]:
		var log_half: Vector2 = Vector2.from_angle(angle) * 15.0
		draw_line(FIRE - log_half, FIRE + log_half, Palette.WOOD_DARK, 7.0, true)
	var flicker: float = 1.0 + 0.12 * sin(_time * 11.0) + 0.08 * sin(_time * 17.0)
	draw_circle(FIRE, 38.0 * flicker, Color(Palette.GOLD, 0.16), true, -1.0, true)  # its glow
	draw_circle(FIRE, 12.0 * flicker, Palette.PIRATE_RED, true, -1.0, true)
	draw_circle(FIRE, 8.0 * flicker, Palette.CRAB, true, -1.0, true)
	draw_circle(FIRE, 4.5 * flicker, Palette.GOLD, true, -1.0, true)


# A navy-blue flag with a crab on it.
func _draw_flag() -> void:
	var wave: float = 3.5 * sin(_time * 4.0)
	var cloth: PackedVector2Array = PackedVector2Array([FLAGPOLE, FLAGPOLE + Vector2(27.0, 3.0 + wave), FLAGPOLE + Vector2(54.0, -wave), FLAGPOLE + Vector2(54.0, 32.0 - wave), FLAGPOLE + Vector2(27.0, 35.0 + wave), FLAGPOLE + Vector2(0.0, 32.0)])
	var shadow: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in cloth:
		shadow.append(point + Vector2(8.0, 14.0))
	draw_colored_polygon(shadow, Palette.SHADOW)
	draw_colored_polygon(cloth, Palette.NAVY)
	cloth.append(cloth[0])
	draw_polyline(cloth, Palette.NAVY_DARK, 2.5, true)
	var crab: Vector2 = FLAGPOLE + Vector2(27.0, 19.0 + wave * 0.6)
	for side: float in [-1.0, 1.0]:
		draw_circle(crab + Vector2(12.0 * side, -6.0), 4.0, Palette.CRAB, true, -1.0, true)
	draw_circle(crab, 8.0, Palette.CRAB, true, -1.0, true)
	draw_line(FLAGPOLE + Vector2(0.0, -4.0), FLAGPOLE + Vector2(0.0, 40.0), Palette.WOOD_DARK, 5.0, true)
	draw_circle(FLAGPOLE + Vector2(0.0, -4.0), 5.0, Palette.GOLD, true, -1.0, true)
