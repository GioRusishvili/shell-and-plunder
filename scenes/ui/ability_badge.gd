class_name AbilityBadge
extends Control
## One thing the ship can do, at the bottom of the screen: a picture, a ring that fills up while it
## gets ready again, and its key. It pops when it is ready and shakes its head when it is asked at
## the wrong time.

## What is on the badge. No picture shows an empty place.
@export var picture: Texture2D
## The Input Map action that uses it, to show its key.
@export var action: StringName

const BADGE_RADIUS: float = 32.0
const POP_TIME: float = 0.35
const SHAKE_TIME: float = 0.4

var _progress: float = 1.0
var _is_usable: bool = true
var _pop: float = 0.0
var _shake: float = 0.0

@onready var _key_label: Label = $KeyLabel


func _ready() -> void:
	_show_key()


## Makes it the badge of a crew member who answers to this action. No member is an empty place.
func show_member(member: CrewMember, crew_action: StringName) -> void:
	picture = member.portrait if member != null else null
	action = crew_action
	_show_key()


## Shows how far the ability is on the way to being ready, 0 to 1. Call it every frame.
func show_progress(progress: float) -> void:
	show_supply(progress, progress >= 1.0)


## The same for something that works before it is full: how much there is, and whether that is enough.
func show_supply(share: float, is_usable: bool) -> void:
	if is_usable and not _is_usable:
		_pop = 1.0
	_progress = share
	_is_usable = is_usable


func shake() -> void:
	_shake = 1.0


func _show_key() -> void:
	_key_label.text = InputHints.key_name(action)


func _process(delta: float) -> void:
	_pop = maxf(_pop - delta / POP_TIME, 0.0)
	_shake = maxf(_shake - delta / SHAKE_TIME, 0.0)
	queue_redraw()


func _draw() -> void:
	const RING_RADIUS: float = 28.0
	var center: Vector2 = Vector2(size.x * 0.5, BADGE_RADIUS + 4.0)
	var is_ready_now: bool = _is_usable and picture != null
	center.x += 6.0 * _shake * sin(_shake * TAU * 3.0)
	draw_set_transform(center, 0.0, Vector2.ONE * (1.0 + 0.2 * sin(_pop * PI)))
	draw_circle(Vector2(0.0, 3.0), BADGE_RADIUS, Color(0.0, 0.0, 0.0, 0.18))
	draw_circle(Vector2.ZERO, BADGE_RADIUS, Palette.SAIL)
	if picture != null:
		draw_texture_rect(picture, Rect2(-23.0, -24.0, 46.0, 46.0), false, Color(Palette.WHITE, 1.0 if is_ready_now else 0.45))
	else:
		for arm: Vector2 in [Vector2(11.0, 0.0), Vector2(0.0, 11.0)]:  # a plus sign: room for one
			draw_line(-arm, arm, Color(Palette.INK, 0.3), 5.0, true)
	draw_circle(Vector2.ZERO, BADGE_RADIUS, Palette.WOOD_DARK, false, 4.0, true)
	# The ring: an empty track, then the filled part, clockwise from the top.
	draw_arc(Vector2.ZERO, RING_RADIUS, 0.0, TAU, 48, Color(Palette.INK, 0.15), 5.0, true)
	if is_ready_now and _progress >= 1.0:
		draw_arc(Vector2.ZERO, RING_RADIUS, 0.0, TAU, 48, Palette.GOLD, 5.0, true)
	elif _progress > 0.0 and picture != null:
		draw_arc(Vector2.ZERO, RING_RADIUS, -PI / 2.0, -PI / 2.0 + TAU * _progress, 48, Palette.OCEAN_DEEP, 5.0, true)
	draw_set_transform(Vector2.ZERO)
