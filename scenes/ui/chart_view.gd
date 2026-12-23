@tool
class_name ChartView
extends Control
## The sea chart that leads to the Crab Admiral, torn into three pieces. The ones that are still missing are
## only shadows with a question mark. It fits itself into whatever size it gets.

## The drawing is made for this size, then stretched.
const PAPER: Vector2 = Vector2(240.0, 144.0)
const PIECE: float = 80.0
## The tears between the pieces: how far they swing to the side on the way down.
const TEAR: Array[float] = [0.0, 7.0, -5.0, 6.0, -7.0, 4.0, 0.0]

## How many pieces are found, from left to right.
@export_range(0, 3, 1) var pieces: int = 1:
	set(value):
		pieces = value
		queue_redraw()


func _draw() -> void:
	var stretch: float = minf(size.x / PAPER.x, size.y / PAPER.y)
	draw_set_transform((size - PAPER * stretch) * 0.5, 0.0, Vector2.ONE * stretch)
	for i: int in 3:
		var outline: PackedVector2Array = _make_outline(i)
		if i < pieces:
			var shadow: PackedVector2Array = PackedVector2Array()
			for point: Vector2 in outline:
				shadow.append(point + Vector2(3.0, 5.0))
			draw_colored_polygon(shadow, Palette.SHADOW)
			draw_colored_polygon(outline, Palette.SAIL)
		else:
			draw_colored_polygon(outline, Color(Palette.INK, 0.35))
	if pieces > 0:
		_draw_start()
	if pieces > 1:
		_draw_compass(Vector2(112.0, 38.0))
	if pieces > 2:
		_draw_island(Vector2(200.0, 52.0))
	_draw_route()
	for i: int in 3:
		var outline: PackedVector2Array = _make_outline(i)
		outline.append(outline[0])
		draw_polyline(outline, Palette.WOOD_DARK if i < pieces else Color(Palette.WHITE, 0.5), 3.0, true)
		if i >= pieces:
			_draw_question_mark(Vector2(PIECE * (i + 0.5), PAPER.y * 0.5))
	draw_set_transform(Vector2.ZERO)


# Straight on the outside, torn where a neighbour belongs.
func _make_outline(piece: int) -> PackedVector2Array:
	const GAP: float = 1.5
	var outline: PackedVector2Array = PackedVector2Array()
	for i: int in TEAR.size():
		var swing: float = TEAR[i] + GAP if piece > 0 else 0.0
		outline.append(Vector2(PIECE * piece + swing, PAPER.y * i / (TEAR.size() - 1)))
	for i: int in range(TEAR.size() - 1, -1, -1):
		var swing: float = TEAR[i] - GAP if piece < 2 else 0.0
		outline.append(Vector2(PIECE * (piece + 1) + swing, PAPER.y * i / (TEAR.size() - 1)))
	return outline


# The harbour, with a pirate flag.
func _draw_start() -> void:
	var middle: Vector2 = Vector2(30.0, 108.0)
	draw_circle(middle, 15.0, Palette.GRASS, true, -1.0, true)
	draw_circle(middle, 15.0, Palette.WOOD_DARK, false, 2.0, true)
	var top: Vector2 = middle + Vector2(0.0, -24.0)
	draw_line(middle, top, Palette.WOOD_DARK, 2.5, true)
	draw_colored_polygon(PackedVector2Array([top, top + Vector2(16.0, 6.0), top + Vector2(0.0, 12.0)]), Palette.PIRATE_RED)


func _draw_compass(middle: Vector2) -> void:
	draw_circle(middle, 16.0, Palette.WOOD, false, 2.0, true)
	for i: int in 4:
		var tip: Vector2 = Vector2.UP.rotated(TAU * i / 4.0)
		var side: Vector2 = tip.orthogonal() * 4.5
		draw_colored_polygon(PackedVector2Array([middle + tip * 21.0, middle + side, middle - side]), Palette.PIRATE_RED if i == 0 else Palette.WOOD_DARK)


func _draw_island(middle: Vector2) -> void:
	var shore: PackedVector2Array = PackedVector2Array()
	for i: int in 14:
		shore.append(middle + Vector2.from_angle(TAU * i / 14.0) * (27.0 + 4.0 * sin(i * 2.3)))
	draw_colored_polygon(shore, Palette.GRASS)
	shore.append(shore[0])
	draw_polyline(shore, Palette.WOOD_DARK, 2.5, true)
	CrownArt.draw_crown(self, middle, 14.0)


# Dashes from the harbour to the island. Only those on a piece we have.
func _draw_route() -> void:
	const DASHES: int = 13
	for i: int in DASHES:
		var share: float = float(i) / (DASHES - 1)
		var at: Vector2 = Vector2(52.0, 112.0).bezier_interpolate(Vector2(110.0, 140.0), Vector2(130.0, 60.0), Vector2(168.0, 66.0), share)
		var ahead: Vector2 = Vector2(52.0, 112.0).bezier_interpolate(Vector2(110.0, 140.0), Vector2(130.0, 60.0), Vector2(168.0, 66.0), share + 0.03)
		if floori(at.x / PIECE) < pieces:
			draw_line(at, at + at.direction_to(ahead) * 6.0, Palette.PIRATE_RED, 3.0, true)


func _draw_question_mark(middle: Vector2) -> void:
	const FONT_SIZE: int = 52
	var font: Font = get_theme_default_font()
	var text_size: Vector2 = font.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE)
	draw_string(font, middle + Vector2(-text_size.x * 0.5, text_size.y * 0.28), "?", HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, Color(Palette.WHITE, 0.75))
