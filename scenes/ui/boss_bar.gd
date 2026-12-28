@tool
class_name BossBar
extends HealthBar
## A boss's health at the top of the screen: the same bar as Old Barnacle's, but in red, with a crown and a name.

## Written on the bar instead of the numbers.
@export var boss_name: String = "The Royal Pincer"
## Shown in the badge instead of the crown, if there is one.
var badge: Texture2D
## Notches in the bar, where the boss starts something new: shares of its health.
@export var notches: Array[float] = [0.67, 0.34]
## Dots below the bar for what else the boss has, such as arms: how many are left, out of how many. None if there are 0.
var parts_left: int = 0
var parts: int = 0


func _draw() -> void:
	super()
	var bar: Rect2 = _get_bar()
	for notch: float in notches:
		var x: float = bar.position.x + bar.size.x * notch
		draw_line(Vector2(x, bar.position.y), Vector2(x, bar.end.y), Palette.WOOD_DARK, 4.0)
	for i: int in parts:
		var at: Vector2 = Vector2(bar.position.x + 16.0 + i * 20.0, bar.end.y + 11.0)
		draw_circle(at, 8.0, Palette.WOOD_DARK)
		draw_circle(at, 5.5, Palette.KRAKEN_LIGHT if i < parts_left else Palette.INK)


# How much is left doesn't need numbers: the long bar shows it.
func _write(_current: int, _maximum: int) -> String:
	return boss_name


func _fill_color() -> Color:
	return Palette.PIRATE_RED.lerp(Palette.WHITE, _flash * 0.8)


func _draw_badge(center: Vector2) -> void:
	draw_circle(center + Vector2(0.0, 3.0), BADGE_RADIUS, Color(0.0, 0.0, 0.0, 0.18))
	draw_circle(center, BADGE_RADIUS, Palette.NAVY)
	draw_circle(center, BADGE_RADIUS, Palette.WOOD_DARK, false, 4.0, true)
	if badge == null:
		CrownArt.draw_crown(self, center + Vector2(0.0, 1.0), 13.0)
		return
	draw_circle(center, BADGE_RADIUS - 2.0, Palette.SAIL, true, -1.0, true)
	var size: Vector2 = Vector2.ONE * BADGE_RADIUS * 1.4
	draw_texture_rect(badge, Rect2(center - size * 0.5, size), false)
