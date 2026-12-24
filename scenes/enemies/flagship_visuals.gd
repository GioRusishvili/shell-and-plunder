@tool
class_name FlagshipVisuals
extends CrabShipVisuals
## Draws the Crab Admiral's flagship: a giant dark-red crab with five cannons on each side, two masts and a cabin at
## the stern, from whose roof the admiral gives orders.
##
## Claws, eyes and sails are those of the small crab ships, only drawn bigger and in another place.

const BODY_RADII: Vector2 = Vector2(132.0, 94.0)
const BIG_DECK: Rect2 = Rect2(-100.0, -54.0, 186.0, 108.0)
const BIG_CANNON_XS: Array[float] = [-76.0, -38.0, 0.0, 38.0, 76.0]  # keep in step with the batteries' spacing
const CABIN: Rect2 = Rect2(-122.0, -40.0, 62.0, 80.0)
const MARK_HEIGHT: float = 135.0
const MORTAR: Vector2 = Vector2(96.0, 0.0)  # keep in step with the Mortar node
## Where the deck burns, most important first.
const HOLES: Array[Vector2] = [Vector2(8.0, 30.0), Vector2(-52.0, -28.0), Vector2(70.0, -26.0), Vector2(-20.0, 8.0)]

## How battered it looks: 0 not at all, 1 smoking, 2 on fire. Set by the ship.
var damage_shown: int = 0
## Whether it is beaten, and nobody gives orders on the cabin roof any more. Set by the ship.
var is_abandoned: bool = false

var _hull: Transform2D = Transform2D.IDENTITY  # bobbing, recoil and sinking, for the whole ship


func _draw() -> void:
	var sink: float = sink_progress * sink_progress
	var size: float = (1.0 + 0.01 * sin(_time * 1.6)) * lerpf(1.0, 0.6, sink)
	_hull = Transform2D(sink * 0.5, Vector2.ONE * size, 0.0, _kick)
	_place_part(Vector2.ZERO, 1.0)
	draw_colored_polygon(_ellipse(Vector2(6.0, 12.0), BODY_RADII + Vector2(26.0, 34.0)), Palette.SHADOW)
	_draw_big_legs()
	_place_part(Vector2(56.0, 0.0), 1.75)
	_draw_claws()
	_place_part(Vector2.ZERO, 1.0)
	_draw_shape(_ellipse(Vector2.ZERO, BODY_RADII), shell_color, Palette.PIRATE_RED_DARK, 5.0)
	for i: int in 14:
		draw_circle(Vector2.from_angle(TAU * (i + 0.5) / 14.0) * (BODY_RADII - Vector2(16.0, 14.0)), 5.0, Palette.CRAB_LIGHT, true, -1.0, true)
	_draw_big_deck()
	_draw_big_cannons()
	_place_part(Vector2(42.0, 0.0), 1.7)
	_draw_eyes()
	for mast_x: float in [-22.0, 48.0]:
		_place_part(Vector2(mast_x, 0.0), 1.6)
		_draw_sail()
	_place_part(Vector2.ZERO, 1.0)
	_draw_mortar()
	_draw_cabin()
	if not is_abandoned:
		_draw_admiral(CABIN.get_center())
	if sink_progress <= 0.0:
		for i: int in damage_shown * 2:
			_draw_fire(HOLES[i], i)
	draw_set_transform(Vector2.ZERO)
	if sink_progress > 0.0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * 2.2)
		_draw_bubbles()
		draw_set_transform(Vector2.ZERO)
	elif is_puzzled:
		MarkArt.draw_mark(self, "?", MARK_HEIGHT, _time)
	elif _alarm_time_left > 0.0:
		MarkArt.draw_mark(self, "!", MARK_HEIGHT, _time)


func _is_dizzy() -> bool:
	return is_abandoned or super()


# From here on, everything is drawn around this spot on the ship, and this much bigger.
func _place_part(at: Vector2, magnified: float) -> void:
	draw_set_transform_matrix(_hull * Transform2D(0.0, Vector2.ONE * magnified, 0.0, at))


func _draw_big_legs() -> void:
	for side: float in [-1.0, 1.0]:
		for i: int in 4:
			var base: Vector2 = Vector2(62.0 - i * 42.0, 78.0 * side)
			var swing: float = sin(_paddle_phase * 0.7 + i * 1.2) * lerpf(0.12, 0.35, speed_ratio)
			var knee: Vector2 = base + Vector2(-0.2, side).normalized().rotated(swing * side) * 38.0
			var foot: Vector2 = knee + Vector2(-0.9, side * 0.5).normalized().rotated(swing * side) * 30.0
			_draw_limb(PackedVector2Array([base, knee, foot]), 18.0, Palette.PIRATE_RED_DARK)
			_draw_limb(PackedVector2Array([base, knee, foot]), 11.0, shell_color)


func _draw_big_deck() -> void:
	_draw_shape(_rounded_rect(BIG_DECK, 22.0), Palette.WOOD, Palette.WOOD_DARK, 4.0)
	for i: int in range(-2, 3):
		draw_line(Vector2(BIG_DECK.position.x + 6.0, i * 18.0), Vector2(BIG_DECK.end.x - 6.0, i * 18.0), Palette.WOOD_DARK, 1.5, true)


func _draw_big_cannons() -> void:
	for side: float in [-1.0, 1.0]:
		var reload: float = left_reload if side < 0.0 else right_reload
		var muzzle_y: float = (88.0 - 14.0 * (1.0 - reload)) * side  # pulled in while reloading
		for x: float in BIG_CANNON_XS:
			draw_line(Vector2(x, 44.0 * side), Vector2(x, muzzle_y), Palette.IRON, 11.0, true)
			draw_circle(Vector2(x, muzzle_y), 7.0, Palette.IRON, true, -1.0, true)
			draw_circle(Vector2(x, muzzle_y), 3.6, Palette.INK, true, -1.0, true)


# A short, fat barrel pointing at the sky.
func _draw_mortar() -> void:
	draw_circle(MORTAR, 19.0, Palette.WOOD_DARK, true, -1.0, true)
	draw_circle(MORTAR, 15.0, Palette.IRON, true, -1.0, true)
	draw_circle(MORTAR, 15.0, Palette.GOLD, false, 2.5, true)
	draw_circle(MORTAR, 8.5, Palette.INK, true, -1.0, true)


# A hole in the deck with smoke coming out of it, and flames once it is really bad.
func _draw_fire(at: Vector2, number: int) -> void:
	const PUFFS: int = 5
	draw_circle(at, 9.0, Palette.INK, true, -1.0, true)
	if damage_shown > 1:
		for i: int in 3:
			var flicker: float = 1.0 + 0.2 * sin(_time * 11.0 + i * 2.0 + number)
			draw_circle(at, (13.0 - 4.0 * i) * flicker, [Palette.PIRATE_RED, Palette.CRAB, Palette.GOLD][i], true, -1.0, true)
	var up: Vector2 = Vector2.UP.rotated(-get_global_transform().get_rotation())  # up on the screen, however the ship lies
	for i: int in PUFFS:
		var age: float = fposmod(_time * 0.45 + float(i) / PUFFS + number * 0.13, 1.0)
		draw_circle(at + up * 85.0 * age, lerpf(6.0, 18.0, age), Color(Palette.IRON, 0.45 * (1.0 - age)), true, -1.0, true)


func _draw_cabin() -> void:
	_draw_shape(_rounded_rect(CABIN, 12.0), Palette.NAVY, Palette.NAVY_DARK, 4.0)
	_draw_shape(_rounded_rect(CABIN.grow(-9.0), 8.0), Palette.WOOD, Palette.GOLD, 3.0)


# A small crab with a very big hat, seen from above and looking ahead.
func _draw_admiral(at: Vector2) -> void:
	for side: float in [-1.0, 1.0]:
		var claw: Vector2 = at + Vector2(12.0, (17.0 + 2.0 * sin(_time * 4.0)) * side)
		draw_line(at + Vector2(0.0, 9.0 * side), claw, Palette.CRAB_DARK, 5.0, true)
		_draw_shape(_ellipse(claw, Vector2(6.0, 5.0)), Palette.CRAB, Palette.CRAB_DARK, 1.5)
		draw_circle(at + Vector2(14.0, 5.0 * side), 3.5, Palette.WHITE, true, -1.0, true)
		draw_circle(at + Vector2(15.0, 5.0 * side), 1.8, Palette.INK, true, -1.0, true)
	_draw_shape(_ellipse(at, Vector2(12.0, 14.0)), Palette.CRAB, Palette.CRAB_DARK, 2.0)
	_draw_shape(PackedVector2Array([at + Vector2(7.0, 0.0), at + Vector2(1.0, 19.0), at + Vector2(-8.0, 9.0), at + Vector2(-8.0, -9.0), at + Vector2(1.0, -19.0)]), Palette.NAVY_DARK, Palette.GOLD, 2.0)
	draw_circle(at + Vector2(-1.0, 0.0), 4.0, Palette.GOLD, true, -1.0, true)
