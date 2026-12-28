@tool
class_name Minimap
extends Control
## A round sea chart of the whole map: islands, crab ships, seagulls and Old Barnacle.
##
## It knows nothing about the game. show_map() gives it the islands once, at the start of a run,
## and show_ships() tells it every frame where the ships are. An island nobody has been near
## yet is only a question mark; a pale one has nothing left to give. A castaway's smoke can be
## seen from anywhere, and the sea chart shows the way to the Crab Admiral, so those islands are marked
## from the start.

const CHART_RADIUS: float = 92.0
const RIM: float = 5.0
## Islands are drawn a bit bigger than they are, or the small ones would be mere specks.
const ISLAND_SCALE: float = 1.5
## Gulls closer to the ship than this aren't drawn: they would cover its arrow, and up there on the screen
## nobody can miss them.
const MIN_GULL_DISTANCE: float = 13.0
## Everybody knows from the start where these are.
const KNOWN: Array[Landmark.Symbol] = [Landmark.Symbol.CASTAWAY, Landmark.Symbol.ADMIRAL]

var _map_radius: float = 4400.0
var _islands: Array[Island] = []
## The outlines of the islands we know, already in chart coordinates.
var _outlines: Dictionary[Island, PackedVector2Array] = {}
var _ship_position: Vector2 = Vector2.ZERO
var _ship_heading: float = -PI / 2.0
var _crab_positions: PackedVector2Array = PackedVector2Array()
var _gull_positions: PackedVector2Array = PackedVector2Array()
var _frog_positions: PackedVector2Array = PackedVector2Array()
var _whirlpool_position: Vector2 = Vector2.INF  # INF = there is none


## Starts a new chart for a round map with its middle at (0, 0).
func show_map(map_radius: float, islands: Array[Island]) -> void:
	_map_radius = map_radius
	_islands = islands
	_outlines.clear()
	queue_redraw()


## Marks a whirlpool, which everybody can see from the start.
func show_whirlpool(at: Vector2) -> void:
	_whirlpool_position = at
	queue_redraw()


## Shows where everyone is now, in world coordinates.
func show_ships(ship_position: Vector2, ship_heading: float, crab_positions: PackedVector2Array, gull_positions: PackedVector2Array, frog_positions: PackedVector2Array) -> void:
	_ship_position = ship_position
	_ship_heading = ship_heading
	_crab_positions = crab_positions
	_gull_positions = gull_positions
	_frog_positions = frog_positions
	queue_redraw()


# From a spot in the world to a spot on the chart. Everything shrinks by the same factor.
func _to_chart(world_position: Vector2) -> Vector2:
	return size * 0.5 + world_position * (CHART_RADIUS / _map_radius)


# The same for ships, which can be past the edge of the map: those stay on the rim.
func _to_chart_inside(world_position: Vector2) -> Vector2:
	return _to_chart(world_position.limit_length(_map_radius))


func _draw() -> void:
	var middle: Vector2 = size * 0.5
	draw_circle(middle + Vector2(0.0, 3.0), CHART_RADIUS + RIM, Color(0.0, 0.0, 0.0, 0.18))  # soft shadow
	draw_circle(middle, CHART_RADIUS + RIM, Palette.SAIL)
	draw_circle(middle, CHART_RADIUS + RIM, Palette.WOOD_DARK, false, 4.0, true)
	if _whirlpool_position.is_finite():
		_draw_whirlpool(_to_chart(_whirlpool_position))
	for island: Island in _islands:
		if island.is_discovered:
			_draw_island(island)
		elif not _get_symbol(island) in KNOWN:
			_draw_question_mark(_to_chart(island.position))
	for crab_position: Vector2 in _crab_positions:
		var at: Vector2 = _to_chart_inside(crab_position)
		draw_circle(at, 4.5, Palette.CRAB_DARK, true, -1.0, true)
		draw_circle(at, 3.0, Palette.CRAB, true, -1.0, true)
	for frog_position: Vector2 in _frog_positions:
		var frog_at: Vector2 = _to_chart_inside(frog_position)
		draw_circle(frog_at, 5.5, Palette.FROG_DARK, true, -1.0, true)
		draw_circle(frog_at, 4.0, Palette.FROG, true, -1.0, true)
	# These come after the crabs, or the guards would cover the marks.
	for island: Island in _islands:
		if _get_symbol(island) in KNOWN:
			_draw_symbol(_get_symbol(island), _to_chart(island.position))
	var ship_at: Vector2 = _to_chart_inside(_ship_position)
	for gull_position: Vector2 in _gull_positions:
		var gull_at: Vector2 = _to_chart_inside(gull_position)
		if gull_at.distance_to(ship_at) > MIN_GULL_DISTANCE:
			_draw_gull(gull_at)
	_draw_ship(ship_at)


func _draw_island(island: Island) -> void:
	if not _outlines.has(island):
		_outlines[island] = _make_outline(island)
	var outline: PackedVector2Array = _outlines[island]
	var symbol: Landmark.Symbol = _get_symbol(island)
	draw_colored_polygon(outline, Palette.SAIL_SHADE if symbol == Landmark.Symbol.NONE else Palette.GRASS)
	draw_polyline(outline + PackedVector2Array([outline[0]]), Palette.WOOD_DARK, 1.5, true)
	_draw_symbol(symbol, _to_chart(island.position))


func _get_symbol(island: Island) -> Landmark.Symbol:
	return island.landmark.get_symbol() if island.landmark != null else Landmark.Symbol.NONE


func _draw_symbol(symbol: Landmark.Symbol, at: Vector2) -> void:
	match symbol:
		Landmark.Symbol.TREASURE:  # a gold coin
			draw_circle(at, 3.5, Palette.GOLD_DARK, true, -1.0, true)
			draw_circle(at, 2.5, Palette.GOLD, true, -1.0, true)
		Landmark.Symbol.REPAIR:  # a white cross on blue
			draw_circle(at, 5.5, Palette.NAVY, true, -1.0, true)
			draw_line(at - Vector2(3.5, 0.0), at + Vector2(3.5, 0.0), Palette.WHITE, 2.0)
			draw_line(at - Vector2(0.0, 3.5), at + Vector2(0.0, 3.5), Palette.WHITE, 2.0)
		Landmark.Symbol.FORT:  # a red tower
			draw_rect(Rect2(at - Vector2(5.0, 5.0), Vector2(10.0, 10.0)), Palette.PIRATE_RED_DARK)
			draw_rect(Rect2(at - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), Palette.PIRATE_RED)
		Landmark.Symbol.HOME:
			_draw_home(at)
		Landmark.Symbol.CASTAWAY:  # an exclamation mark: help!
			draw_circle(at, 9.0, Palette.PIRATE_RED, true, -1.0, true)
			draw_circle(at, 9.0, Palette.WHITE, false, 2.0, true)
			draw_line(at + Vector2(0.0, -5.0), at + Vector2(0.0, 1.0), Palette.WHITE, 3.0, true)
			draw_circle(at + Vector2(0.0, 4.5), 1.8, Palette.WHITE, true, -1.0, true)
		Landmark.Symbol.ADMIRAL:
			CrownArt.draw_crown(self, at, 9.0)
		Landmark.Symbol.CAMP:  # X marks the spot
			for arm: Vector2 in [Vector2(5.0, 5.0), Vector2(5.0, -5.0)]:
				draw_line(at - arm, at + arm, Palette.PIRATE_RED_DARK, 5.5, true)
			for arm: Vector2 in [Vector2(4.5, 4.5), Vector2(4.5, -4.5)]:
				draw_line(at - arm, at + arm, Palette.PIRATE_RED, 3.0, true)


# The island's own shoreline, shrunk. Every third point is plenty at this size.
func _make_outline(island: Island) -> PackedVector2Array:
	var outline: PackedVector2Array = PackedVector2Array()
	var shore: PackedVector2Array = island.get_shore()
	for i: int in range(0, shore.size(), 3):
		outline.append(_to_chart(island.position + shore[i] * ISLAND_SCALE))
	return outline


func _draw_question_mark(at: Vector2) -> void:
	const FONT_SIZE: int = 17
	var font: Font = get_theme_default_font()
	var text_size: Vector2 = font.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE)
	# Text is placed by its baseline, so move it down by a bit less than half its height.
	draw_string(font, at + Vector2(-text_size.x * 0.5, text_size.y * 0.28), "?", HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, Palette.WOOD_DARK)


# A little pirate flag for the harbour.
func _draw_home(at: Vector2) -> void:
	var top: Vector2 = at + Vector2(0.0, -13.0)
	draw_colored_polygon(PackedVector2Array([top, top + Vector2(11.0, 4.0), top + Vector2(0.0, 8.0)]), Palette.PIRATE_RED)
	draw_line(at, top, Palette.WOOD_DARK, 2.0, true)
	draw_circle(at, 2.5, Palette.WOOD_DARK, true, -1.0, true)


# A dark hole with two arms winding into it.
func _draw_whirlpool(at: Vector2) -> void:
	const POINTS: int = 14
	draw_circle(at, 11.0, Palette.WHIRLPOOL, true, -1.0, true)
	draw_circle(at, 4.0, Palette.WHIRLPOOL_DEEP, true, -1.0, true)
	for start: float in [0.0, PI]:
		var arm: PackedVector2Array = PackedVector2Array()
		for i: int in POINTS:
			var share: float = float(i) / (POINTS - 1)
			arm.append(at + Vector2.from_angle(start + share * PI * 1.3) * lerpf(10.0, 2.5, share))
		draw_polyline(arm, Palette.WHITE, 1.8, true)


# Two raised wings, the way everybody draws a gull far away.
func _draw_gull(at: Vector2) -> void:
	var wings: PackedVector2Array = PackedVector2Array()
	for corner: Vector2 in [Vector2(-6.5, -1.5), Vector2(-3.5, -4.0), Vector2(0.0, 0.0), Vector2(3.5, -4.0), Vector2(6.5, -1.5)]:
		wings.append(at + corner)
	draw_polyline(wings, Palette.INK, 4.5, true)
	draw_polyline(wings, Palette.WHITE, 2.0, true)


# An arrowhead pointing where the ship is heading.
func _draw_ship(at: Vector2) -> void:
	var arrow: PackedVector2Array = PackedVector2Array()
	for corner: Vector2 in [Vector2(9.0, 0.0), Vector2(-6.0, -6.0), Vector2(-3.0, 0.0), Vector2(-6.0, 6.0)]:
		arrow.append(at + corner.rotated(_ship_heading))
	draw_colored_polygon(arrow, Palette.SHELL)
	arrow.append(arrow[0])
	draw_polyline(arrow, Palette.INK, 1.5, true)
