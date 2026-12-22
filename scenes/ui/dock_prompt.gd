class_name DockPrompt
extends PanelContainer
## Tells the player how to dock while Old Barnacle is beside an island, and how far it has come.

@onready var _hint: Label = $Rows/Line/HintLabel
@onready var _key: Label = $Rows/Line/KeyLabel
@onready var _bar: ProgressBar = $Rows/Bar


func _ready() -> void:
	_key.text = InputHints.key_name(&"sail_down")
	hide()


## Shows docking at `zone`, or nothing if it is null. Call it every frame.
func show_docking(zone: DockZone) -> void:
	visible = zone != null
	if zone == null:
		return
	var is_docking: bool = zone.progress > 0.0
	_hint.text = "Docking..." if is_docking else "Slow down to dock"
	_key.visible = not is_docking
	_bar.value = zone.progress
