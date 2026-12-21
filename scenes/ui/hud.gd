class_name HUD
extends CanvasLayer
## Everything drawn on top of the game. A CanvasLayer ignores the camera, so these
## stay fixed on the screen while the world scrolls underneath.
##
## It shows Old Barnacle's health (top left), the ships sunk, the wind (top right) and
## how loaded each broadside is (bottom). Health and ships sunk change now and then, so
## the main scene calls show_health() / show_ships_sunk() when they do. The wind and the
## reloads change every frame, so the HUD reads them itself.

## The wind to show. Pick it in the Inspector.
@export var wind: Wind
## The player's ship, for its broadside reloads. Pick it in the Inspector.
@export var player: OldBarnacle

@onready var _health_bar: HealthBar = $HealthBar
@onready var _ships_sunk_label: Label = $ShipsSunkLabel
@onready var _wind_indicator: WindIndicator = $WindIndicator
@onready var _left_gauge: ReloadGauge = $Broadsides/LeftGauge
@onready var _right_gauge: ReloadGauge = $Broadsides/RightGauge


func _process(_delta: float) -> void:
	# The wind changes a little every frame, so the HUD simply reads it each frame.
	if is_instance_valid(wind):
		_wind_indicator.show_wind(wind.get_direction(), wind.strength)
	if is_instance_valid(player):
		_left_gauge.show_reload(player.get_reload_progress(-1))
		_right_gauge.show_reload(player.get_reload_progress(1))


## Shows the player's health. Called by the main scene whenever it changes.
func show_health(current: int, maximum: int) -> void:
	_health_bar.show_health(current, maximum)


## Shows how many crab ships have been sunk. Called by the main scene when it changes.
func show_ships_sunk(count: int) -> void:
	_ships_sunk_label.text = "Ships sunk: %d" % count
