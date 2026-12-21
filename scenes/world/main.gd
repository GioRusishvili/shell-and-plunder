extends Node2D
## The main scene's own script. It wires its children together: children report
## upward with signals, and this script listens and calls down into the others.

@export_group("Screen shake")
## Shake added each time Old Barnacle is hit (0 to 1; shakes add up).
@export_range(0.0, 1.0, 0.05) var player_hit_shake: float = 0.45
## Shake added when a target is destroyed (0 to 1; shakes add up).
@export_range(0.0, 1.0, 0.05) var target_destroyed_shake: float = 0.55

@onready var _camera: GameCamera = $GameCamera
@onready var _barnacle: OldBarnacle = $OldBarnacle
@onready var _targets: Node2D = $Targets


func _ready() -> void:
	_barnacle.damaged.connect(_on_player_damaged)
	for child: Node in _targets.get_children():
		var barrel: TargetBarrel = child as TargetBarrel
		if barrel != null:
			barrel.destroyed.connect(_on_target_destroyed)


func _on_player_damaged(_amount: int) -> void:
	_camera.add_trauma(player_hit_shake)


func _on_target_destroyed() -> void:
	_camera.add_trauma(target_destroyed_shake)
