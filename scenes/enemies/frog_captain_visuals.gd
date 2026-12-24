@tool
class_name FrogCaptainVisuals
extends FrogRaiderVisuals
## Draws Captain Longleap: a big golden frog with blue spots, a captain's hat and cannons on the raft. A bubble above
## shows what there is to win.

## The picture of what the captain fights with. Set by the ship.
var find_icon: Texture2D
## Whether it is seeing stars. Set by the ship.
var is_dizzy: bool = false
## Whether it is about to pounce. Set by the ship.
var is_crouching: bool = false

const BUBBLE_HEIGHT: float = 118.0
const BUBBLE_RADIUS: float = 25.0


func _ready() -> void:
	super()
	skin = Palette.FROG_CAPTAIN
	skin_light = Palette.FROG_CAPTAIN_SPOT
	skin_dark = Palette.FROG_CAPTAIN_DARK
	body_scale = 1.25


func _draw() -> void:
	# Trembling with strength before the jump.
	body_scale = 1.25 + (0.05 * sin(_time * 40.0) if is_crouching else 0.0)
	super()
	if is_dizzy:
		StarArt.draw_stars(self, 80.0, 45.0, _time)
	elif sink_progress <= 0.0 and leap_progress <= 0.0 and find_icon != null and not is_puzzled:
		_draw_bubble()


# Upright above the captain, whichever way it is facing.
func _draw_bubble() -> void:
	draw_set_transform(Vector2.ZERO, -global_rotation)
	var middle: Vector2 = Vector2(0.0, -BUBBLE_HEIGHT + 3.0 * sin(_time * 2.0))
	draw_colored_polygon(PackedVector2Array([middle + Vector2(-9.0, BUBBLE_RADIUS - 5.0), middle + Vector2(9.0, BUBBLE_RADIUS - 5.0), middle + Vector2(0.0, BUBBLE_RADIUS + 14.0)]), Palette.WOOD_DARK)
	draw_circle(middle, BUBBLE_RADIUS, Palette.SAIL, true, -1.0, true)
	draw_circle(middle, BUBBLE_RADIUS, Palette.WOOD_DARK, false, 3.0, true)
	var size: Vector2 = Vector2.ONE * BUBBLE_RADIUS * 1.45
	draw_texture_rect(find_icon, Rect2(middle - size * 0.5, size), false)
	draw_set_transform(Vector2.ZERO)


func _draw_raft() -> void:
	for side: float in [-1.0, 1.0]:
		var reload: float = left_reload if side < 0.0 else right_reload
		for x: float in [-26.0, -8.0, 10.0]:
			var muzzle: Vector2 = Vector2(x, (45.0 - 8.0 * (1.0 - reload)) * side)
			draw_line(Vector2(x, 16.0 * side), muzzle, Palette.IRON, 7.0, true)
			draw_circle(muzzle, 4.5, Palette.IRON, true, -1.0, true)
			draw_circle(muzzle, 2.2, Palette.INK)
	super()


# A captain's hat from above: a wide brim turned up at three sides, gold trim and a feather.
func _draw_hat() -> void:
	var brim: PackedVector2Array = PackedVector2Array([Vector2(37.0, 0.0), Vector2(26.0, 13.0), Vector2(8.0, 33.0), Vector2(4.0, 15.0), Vector2(1.0, 0.0), Vector2(4.0, -15.0), Vector2(8.0, -33.0), Vector2(26.0, -13.0)])
	_draw_shape(brim, Palette.NAVY_DARK, Palette.INK)
	draw_polyline(PackedVector2Array([Vector2(9.0, -28.0), Vector2(24.0, -11.0), Vector2(33.0, 0.0), Vector2(24.0, 11.0), Vector2(9.0, 28.0)]), Palette.GOLD, 2.5, true)
	_draw_shape(_ellipse(Vector2(15.0, 0.0), Vector2(10.0, 13.0)), Palette.NAVY, Palette.INK, 2.0)
	var flutter: float = sin(_time * 5.0) * 3.0
	draw_polyline(PackedVector2Array([Vector2(12.0, 12.0), Vector2(-2.0, 24.0), Vector2(-20.0, 30.0 + flutter)]), Palette.PIRATE_RED_DARK, 9.0, true)
	draw_polyline(PackedVector2Array([Vector2(12.0, 12.0), Vector2(-2.0, 24.0), Vector2(-20.0, 30.0 + flutter)]), Palette.PIRATE_RED, 6.0, true)
