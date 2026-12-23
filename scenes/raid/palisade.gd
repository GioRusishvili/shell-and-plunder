class_name Palisade
extends StaticBody2D
## A wall of sharpened stakes. Nobody gets through, nobody sees through it, and no blade or coconut does either.
##
## build() turns a line into a wall: one long, thin shape for each piece of the line.

## Half of how thick the wall is.
@export_range(1.0, 100.0, 0.5, "suffix:px") var half_thickness: float = 7.0

@onready var _visuals: PalisadeVisuals = $Visuals


## Builds the wall along a line, around this node's position.
func build(line: PackedVector2Array) -> void:
	for i: int in range(1, line.size()):
		var way: Vector2 = line[i] - line[i - 1]
		var capsule: CapsuleShape2D = CapsuleShape2D.new()
		capsule.radius = half_thickness
		capsule.height = way.length() + half_thickness * 2.0
		var piece: CollisionShape2D = CollisionShape2D.new()
		piece.shape = capsule
		piece.position = (line[i] + line[i - 1]) * 0.5
		piece.rotation = way.angle() + PI / 2.0  # a capsule stands upright
		add_child(piece)
	_visuals.line = line
