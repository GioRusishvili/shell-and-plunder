class_name StatusEffects
extends Node2D
## What a special shot leaves behind on its target: chains that slow it down and flames that go on hurting it.
##
## Give it to anything with a Health. The owner hands over the parts it works on, connects its Hurtbox's `afflicted` to
## suffer(), and calls stop() when it goes under.

## How big the owner is: the chains lie around it, and the flames burn on it.
@export var radii: Vector2 = Vector2(48.0, 56.0)
## Share of a slowdown that it shrugs off: 0 nothing, 1 all of it.
@export_range(0.0, 1.0, 0.05) var slow_resistance: float = 0.0

## Flames hurt this often.
const BURN_INTERVAL: float = 0.5

## Loses health while burning.
var health: Health
## Is held back by chains. Null for something that doesn't move.
var motor: ShipMotor

var _slow_left: float = 0.0
var _bond: Shot.Bond = Shot.Bond.CHAIN
var _time: float = 0.0
var _burn_left: float = 0.0
var _burn_rate: float = 0.0  # health per second
var _burn_owed: float = 0.0  # health is a whole number, so this collects the fractions
var _next_burn_in: float = 0.0

@onready var _flames: CPUParticles2D = $Flames
@onready var _fire_sound: EffectSound = $FireSound
@onready var _chain_sound: EffectSound = $ChainSound


func _ready() -> void:
	_flames.emission_rect_extents = radii * 0.6


## Hit by a special shot. Another hit makes it last longer again, but nothing adds up: the strongest counts.
func suffer(shot: Shot, damage: int) -> void:
	if health.is_dead():
		return
	if shot.slowdown > 0.0 and motor != null:
		if not is_slowed() and shot.bond == Shot.Bond.CHAIN:
			_chain_sound.play_varied()
		_bond = shot.bond
		motor.hold = maxf(motor.hold, shot.slowdown * (1.0 - slow_resistance))
		_slow_left = maxf(_slow_left, shot.slow_time)
		queue_redraw()
	if shot.burn_share > 0.0:
		if not is_burning():
			_fire_sound.play_varied()
			_next_burn_in = BURN_INTERVAL
			_burn_rate = 0.0
		_burn_rate = maxf(_burn_rate, shot.burn_share * damage)
		_burn_left = maxf(_burn_left, shot.burn_time)
		_flames.emitting = true


## Puts out the flames and takes off the chains.
func stop() -> void:
	_end_slowdown()
	_burn_left = 0.0
	_burn_owed = 0.0
	_flames.emitting = false


func is_slowed() -> bool:
	return _slow_left > 0.0


func is_burning() -> bool:
	return _burn_left > 0.0


func _physics_process(delta: float) -> void:
	if is_slowed():
		_slow_left -= delta
		_time += delta
		if _bond == Shot.Bond.ARMS:
			queue_redraw()  # chains lie still, but arms don't
		if not is_slowed():
			_end_slowdown()
	if is_burning():
		_burn(delta)


func _burn(delta: float) -> void:
	_burn_owed += _burn_rate * minf(delta, _burn_left)
	_burn_left -= delta
	_next_burn_in -= delta
	if not is_burning():
		_flames.emitting = false
	elif _next_burn_in > 0.0:
		return
	_next_burn_in = BURN_INTERVAL
	var whole: int = floori(_burn_owed + 0.001)
	_burn_owed -= whole
	health.take_damage(whole)  # this may be the end, and the owner calls stop()


func _end_slowdown() -> void:
	_slow_left = 0.0
	if motor != null:
		motor.hold = 0.0
	queue_redraw()


func _draw() -> void:
	if is_slowed():
		if _bond == Shot.Bond.ARMS:
			_draw_arms()
		else:
			_draw_chain()


# Two small arms of a kraken, wound across the hull and squeezing.
func _draw_arms() -> void:
	const POINTS: int = 14
	for side: float in [-1.0, 1.0]:
		var squeeze: float = 1.0 + 0.05 * sin(_time * 8.0 + side)
		var arm: PackedVector2Array = PackedVector2Array()
		for i: int in POINTS + 1:
			var share: float = lerpf(-1.0, 1.0, float(i) / POINTS)
			arm.append(Vector2(side * 0.36 * radii.x + 9.0 * sin(share * 5.0 + _time * 3.0), share * radii.y * 1.05 * squeeze))
		draw_polyline(arm, Palette.KRAKEN_OUTLINE, 15.0, true)
		draw_polyline(arm, Palette.KRAKEN, 10.0, true)
		for i: int in range(1, POINTS, 2):
			draw_circle(arm[i], 2.5, Palette.KRAKEN_LIGHT)


# A chain lies around the hull, with a ball at each end.
func _draw_chain() -> void:
	const LINK_LENGTH: float = 11.0
	var links: int = roundi(PI * (radii.x + radii.y) / LINK_LENGTH)
	for i: int in links:
		var angle: float = TAU * i / links
		var at: Vector2 = Vector2.from_angle(angle) * radii
		draw_circle(at, 5.0, Palette.INK, false, 4.5, true)
		draw_circle(at, 5.0, Palette.IRON_LIGHT, false, 2.0, true)
	for side: float in [-1.0, 1.0]:
		var ball: Vector2 = Vector2(-0.8, 0.6 * side) * radii
		draw_circle(ball, 9.0, Palette.IRON)
		draw_circle(ball, 9.0, Palette.INK, false, 2.0, true)
		draw_circle(ball + Vector2(-3.0, -3.0), 3.0, Palette.IRON_LIGHT)
