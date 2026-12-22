class_name Harbour
extends Landmark
## Home, where every run begins. Coming back and docking here ends the run safely, with all the
## gold aboard.
##
## The pier reaches out into the water on the right (+X) side of the island. It is solid.

## Old Barnacle is back in the harbour.
signal came_home

## The run starts beside the pier, so coming home only counts after sailing this far away.
@export_range(0.0, 5000.0, 10.0, "suffix:px") var leave_distance: float = 700.0
## How far the pier reaches out from the shore.
@export_range(0.0, 500.0, 1.0, "suffix:px") var pier_length: float = 62.0

var _has_left: bool = false

@onready var _visuals: HarbourVisuals = $Visuals
@onready var _pier_shape: CollisionShape2D = $Pier/PierShape


# The first point of a shoreline lies straight to the right of the middle. The pier starts
# there, a little way up the beach.
func settle(shore: PackedVector2Array) -> void:
	const ON_THE_BEACH: float = 46.0
	var pier: Rect2 = Rect2(shore[0].x - ON_THE_BEACH, -23.0, ON_THE_BEACH + pier_length, 46.0)
	_visuals.pier = pier
	(_pier_shape.shape as RectangleShape2D).size = pier.size
	_pier_shape.position = pier.get_center()


func _physics_process(_delta: float) -> void:
	if global_position.distance_to(player.global_position) > leave_distance:
		_has_left = true


# At other islands a ship pressed against the beach under full sail counts as docked. Here that
# would end the run by accident in the middle of a fight, so the sails must be down.
func can_visit() -> bool:
	return _has_left and not is_used and player.sail_level == 0


func visit() -> void:
	is_used = true
	came_home.emit()


func get_hint() -> String:
	return "Lower the sails to go home" if _has_left and not is_used else ""


func get_symbol() -> Symbol:
	return Symbol.HOME
