class_name HUD
extends CanvasLayer
## Everything drawn on top of the game. A CanvasLayer ignores the camera, so these
## stay fixed on the screen while the world scrolls underneath.
## For now it shows the wind; step 7 adds HP and broadside cooldowns.

## The wind to show. Pick it in the Inspector.
@export var wind: Wind

@onready var _wind_indicator: WindIndicator = $WindIndicator


func _process(_delta: float) -> void:
	# The wind changes a little every frame, so the HUD simply reads it each frame.
	if is_instance_valid(wind):
		_wind_indicator.show_wind(wind.get_direction(), wind.strength)
