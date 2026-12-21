class_name TargetBarrel
extends StaticBody2D
## A floating practice barrel with a painted bullseye and a cheeky face. Shoot it
## until it breaks apart; a fresh one bobs back up a few seconds later.
##
## It is built from the same components the ships use: a Hurtbox that cannonballs
## find, a Health that counts the damage, and a HitFlash for feedback.

## Emitted when the barrel breaks apart.
signal destroyed

## Seconds before a broken barrel comes back.
@export_range(0.5, 60.0, 0.5, "suffix:s") var respawn_time: float = 5.0
## The burst of splinters played when the barrel breaks.
@export var break_effect_scene: PackedScene
## The splash played when the barrel breaks.
@export var splash_scene: PackedScene

var _respawn_time_left: float = 0.0

@onready var _health: Health = $Health
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _hit_flash: HitFlash = $HitFlash
@onready var _visuals: TargetBarrelVisuals = $Visuals
@onready var _body_shape: CollisionShape2D = $BodyShape


func _ready() -> void:
	_hurtbox.hit.connect(_on_hurtbox_hit)
	_health.died.connect(_on_died)


func _physics_process(delta: float) -> void:
	if _respawn_time_left <= 0.0:
		return
	_respawn_time_left -= delta
	if _respawn_time_left <= 0.0:
		_respawn()


func _on_hurtbox_hit(damage: int, direction: Vector2) -> void:
	if _health.is_dead():
		return  # a second ball arriving in the same frame as the fatal one
	_health.take_damage(damage)
	_hit_flash.flash()
	_visuals.damage = 1.0 - _health.get_ratio()
	_visuals.play_hit(direction)


func _on_died() -> void:
	_set_solid(false)
	_visuals.hide()
	# The effects are the barrel's children: the barrel stays put, so they do too.
	if break_effect_scene != null:
		var burst: HitBurst = break_effect_scene.instantiate() as HitBurst
		burst.power = 2.2
		burst.splinter_count = 16
		burst.splinter_colors = PackedColorArray([Palette.WOOD, Palette.WOOD_DARK, Palette.PIRATE_RED, Palette.WHITE])
		add_child(burst)
	if splash_scene != null:
		var splash: Splash = splash_scene.instantiate() as Splash
		splash.ring_radius = 70.0
		add_child(splash)
	_respawn_time_left = respawn_time
	destroyed.emit()


func _respawn() -> void:
	_health.restore()
	_visuals.damage = 0.0
	_visuals.show()
	_visuals.play_pop_in()
	_set_solid(true)


# A broken barrel can't be bumped into or hit. Deferred: physics settings can't change
# in the middle of a physics step, which is where hits come from.
func _set_solid(solid: bool) -> void:
	_body_shape.set_deferred(&"disabled", not solid)
	_hurtbox.set_active(solid)
