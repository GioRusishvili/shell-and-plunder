class_name DockPrompt
extends PanelContainer
## Tells the player how to dock while Old Barnacle is beside an island, and how far it has come.

@onready var _hint: Label = $Rows/Line/HintLabel
@onready var _key: Label = $Rows/Line/KeyLabel
@onready var _bar: ProgressBar = $Rows/Bar


func _ready() -> void:
	_key.text = InputHints.key_name(&"sail_down")
	hide()


## Shows how docking at `island` is going, or nothing if it is null. Call it every frame.
func show_docking(island: Island) -> void:
	if island == null or island.landmark == null:
		hide()
		return
	var zone: DockZone = island.get_dock_zone()
	var is_docking: bool = zone.progress > 0.0
	if not zone.can_dock():
		_hint.text = island.landmark.get_hint()
	else:
		_hint.text = island.landmark.docking_hint if is_docking else island.landmark.dock_hint
	_key.visible = zone.can_dock() and not is_docking
	_bar.visible = zone.can_dock()
	_bar.value = zone.progress
	visible = not _hint.text.is_empty()
