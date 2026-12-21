class_name GameOverScreen
extends CanvasLayer
## Shown after Old Barnacle sinks: the run's results and how to start again.
## The game keeps running behind it (the sea still moves); it is not paused.

## The player pressed the restart key.
signal restart_requested

## How long the screen takes to fade in.
@export_range(0.0, 5.0, 0.05, "suffix:s") var fade_time: float = 0.6

@onready var _screen: Control = $Screen
@onready var _stats: Label = %Stats
@onready var _restart_key: Label = %RestartKey


func _ready() -> void:
	hide()
	_restart_key.text = InputHints.key_name(&"restart")


## Fades in, showing how many ships were sunk and how long the run lasted.
func open(ships_sunk: int, seconds_afloat: float) -> void:
	_stats.text = "Ships sunk: %d\nTime afloat: %s" % [ships_sunk, _format_time(seconds_afloat)]
	show()
	_screen.modulate.a = 0.0
	# A Tween changes a property smoothly over time: here from see-through to solid.
	create_tween().tween_property(_screen, ^"modulate:a", 1.0, fade_time)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"restart"):
		get_viewport().set_input_as_handled()
		restart_requested.emit()


# 102.4 seconds -> "1:42"
static func _format_time(seconds: float) -> String:
	var whole_seconds: int = floori(seconds)
	return "%d:%02d" % [floori(seconds / 60.0), whole_seconds % 60]
