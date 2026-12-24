class_name PowderKeg
extends ShipTrick
## Ships that sink blow up and hurt the others around them, with the special shot in the cannons. That can sink the next
## one, which blows up as well.

@export var blast_scene: PackedScene
@export var burst_scene: PackedScene
## Damage, as a share of a cannonball.
@export_range(0.0, 20.0, 0.1) var damage_share: float = 2.0


func _ready() -> void:
	ship.enemy_sunk.connect(_on_enemy_sunk)


func _on_enemy_sunk(at: Vector2) -> void:
	var blast: Blast = blast_scene.instantiate() as Blast
	blast.damage = get_damage(damage_share)
	blast.shot = ship.get_shot()
	blast.shot_damage = get_damage(1.0)
	var burst: HitBurst = burst_scene.instantiate() as HitBurst
	burst.power = 4.0
	burst.splinter_count = 26
	burst.splinter_colors = PackedColorArray([Palette.GOLD, Palette.CRAB, Palette.PIRATE_RED, Palette.INK])
	blast.effect = burst
	# Ships sink in the middle of a hit, when nothing with physics can be added.
	place.call_deferred(blast, at)
