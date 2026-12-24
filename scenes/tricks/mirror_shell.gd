class_name MirrorShell
extends ShipTrick
## Cannonballs that hit the shell fly back to whoever fired them.


func _ready() -> void:
	ship.get_hurtbox().thrown_back_by = ship.get_batteries()[0]
