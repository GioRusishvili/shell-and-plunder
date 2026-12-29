class_name SettingsScreen
extends CanvasLayer
## Sliders and switches for everything in Settings. The cove and the pause menu both have one.
##
## Its Process Mode is Always, so it also works in a paused game. In the cove, it also offers to start from the beginning,
## and to change between two saved games. At sea that would throw away the voyage, so nobody offers it there.

## The player is done, and whoever opened this screen can go on.
signal closed
## Another game has been loaded, so everything on the screen has to be shown again.
signal game_changed

## Whether the buttons for starting over are shown.
@export var has_game_buttons: bool = false

@onready var _panel: PanelContainer = %Panel
@onready var _music: HSlider = %Music
@onready var _sounds: HSlider = %Sounds
@onready var _shake: HSlider = %Shake
@onready var _sound_on: CheckButton = %SoundOn
@onready var _full_screen: CheckButton = %FullScreen
@onready var _full_screen_label: Label = %FullScreenLabel
@onready var _game_buttons: VBoxContainer = %GameButtons
@onready var _start_over: Button = %StartOver
@onready var _switch_game: Button = %SwitchGame
@onready var _done: Button = %Done
@onready var _question: PanelContainer = %Question
@onready var _question_text: Label = %QuestionText
@onready var _yes: Button = %Yes
@onready var _no: Button = %No
@onready var _tick: AudioStreamPlayer = $Tick


func _ready() -> void:
	hide()
	_music.value_changed.connect(func(value: float) -> void: Settings.music_volume = value)
	_sounds.value_changed.connect(_on_sounds_changed)
	_shake.value_changed.connect(func(value: float) -> void: Settings.shake = value)
	_sound_on.toggled.connect(func(is_on: bool) -> void: Settings.is_sound_on = is_on)
	_full_screen.toggled.connect(func(is_on: bool) -> void: Settings.is_full_screen = is_on)
	Settings.changed.connect(_refresh)
	_done.pressed.connect(close)
	_start_over.pressed.connect(_ask)
	_switch_game.pressed.connect(_on_switch_game_pressed)
	_yes.pressed.connect(_on_yes_pressed)
	_no.pressed.connect(_take_back)


func open() -> void:
	_game_buttons.visible = has_game_buttons
	_switch_game.visible = GameState.has_other_game()
	if _switch_game.visible:
		_switch_game.text = "Switch to my other game (%s)" % GameState.describe(true)
	_full_screen.disabled = not Settings.can_be_full_screen()
	_full_screen_label.text = "Full screen" if not _full_screen.disabled else "Full screen (not inside the editor)"
	_refresh()
	_question.hide()
	_panel.show()
	show()
	_music.grab_focus()


func close() -> void:
	# A hidden button would still hear the space bar if it kept the focus.
	get_viewport().gui_release_focus()
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	# The keys of the pause menu below mean nothing in here: "give up" must not work through a closed door.
	for action: StringName in [&"pause", &"go_home"]:
		if event.is_action_pressed(action):
			get_viewport().set_input_as_handled()
			if _question.visible:
				_take_back()
			else:
				close()


# set_value_no_signal: showing a value is not the same as changing it.
func _refresh() -> void:
	_music.set_value_no_signal(Settings.music_volume)
	_sounds.set_value_no_signal(Settings.sound_volume)
	_shake.set_value_no_signal(Settings.shake)
	_sound_on.set_pressed_no_signal(Settings.is_sound_on)
	_full_screen.set_pressed_no_signal(Settings.is_full_screen)


# A tick lets the player hear how loud it is now.
func _on_sounds_changed(value: float) -> void:
	Settings.sound_volume = value
	_tick.play()


func _ask() -> void:
	var fate: String = "This game is kept, and you can switch back to it at any time."
	if not GameState.would_be_kept():
		fate = "Your other game has come further, so that one is kept (%s). This one is gone for good." % GameState.describe(true)
	_question_text.text = "You begin with an empty treasure chest, without upgrades and without a crew.\n\nThis game: %s.\n%s" % [GameState.describe(false), fate]
	_panel.hide()
	_question.show()
	_no.grab_focus()  # so a careless press of a key changes nothing


func _take_back() -> void:
	_question.hide()
	_panel.show()
	_start_over.grab_focus()


func _on_yes_pressed() -> void:
	if GameState.start_over():
		game_changed.emit()
	else:
		_question_text.text = "The old game can't be saved, so nothing was changed. Is the disk full?"


func _on_switch_game_pressed() -> void:
	if GameState.switch_game():
		game_changed.emit()
