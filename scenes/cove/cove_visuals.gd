@tool
class_name CoveVisuals
extends Node2D
## Draws the home cove seen from above: a sandy bay with palms, a hut and a wooden pier.
## The sea underneath is the same Ocean scene the game uses. (0, 0) is the screen's middle.

const PIER: Rect2 = Rect2(-480.0, 96.0, 400.0, 46.0)
const HUT_CENTER: Vector2 = Vector2(-545.0, -40.0)
const PALMS: Array[Vector2] = [Vector2(-505.0, -215.0), Vector2(-408.0, -338.0), Vector2(-590.0, 235.0), Vector2(-450.0, 320.0)]
## The land runs far past the screen, so no window shape shows its end.
const LAND_EXTENT: float = 1400.0

var _time: float = 0.0
var _shoreline: PackedVector2Array = PackedVector2Array()
var _land: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	var y: float = -LAND_EXTENT
	while y <= LAND_EXTENT:
		_shoreline.append(Vector2(_shore_x(y), y))
		y += 20.0
	_land = _shoreline.duplicate()
	_land.append(Vector2(-4000.0, LAND_EXTENT))
	_land.append(Vector2(-4000.0, -LAND_EXTENT))


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	queue_redraw()


# Where the sand meets the water at height `y`: a wavy line that curls round at the top and
# bottom to make a bay.
func _shore_x(y: float) -> float:
	var curl: float = (y / 360.0) * (y / 360.0) * 170.0
	return -420.0 + 34.0 * sin(y * 0.011 + 0.6) + 12.0 * sin(y * 0.031) + curl


func _draw() -> void:
	var wash: float = sin(_time * 0.9)  # the waves washing up and back
	# The same land shape drawn over and over, each time shifted a bit further inland.
	_draw_land(78.0 + 5.0 * wash, Color(Palette.FOAM, 0.22))
	_draw_land(38.0 + 7.0 * wash, Color(Palette.FOAM, 0.35))
	_draw_land(7.0 * wash + 6.0, Palette.WHITE)
	_draw_land(7.0 * wash, Palette.SAND_WET)
	_draw_land(-20.0, Palette.SAND)
	_draw_beach_things()
	_draw_pier()
	_draw_hut()
	for i: int in PALMS.size():
		_draw_palm(PALMS[i], i)


func _draw_land(shift: float, color: Color) -> void:
	draw_set_transform(Vector2(shift, 0.0))
	draw_colored_polygon(_land, color)
	draw_set_transform(Vector2.ZERO)


func _draw_beach_things() -> void:
	# A starfish, a few pebbles and shells.
	var star: PackedVector2Array = PackedVector2Array()
	for i: int in 10:
		star.append(Vector2(-478.0, 215.0) + Vector2.from_angle(TAU * i / 10.0 + 0.3) * (13.0 if i % 2 == 0 else 6.0))
	draw_colored_polygon(star, Palette.CRAB)
	for pebble: Vector2 in [Vector2(-470.0, -120.0), Vector2(-458.0, -112.0), Vector2(-520.0, 175.0), Vector2(-400.0, -270.0), Vector2(-610.0, 120.0)]:
		draw_circle(pebble, 4.5, Palette.SAND_WET, true, -1.0, true)
		draw_circle(pebble + Vector2(-1.0, -1.5), 2.0, Palette.WHITE, true, -1.0, true)


func _draw_pier() -> void:
	draw_rect(Rect2(PIER.position + Vector2(6.0, 12.0), PIER.size), Palette.SHADOW)
	draw_rect(PIER, Palette.WOOD)
	var x: float = PIER.position.x
	while x < PIER.end.x - 1.0:
		draw_line(Vector2(x, PIER.position.y), Vector2(x, PIER.end.y), Palette.WOOD_DARK, 2.0)
		x += 20.0
	draw_rect(PIER, Palette.WOOD_DARK, false, 4.0)
	for post_x: float in [-380.0, -240.0, -92.0]:
		for post_y: float in [PIER.position.y, PIER.end.y]:
			draw_circle(Vector2(post_x, post_y), 9.0, Palette.WOOD_DARK, true, -1.0, true)
			draw_circle(Vector2(post_x, post_y), 5.5, Palette.WOOD, true, -1.0, true)
	# A rope from the pier to Old Barnacle's deck.
	draw_polyline(PackedVector2Array([Vector2(-240.0, 96.0), Vector2(-233.0, 74.0), Vector2(-222.0, 52.0)]), Palette.SAIL_SHADE, 4.0, true)
	# Crates and a barrel waiting to be loaded.
	for crate: Rect2 in [Rect2(-452.0, 60.0, 34.0, 34.0), Rect2(-448.0, 28.0, 28.0, 28.0)]:
		draw_rect(Rect2(crate.position + Vector2(4.0, 6.0), crate.size), Palette.SHADOW)
		draw_rect(crate, Palette.WOOD)
		draw_line(crate.position, crate.end, Palette.WOOD_DARK, 3.0, true)
		draw_rect(crate, Palette.WOOD_DARK, false, 3.0)
	draw_circle(Vector2(-130.0, 119.0), 14.0, Palette.WOOD_DARK, true, -1.0, true)
	draw_circle(Vector2(-130.0, 119.0), 10.0, Palette.WOOD, true, -1.0, true)


# The shipwright's hut: a thatched roof seen from above, with a pirate flag on top.
func _draw_hut() -> void:
	var half: Vector2 = Vector2(58.0, 66.0)
	draw_rect(Rect2(HUT_CENTER - half + Vector2(8.0, 12.0), half * 2.0), Palette.SHADOW)
	var ridge_top: Vector2 = HUT_CENTER + Vector2(0.0, -30.0)
	var ridge_bottom: Vector2 = HUT_CENTER + Vector2(0.0, 30.0)
	var corners: Array[Vector2] = [HUT_CENTER - half, HUT_CENTER + Vector2(half.x, -half.y), HUT_CENTER + half, HUT_CENTER + Vector2(-half.x, half.y)]
	draw_colored_polygon(PackedVector2Array([corners[0], ridge_top, ridge_bottom, corners[3]]), Palette.SAIL)
	draw_colored_polygon(PackedVector2Array([corners[1], ridge_top, ridge_bottom, corners[2]]), Palette.SAIL_SHADE)
	draw_colored_polygon(PackedVector2Array([corners[0], corners[1], ridge_top]), Palette.SAIL_SHADE)
	draw_colored_polygon(PackedVector2Array([corners[3], corners[2], ridge_bottom]), Palette.SAIL_SHADE)
	for corner: Vector2 in [corners[0], corners[1]]:
		draw_line(corner, ridge_top, Palette.WOOD, 3.0, true)
	for corner: Vector2 in [corners[2], corners[3]]:
		draw_line(corner, ridge_bottom, Palette.WOOD, 3.0, true)
	draw_line(ridge_top, ridge_bottom, Palette.WOOD, 4.0, true)
	draw_rect(Rect2(HUT_CENTER - half, half * 2.0), Palette.WOOD_DARK, false, 4.0)
	var flutter: float = 3.0 * sin(_time * 5.0)
	draw_colored_polygon(PackedVector2Array([ridge_top, ridge_top + Vector2(34.0, 4.0 + flutter), ridge_top + Vector2(0.0, 16.0)]), Palette.PIRATE_RED)
	draw_circle(ridge_top, 4.5, Palette.WOOD_DARK, true, -1.0, true)


func _draw_palm(at: Vector2, index: int) -> void:
	var sway: float = 0.06 * sin(_time * 0.8 + index * 1.7)
	for layer: int in 2:  # a shadow first, then the leaves
		for i: int in 7:
			var angle: float = TAU * i / 7.0 + index * 0.9 + sway
			var leaf: PackedVector2Array = _leaf(at + (Vector2(10.0, 14.0) if layer == 0 else Vector2.ZERO), angle)
			if layer == 0:
				draw_colored_polygon(leaf, Palette.SHADOW)
				continue
			draw_colored_polygon(leaf, Palette.LEAF if i % 2 == 0 else Palette.SHELL)
			leaf.append(leaf[0])
			draw_polyline(leaf, Palette.TURTLE_OUTLINE, 2.0, true)
			draw_line(at, at + Vector2.from_angle(angle) * 54.0, Palette.TURTLE_OUTLINE, 1.5, true)
	for i: int in 3:
		draw_circle(at + Vector2.from_angle(TAU * i / 3.0) * 6.0, 6.0, Palette.WOOD_DARK, true, -1.0, true)


# A pointed leaf, 64 px long, growing out of `at`.
func _leaf(at: Vector2, angle: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in 9:
		var t: float = i / 8.0
		points.append(at + Vector2(64.0 * t, -11.0 * sin(PI * pow(t, 0.8))).rotated(angle))
	for i: int in range(7, 0, -1):
		var t: float = i / 8.0
		points.append(at + Vector2(64.0 * t, 11.0 * sin(PI * pow(t, 0.8))).rotated(angle))
	return points
