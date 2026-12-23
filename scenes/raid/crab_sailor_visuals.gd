@tool
class_name CrabSailorVisuals
extends CrabOnFootVisuals
## Draws a crab sailor: a round crab with a sailor's cap and a cutlass.

## The cutlass goes from the claw to the tip, measured from the crab's middle.
const HAND: float = 19.0
const TIP: float = 52.0
## How wide the red warning on the ground is, to both sides.
const WARNING_ARC: float = 1.05

## How far the blow will reach. Set by the sailor.
var warning_reach: float = TIP

var _blade_angle: float = -1.0
var _sweep_start: float = -1.0
var _trail: float = 0.0


## Where the cutlass points, where its sweep began, and how much of the trail in between to show (0 to 1).
func show_blade(angle: float, sweep_start: float, trail: float) -> void:
	_blade_angle = angle
	_sweep_start = sweep_start
	_trail = trail


# Where the blow will land. It fills up while the crab winds up.
func _draw_on_ground() -> void:
	if wind_up <= 0.0:
		return
	var slice: PackedVector2Array = PackedVector2Array([Vector2.ZERO])
	var filled: PackedVector2Array = PackedVector2Array([Vector2.ZERO])
	for i: int in 13:
		var way: Vector2 = Vector2.from_angle(lerpf(-WARNING_ARC, WARNING_ARC, i / 12.0))
		slice.append(way * warning_reach)
		filled.append(way * maxf(warning_reach * wind_up, 1.0))
	draw_colored_polygon(slice, Color(Palette.PIRATE_RED, 0.18))
	draw_colored_polygon(filled, Color(Palette.PIRATE_RED, 0.25))


func _draw_arms() -> void:
	BladeArt.draw_trail(self, _sweep_start, _blade_angle, HAND, TIP, _trail)
	_draw_claw(-signf(_blade_angle))
	BladeArt.draw_blade(self, _blade_angle, HAND, TIP)
	_draw_disc(Vector2.from_angle(_blade_angle) * HAND, 6.0, Palette.CRAB)


# The free claw, snapping.
func _draw_claw(side: float) -> void:
	if side == 0.0:
		side = 1.0
	var palm: Vector2 = Vector2(15.0, 16.0 * side)
	var open: float = 0.35 + 0.2 * sin(_time * 5.0)
	draw_line(Vector2(7.0, 11.0 * side), palm, Palette.CRAB_DARK, 5.0, true)
	for tip: float in [-1.0, 1.0]:
		draw_line(palm, palm + Vector2.from_angle(open * tip) * 10.0, Palette.CRAB_DARK, 6.0, true)
		draw_line(palm, palm + Vector2.from_angle(open * tip) * 9.0, Palette.CRAB, 3.5, true)
	_draw_disc(palm, 6.0, Palette.CRAB)


func _draw_hat() -> void:
	_draw_disc(Vector2(-2.0, 0.0), 10.0, Palette.WHITE)
	draw_circle(Vector2(-2.0, 0.0), 10.0, Palette.NAVY, false, 3.0, true)
	draw_circle(Vector2(-2.0, 0.0), 3.0, Palette.PIRATE_RED, true, -1.0, true)
