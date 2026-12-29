class_name SoundToggle
extends HBoxContainer
## Shows whether the sound is on and which key switches it. It listens for that key itself, so
## every screen that has one can be muted, even while it is hidden.

@onready var _key: Label = $KeyLabel
@onready var _text: Label = $TextLabel


func _ready() -> void:
	_key.text = InputHints.key_name(&"toggle_sound")
	Settings.changed.connect(_refresh)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_sound"):
		get_viewport().set_input_as_handled()
		Settings.is_sound_on = not Settings.is_sound_on


func _refresh() -> void:
	_text.text = "Sound: on" if Settings.is_sound_on else "Sound: off"
