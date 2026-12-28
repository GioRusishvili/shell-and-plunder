class_name FlyingPearl
extends FlyingCrown
## The pearl on its way home. It flies just like the crown did, only the picture is another one.


func _draw_prize(up: float) -> void:
	PearlArt.draw_pearl(self, Vector2(0.0, -up), 9.0, 1.0)
