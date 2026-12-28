@tool
class_name DeckHand
extends RefCounted
## Somebody small on deck, seen from above: a turtle or a baby kraken. It knows its spot and its mood, and draws itself.
##
## This is no node, only an object: whoever draws the ship keeps a list of these, calls update()
## every frame, and draw() when it is their turn. That way the sail can still be drawn over them.

enum Mood { CALM, CHEERING, DUCKING, WORKING }

## How long each mood lasts before the turtle calms down, in seconds. Calm has no end.
const MOOD_TIMES: Dictionary[Mood, float] = {
	Mood.CHEERING: 1.6,
	Mood.DUCKING: 0.9,
	Mood.WORKING: 1.3,
}

## Everything about the turtle is drawn this much bigger.
const SCALE: float = 1.25

var member: CrewMember

var _spot: Vector2
var _mood: Mood = Mood.CALM
var _mood_left: float = 0.0
var _time: float = randf() * 10.0  # so they don't all move in step


# _init() runs when somebody calls DeckHand.new(), with whatever is between the brackets.
func _init(new_member: CrewMember, spot: Vector2) -> void:
	member = new_member
	_spot = spot


func set_mood(mood: Mood) -> void:
	_mood = mood
	_mood_left = MOOD_TIMES.get(mood, 0.0)


func update(delta: float) -> void:
	_time += delta
	_mood_left -= delta
	if _mood_left <= 0.0:
		_mood = Mood.CALM


## Draws the turtle on `canvas`. `ship` is how the ship itself is being drawn right now.
func draw(canvas: CanvasItem, ship: Transform2D) -> void:
	var size: float = 1.0
	var turn: float = 0.5 * sin(_time * 0.7)  # calm: looking around
	var hands: Vector2 = Vector2(2.0, 9.0)
	match _mood:
		Mood.CHEERING:  # jumping (closer to us, so bigger) and waving
			size = 1.0 + 0.35 * absf(sin(_time * 9.0))
			turn = 0.35 * sin(_time * 9.0)
			hands = Vector2(8.0 + 2.0 * sin(_time * 18.0), 11.0)
		Mood.DUCKING:  # small, with the hands over the head
			size = 0.8
			turn = 0.1 * sin(_time * 40.0)
			hands = Vector2(6.0, 4.0)
		Mood.WORKING:  # turning this way and that, hands flying
			turn = 0.9 * sin(_time * 12.0)
			hands = Vector2(9.0 + 3.0 * sin(_time * 24.0), 6.0)
	canvas.draw_set_transform_matrix(ship * Transform2D(turn, Vector2.ONE * size * SCALE, 0.0, _spot))
	canvas.draw_circle(Vector2(1.0, 2.0), 11.0, Palette.SHADOW)
	if member.kind == CrewMember.Kind.KRAKEN:
		_draw_kraken(canvas, hands)
	else:
		_draw_turtle(canvas, hands)
	canvas.draw_set_transform_matrix(ship)


func _draw_turtle(canvas: CanvasItem, hands: Vector2) -> void:
	_draw_disc(canvas, Vector2(-2.0, 0.0), 8.5, Palette.SHELL)
	_draw_disc(canvas, Vector2(5.0, 0.0), 6.5, Palette.TURTLE_SKIN)
	_draw_disc(canvas, Vector2(3.0, 0.0), 6.0, member.hat_color)
	for side: float in [-1.0, 1.0]:
		_draw_disc(canvas, hands * Vector2(1.0, side), 3.0, Palette.TURTLE_SKIN)


# A round head with arms all around it. The two in front do whatever a turtle does with its hands.
func _draw_kraken(canvas: CanvasItem, hands: Vector2) -> void:
	for i: int in 4:
		var angle: float = PI + (i - 1.5) * 0.75 + 0.15 * sin(_time * 4.0 + i * 2.0)
		_draw_arm(canvas, Vector2.from_angle(angle) * 12.0)
	for side: float in [-1.0, 1.0]:
		_draw_arm(canvas, hands * Vector2(1.2, 1.2 * side))
	canvas.draw_circle(Vector2.ZERO, 8.5, Palette.KRAKEN)
	canvas.draw_circle(Vector2.ZERO, 8.5, Palette.KRAKEN_OUTLINE, false, 1.5, true)
	for side: float in [-1.0, 1.0]:
		canvas.draw_circle(Vector2(4.0, 3.5 * side), 3.0, Palette.KRAKEN_EYE)
		canvas.draw_circle(Vector2(5.0, 3.5 * side), 1.6, Palette.INK)


func _draw_arm(canvas: CanvasItem, to: Vector2) -> void:
	canvas.draw_line(Vector2.ZERO, to, Palette.KRAKEN_OUTLINE, 5.5, true)
	canvas.draw_circle(to, 2.75, Palette.KRAKEN_OUTLINE)
	canvas.draw_line(Vector2.ZERO, to, Palette.KRAKEN, 3.0, true)
	canvas.draw_circle(to, 1.5, Palette.KRAKEN)


func _draw_disc(canvas: CanvasItem, center: Vector2, radius: float, fill: Color) -> void:
	canvas.draw_circle(center, radius, fill)
	canvas.draw_circle(center, radius, Palette.TURTLE_OUTLINE, false, 1.5, true)
