class_name StarArt
extends RefCounted
## Draws little stars: over the head of somebody who is dizzy, or one by one.


## Draws a ring of them on `canvas`, `height` pixels up the screen from its middle, whichever way it is turned.
static func draw_stars(canvas: Node2D, height: float, width: float, time: float) -> void:
	const STARS: int = 4
	var turned: float = -canvas.global_rotation
	for i: int in STARS:
		var angle: float = time * 5.0 + TAU * i / STARS
		var at: Vector2 = Vector2(cos(angle) * width, sin(angle) * width * 0.3 - height).rotated(turned)
		draw_star(canvas, at, 8.0, Palette.GOLD, angle)


## Draws a single star with five points.
static func draw_star(canvas: CanvasItem, at: Vector2, radius: float, color: Color = Palette.GOLD, angle: float = -PI / 2.0) -> void:
	if radius < 1.0:
		return  # too small to see, and too small for Godot to fill
	var star: PackedVector2Array = PackedVector2Array()
	for corner: int in 10:
		star.append(at + Vector2.from_angle(TAU * corner / 10.0 + angle) * radius * (1.0 if corner % 2 == 0 else 0.44))
	canvas.draw_colored_polygon(star, color)
	star.append(star[0])
	canvas.draw_polyline(star, Palette.WOOD_DARK, 1.5, true)
