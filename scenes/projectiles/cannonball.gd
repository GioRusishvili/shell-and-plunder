class_name Cannonball
extends Area2D
## A cannonball skimming over the water. It flies in a straight line until it strikes
## a Hurtbox or an island, or until its flight time is up and it drops into the sea.
##
## An armored Hurtbox sends it away: it bounces off, hurts nobody any more and drops into the sea. Unless that Hurtbox
## throws cannonballs back: then it flies home.
##
## In the end it becomes its own effect: the ball hides, a burst or a splash plays
## as its child, and the cannonball removes itself once that effect is gone.

## The splash shown when the ball drops into the sea.
@export var splash_scene: PackedScene
## The burst shown when the ball strikes something.
@export var hit_effect_scene: PackedScene
## What stops the ball without being hurt by it: islands. (Whom the ball can hurt is up to
## the CannonBattery that fires it.)
@export_flags_2d_physics var blocked_by: int = 16  # world
## What flies up when the ball strikes one of those.
@export var ground_colors: PackedColorArray = PackedColorArray([Palette.SAND, Palette.SAND_WET, Palette.WHITE])
## Share of its speed the ball keeps when it bounces off a shell.
@export_range(0.0, 1.0, 0.05) var bounce_speed: float = 0.6
## How long a whole flight takes after a bounce. Off the top of a shell it is shorter.
@export_range(0.05, 5.0, 0.05, "suffix:s") var bounce_time: float = 0.6

## What kind of shot it is. Null for an ordinary cannonball. Set it before adding the ball.
var shot: Shot
## The battery that fired it, which is where it goes when it is thrown back.
var fired_by: CannonBattery
## Damage an ordinary ball deals on a hit.
var damage: int = 10
var velocity: Vector2 = Vector2.ZERO
var flight_time: float = 1.0

var _age: float = 0.0
var _stopped: bool = false

@onready var _visuals: CannonballVisuals = $Visuals


## Sets the ball up before it is added to the world.
func launch(launch_velocity: Vector2, seconds_in_flight: float, hit_damage: int) -> void:
	velocity = launch_velocity
	flight_time = seconds_in_flight
	damage = hit_damage


func _ready() -> void:
	# area_entered fires when another Area2D on a layer in our mask starts overlapping us.
	area_entered.connect(_on_area_entered)
	# body_entered does the same for solid bodies, such as islands. Keep the ball's Monitorable
	# on: Godot treats an area without it as static, and two static things never meet.
	collision_mask |= blocked_by  # `|` adds these layers to the ones already in the mask
	body_entered.connect(_on_body_entered)
	_show_shot()


func _physics_process(delta: float) -> void:
	if _stopped:
		return
	_age += delta
	position += velocity * delta
	if _age >= flight_time:
		_stop_with(_make_effect(splash_scene))


func _process(_delta: float) -> void:
	_visuals.flight_progress = clampf(_age / flight_time, 0.0, 1.0)


func _on_area_entered(area: Area2D) -> void:
	var hurtbox: Hurtbox = area as Hurtbox
	if _stopped or hurtbox == null:
		return
	var direction: Vector2 = velocity.normalized()
	var hit_damage: int = damage if shot == null else shot.get_damage(damage, _age / flight_time)
	var push: float = 1.0 if shot == null else shot.push
	if not hurtbox.take_hit(hit_damage, direction * push):
		if hurtbox.thrown_back_by != null and fired_by != null:
			throw_back(hurtbox.thrown_back_by)
		else:
			_bounce_off(hurtbox.global_position)
		return
	if shot != null:
		hurtbox.afflict(shot, damage)
	var burst: HitBurst = _make_effect(hit_effect_scene) as HitBurst
	if burst != null:
		burst.direction = direction
		burst.power = _visuals.get_size()
	_stop_with(burst)


# Ships and barrels are bodies too, but those are hit through their Hurtbox.
func _on_body_entered(body: Node2D) -> void:
	var solid: CollisionObject2D = body as CollisionObject2D
	if _stopped or solid == null or solid.collision_layer & blocked_by == 0:
		return
	var burst: HitBurst = _make_effect(hit_effect_scene) as HitBurst
	if burst != null:
		burst.direction = -velocity.normalized()  # the sand sprays back at the shooter
		burst.splinter_colors = ground_colors
	_stop_with(burst)


# Bounces off something round with its middle at `middle`.
func _bounce_off(middle: Vector2) -> void:
	var outward: Vector2 = (global_position - middle).normalized()
	if velocity.dot(outward) < 0.0:  # only if it isn't on its way out already
		velocity = velocity.bounce(outward)
	velocity *= bounce_speed
	# From now on only land can stop it.
	set_deferred(&"collision_mask", blocked_by)
	# The arc goes on at the height the ball has now: as high on the way up as on the way down.
	var progress: float = _age / flight_time
	flight_time = bounce_time
	_age = bounce_time * minf(progress, 1.0 - progress)


## Sends it back to whoever fired it. From now on it belongs to the other side: it hits as hard as that side's cannonballs
## and carries their special shot.
func throw_back(new_owner: CannonBattery) -> void:
	const OVERSHOOT: float = 80.0
	if _stopped:
		return
	var speed: float = maxf(velocity.length(), new_owner.projectile_speed)
	var way: Vector2 = -velocity
	if is_instance_valid(fired_by):
		way = fired_by.global_position - global_position
		way += fired_by.carrier_velocity * way.length() / speed  # the ship sails on in the meantime
	velocity = way.normalized() * speed
	flight_time = (way.length() + OVERSHOOT) / speed
	_age = 0.0
	damage = new_owner.damage
	shot = new_owner.shot
	fired_by = new_owner
	_show_shot()
	# Physics settings can't change mid-hit, so these wait for the end of the frame.
	set_deferred(&"collision_layer", new_owner.projectile_layer)
	set_deferred(&"collision_mask", new_owner.projectile_mask | blocked_by)


func _show_shot() -> void:
	_visuals.look = Shot.Look.BALL if shot == null else shot.look


func _make_effect(scene: PackedScene) -> Node2D:
	if scene == null:
		return null
	return scene.instantiate() as Node2D


# Stops the ball where it is and plays its last effect. The ball removes itself when
# that effect leaves the scene tree (effects remove themselves when they finish).
func _stop_with(effect: Node2D) -> void:
	_stopped = true
	set_deferred(&"monitoring", false)  # a stopped ball can't hit anything
	_visuals.hide()
	if effect == null:
		queue_free()
		return
	effect.tree_exiting.connect(queue_free)
	add_child(effect)
