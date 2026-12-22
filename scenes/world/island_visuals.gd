@tool
class_name IslandVisuals
extends Node2D
## Draws an island seen from above: shallow water, foam washing up the beach, sand, grass and
## palms. The island hands it the shoreline; everything else follows from that.

## How far the grass stays from the shore, as a share of the island's size.
@export_range(0.0, 1.0, 0.01) var beach_width: float = 0.3
## Room between two palms.
@export_range(20.0, 400.0, 5.0, "suffix:px") var palm_spacing: float = 105.0

## Room kept free of palms in the middle, for the chest.
@export_range(0.0, 400.0, 5.0, "suffix:px") var clearing: float = 80.0

## Whether a treasure chest stands in the middle, and whether it has been emptied.
var has_chest: bool = false:
	set(value):
		has_chest = value
		queue_redraw()
var is_chest_open: bool = false:
	set(value):
		is_chest_open = value
		queue_redraw()

## How far the shallow water reaches from the shore, waves included.
const SHALLOWS: float = 67.0

var _time: float = 0.0
var _shore: PackedVector2Array = PackedVector2Array()
var _grass: PackedVector2Array = PackedVector2Array()
var _palms: PackedVector2Array = PackedVector2Array()
var _pebbles: PackedVector2Array = PackedVector2Array()

# Switches this node's _process() off while the island is off the screen. A map has many
# islands, and redrawing them all every frame is slow.
@onready var _on_screen: VisibleOnScreenEnabler2D = $OnScreen


## Shows an island with this shoreline (points around (0, 0)). `art_seed` decides where the
## palms and pebbles go.
func show_island(shore: PackedVector2Array, art_seed: int) -> void:
	_shore = shore
	_grass = PackedVector2Array()
	for point: Vector2 in shore:
		_grass.append(point * (1.0 - beach_width))
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = art_seed
	_palms = _scatter(random, 40, 0.0, 0.8 - beach_width, palm_spacing)
	_pebbles = _scatter(random, 14, 1.03 - beach_width, 0.9, 30.0)
	var area: Rect2 = Rect2()
	for point: Vector2 in shore:
		area = area.expand(point)
	_on_screen.rect = area.grow(SHALLOWS)
	queue_redraw()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	queue_redraw()


# Tries `tries` random spots between two shares of the way from the middle to the shore, and
# keeps those that are at least `spacing` away from all earlier ones.
func _scatter(random: RandomNumberGenerator, tries: int, from: float, to: float, spacing: float) -> PackedVector2Array:
	var spots: PackedVector2Array = PackedVector2Array()
	for i: int in tries:
		var spot: Vector2 = _shore[random.randi() % _shore.size()] * random.randf_range(from, to)
		var is_free: bool = spot.length() >= clearing
		for other: Vector2 in spots:
			if other.distance_to(spot) < spacing:
				is_free = false
				break
		if is_free:
			spots.append(spot)
	return spots


func _draw() -> void:
	if _shore.is_empty():
		return
	var wash: float = sin(_time * 0.9)  # the waves washing up and back
	draw_colored_polygon(_grown(SHALLOWS - 5.0 + 5.0 * wash), Color(Palette.FOAM, 0.22))
	draw_colored_polygon(_grown(32.0 + 6.0 * wash), Color(Palette.FOAM, 0.35))
	draw_colored_polygon(_grown(7.0 + 5.0 * wash), Palette.WHITE)
	draw_colored_polygon(_grown(1.0 + 5.0 * wash), Palette.SAND_WET)
	draw_colored_polygon(_grown(-16.0), Palette.SAND)
	draw_colored_polygon(_grass, Palette.GRASS)
	for pebble: Vector2 in _pebbles:
		draw_circle(pebble, 4.5, Palette.SAND_WET, true, -1.0, true)
		draw_circle(pebble + Vector2(-1.0, -1.5), 2.0, Palette.WHITE, true, -1.0, true)
	if has_chest:
		_draw_chest()
	for i: int in _palms.size():
		PalmArt.draw_palm(self, _palms[i], i, _time)


# A wooden chest with gold bands, on a patch of sand. Open, it shows an empty inside.
func _draw_chest() -> void:
	draw_circle(Vector2.ZERO, 50.0, Palette.SAND, true, -1.0, true)
	draw_rect(Rect2(-25.0, -13.0, 60.0, 42.0), Palette.SHADOW)
	var box: Rect2 = Rect2(-30.0, -20.0, 60.0, 40.0)
	draw_rect(box, Palette.WOOD)
	if is_chest_open:
		draw_rect(box.grow(-6.0), Palette.WOOD_DARK)
		draw_rect(Rect2(-30.0, -38.0, 60.0, 16.0), Palette.WOOD)  # the lid, tipped back
		draw_rect(Rect2(-30.0, -38.0, 60.0, 16.0), Palette.WOOD_DARK, false, 3.0)
	else:
		draw_line(Vector2(-30.0, -2.0), Vector2(30.0, -2.0), Palette.WOOD_DARK, 3.0)
		for x: float in [-18.0, 18.0]:
			draw_line(Vector2(x, -20.0), Vector2(x, 20.0), Palette.GOLD, 6.0)
		draw_circle(Vector2(0.0, -1.0), 7.0, Palette.GOLD, true, -1.0, true)
		draw_circle(Vector2(0.0, -1.0), 7.0, Palette.GOLD_DARK, false, 2.0, true)
	draw_rect(box, Palette.WOOD_DARK, false, 3.0)


# The shoreline moved outward by `distance` pixels (inward if negative).
func _grown(distance: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in _shore:
		points.append(point + point.normalized() * distance)
	return points
