class_name KrakenWave
extends Node2D
## A round wave that runs outward from the head of the kraken. First the head draws breath: rings run inward, and a
## circle shows how far the wave will get. Then it breaks loose.
##
## Cannonballs that meet it are thrown back at whoever fired them. A ship gets hurt and shoved away, but not below the
## water or inside its shell.

## The wave runs now.
signal broke

@export_range(1.0, 2000.0, 10.0, "suffix:px/s") var speed: float = 420.0
## How far it gets.
@export_range(10.0, 2000.0, 10.0, "suffix:px") var reach: float = 470.0
@export_range(0, 1000, 1) var damage: int = 10
## How hard it shoves, compared with a cannonball.
@export_range(0.0, 20.0, 0.1) var push: float = 6.0
## Which cannonballs it throws back.
@export_flags_2d_physics var ball_mask: int = 4  # player_projectile
## How thick the wall of water is. A cannonball must not get through between two frames.
@export_range(1.0, 500.0, 1.0, "suffix:px") var thickness: float = 44.0

const FADE_TIME: float = 0.4

## Time to draw breath.
var breath_time: float = 1.5
## The ship it can hit.
var prey: OldBarnacle
## Cannonballs fly back as if this battery had fired them.
var thrower: CannonBattery

var _age: float = 0.0
var _has_broken: bool = false
var _has_passed: bool = false  # the ship is behind it, whether it was hit or not

@onready var _rush: EffectSound = $RushSound


func _physics_process(delta: float) -> void:
	_age += delta
	if _age < breath_time:
		return
	if not _has_broken:
		_has_broken = true
		_rush.play_varied(0.6)
		broke.emit()
	if _get_distance() < reach:
		_throw_back_balls()
		_wash_over_prey()
	elif _age > breath_time + reach / speed + maxf(FADE_TIME, _rush.get_play_time()):
		queue_free()


func _process(_delta: float) -> void:
	queue_redraw()


## Nothing comes of it: the head is gone before it could let go.
func call_off() -> void:
	if not _has_broken:
		queue_free()


# How far the wave has got.
func _get_distance() -> float:
	return maxf(_age - breath_time, 0.0) * speed


# Only those inside the wall of water. Whatever got past the wave before it broke flies on.
func _throw_back_balls() -> void:
	const MOST_BALLS: int = 64
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = _get_distance()
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, global_position)
	query.collision_mask = ball_mask
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for found: Dictionary in get_world_2d().direct_space_state.intersect_shape(query, MOST_BALLS):
		var ball: Cannonball = found.collider as Cannonball
		if ball != null and ball.global_position.distance_to(global_position) > _get_distance() - thickness:
			ball.throw_back(thrower)


func _wash_over_prey() -> void:
	if _has_passed or not is_instance_valid(prey) or prey.global_position.distance_to(global_position) > _get_distance():
		return
	_has_passed = true
	var hurtbox: Hurtbox = prey.get_hurtbox()
	if hurtbox.monitorable:  # off while it is under water
		hurtbox.take_hit(damage, global_position.direction_to(prey.global_position) * push)


func _draw() -> void:
	if _age < breath_time:
		_draw_breath(_age / breath_time)
		return
	var distance: float = minf(_get_distance(), reach)
	# It gets weaker on the way, and is gone soon after it has arrived.
	var strength: float = 1.0 - 0.5 * distance / reach
	strength *= 1.0 - clampf((_age - breath_time - reach / speed) / FADE_TIME, 0.0, 1.0)
	if strength <= 0.0 or distance < 1.0:
		return
	draw_arc(Vector2.ZERO, maxf(distance - thickness * 0.5, 1.0), 0.0, TAU, 72, Color(Palette.OCEAN, 0.55 * strength), thickness)
	draw_arc(Vector2.ZERO, distance, 0.0, TAU, 72, Color(Palette.FOAM, strength), 9.0)
	draw_arc(Vector2.ZERO, maxf(distance - thickness, 1.0), 0.0, TAU, 72, Color(Palette.FOAM, 0.5 * strength), 4.0)


func _draw_breath(progress: float) -> void:
	const RINGS: int = 3
	draw_arc(Vector2.ZERO, reach, 0.0, TAU, 72, Color(Palette.PIRATE_RED, 0.35 + 0.45 * progress), 4.0)
	for i: int in RINGS:
		var inward: float = fposmod(1.0 - progress * 2.0 + float(i) / RINGS, 1.0)
		draw_arc(Vector2.ZERO, maxf(reach * inward, 1.0), 0.0, TAU, 72, Color(Palette.FOAM, 0.6 * (1.0 - inward)), 4.0)
