@tool
class_name CrabAdmiralVisuals
extends CrabSailorVisuals
## Draws the Crab Admiral on foot: a big crab with golden epaulettes and the largest hat of the whole navy. The red
## lane of a charge, dizzy stars and angry steam are drawn here as well.

## How wide the lane is, to both sides. Set by the admiral.
var lane_radius: float = 30.0
## Set by the admiral.
var is_dizzy: bool = false
## How far the blade reaches in a spin. Set by the admiral.
var ring_radius: float = 84.0
## 0: no spin. Up to 1: the warning before it. 1: spinning. Set by the admiral.
var ring: float = 0.0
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
		StarArt.draw_stars(self, 46.0, 26.0, _time)
	elif is_furious:
		_draw_steam(up)


func _draw_on_ground() -> void:
	super()
	if ring > 0.0:
		draw_circle(Vector2.ZERO, ring_radius, Color(Palette.PIRATE_RED, 0.18), true, -1.0, true)
		draw_circle(Vector2.ZERO, ring_radius * ring, Color(Palette.PIRATE_RED, 0.25), true, -1.0, true)
		draw_circle(Vector2.ZERO, ring_radius, Color(Palette.PIRATE_RED, 0.9), false, 3.0, true)
	if ring >= 1.0:
		for i: int in 3:  # streaks that show how fast it goes round
			var from: float = TAU * i / 3.0
			draw_arc(Vector2.ZERO, ring_radius - 8.0 - 14.0 * i, from - 1.4, from, 14, Color(Palette.WHITE, 0.75), 4.0, true)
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
	if not is_out:  # it flies away: see FlyingCrown
		CrownArt.draw_crown(self, Vector2(-1.5, 0.0), 6.0)


func _draw_steam(up: float) -> void:
	for i: int in 6:
		var age: float = fposmod(_time * 1.3 + i / 6.0, 1.0)
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var at: Vector2 = Vector2(side * (14.0 + 20.0 * age), -18.0 - 26.0 * age).rotated(up)
		draw_circle(at, lerpf(3.0, 8.0, age), Color(Palette.WHITE, 0.7 * (1.0 - age)), true, -1.0, true)
