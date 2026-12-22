class_name CrewBadge
extends Control
## One crew member at the bottom of the screen: its face, a ring that fills up while it gets ready
## again, and the key that calls it. It pops when the ability is ready and shakes its head when it
## is called at the wrong time.

const BADGE_RADIUS: float = 32.0
const POP_TIME: float = 0.35
const SHAKE_TIME: float = 0.4

var _portrait: Texture2D
var _progress: float = 1.0
var _pop: float = 0.0
var _shake: float = 0.0

@onready var _key_label: Label = $KeyLabel


## Whose badge this is, and the Input Map action that calls it. No member is an empty place.
func show_member(member: CrewMember, action: StringName) -> void:
	_portrait = member.portrait if member != null else null
	_key_label.text = InputHints.key_name(action)


## Shows how far the ability is on the way to being ready, 0 to 1. Call it every frame.
func show_progress(progress: float) -> void:
	if progress >= 1.0 and _progress < 1.0:
		_pop = 1.0
	_progress = progress


func shake() -> void:
	_shake = 1.0


func _process(delta: float) -> void:
	_pop = maxf(_pop - delta / POP_TIME, 0.0)
	_shake = maxf(_shake - delta / SHAKE_TIME, 0.0)
	queue_redraw()


func _draw() -> void:
	const RING_RADIUS: float = 28.0
	var center: Vector2 = Vector2(size.x * 0.5, BADGE_RADIUS + 4.0)
	var is_ready_now: bool = _progress >= 1.0 and _portrait != null
	center.x += 6.0 * _shake * sin(_shake * TAU * 3.0)
	draw_set_transform(center, 0.0, Vector2.ONE * (1.0 + 0.2 * sin(_pop * PI)))
	draw_circle(Vector2(0.0, 3.0), BADGE_RADIUS, Color(0.0, 0.0, 0.0, 0.18))
	draw_circle(Vector2.ZERO, BADGE_RADIUS, Palette.SAIL)
	if _portrait != null:
		draw_texture_rect(_portrait, Rect2(-23.0, -24.0, 46.0, 46.0), false, Color(Palette.WHITE, 1.0 if is_ready_now else 0.45))
	else:
		for arm: Vector2 in [Vector2(11.0, 0.0), Vector2(0.0, 11.0)]:  # a plus sign: room for one
			draw_line(-arm, arm, Color(Palette.INK, 0.3), 5.0, true)
	draw_circle(Vector2.ZERO, BADGE_RADIUS, Palette.WOOD_DARK, false, 4.0, true)
	# The ring: an empty track, then the filled part, clockwise from the top.
	draw_arc(Vector2.ZERO, RING_RADIUS, 0.0, TAU, 48, Color(Palette.INK, 0.15), 5.0, true)
	if is_ready_now:
		draw_arc(Vector2.ZERO, RING_RADIUS, 0.0, TAU, 48, Palette.GOLD, 5.0, true)
	elif _progress > 0.0 and _portrait != null:
		draw_arc(Vector2.ZERO, RING_RADIUS, -PI / 2.0, -PI / 2.0 + TAU * _progress, 48, Palette.OCEAN_DEEP, 5.0, true)
	draw_set_transform(Vector2.ZERO)
