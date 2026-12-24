class_name BigSplash
extends ShipTrick
## Coming up from a dive makes a wave that hurts ships and shoves them away.

@export var blast_scene: PackedScene
@export var splash_scene: PackedScene
## Damage, as a share of a cannonball.
@export_range(0.0, 20.0, 0.1) var damage_share: float = 2.5


func _ready() -> void:
	ship.get_dive().surfaced.connect(_on_surfaced)


func _on_surfaced() -> void:
	if is_ship_busy():
		return
	var blast: Blast = blast_scene.instantiate() as Blast
	blast.damage = get_damage(damage_share)
	var splash: Splash = splash_scene.instantiate() as Splash
	splash.ring_radius = blast.radius
	splash.droplet_count = 24
	splash.duration = 0.9
	blast.effect = splash
	place(blast, ship.global_position)
