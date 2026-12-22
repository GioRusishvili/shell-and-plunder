@tool
class_name CastawayVisuals
extends Node2D
## Draws a castaway's camp: SOS in stones, a fire with a tall column of smoke, and the turtle
## jumping up and down beside it.

const FIRE: Vector2 = Vector2(48.0, -22.0)
## The letters S and O as rows of stones, on a grid.
const LETTER_S: Array[Vector2] = [Vector2(2, 0), Vector2(1, 0), Vector2(0, 0.6), Vector2(1, 1.5), Vector2(2, 2.4), Vector2(1, 3), Vector2(0, 3)]
const LETTER_O: Array[Vector2] = [Vector2(1, 0), Vector2(0.1, 0.8), Vector2(0, 2), Vector2(1, 3), Vector2(2, 2.2), Vector2(2, 0.9)]

## The turtle's face. Empty means nobody is here (any more), and the fire is out.
@export var portrait: Texture2D

var _time: float = 0.0


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 112.0, Palette.SAND, true, -1.0, true)
	_draw_letters()
	_draw_logs()
	if portrait != null:
		_draw_fire()
		_draw_turtle()


func _draw_letters() -> void:
	const SPACING: float = 11.0
	for i: int in 3:
		var corner: Vector2 = Vector2(-62.0 + 44.0 * i, 40.0)
		for stone: Vector2 in LETTER_O if i == 1 else LETTER_S:
			draw_circle(corner + stone * SPACING, 5.5, Palette.IRON_LIGHT, true, -1.0, true)
			draw_circle(corner + stone * SPACING, 5.5, Palette.IRON, false, 2.0, true)


func _draw_logs() -> void:
	draw_circle(FIRE, 22.0, Palette.SAND_WET, true, -1.0, true)
	for angle: float in [0.5, 1.6, 2.6]:
		var along: Vector2 = Vector2.from_angle(angle) * 17.0
		draw_line(FIRE - along, FIRE + along, Palette.WOOD_DARK, 9.0, true)
		draw_line(FIRE - along, FIRE + along, Palette.WOOD, 5.0, true)


func _draw_fire() -> void:
	const PUFFS: int = 9
	for i: int in 3:  # flames, flickering out of step
		var height: float = 1.0 + 0.2 * sin(_time * 11.0 + i * 2.0)
		draw_circle(FIRE + Vector2(0.0, -4.0 * i), (13.0 - 4.0 * i) * height, [Palette.PIRATE_RED, Palette.CRAB, Palette.GOLD][i], true, -1.0, true)
	for i: int in PUFFS:  # smoke: every puff rises, grows and fades, then starts again
		var age: float = fposmod(_time * 0.22 + float(i) / PUFFS, 1.0)
		var at: Vector2 = FIRE + Vector2(26.0 * age + 9.0 * sin(age * 9.0 + i), -16.0 - 210.0 * age)
		draw_circle(at, lerpf(9.0, 30.0, age), Color(Palette.WHITE, 0.6 * (1.0 - age) * minf(age * 8.0, 1.0)), true, -1.0, true)


func _draw_turtle() -> void:
	const SIZE: float = 74.0
	var middle: Vector2 = Vector2(-34.0, -20.0)
	var hop: float = absf(sin(_time * 5.0))
	draw_circle(middle + Vector2(0.0, 34.0), lerpf(30.0, 22.0, hop), Palette.SHADOW)
	draw_texture_rect(portrait, Rect2(middle - Vector2(SIZE * 0.5, SIZE * 0.5 + 16.0 * hop), Vector2(SIZE, SIZE)), false)
