@tool
class_name CoconutThrowerVisuals
extends CrabOnFootVisuals
## Draws a coconut thrower: a crab with a blue headscarf and a coconut in its claws, which it lifts over its
## head before the throw.

## Whether it holds a coconut. Set by the thrower.
var has_coconut: bool = true


func _draw_arms() -> void:
	# From in front of the crab to over its head. Higher up is closer to us, so bigger.
	var coconut: Vector2 = Vector2(lerpf(23.0, -4.0, wind_up), 0.0)
	var size: float = 1.0 + 0.35 * wind_up
	for side: float in [-1.0, 1.0]:
		var claw: Vector2 = coconut + Vector2(-2.0, (9.0 if has_coconut else 13.0) * side * size)
		draw_line(Vector2(5.0, 13.0 * side), claw, Palette.CRAB_DARK, 5.0, true)
		_draw_disc(claw, 5.5, Palette.CRAB)
	if has_coconut:
		CoconutVisuals.draw_coconut(self, coconut, 8.5 * size, 0.0)


func _draw_hat() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(-9.0, 0.0), Vector2(-21.0, -8.0), Vector2(-18.0, 0.0), Vector2(-21.0, 7.0)]), Palette.NAVY_DARK)
	draw_circle(Vector2(-2.0, 0.0), 10.0, Palette.NAVY, true, -1.0, true)
	draw_circle(Vector2(-2.0, 0.0), 10.0, Palette.NAVY_DARK, false, 1.8, true)
	for spot: Vector2 in [Vector2(-6.0, -4.0), Vector2(1.0, -5.0), Vector2(-2.0, 1.0), Vector2(-6.0, 6.0), Vector2(3.0, 4.0)]:
		draw_circle(spot, 1.4, Palette.WHITE, true, -1.0, true)
