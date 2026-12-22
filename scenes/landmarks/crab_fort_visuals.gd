@tool
class_name CrabFortVisuals
extends Node2D
## Draws a crab fort: a palisade along the shore and a round tower with a crab at the cannons.
## The more damage, the more posts are broken.

const TOWER_RADIUS: float = 62.0
const POST_SPACING: float = 27.0

## The line the palisade follows: points around the tower.
var wall: PackedVector2Array = PackedVector2Array():
	set(value):
		wall = value
		_posts = _place_posts()
## Where the cannons point, in radians.
var aim: float = 0.0
## 0 = untouched, 1 = in ruins.
var damage: float = 0.0
var is_destroyed: bool = false
## Whether the gun crew has lost sight of the ship.
var is_puzzled: bool = false

var _posts: PackedVector2Array = PackedVector2Array()
var _time: float = 0.0
var _kick: float = 0.0  # how far the cannons have jumped back, 0 to 1


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	_kick = move_toward(_kick, 0.0, delta * 3.0)
	queue_redraw()


func play_recoil() -> void:
	_kick = 1.0


# Walks along the wall and puts down a post every POST_SPACING pixels.
func _place_posts() -> PackedVector2Array:
	var posts: PackedVector2Array = PackedVector2Array()
	var until_next: float = 0.0
	for i: int in wall.size():
		var from: Vector2 = wall[i]
		var to: Vector2 = wall[(i + 1) % wall.size()]
		var length: float = from.distance_to(to)
		while until_next < length:
			posts.append(from.lerp(to, until_next / length))
			until_next += POST_SPACING
		until_next -= length
	return posts


func _draw() -> void:
	_draw_palisade()
	if is_destroyed:
		_draw_rubble()
		return
	draw_circle(Vector2(8.0, 12.0), TOWER_RADIUS + 4.0, Palette.SHADOW)
	draw_circle(Vector2.ZERO, TOWER_RADIUS, Palette.IRON_LIGHT, true, -1.0, true)
	draw_circle(Vector2.ZERO, TOWER_RADIUS, Palette.IRON, false, 5.0, true)
	for i: int in 12:  # the battlements
		var stone: Vector2 = Vector2.from_angle(TAU * i / 12.0) * (TOWER_RADIUS - 3.0)
		draw_circle(stone, 8.0, Palette.IRON_LIGHT, true, -1.0, true)
		draw_circle(stone, 8.0, Palette.IRON, false, 3.0, true)
	draw_circle(Vector2.ZERO, TOWER_RADIUS - 18.0, Palette.WOOD, true, -1.0, true)
	draw_circle(Vector2.ZERO, TOWER_RADIUS - 18.0, Palette.WOOD_DARK, false, 3.0, true)
	_draw_crew()
	if is_puzzled:
		PuzzledArt.draw_question_mark(self, 50.0, _time)


func _draw_palisade() -> void:
	for i: int in _posts.size():
		# A fixed "random" number per post decides when it breaks.
		if fposmod(sin(i * 12.9898) * 43758.5453, 1.0) < damage:
			draw_circle(_posts[i], 6.0, Palette.WOOD_DARK, true, -1.0, true)
			continue
		draw_circle(_posts[i] + Vector2(4.0, 6.0), 13.0, Palette.SHADOW)
		draw_circle(_posts[i], 13.0, Palette.WOOD_DARK, true, -1.0, true)
		draw_circle(_posts[i], 9.5, Palette.WOOD, true, -1.0, true)
		draw_circle(_posts[i], 3.0, Palette.WOOD_DARK, true, -1.0, true)


# The gun crew turns with the cannons: everything here is drawn pointing right.
func _draw_crew() -> void:
	draw_set_transform(Vector2.ZERO, aim)
	var back: float = -10.0 * _kick
	for y: float in [-20.0, 0.0, 20.0]:
		draw_line(Vector2(14.0 + back, y), Vector2(66.0 + back, y), Palette.IRON, 13.0, true)
		draw_circle(Vector2(66.0 + back, y), 8.0, Palette.IRON, true, -1.0, true)
	for side: float in [-1.0, 1.0]:  # claws on the outer cannons
		draw_line(Vector2(-6.0, 16.0 * side), Vector2(22.0 + back, 27.0 * side), Palette.CRAB_DARK, 9.0, true)
		draw_circle(Vector2(24.0 + back, 28.0 * side), 9.0, Palette.CRAB_DARK, true, -1.0, true)
		draw_circle(Vector2(24.0 + back, 28.0 * side), 6.5, Palette.CRAB, true, -1.0, true)
	draw_circle(Vector2(-10.0, 0.0), 24.0, Palette.CRAB_DARK, true, -1.0, true)
	draw_circle(Vector2(-10.0, 0.0), 21.0, Palette.CRAB, true, -1.0, true)
	draw_circle(Vector2(-16.0, 0.0), 12.0, Palette.NAVY, true, -1.0, true)  # a navy cap
	draw_circle(Vector2(-16.0, 0.0), 5.0, Palette.GOLD, true, -1.0, true)
	for side: float in [-1.0, 1.0]:
		draw_circle(Vector2(8.0, 9.0 * side), 6.5, Palette.WHITE, true, -1.0, true)
		draw_circle(Vector2(10.0, 9.0 * side), 3.0, Palette.INK, true, -1.0, true)
	draw_set_transform(Vector2.ZERO)


func _draw_rubble() -> void:
	draw_circle(Vector2.ZERO, TOWER_RADIUS + 10.0, Palette.SAND_WET, true, -1.0, true)
	for i: int in 16:
		var spot: Vector2 = Vector2.from_angle(TAU * i / 16.0 + 0.4 * sin(i * 5.0)) * (TOWER_RADIUS + 8.0 * sin(i * 3.0))
		var stone_size: float = 9.0 + 4.0 * sin(i * 7.0)
		draw_circle(spot, stone_size, Palette.IRON_LIGHT, true, -1.0, true)
		draw_circle(spot, stone_size, Palette.IRON, false, 2.5, true)
