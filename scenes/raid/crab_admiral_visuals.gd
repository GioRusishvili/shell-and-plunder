@tool
class_name CrabAdmiralVisuals
extends CrabSailorVisuals
## Draws the Crab Admiral on foot: a big crab with golden epaulettes and the largest hat of the whole navy. The red
## lane of a charge, dizzy stars and angry steam are drawn here as well.

## How wide the lane is, to both sides. Set by the admiral.
var lane_radius: float = 30.0
## Set by the admiral.
var is_dizzy: bool = false
var is_furious: bool = false

var _lane_progress: float = 0.0
var _lane_length: float = 0.0


## Shows where a charge will go. `progress` goes from 0 to 1; with a length of 0 there is no lane.
func show_lane(progress: float, length: float) -> void:
	_lane_progress = progress
	_lane_length = length


func _draw() -> void:
	super()
	if is_out:
		return
	var up: float = -global_rotation
	if is_dizzy:
		_draw_stars(Vector2(0.0, -46.0).rotated(up))
	elif is_furious:
		_draw_steam(up)


func _draw_on_ground() -> void:
	super()
	if _lane_length <= 0.0:
		return
	draw_rect(Rect2(0.0, -lane_radius, _lane_length, lane_radius * 2.0), Color(Palette.PIRATE_RED, 0.18))
	draw_rect(Rect2(0.0, -lane_radius, _lane_length * _lane_progress, lane_radius * 2.0), Color(Palette.PIRATE_RED, 0.28))
	for side: float in [-1.0, 1.0]:
		draw_line(Vector2(0.0, lane_radius * side), Vector2(_lane_length, lane_radius * side), Color(Palette.PIRATE_RED, 0.8), 2.5, true)


# A two-cornered hat across the head, with a golden rim and a crown on it.
func _draw_hat() -> void:
	for side: float in [-1.0, 1.0]:
		_draw_disc(Vector2(-3.0, 12.5 * side), 5.0, Palette.GOLD)
	var hat: PackedVector2Array = PackedVector2Array([Vector2(8.0, 0.0), Vector2(3.0, 11.0), Vector2(-3.0, 19.0), Vector2(-9.0, 9.0), Vector2(-9.0, -9.0), Vector2(-3.0, -19.0), Vector2(3.0, -11.0)])
	draw_colored_polygon(hat, Palette.NAVY_DARK)
	hat.append(hat[0])
	draw_polyline(hat, Palette.GOLD, 2.0, true)
	CrownArt.draw_crown(self, Vector2(-1.5, 0.0), 6.0)


# Little stars going round over the head: now is the time.
func _draw_stars(middle: Vector2) -> void:
	const STARS: int = 4
	for i: int in STARS:
		var angle: float = _time * 5.0 + TAU * i / STARS
		var at: Vector2 = middle + (Vector2(cos(angle) * 26.0, sin(angle) * 8.0)).rotated(-global_rotation)
		var star: PackedVector2Array = PackedVector2Array()
		for corner: int in 10:
			star.append(at + Vector2.from_angle(TAU * corner / 10.0 + angle) * (8.0 if corner % 2 == 0 else 3.5))
		draw_colored_polygon(star, Palette.GOLD)
		star.append(star[0])
		draw_polyline(star, Palette.WOOD_DARK, 1.5, true)


func _draw_steam(up: float) -> void:
	for i: int in 6:
		var age: float = fposmod(_time * 1.3 + i / 6.0, 1.0)
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var at: Vector2 = Vector2(side * (14.0 + 20.0 * age), -18.0 - 26.0 * age).rotated(up)
		draw_circle(at, lerpf(3.0, 8.0, age), Color(Palette.WHITE, 0.7 * (1.0 - age)), true, -1.0, true)
