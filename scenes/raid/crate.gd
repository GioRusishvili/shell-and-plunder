class_name Crate
extends StaticBody2D
## A crate of the crab navy's supplies, with gold inside. It stands in the way until somebody smashes it.
##
## barrel.tscn is made from crate.tscn (an inherited scene): the same nodes and script, other settings.

## How much gold is in it.
@export_range(0, 1000, 1) var gold: int = 2
## The burst when it breaks.
@export var burst_scene: PackedScene

## Where the coins and the burst are added. Whoever puts the crate down hands these over.
var pickup_parent: Node
var projectile_parent: Node

@onready var _visuals: CrateVisuals = $Visuals
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _health: Health = $Health
@onready var _hit_flash: HitFlash = $HitFlash
@onready var _loot_drop: LootDrop = $LootDrop
@onready var _body_shape: CollisionShape2D = $BodyShape
@onready var _knock_sound: EffectSound = $KnockSound


func _ready() -> void:
	_hurtbox.hit.connect(_on_hit)


func is_smashed() -> bool:
	return _health.is_dead()


func _on_hit(damage: int, direction: Vector2) -> void:
	if is_smashed():
		return
	_health.take_damage(damage)
	if is_smashed():
		_smash(direction)
	else:
		_visuals.play_hit(direction)
		_hit_flash.flash()
		_knock_sound.play_varied()


# Only planks are left, and nobody trips over those.
func _smash(direction: Vector2) -> void:
	_visuals.is_smashed = true
	_hurtbox.set_active(false)
	_body_shape.set_deferred(&"disabled", true)
	var burst: HitBurst = burst_scene.instantiate() as HitBurst
	burst.direction = direction
	projectile_parent.add_child(burst)
	burst.global_position = global_position
	burst.reset_physics_interpolation()
	if gold > 0:
		_loot_drop.gold = gold
		_loot_drop.pickup_parent = pickup_parent
		_loot_drop.drop(global_position)
