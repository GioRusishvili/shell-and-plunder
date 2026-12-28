@tool
class_name OldBarnacleVisuals
extends Node2D
## Placeholder art for Old Barnacle, drawn with code: a huge, sleepy sea turtle with a
## wooden pirate deck, a mast, a sail and cannons on its shell. It faces +X, like the ship.
##
## Only looks live here. The ship talks to this node through set_sail_level(),
## show_crew(), play_recoil(), play_hit(), play_block(), play_cheer(), play_work(), speed_ratio,
## local_wind, left_reload, right_reload, is_tucked, is_under, is_captain_aboard and sink_progress and
## nothing else, so real sprites can replace these shapes later without touching the ship's logic.
## (@tool makes Godot run this script in the editor too, so you can see the turtle there.)

@export_group("Colors")
@export var skin_color: Color = Palette.TURTLE_SKIN:
	set(value):
		skin_color = value
		queue_redraw()
@export var shell_color: Color = Palette.SHELL:
	set(value):
		shell_color = value
		queue_redraw()
@export var deck_color: Color = Palette.WOOD:
	set(value):
		deck_color = value
		queue_redraw()
@export var sail_color: Color = Palette.SAIL:
	set(value):
		sail_color = value
		queue_redraw()

const OUTLINE: Color = Palette.TURTLE_OUTLINE
const OUTLINE_WIDTH: float = 3.0
const SHELL_RADII: Vector2 = Vector2(75.0, 58.0)
const HEAD_CENTER: Vector2 = Vector2(82.0, 0.0)
const HEAD_RADIUS: float = 24.0
const DECK_RECT: Rect2 = Rect2(-50.0, -34.0, 98.0, 68.0)
const DECK_CORNER_RADIUS: float = 18.0
const MAST_X: float = 8.0
## Where Captain Snap stands: behind the helm.
const CAPTAIN_SPOT: Vector2 = Vector2(-38.0, 0.0)
## Where the crew stands: two between the helm and the mast, two guests beside the captain, and a
## place at the bow for when everybody comes along.
const HAND_SPOTS: Array[Vector2] = [Vector2(-9.0, -15.0), Vector2(-9.0, 15.0), Vector2(-39.0, 22.0), Vector2(-39.0, -22.0), Vector2(35.0, 12.0)]
const YARD_HALF_LENGTH: float = 50.0
const SAIL_HALF_WIDTH: float = 45.0
## How fast the sail animates between levels (full range per second).
const SAIL_ANIM_SPEED: float = 1.5
## How much of the eye the heavy, sleepy eyelid covers (1 = closed).
const SLEEPY_EYELID: float = 0.45
const BLINK_DURATION: float = 0.15
## How long the turtle stays wide-eyed after being hit.
const STARTLED_DURATION: float = 0.8
## How fast head and flippers go into the shell and come out (all the way, per second).
const TUCK_SPEED: float = 8.0
## How fast it goes down and comes up (all the way, per second), and what it looks like down there.
const DIVE_SPEED: float = 4.0
const UNDER_WATER: Color = Color(0.45, 0.75, 0.95, 0.55)
## How long the spark stays where a cannonball bounced off.
const SPARK_TIME: float = 0.3

## How fast the ship moves, from 0 (stopped) to 1 (top speed). Set by the ship.
var speed_ratio: float = 0.0
## The wind in the ship's own space (+X = straight ahead), length 0 to 1. Set by the
## ship; the pennant on the mast streams this way.
var local_wind: Vector2 = Vector2.ZERO
## How loaded each broadside is, from 0 (just fired) to 1 (ready). Set by the ship;
## the cannon barrels slide back in while reloading and roll out when ready.
var left_reload: float = 1.0
var right_reload: float = 1.0
## The cannons on each side, and how far apart they stand. Set by the ship.
var cannon_count: int = 3
var cannon_spacing: float = 26.0
## Whether head, flippers and tail are inside the shell. Set by the ship.
var is_tucked: bool = false
## Whether the ship is under water. Set by the ship.
var is_under: bool = false:
	set(value):
		is_under = value
		# Below everything that floats, coins too, but still above the sea floor (the ocean is at -100).
		z_index = -1 if value else 0

## Whether Captain Snap stands at the helm. Set by the ship.
var is_captain_aboard: bool = true
## Whether the captain wears the Crab Admiral's crown. Set by the ship.
var has_crown: bool = false

## How far the ship has sunk, from 0 (afloat) to 1 (gone). Set by the ship while sinking.
var sink_progress: float = 0.0:
	set(value):
		sink_progress = value
		# Color and see-through-ness aren't transforms, so they can change any frame.
		var p: float = clampf(value, 0.0, 1.0)
		modulate = Color.WHITE.lerp(Color(0.45, 0.7, 0.95), p)
		modulate.a = 1.0 - p * p

var _hands: Array[DeckHand] = []
var _recoil: Vector2 = Vector2.ZERO  # how far the drawing is kicked sideways by a broadside
var _startled_time_left: float = 0.0  # > 0: eyes wide open after a hit

var _tuck_amount: float = 0.0  # 0 = everything out, 1 = everything in
var _depth: float = 0.0  # 0 = at the surface, 1 = under water
var _spark_spot: Vector2 = Vector2.ZERO
var _spark_time_left: float = 0.0
var _sail_amount: float = 0.5  # 0 = furled, 1 = full sail. 0.5 is what the editor shows.
var _sail_target: float = 0.5
var _paddle_phase: float = 0.0
var _time: float = 0.0
var _blink_timer: float = 3.0
var _eyelid: float = SLEEPY_EYELID


## Shows the sails at `level` out of `level_count` levels (0 = furled).
## The sail animates to its new shape unless `instant` is true.
func set_sail_level(level: int, level_count: int, instant: bool = false) -> void:
	_sail_target = float(level) / float(maxi(level_count - 1, 1))
	if instant:
		_sail_amount = _sail_target
	queue_redraw()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return  # In the editor, stay still and only redraw when a color changes.
	_time += delta
	# Under water the sail comes down fast.
	_sail_amount = move_toward(_sail_amount, 0.0 if is_under else _sail_target, SAIL_ANIM_SPEED * (2.0 if is_under else 1.0) * delta)
	_tuck_amount = move_toward(_tuck_amount, 1.0 if is_tucked else 0.0, TUCK_SPEED * delta)
	if sink_progress <= 0.0:
		_depth = move_toward(_depth, 1.0 if is_under else 0.0, DIVE_SPEED * delta)
		modulate = Color.WHITE.lerp(UNDER_WATER, _depth)
	_spark_time_left = maxf(_spark_time_left - delta, 0.0)
	# Flippers paddle faster the faster the ship goes.
	_paddle_phase += lerpf(1.5, 7.0, speed_ratio) * delta
	_update_blink(delta)
	for hand: DeckHand in _hands:
		if is_tucked or is_under:
			hand.set_mood(DeckHand.Mood.DUCKING)
		hand.update(delta)
	_recoil = _recoil.lerp(Vector2.ZERO, 1.0 - exp(-10.0 * delta))  # spring back after a shot
	queue_redraw()


## Puts these turtles on deck instead of whoever was there. There is room for three.
func show_crew(members: Array[CrewMember]) -> void:
	_hands.clear()
	for i: int in mini(members.size(), HAND_SPOTS.size()):
		_hands.append(DeckHand.new(members[i], HAND_SPOTS[i]))


## Good news: everyone on deck jumps for joy.
func play_cheer() -> void:
	for hand: DeckHand in _hands:
		hand.set_mood(DeckHand.Mood.CHEERING)


## One crew member gets busy, because the captain called.
func play_work(member: CrewMember) -> void:
	for hand: DeckHand in _hands:
		if hand.member == member:
			hand.set_mood(DeckHand.Mood.WORKING)


## Kicks the drawing sideways, away from a broadside on `side` (-1 left, +1 right).
func play_recoil(side: int) -> void:
	_recoil = Vector2(0.0, -side * 6.0)


## The sleepy turtle wakes up with a start: eyes wide open for a moment. The crew ducks.
func play_hit() -> void:
	_startled_time_left = STARTLED_DURATION
	for hand: DeckHand in _hands:
		hand.set_mood(DeckHand.Mood.DUCKING)


## Something bounces off the shell: a knock, and a spark where it struck. `direction` is the way it
## was travelling, in the ship's own space.
func play_block(direction: Vector2) -> void:
	_recoil = direction * 6.0
	_spark_spot = -direction * SHELL_RADII
	_spark_time_left = SPARK_TIME


func _update_blink(delta: float) -> void:
	_startled_time_left = maxf(_startled_time_left - delta, 0.0)
	_blink_timer -= delta
	if _blink_timer < 0.0:
		_blink_timer = randf_range(2.5, 5.0)
	if _startled_time_left > 0.0:
		_eyelid = 0.0
	else:
		_eyelid = 1.0 if _blink_timer < BLINK_DURATION else SLEEPY_EYELID


# Godot calls _draw() whenever queue_redraw() was requested. Later shapes are drawn on top.
func _draw() -> void:
	# A slow breathing bob, so the turtle feels alive even when stopped. It scales the
	# drawing itself, not the node: with physics interpolation on, a node's transform
	# should only change during physics frames.
	# The recoil kick and sinking (a slow spin as it shrinks) are drawn the same way.
	var sink: float = sink_progress * sink_progress
	var size: float = (1.0 + 0.012 * sin(_time * 2.0)) * lerpf(1.0, 0.5, sink) * lerpf(1.0, 0.86, _depth)
	var ship: Transform2D = Transform2D(sink * 1.2, Vector2.ONE * size, 0.0, _recoil)
	draw_set_transform_matrix(ship)
	draw_colored_polygon(_ellipse_points(Vector2(4.0, 8.0), SHELL_RADII + Vector2(16.0, 14.0)), Color(Palette.SHADOW, Palette.SHADOW.a * (1.0 - _depth)))
	_draw_flippers()
	_draw_tail()
	_draw_head()
	_draw_shell()
	_draw_deck()
	_draw_cannons()
	_draw_helm_and_captain()
	for hand: DeckHand in _hands:
		hand.draw(self, ship)
	_draw_mast_and_sail()
	if _spark_time_left > 0.0:
		_draw_spark()
	draw_set_transform(Vector2.ZERO)
	if sink_progress > 0.0:
		_draw_bubbles()


func _draw_bubbles() -> void:
	# Rings of foam spreading over the spot where the turtle goes under.
	for i: int in 3:
		var t: float = fposmod(sink_progress * 1.6 - i * 0.3, 1.0)
		draw_circle(Vector2.ZERO, lerpf(30.0, 130.0, t), Color(Palette.FOAM, (1.0 - t) * 0.7), false, 3.0, true)
	for i: int in 8:
		var at: Vector2 = Vector2.from_angle(i * 0.8 + _time) * (40.0 + 14.0 * sin(_time * 3.0 + i))
		draw_circle(at, 5.0 + 2.0 * sin(_time * 5.0 + i), Color(Palette.FOAM, 0.8))


# A star that flares up, and a bright rim around the whole shell.
func _draw_spark() -> void:
	var strength: float = _spark_time_left / SPARK_TIME
	var rim: PackedVector2Array = _ellipse_points(Vector2.ZERO, SHELL_RADII + Vector2.ONE * 3.0, 0.0, 48)
	rim.append(rim[0])
	draw_polyline(rim, Color(Palette.WHITE, 0.8 * strength), 5.0, true)
	for i: int in 4:
		var ray: Vector2 = Vector2.from_angle(i * PI / 4.0 + 0.3) * lerpf(34.0, 14.0, strength) * (1.0 if i % 2 == 0 else 0.6)
		draw_line(_spark_spot - ray, _spark_spot + ray, Color(Palette.GOLD, strength), 4.0, true)
	draw_circle(_spark_spot, 9.0 * strength, Color(Palette.WHITE, strength))


func _draw_flippers() -> void:
	var swing: float = sin(_paddle_phase) * lerpf(0.12, 0.5, speed_ratio)
	for side: float in [-1.0, 1.0]:  # -1 = left (port), +1 = right (starboard)
		# Big front flippers swept back, small rear flippers paddling in the opposite rhythm.
		_draw_flipper(Vector2(44.0, 46.0 * side), Vector2(28.0, 11.0), side * (deg_to_rad(125.0) + swing))
		_draw_flipper(Vector2(-50.0, 40.0 * side), Vector2(17.0, 9.0), side * (deg_to_rad(150.0) - swing))


func _draw_flipper(pivot: Vector2, radii: Vector2, angle: float) -> void:
	# The shell is drawn later, so whatever is close enough to the middle disappears under it.
	var center: Vector2 = pivot * lerpf(1.0, 0.25, _tuck_amount) + Vector2.from_angle(angle) * radii.x * 0.7
	_draw_shape(_ellipse_points(center, radii, angle, 20), skin_color, OUTLINE)


func _draw_tail() -> void:
	var wag: float = sin(_paddle_phase * 0.5) * 4.0
	var pulled_in: Vector2 = Vector2(30.0 * _tuck_amount, 0.0)
	_draw_shape(PackedVector2Array([Vector2(-70.0, -8.0) + pulled_in, Vector2(-92.0, wag) + pulled_in, Vector2(-70.0, 8.0) + pulled_in]), skin_color, OUTLINE)


func _draw_head() -> void:
	var center: Vector2 = HEAD_CENTER + Vector2(-40.0 * _tuck_amount, 0.0)
	_draw_disc(center, HEAD_RADIUS, skin_color, OUTLINE)
	# The face is seen from above, with "down" pointing forward: eyes, rosy cheeks, a little smile.
	for side: float in [-1.0, 1.0]:
		draw_colored_polygon(_ellipse_points(center + Vector2(13.0, 15.0 * side), Vector2(3.0, 5.0), 0.0, 12), Palette.BLUSH)
		_draw_sleepy_eye(center + Vector2(6.0, 10.0 * side))
	draw_arc(center + Vector2(14.0, 0.0), 6.0, -1.0, 1.0, 12, OUTLINE, 2.5, true)


func _draw_sleepy_eye(center: Vector2) -> void:
	const RADIUS: float = 6.5
	if sink_progress > 0.0:
		# Dizzy spiral eyes while sinking.
		draw_circle(center, RADIUS, Palette.WHITE)
		var spiral: PackedVector2Array = PackedVector2Array()
		for i: int in 16:
			spiral.append(center + Vector2.from_angle(i * 0.8 + _time * 8.0) * (0.35 * i))
		draw_polyline(spiral, Palette.INK, 1.5, true)
		draw_circle(center, RADIUS, OUTLINE, false, 2.0, true)
		return
	draw_circle(center, RADIUS, Palette.WHITE)
	var pupil: float = 2.4 if _startled_time_left > 0.0 else 3.6  # startled: tiny pupils
	draw_circle(center + Vector2(2.0, 0.0), pupil, Palette.INK)  # pupil, looking ahead
	draw_circle(center + Vector2(3.0, -1.2), 1.3, Palette.WHITE)  # shine
	if _eyelid <= 0.02:
		pass  # wide open: no eyelid to draw
	elif _eyelid >= 0.98:
		# Blinking: the lid covers the whole eye, with a line across the middle.
		draw_circle(center, RADIUS + 0.5, skin_color)
		draw_line(center + Vector2(0.0, -RADIUS), center + Vector2(0.0, RADIUS), OUTLINE, 2.0, true)
	else:
		# The eyelid covers the back part of the eye, like a cut-off circle.
		# `edge` is the angle where the lid's edge meets the eye's rim.
		var edge: float = acos(clampf(2.0 * _eyelid - 1.0, -1.0, 1.0))
		var lid: PackedVector2Array = PackedVector2Array()
		for i: int in 13:
			lid.append(center + Vector2.from_angle(lerpf(edge, TAU - edge, i / 12.0)) * (RADIUS + 0.5))
		draw_colored_polygon(lid, skin_color)
		draw_line(center + Vector2.from_angle(edge) * RADIUS, center + Vector2.from_angle(-edge) * RADIUS, OUTLINE, 2.0, true)
	draw_circle(center, RADIUS, OUTLINE, false, 2.0, true)


func _draw_shell() -> void:
	_draw_shape(_ellipse_points(Vector2.ZERO, SHELL_RADII, 0.0, 48), shell_color, OUTLINE, 4.0)
	# A ring of lighter shell plates peeking out around the deck.
	for i: int in 8:
		var angle: float = TAU * i / 8.0
		var plate_center: Vector2 = Vector2(cos(angle) * SHELL_RADII.x, sin(angle) * SHELL_RADII.y) * 0.8
		draw_colored_polygon(_regular_polygon(plate_center, 9.0, 6), shell_color.lightened(0.2))


func _draw_deck() -> void:
	var deck: PackedVector2Array = _rounded_rect_points(DECK_RECT, DECK_CORNER_RADIUS)
	draw_colored_polygon(deck, deck_color)
	for y: float in [-17.0, 0.0, 17.0]:  # plank seams
		draw_line(Vector2(DECK_RECT.position.x + 4.0, y), Vector2(DECK_RECT.end.x - 4.0, y), deck_color.darkened(0.2), 2.0, true)
	var railing: PackedVector2Array = deck.duplicate()
	railing.append(deck[0])
	draw_polyline(railing, deck_color.darkened(0.35), 4.0, true)


func _draw_cannons() -> void:
	# They point sideways: broadsides fire left and right, not forward.
	for side: float in [-1.0, 1.0]:
		var reload: float = left_reload if side < 0.0 else right_reload
		# Barrels are pulled in after firing and roll back out as the crew reloads.
		var muzzle_y: float = (42.0 - 9.0 * (1.0 - reload)) * side
		for i: int in cannon_count:
			var x: float = (i - (cannon_count - 1) * 0.5) * cannon_spacing
			draw_rect(Rect2(x - 8.0, 24.0 * side - 5.0, 16.0, 10.0), deck_color.darkened(0.45))
			draw_line(Vector2(x, 22.0 * side), Vector2(x, muzzle_y), Palette.IRON, 8.0, true)
			draw_circle(Vector2(x, muzzle_y), 5.0, Palette.IRON, true, -1.0, true)
			draw_circle(Vector2(x, muzzle_y), 2.5, Palette.INK)


func _draw_helm_and_captain() -> void:
	var helm: Vector2 = Vector2(-24.0, 0.0)
	for i: int in 4:
		var spoke: Vector2 = Vector2.from_angle(i * PI / 4.0) * 11.0
		draw_line(helm - spoke, helm + spoke, Palette.WOOD_DARK, 2.0, true)
	draw_circle(helm, 8.0, Palette.WOOD_DARK, false, 3.0, true)
	if not is_captain_aboard:
		return
	# Captain Snap: a small turtle in a black tricorn hat, at the wheel.
	var snap: Vector2 = CAPTAIN_SPOT
	_draw_disc(snap, 8.0, skin_color, OUTLINE, 2.0)
	var hat: PackedVector2Array = PackedVector2Array([snap + Vector2(4.0, 0.0), snap + Vector2(-9.0, -10.0), snap + Vector2(-9.0, 10.0)])
	_draw_shape(hat, Palette.INK, Palette.INK, 2.0)
	if has_crown:
		CrownArt.draw_crown(self, snap + Vector2(-4.0, 0.0), 7.0)
	else:
		draw_circle(snap + Vector2(-4.0, 0.0), 2.0, Palette.GOLD)


func _draw_mast_and_sail() -> void:
	draw_line(Vector2(MAST_X, -YARD_HALF_LENGTH), Vector2(MAST_X, YARD_HALF_LENGTH), Palette.WOOD_DARK, 5.0, true)
	# Seen from above, the sail is a curve that bellies forward as the wind fills it.
	# Furled, it is just a thin roll of cloth along the yard.
	var billow: float = lerpf(3.0, 26.0, _sail_amount)
	var sail: PackedVector2Array = _sail_points(billow, lerpf(0.9, 1.0, _sail_amount) * SAIL_HALF_WIDTH)
	_draw_shape(sail, sail_color, sail_color.darkened(0.25), 2.0)
	draw_colored_polygon(_sail_points(billow * 0.45, SAIL_HALF_WIDTH * 0.8), Palette.SAIL_SHADE)
	if _sail_amount > 0.3:  # a turtle-shell emblem appears once the sail opens up
		draw_colored_polygon(_regular_polygon(Vector2(MAST_X + 3.0 + billow * 0.65, 0.0), 8.0 * _sail_amount, 6), shell_color)
	_draw_disc(Vector2(MAST_X, 0.0), 6.5, Palette.WOOD_DARK, Palette.WOOD_DARK.darkened(0.4), 2.0)
	_draw_pennant()


# A little red swallowtail flag on top of the mast. It streams downwind, longer and
# flapping faster the stronger the wind, so you can read the wind without the HUD.
func _draw_pennant() -> void:
	var wind_strength: float = minf(local_wind.length(), 1.0)
	var direction: float = local_wind.angle() if wind_strength > 0.01 else PI  # no wind: hang back
	var flutter: float = sin(_time * lerpf(4.0, 12.0, wind_strength)) * lerpf(0.08, 0.2, wind_strength)
	var length: float = lerpf(16.0, 30.0, wind_strength)
	var base: Vector2 = Vector2(MAST_X, 0.0)
	var along: Vector2 = Vector2.from_angle(direction + flutter)
	var across: Vector2 = along.orthogonal()
	var tip: Vector2 = base + along * length
	var flag: PackedVector2Array = PackedVector2Array([
		base + across * 6.0,
		tip + across * 4.0,
		base + along * (length * 0.72),  # the notch between the two tails
		tip - across * 4.0,
		base - across * 6.0,
	])
	_draw_shape(flag, Palette.PIRATE_RED, Palette.PIRATE_RED_DARK, 2.0)
	draw_circle(base, 3.0, Palette.GOLD)  # gold knob on the mast top


func _sail_points(billow: float, half_width: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	const STEPS: int = 16
	for i: int in STEPS + 1:
		var t: float = lerpf(-1.0, 1.0, float(i) / STEPS)
		points.append(Vector2(MAST_X + 3.0 + billow * (1.0 - t * t), t * half_width))
	return points


# --- Small shape helpers -------------------------------------------------------

func _draw_shape(points: PackedVector2Array, fill: Color, outline: Color, width: float = OUTLINE_WIDTH) -> void:
	draw_colored_polygon(points, fill)
	var loop: PackedVector2Array = points.duplicate()
	loop.append(points[0])
	draw_polyline(loop, outline, width, true)  # antialiased outline hides the jagged fill edge


func _draw_disc(center: Vector2, radius: float, fill: Color, outline: Color, width: float = OUTLINE_WIDTH) -> void:
	draw_circle(center, radius, fill)
	draw_circle(center, radius, outline, false, width, true)


func _ellipse_points(center: Vector2, radii: Vector2, angle: float = 0.0, segments: int = 32) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in segments:
		var a: float = TAU * i / segments
		points.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y).rotated(angle))
	return points


func _regular_polygon(center: Vector2, radius: float, sides: int) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in sides:
		points.append(center + Vector2.from_angle(TAU * i / sides) * radius)
	return points


func _rounded_rect_points(rect: Rect2, radius: float, corner_segments: int = 6) -> PackedVector2Array:
	var corner_centers: Array[Vector2] = [
		Vector2(rect.end.x - radius, rect.end.y - radius),
		Vector2(rect.position.x + radius, rect.end.y - radius),
		Vector2(rect.position.x + radius, rect.position.y + radius),
		Vector2(rect.end.x - radius, rect.position.y + radius),
	]
	var points: PackedVector2Array = PackedVector2Array()
	for corner: int in 4:
		for i: int in corner_segments + 1:
			var angle: float = (corner + float(i) / corner_segments) * PI / 2.0
			points.append(corner_centers[corner] + Vector2.from_angle(angle) * radius)
	return points
