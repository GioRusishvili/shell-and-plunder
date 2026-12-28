class_name KrakenFinale
extends Node2D
## The end of the story, told at sea with few words: the kraken isn't wicked. The crabs stole its pearl and put it into
## the Admiral's crown. Captain Snap gives it back.
##
## A scene like this is a list of things that happen one after the other, so play() is written like one: every line with
## `await` waits until that part is over. It only tells the story. What the player wins is saved before it begins.
##
## Whoever has no patience holds a key, and the time runs faster.

## The story is over.
signal finished

## How much faster the time runs while the player is in a hurry.
@export_range(1.0, 20.0, 0.5) var hurry: float = 6.0
## Where the ship lies, and where the camera looks, seen from the kraken.
@export var ship_spot: Vector2 = Vector2(235.0, 75.0)
@export var focus_spot: Vector2 = Vector2(75.0, -30.0)

const HOLLOW: Vector2 = Vector2(0.0, -146.0)
const BUBBLE: Vector2 = Vector2(-150.0, -128.0)
const CHILD_FROM: Vector2 = Vector2(112.0, 118.0)
const CHILD_SIZE: float = 74.0
const BAR_HEIGHT: float = 84.0

# What the tweens below move, and _draw() shows.
var _bubble: float = 0.0
var _child_out: float = 0.0
var _hop: float = 0.0
var _sparkle: float = 0.0
var _child: CrewMember
var _time: float = 0.0

@onready var _focus: Marker2D = $Focus
@onready var _hollow: Marker2D = $Hollow
@onready var _pearl: FlyingPearl = $Pearl
@onready var _shade: ColorRect = %Shade
@onready var _top_bar: ColorRect = %TopBar
@onready var _bottom_bar: ColorRect = %BottomBar
@onready var _words: Label = %Words
@onready var _hint: Label = %Hint
@onready var _chime: AudioStreamPlayer = $Chime
@onready var _blub: AudioStreamPlayer = $Blub
@onready var _tune: AudioStreamPlayer = $Tune


func _ready() -> void:
	_hollow.position = HOLLOW
	_focus.position = focus_spot
	_hint.text = "Hold %s to hurry" % InputHints.key_name(&"tuck")


func _process(delta: float) -> void:
	_time += delta
	Engine.time_scale = hurry if Input.is_action_pressed(&"tuck") else 1.0
	queue_redraw()


# The speed of time belongs to the whole game, and would stay like that.
func _exit_tree() -> void:
	Engine.time_scale = 1.0


## Tells the story. `child` comes along the first time, and is null after that.
func play(kraken: Kraken, whirlpool: Whirlpool, ship: OldBarnacle, camera: GameCamera, child: CrewMember) -> void:
	_child = child
	await _set_the_stage(ship, camera)
	if child != null:
		await _say("It isn't angry any more. Only sad.")
		await _change(^"_bubble", 1.0, 0.5)
		await _say("The crabs stole its pearl...")
		ship.crown_captain()
		await _say("...and put it into the Admiral's crown.")
	else:
		await _change(^"_bubble", 1.0, 0.5)
		await _say("The crabs have stolen its pearl again.")
		ship.crown_captain()
	await _change(^"_bubble", 0.0, 0.3)
	await _give_back_the_pearl(kraken, ship)
	whirlpool.settle(3.0)
	await _say("The water grows calm." if child != null else "Hold on tight to it this time!")
	if child != null:
		await _say("But who is that?")
		await _bring_the_child(ship)
		await _say("%s wants to see the world. %s joins your crew!" % [child.name, child.name])
	else:
		await _say("It says thank you.")
	await _clear_the_stage(ship, camera)
	finished.emit()


# In the dark, everybody goes to their place. A cut like this hides whatever would look strange.
func _set_the_stage(ship: OldBarnacle, camera: GameCamera) -> void:
	_top_bar.position.y = -BAR_HEIGHT
	_bottom_bar.position.y = _bottom_bar.get_parent_control().size.y
	await _wait(1.4)
	await _fade_to(1.0)
	ship.put_at(to_global(ship_spot), PI)
	camera.follow(_focus, true)
	camera.snap_to_target()
	_move_bars(0.0)
	_hint.show()
	await _wait(0.8)
	await _fade_to(0.0)


func _clear_the_stage(ship: OldBarnacle, camera: GameCamera) -> void:
	_hint.hide()
	camera.follow(ship, false)
	await _move_bars(BAR_HEIGHT).finished


func _give_back_the_pearl(kraken: Kraken, ship: OldBarnacle) -> void:
	_pearl.fly(ship.get_captain_spot(), _hollow)
	await _pearl.caught
	kraken.take_pearl()
	_chime.play()
	_sparkle = 1.0
	await _change(^"_sparkle", 0.0, 1.4)


# Out of the water, a moment to look around, and a jump on deck.
func _bring_the_child(ship: OldBarnacle) -> void:
	_blub.play()
	var tween: Tween = create_tween()
	tween.tween_property(self, ^"_child_out", 1.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tween.finished
	await _wait(1.1)
	_blub.play()
	await _change(^"_hop", 1.0, 0.8)
	_child_out = 0.0
	ship.take_passenger(_child)
	_tune.play()


# One line of the story. Longer lines stay longer.
func _say(words: String) -> void:
	_words.text = words
	var tween: Tween = create_tween()
	tween.tween_property(_words, ^"modulate:a", 1.0, 0.3)
	tween.tween_interval(1.3 + 0.05 * words.length())
	tween.tween_property(_words, ^"modulate:a", 0.0, 0.3)
	await tween.finished


# Moves one of the values above to `value`.
func _change(what: NodePath, value: float, seconds: float) -> void:
	await create_tween().tween_property(self, what, value, seconds).finished


# `false`: this clock stops while the game is paused.
func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


func _fade_to(darkness: float) -> void:
	await create_tween().tween_property(_shade, ^"color:a", darkness, 0.5).finished


# The black bars of a film: 0 = all the way in, BAR_HEIGHT = out of sight.
func _move_bars(out: float) -> Tween:
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(_top_bar, ^"position:y", -out, 0.6)
	tween.tween_property(_bottom_bar, ^"position:y", _bottom_bar.get_parent_control().size.y - BAR_HEIGHT + out, 0.6)
	return tween


func _draw() -> void:
	if _bubble > 0.0:
		_draw_bubble()
	if _sparkle > 0.0:
		for i: int in 8:
			var way: Vector2 = Vector2.from_angle(TAU * i / 8.0 + _time)
			StarArt.draw_star(self, HOLLOW + way * lerpf(90.0, 20.0, _sparkle), 11.0 * _sparkle, Palette.PEARL, _time * 3.0)
	if _child_out > 0.0:
		_draw_child()


# What the kraken is thinking of.
func _draw_bubble() -> void:
	for dot: Vector3 in [Vector3(-88.0, -112.0, 6.0), Vector3(-101.0, -117.0, 9.0)]:
		draw_circle(Vector2(dot.x, dot.y), dot.z * _bubble, Palette.WHITE)
	var middle: Vector2 = BUBBLE + Vector2(0.0, 3.0 * sin(_time * 2.0))
	for i: int in 7:
		draw_circle(middle + Vector2.from_angle(TAU * i / 7.0) * Vector2(25.0, 18.0) * _bubble, 17.0 * _bubble, Palette.WHITE)
	draw_circle(middle, 24.0 * _bubble, Palette.WHITE)
	PearlArt.draw_pearl(self, middle, 15.0 * _bubble)


func _draw_child() -> void:
	var at: Vector2 = CHILD_FROM.lerp(ship_spot, _hop)
	var up: float = 110.0 * 4.0 * _hop * (1.0 - _hop)
	if _hop == 0.0:  # the hole in the water it looks out of
		draw_set_transform(at, 0.0, Vector2(1.0, 0.4))
		draw_circle(Vector2.ZERO, 44.0 * _child_out, Color(Palette.FOAM, 0.8))
		draw_circle(Vector2.ZERO, 35.0 * _child_out, Palette.WHIRLPOOL_DEEP)
	else:
		draw_circle(at, 16.0, Palette.SHADOW)
	var size: Vector2 = Vector2.ONE * CHILD_SIZE * lerpf(1.0, 0.45, _hop)
	var lean: float = 0.12 * sin(_time * 7.0) + _hop * TAU
	draw_set_transform(at + Vector2(0.0, -up - size.y * 0.42 * _child_out), lean, Vector2(1.0, _child_out))
	draw_texture_rect(_child.portrait, Rect2(-size * 0.5, size), false)
	draw_set_transform(Vector2.ZERO)
