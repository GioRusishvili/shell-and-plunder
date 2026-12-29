class_name PauseMenu
extends CanvasLayer
## The pause screen: the game dimmed behind a panel with the controls, and how to
## resume or give up the run.
##
## Its Process Mode is Always, so it keeps working while the rest of the game is
## paused. It only reports what the player asked for; the main scene does the actual
## pausing and leaving.

## The player pressed the pause key again to carry on.
signal resume_requested
## The player pressed the go-home key: give up the run and return to the cove.
signal go_home_requested

## Shows one kind of find in the list.
@export var find_row_scene: PackedScene

# `%Name` finds a node marked "Access as Unique Name" anywhere in this scene, so the
# path doesn't break when the layout around it changes.
@onready var _screen: Control = $Screen
@onready var _settings_button: Button = %SettingsButton
@onready var _settings_screen: SettingsScreen = $SettingsScreen
@onready var _controls: GridContainer = %Controls
@onready var _finds: VBoxContainer = %Finds
@onready var _resume_key: Label = %ResumeKey
@onready var _go_home_key: Label = %GoHomeKey
@onready var _go_home_text: Label = %GoHomeText


func _ready() -> void:
	hide()
	_add_control_row([&"sail_up", &"sail_down"], "Raise / lower the sails")
	_add_control_row([&"steer_left", &"steer_right"], "Steer")
	_add_control_row([&"fire_left", &"fire_right"], "Fire the left / right broadside")
	_add_control_row([&"tuck"], "Hide in the shell")
	_add_control_row([&"dive"], "Dive, for as long as you hold it")
	_add_control_row([&"crew_1", &"crew_2"], "Call your crew")
	_add_control_row([&"walk_up", &"walk_left", &"walk_down", &"walk_right"], "Walk, when you are ashore")
	_add_control_row([&"swing"], "Swing the cutlass, when you are ashore")
	_settings_button.pressed.connect(_on_settings_pressed)
	_settings_screen.closed.connect(_on_settings_closed)
	_resume_key.text = InputHints.key_name(&"pause")
	_go_home_key.text = InputHints.key_name(&"go_home")


## `gold_at_risk` and `passenger` are what giving up the run now would cost. No passenger is null. `haul` is what was found.
func open(gold_at_risk: int, passenger: CrewMember, haul: Haul) -> void:
	_list_finds(haul)
	var losses: PackedStringArray = PackedStringArray()
	if gold_at_risk > 0:
		losses.append("%d gold" % gold_at_risk)
	if passenger != null:
		losses.append(passenger.name)
	_go_home_text.text = "Give up the run" if losses.is_empty() else "Give up the run (lose %s)" % " and ".join(losses)
	show()
	_settings_button.grab_focus()


func close() -> void:
	# A hidden button would still hear the space bar if it kept the focus.
	get_viewport().gui_release_focus()
	hide()


func _on_settings_pressed() -> void:
	_screen.hide()
	_settings_screen.open()


func _on_settings_closed() -> void:
	_screen.show()
	_settings_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return  # closed: let the main scene see the key and open the menu
	if event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()  # nobody else should react to this press
		resume_requested.emit()
	elif event.is_action_pressed(&"go_home"):
		get_viewport().set_input_as_handled()
		go_home_requested.emit()


# One row for each kind of find: picture, name and what it does. With many of them, only the names fit.
func _list_finds(haul: Haul) -> void:
	const MOST_WITH_TEXT: int = 5
	const HEADING: int = 1  # the first child, which always stays
	while _finds.get_child_count() > HEADING:
		var old_row: Node = _finds.get_child(HEADING)
		_finds.remove_child(old_row)
		old_row.queue_free()
	var kinds: Array[Find] = haul.get_kinds()
	_finds.visible = not kinds.is_empty()
	for find: Find in kinds:
		var row: FindRow = find_row_scene.instantiate() as FindRow
		_finds.add_child(row)
		row.show_find(find, haul.count_taken(find), kinds.size() <= MOST_WITH_TEXT)


# Adds one row to the controls table: the keys on a keycap, then what they do.
# Nodes can be built in code just like in the editor: create, set up, add_child().
func _add_control_row(actions: Array[StringName], description: String) -> void:
	var keys: Label = Label.new()
	keys.theme_type_variation = &"KeyCap"
	keys.text = InputHints.key_names(actions)
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_controls.add_child(keys)
	var what: Label = Label.new()
	what.text = description
	_controls.add_child(what)
