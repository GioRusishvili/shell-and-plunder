@tool
class_name ReloadGauge
extends Control
## One broadside's reload: a round badge with a cannon pointing to its side and a ring
## that fills up as the crew reloads. When loaded, the ring turns gold and the badge
## pops. The key that fires it is shown underneath. Call show_reload() every frame.

## Which broadside this shows: -1 = left (port), 1 = right (starboard).
@export_range(-1, 1, 2) var side: int = -1:
	set(value):
		side = value
		queue_redraw()
## The Input Map action that fires this broadside, to show its key.
@export var action: StringName = &"fire_left"

const BADGE_RADIUS: float = 32.0
const POP_TIME: float = 0.35

var _progress: float = 1.0  # 0 = just fired, 1 = loaded
var _pop: float = 0.0

@onready var _key_label: Label = $KeyLabel


func _ready() -> void:
	if not Engine.is_editor_hint():
		_key_label.text = _key_name(action)


## Shows how far the reload has got: 0 just after firing, 1 when loaded.
func show_reload(progress: float) -> void:
	if progress >= 1.0 and _progress < 1.0:
		_pop = 1.0  # just finished reloading
	_progress = progress


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_pop = maxf(_pop - delta / POP_TIME, 0.0)
	queue_redraw()


func _draw() -> void:
	var center: Vector2 = Vector2(size.x * 0.5, BADGE_RADIUS + 4.0)
	var loaded: bool = _progress >= 1.0
	# Pop: briefly bigger, then settling back. Scaling around the centre needs the
	# transform to move the centre to the origin first.
	draw_set_transform(center, 0.0, Vector2.ONE * (1.0 + 0.2 * sin(_pop * PI)))
	draw_circle(Vector2(0.0, 3.0), BADGE_RADIUS, Color(0.0, 0.0, 0.0, 0.18))
	draw_circle(Vector2.ZERO, BADGE_RADIUS, Palette.SAIL)
	draw_circle(Vector2.ZERO, BADGE_RADIUS, Palette.WOOD_DARK, false, 4.0, true)
	# The ring: an empty track, then the filled part, clockwise from the top.
	const RING_RADIUS: float = 24.0
	draw_arc(Vector2.ZERO, RING_RADIUS, 0.0, TAU, 48, Color(Palette.INK, 0.15), 6.0, true)
	if loaded:
		draw_arc(Vector2.ZERO, RING_RADIUS, 0.0, TAU, 48, Palette.GOLD, 6.0, true)
	elif _progress > 0.0:
		draw_arc(Vector2.ZERO, RING_RADIUS, -PI / 2.0, -PI / 2.0 + TAU * _progress, 48, Palette.OCEAN_DEEP, 6.0, true)
	_draw_cannon(1.0 if loaded else 0.4)
	draw_set_transform(Vector2.ZERO)


# A little cannon on its carriage, pointing out to this gauge's side. Faded while
# reloading.
func _draw_cannon(alpha: float) -> void:
	var dir: float = float(side)
	var iron: Color = Color(Palette.IRON, alpha)
	draw_rect(Rect2(-9.0, 2.0, 18.0, 6.0), Color(Palette.WOOD_DARK, alpha))
	draw_line(Vector2(-7.0 * dir, -1.0), Vector2(11.0 * dir, -1.0), iron, 9.0, true)
	draw_circle(Vector2(-7.0 * dir, -1.0), 5.5, iron)
	draw_circle(Vector2(12.0 * dir, -1.0), 5.0, iron)
	draw_circle(Vector2(12.0 * dir, -1.0), 2.3, Color(Palette.INK, alpha))
	for x: float in [-5.0, 5.0]:
		draw_circle(Vector2(x, 9.0), 3.5, Color(Palette.WOOD_DARK, alpha))


# The name of the first keyboard key bound to `action_name`, e.g. "Q".
static func _key_name(action_name: StringName) -> String:
	if not InputMap.has_action(action_name):
		return "?"
	for event: InputEvent in InputMap.action_get_events(action_name):
		var key: InputEventKey = event as InputEventKey
		if key != null:
			return key.as_text_physical_keycode()
	return "?"
