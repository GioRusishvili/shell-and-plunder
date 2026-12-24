class_name MortarShot
extends Node2D
## A heavy ball that a mortar lobs high into the air. It flies over ships and islands and only hurts whoever is
## inside its mark when it comes down.
##
## The node itself lies where the shot will land, and only the ball's drawing flies.

## The splash shown when it lands in the sea.
@export var splash_scene: PackedScene
## The burst shown when it strikes something.
@export var hit_effect_scene: PackedScene
## What flies up when it lands on an island.
@export var ground_colors: PackedColorArray = PackedColorArray([Palette.SAND, Palette.SAND_WET, Palette.WHITE])

const RING_SCALE: float = 2.4

var _from: Vector2 = Vector2.ZERO
var _fall_time: float = 1.0
var _radius: float = 60.0
var _damage: int = 10
var _strike_mask: int = 1  # player
var _age: float = 0.0

@onready var _mark: StrikeMark = $StrikeMark
@onready var _ball: CannonballVisuals = $Ball
@onready var _whistle: EffectSound = $Whistle


## Sets the shot up before it is added to the world. `from` is where the mortar stands, seen from the landing spot.
func launch(from: Vector2, fall_time: float, radius: float, damage: int, strike_mask: int) -> void:
	_from = from
	_fall_time = fall_time
	_radius = radius
	_damage = damage
	_strike_mask = strike_mask


func _ready() -> void:
	_mark.radius = _radius
	_mark.ring_scale = RING_SCALE
	_ball.position = _from
	_whistle.play_varied()


func _physics_process(delta: float) -> void:
	if _age >= _fall_time:
		return
	_age += delta
	var progress: float = minf(_age / _fall_time, 1.0)
	_ball.position = _from.lerp(Vector2.ZERO, progress)
	_ball.flight_progress = progress
	_mark.show_countdown(progress, true)
	if progress >= 1.0:
		_land()


func _land() -> void:
	_mark.hide()
	_ball.hide()
	_whistle.stop()
	var effect: Node2D = _strike()
	# The shot removes itself when its last effect is over.
	effect.tree_exiting.connect(queue_free)
	add_child(effect)


# Hits whoever is there, and returns what there is to see of it.
func _strike() -> Node2D:
	var hurtbox: Hurtbox = Hurtbox.find_at(self, global_position, _radius, _strike_mask)
	var has_hit: bool = hurtbox != null and hurtbox.take_hit(_damage, global_position.direction_to(hurtbox.global_position))
	if has_hit or OpenWater.is_land_at(self, global_position):
		var burst: HitBurst = hit_effect_scene.instantiate() as HitBurst
		burst.power = 1.8
		burst.splinter_count = 14
		if not has_hit:
			burst.splinter_colors = ground_colors
		return burst
	var splash: Splash = splash_scene.instantiate() as Splash
	splash.ring_radius = _radius * 1.4
	splash.duration = 0.9
	splash.droplet_count = 12
	return splash
