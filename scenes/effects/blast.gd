class_name Blast
extends Node2D
## Hurts everybody in a circle, once, and shoves them away from its middle. It can have a fuse. In the end it plays its
## effect and removes itself together with it.

@export_range(1.0, 1000.0, 1.0, "suffix:px") var radius: float = 190.0
## Whom it hurts.
@export_flags_2d_physics var strike_mask: int = 2  # enemy
## How hard it shoves, compared with an ordinary cannonball.
@export_range(0.0, 20.0, 0.1) var push: float = 3.0
## Seconds until it goes off.
@export_range(0.0, 10.0, 0.05, "suffix:s") var fuse: float = 0.0

## Set these before adding it.
var damage: int = 10
## The special shot it leaves behind on everybody, or null, and the damage of an ordinary ball of that kind.
var shot: Shot
var shot_damage: int = 0
## What it looks like: a node that removes itself when it is over.
var effect: Node2D

var _age: float = 0.0
var _has_gone_off: bool = false


func _physics_process(delta: float) -> void:
	_age += delta
	if not _has_gone_off and _age >= fuse:
		_go_off()


func _process(_delta: float) -> void:
	if not _has_gone_off:
		queue_redraw()


func _go_off() -> void:
	_has_gone_off = true
	queue_redraw()
	for hurtbox: Hurtbox in Hurtbox.find_all_at(self, global_position, radius, strike_mask):
		var away: Vector2 = global_position.direction_to(hurtbox.global_position)
		if hurtbox.take_hit(damage, away * push) and shot != null:
			hurtbox.afflict(shot, shot_damage)
	if effect == null:
		queue_free()
		return
	effect.tree_exiting.connect(queue_free)
	add_child(effect)


# While the fuse burns, a circle closes in on the reach of the blast.
func _draw() -> void:
	if _has_gone_off or fuse <= 0.0:
		return
	var progress: float = clampf(_age / fuse, 0.0, 1.0)
	draw_circle(Vector2.ZERO, radius * progress, Color(Palette.GOLD, 0.25 * progress))
	draw_circle(Vector2.ZERO, radius, Color(Palette.PIRATE_RED, 0.6 * progress), false, 3.0, true)
