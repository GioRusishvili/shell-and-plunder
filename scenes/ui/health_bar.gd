@tool
class_name HealthBar
extends Control
## Old Barnacle's health: a shell badge and a rounded bar with the numbers on it.
## Call show_health() whenever health changes.
##
## When damage is taken the bar drops at once, but a pale "chip" shows the part just
## lost and drains away after a moment, so you can see how big the hit was. The bar
## flashes and the badge shakes on each hit, and it pulses red when health is low.

const BADGE_RADIUS: float = 24.0
const BAR_HEIGHT: float = 28.0
## Seconds the lost chunk stays visible before it starts draining.
const CHIP_DELAY: float = 0.45
## How fast the chip drains, in bar lengths per second.
const CHIP_DRAIN_SPEED: float = 0.8
const FLASH_TIME: float = 0.3
## Below this share of health the bar pulses as a warning.
const LOW_HEALTH: float = 0.3

var _ratio: float = 1.0  # the health shown, 0 to 1
var _chip_ratio: float = 1.0  # the end of the pale "just lost" chunk
var _chip_wait: float = 0.0
var _flash: float = 0.0
var _time: float = 0.0
# StyleBoxFlat draws rounded rectangles: the same thing Godot's own buttons and panels use.
var _frame_style: StyleBoxFlat = _make_style(Palette.WOOD_DARK, 14)
var _back_style: StyleBoxFlat = _make_style(Color(Palette.INK, 0.75), 11)
var _chip_style: StyleBoxFlat = _make_style(Color(Palette.SAIL, 0.55), 11)
var _fill_style: StyleBoxFlat = _make_style(Palette.SHELL_LIGHT, 11)
var _shine_style: StyleBoxFlat = _make_style(Color(1.0, 1.0, 1.0, 0.3), 6)

@onready var _label: Label = $NumbersLabel


## Shows `current` out of `maximum` health. Drops show a draining chip and a flash.
func show_health(current: int, maximum: int) -> void:
	var new_ratio: float = clampf(float(current) / float(maxi(maximum, 1)), 0.0, 1.0)
	if new_ratio < _ratio:
		_chip_ratio = maxf(_chip_ratio, _ratio)  # keep the chip from earlier hits too
		_chip_wait = CHIP_DELAY
		_flash = 1.0
	else:
		_chip_ratio = new_ratio
	_ratio = new_ratio
	_label.text = _write(current, maximum)
	queue_redraw()


# What it says on the bar.
func _write(current: int, maximum: int) -> String:
	return "%d / %d" % [current, maximum]


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	_flash = maxf(_flash - delta / FLASH_TIME, 0.0)
	if _chip_wait > 0.0:
		_chip_wait -= delta
	else:
		_chip_ratio = move_toward(_chip_ratio, _ratio, CHIP_DRAIN_SPEED * delta)
	queue_redraw()


func _draw() -> void:
	# A short shake on each hit, drawn, not done by moving the node.
	var shake: Vector2 = Vector2(sin(_time * 70.0), cos(_time * 55.0)) * 3.0 * _flash
	draw_set_transform(shake)
	var bar: Rect2 = _get_bar()
	draw_style_box(_frame_style, bar.grow(4.0))
	draw_style_box(_back_style, bar)
	if _chip_ratio > _ratio:
		_draw_part(_chip_style, bar, _chip_ratio)
	_fill_style.bg_color = _fill_color()
	_draw_part(_fill_style, bar, _ratio)
	_draw_part(_shine_style, Rect2(bar.position + Vector2(4.0, 4.0), Vector2(bar.size.x - 8.0, 6.0)), _ratio)
	_draw_badge(Vector2(BADGE_RADIUS + 2.0, size.y * 0.5))


func _get_bar() -> Rect2:
	return Rect2(BADGE_RADIUS + 8.0, (size.y - BAR_HEIGHT) * 0.5, size.x - BADGE_RADIUS - 12.0, BAR_HEIGHT)


# Draws the left `ratio` share of `rect` (nothing if it would be too thin to look round).
func _draw_part(style: StyleBoxFlat, rect: Rect2, ratio: float) -> void:
	var width: float = rect.size.x * ratio
	if width >= 4.0:
		draw_style_box(style, Rect2(rect.position, Vector2(width, rect.size.y)))


# Green above half health, gold below, red and pulsing when low; white during a flash.
func _fill_color() -> Color:
	var color: Color = Palette.SHELL_LIGHT
	if _ratio <= LOW_HEALTH:
		color = Palette.PIRATE_RED.lerp(Palette.WHITE, 0.25 + 0.25 * sin(_time * 8.0))
	elif _ratio <= 0.5:
		color = Palette.GOLD
	return color.lerp(Palette.WHITE, _flash * 0.8)


# A cream badge with a little turtle shell on it.
func _draw_badge(center: Vector2) -> void:
	draw_circle(center + Vector2(0.0, 3.0), BADGE_RADIUS, Color(0.0, 0.0, 0.0, 0.18))
	draw_circle(center, BADGE_RADIUS, Palette.SAIL)
	draw_circle(center, BADGE_RADIUS, Palette.WOOD_DARK, false, 4.0, true)
	var shell: PackedVector2Array = PackedVector2Array()
	for i: int in 24:
		var a: float = TAU * i / 24.0
		shell.append(center + Vector2(cos(a) * 15.0, sin(a) * 12.0))
	draw_colored_polygon(shell, Palette.SHELL)
	shell.append(shell[0])
	draw_polyline(shell, Palette.TURTLE_OUTLINE, 2.0, true)
	var plate: PackedVector2Array = PackedVector2Array()
	for i: int in 7:
		plate.append(center + Vector2.from_angle(TAU * i / 6.0) * 6.0)
	draw_polyline(plate, Palette.SHELL_LIGHT, 2.0, true)
	for i: int in 6:
		var corner: Vector2 = Vector2.from_angle(TAU * i / 6.0)
		draw_line(center + corner * 6.0, center + Vector2(corner.x * 13.0, corner.y * 10.0), Palette.SHELL_LIGHT, 2.0, true)


static func _make_style(color: Color, radius: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.anti_aliasing = true
	return style
