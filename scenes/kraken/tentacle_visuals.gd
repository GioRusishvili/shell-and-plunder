@tool
class_name TentacleVisuals
extends Node2D
## Draws an arm of the kraken. The tentacle only says where the tip is and how high above the water; an ArmChain
## finds out how the rest of the arm has to lie.
##
## The game is flat, so height is only pretended: whatever is high up is drawn further up the screen, and its shadow stays
## on the water.
##
## The arm is a Line2D: a ribbon through a row of points, thick at the start and thin at the end (see its Width Curve). A second,
## wider one behind it is the outline, and a third one the shadow. One ribbon is far cheaper to draw than hundreds of circles.

const LINKS: int = 14
const BASE_WIDTH: float = 54.0
const TIP_SHARE: float = 0.3
## Each link is drawn as this many pieces, so that the bends look round.
const PIECES: int = 3

## Its full length.
@export var length: float = 430.0

## Where the tip is, seen from the base, on the water.
var tip: Vector2 = Vector2(60.0, 0.0)
## How high above the water the tip is, in pixels on the screen.
var lift: float = 190.0
## How much of the arm has come out of the water, from 0 to 1.
var emerged: float = 1.0
## How quickly the arm follows its tip.
var agility: float = 7.0
## It lies stretched out, straight from its base to its tip. That is what cannonballs and ships bump into.
var is_taut: bool = false
## It is about to strike.
var is_tense: bool = false
## It has hit something hard.
var is_dizzy: bool = false
## Above 0, it has wound itself around something this big.
var grip_radius: float = 0.0

var _chain: ArmChain
var _slack: float = 0.0  # 1 = the arm has its full length, 0 = only as much as it needs to reach its tip
var _drawn_tip: Vector2 = Vector2(40.0, -190.0)
var _time: float = 0.0

@onready var _shadow: Line2D = $Shadow
@onready var _outline: Line2D = $Outline
@onready var _skin: Line2D = $Skin
@onready var _details: Node2D = $Details


func _ready() -> void:
	_time = randf() * 10.0
	_shadow.default_color = Color(Palette.INK, 0.22)
	_outline.default_color = Palette.KRAKEN_OUTLINE
	_skin.default_color = Palette.KRAKEN
	# The details have to be on top of the ribbons, so they are drawn by the last child. Every CanvasItem emits `draw` when
	# it is its turn, and whoever listens may draw on it.
	_details.draw.connect(_draw_details)
	reset()


func _process(delta: float) -> void:
	_time += delta
	_drawn_tip = _drawn_tip.lerp(tip + Vector2.UP * lift, 1.0 - exp(-agility * delta))
	_slack = move_toward(_slack, 0.0 if is_taut or emerged < 1.0 else 1.0, 4.0 * delta)
	# What it doesn't need stays under water.
	var needed: float = minf(_drawn_tip.length() * 1.02, length)
	_chain.link_length = lerpf(needed, length, smoothstep(0.0, 1.0, _slack)) * maxf(emerged, 0.02) / LINKS
	# A raised arm hangs in a bow, and a lying one winds a little.
	_chain.bend(Vector2.UP * lift * 0.9 * delta)
	_chain.reach_for(_drawn_tip * minf(emerged * 1.2, 1.0))
	_lay_ribbons()
	queue_redraw()
	_details.queue_redraw()


## Forgets how the arm lay before, for when it comes up somewhere else.
func reset() -> void:
	_drawn_tip = Vector2(0.15, -0.45) * length
	_chain = ArmChain.new(LINKS, length, _drawn_tip)
	_slack = 0.0


func _lay_ribbons() -> void:
	var points: PackedVector2Array = _find_points()
	_skin.points = points
	_outline.points = points
	_skin.width = BASE_WIDTH * lerpf(0.5, 1.0, emerged)
	_outline.width = _skin.width + 7.0
	# The tip is `lift` above its shadow, and the base is on the water: in between, the height grows along the arm.
	var height: float = maxf(tip.y - points[-1].y, 0.0)
	for i: int in points.size():
		points[i].y += height * i / (points.size() - 1)
	_shadow.points = points
	_shadow.width = _skin.width


# Many spots along the chain. They swing from side to side, more and more toward the tip.
func _find_points() -> PackedVector2Array:
	var found: PackedVector2Array = PackedVector2Array()
	var chain: PackedVector2Array = _chain.points
	var swing: float = 2.0 if is_tense else (3.0 if lift < 5.0 else 9.0)
	var speed: float = 22.0 if is_tense else 2.6
	for i: int in LINKS:
		var across: Vector2 = chain[i].direction_to(chain[i + 1]).orthogonal()
		for k: int in PIECES:
			var at: float = i + float(k) / PIECES
			found.append(chain[i].lerp(chain[i + 1], float(k) / PIECES) + across * sin(_time * speed - at * 0.75) * swing * at / LINKS)
	found.append(chain[LINKS])
	return found


# Where the arm goes into the water: a dark hole with foam around it. A node draws itself before its children, so this ends up
# behind the arm.
func _draw() -> void:
	var size: float = minf(emerged * 2.0, 1.0)
	if size <= 0.0:
		return
	draw_set_transform(Vector2(0.0, 6.0), 0.0, Vector2(1.0, 0.62) * size)
	draw_circle(Vector2.ZERO, 50.0 + 3.0 * sin(_time * 4.0), Color(Palette.FOAM, 0.75))
	draw_circle(Vector2.ZERO, 39.0, Palette.WHIRLPOOL_DEEP)


func _draw_details() -> void:
	var points: PackedVector2Array = _skin.points
	for i: int in range(2, points.size() - 2, 3):  # the suckers
		var width: float = _skin.width * 0.5 * lerpf(1.0, TIP_SHARE, float(i) / points.size())
		var across: Vector2 = points[i - 1].direction_to(points[i + 1]).orthogonal()
		_details.draw_circle(points[i] + across * width * 0.45, width * 0.32, Palette.KRAKEN_LIGHT)
	if grip_radius > 0.0:
		_draw_coil(points[-1])
	if is_dizzy:
		_details.draw_set_transform(points[-1])
		StarArt.draw_stars(_details, 34.0, 26.0, _time)


# Wound twice around whatever it holds.
func _draw_coil(middle: Vector2) -> void:
	var tight: float = grip_radius * (1.0 + 0.05 * sin(_time * 9.0))
	for turn: int in 2:
		var at: Vector2 = middle + Vector2(0.0, -14.0 + 28.0 * turn)
		var arc: PackedVector2Array = PackedVector2Array()
		for i: int in 19:
			arc.append(at + Vector2.from_angle(PI * i / 18.0) * Vector2(tight, tight * 0.36))
		_details.draw_polyline(arc, Palette.KRAKEN_OUTLINE, 27.0)
		_details.draw_polyline(arc, Palette.KRAKEN, 20.0)
		for i: int in range(2, 17, 3):
			_details.draw_circle(arc[i], 4.5, Palette.KRAKEN_LIGHT)
