class_name CrabFort
extends Landmark
## A crab navy fort. Its cannons fire at Old Barnacle when it comes near. Once the fort is shot
## to pieces, the ship can dock and take the chest it was guarding.
##
## A palisade runs along the whole shore, so a cannonball that reaches the island hits the fort.
## The fort's own cannons stand high up on the tower and fire over it.

## The fort has fallen.
signal destroyed

## It fires at ships closer than this, measured from the tower.
@export_range(0.0, 3000.0, 10.0, "suffix:px") var attack_range: float = 580.0
## How fast the tower turns. A quick ship can outrun its aim.
@export_range(0.0, 360.0, 1.0, "radians_as_degrees") var turn_rate: float = deg_to_rad(60.0)
## It fires when it aims this close to the right direction.
@export_range(0.0, 90.0, 1.0, "radians_as_degrees") var fire_arc: float = deg_to_rad(5.0)
## How well it aims ahead of a moving ship: 0 at where it is, 1 at where it will be.
@export_range(0.0, 1.0, 0.05) var lead_accuracy: float = 0.6
## The burst of splinters when it falls.
@export var burst_scene: PackedScene

@onready var _visuals: CrabFortVisuals = $Visuals
@onready var _chest: TreasureChest = $TreasureChest
@onready var _battery: CannonBattery = $Battery
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _wall_shape: CollisionPolygon2D = $Hurtbox/WallShape
@onready var _health: Health = $Health
@onready var _hit_flash: HitFlash = $HitFlash
@onready var _status_effects: StatusEffects = $StatusEffects


func _ready() -> void:
	_battery.projectile_parent = projectile_parent
	_battery.fired.connect(_on_battery_fired)
	_status_effects.health = _health
	_hurtbox.hit.connect(_on_hurtbox_hit)
	_hurtbox.afflicted.connect(_status_effects.suffer)
	_health.damaged.connect(_show_damage.unbind(1))
	_health.died.connect(_status_effects.stop)
	_health.died.connect(_on_died)
	# The chest is a landmark of its own. The fort only keeps it shut away.
	_chest.player = player
	_chest.pickup_parent = pickup_parent
	_chest.announced.connect(announced.emit)
	_chest.hide()


# The palisade follows the shore. What can be hit reaches a little farther out, so a ball
# meets it before it meets the land, which would stop it.
func settle(shore: PackedVector2Array) -> void:
	var wall: PackedVector2Array = PackedVector2Array()
	var target: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in shore:
		wall.append(point - point.normalized() * 30.0)
		target.append(point + point.normalized() * 24.0)
	_visuals.wall = wall
	_wall_shape.polygon = target


func _physics_process(delta: float) -> void:
	_visuals.is_puzzled = false
	if _health.is_dead() or player.is_sunk:
		return
	var to_player: Vector2 = player.global_position - global_position
	if to_player.length() > attack_range:
		return
	if player.is_in_smoke:
		_visuals.is_puzzled = true
		return
	var flight: float = to_player.length() / _battery.projectile_speed
	var aim: float = (to_player + player.velocity * flight * lead_accuracy).angle()
	_battery.rotation = rotate_toward(_battery.rotation, aim, turn_rate * delta)
	if absf(angle_difference(_battery.rotation, aim)) < fire_arc:
		_battery.fire()


func _process(_delta: float) -> void:
	_visuals.aim = _battery.rotation


func can_visit() -> bool:
	return _health.is_dead() and _chest.can_visit()


func visit() -> void:
	is_used = true
	_chest.visit()
	find_found.emit()


func get_hint() -> String:
	return "" if _health.is_dead() else "Destroy the fort first"


func get_symbol() -> Symbol:
	return _chest.get_symbol() if _health.is_dead() else Symbol.FORT


func _on_battery_fired(_direction: Vector2) -> void:
	_visuals.play_recoil()


func _on_hurtbox_hit(damage: int, _direction: Vector2) -> void:
	_health.take_damage(damage)
	_hit_flash.flash()


# Flames do damage too, without a hit.
func _show_damage() -> void:
	_visuals.damage = 1.0 - _health.get_ratio()


func _on_died() -> void:
	_hurtbox.set_active(false)
	_visuals.is_destroyed = true
	_chest.show()
	if burst_scene != null:
		var burst: HitBurst = burst_scene.instantiate() as HitBurst
		burst.power = 5.0
		burst.splinter_count = 32
		burst.splinter_colors = PackedColorArray([Palette.WOOD, Palette.WOOD_DARK, Palette.IRON_LIGHT, Palette.CRAB])
		add_child(burst)
	announced.emit("Fort destroyed!", "Dock to take its treasure")
	destroyed.emit()
