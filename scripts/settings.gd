extends Node
## How the player likes the game: how loud, how shaky, and whether it fills the screen.
##
## This is an autoload, like GameState. It has a file of its own, because none of this is progress: somebody who starts
## from the beginning doesn't want to set the volume again.

## Something has changed. Whoever shows or uses a setting can look again.
signal changed

const PATH: String = "user://settings.cfg"
## With this volume, everything is as loud as it is in the audio bus layout. So there is some room to go louder.
const USUAL_VOLUME: float = 0.8
## The buses behind each of the two volumes.
const MUSIC_BUSES: Array[StringName] = [&"Music"]
const SOUND_BUSES: Array[StringName] = [&"Effects", &"Ambience"]
## Dragging a slider changes a setting many times a second. The file is only written when it has been quiet for this long.
const SAVE_DELAY: float = 0.4

## Whether the game makes any sound at all.
var is_sound_on: bool = true:
	set(value):
		is_sound_on = value
		_on_changed()
## From 0 to 1.
var music_volume: float = USUAL_VOLUME:
	set(value):
		music_volume = clampf(value, 0.0, 1.0)
		_on_changed()
## From 0 to 1, for everything but the music.
var sound_volume: float = USUAL_VOLUME:
	set(value):
		sound_volume = clampf(value, 0.0, 1.0)
		_on_changed()
## How much the picture shakes, from 0 to 1.
var shake: float = 1.0:
	set(value):
		shake = clampf(value, 0.0, 1.0)
		_on_changed()
var is_full_screen: bool = false:
	set(value):
		is_full_screen = value
		_on_changed()

var _usual_db: Dictionary[StringName, float] = {}  # what the bus layout says
var _is_loading: bool = false
var _save_in: float = 0.0  # 0 = nothing to save


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # the pause menu leads to the settings
	for bus: StringName in MUSIC_BUSES + SOUND_BUSES:
		_usual_db[bus] = AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus))
	_load()
	_apply()


func _process(delta: float) -> void:
	if _save_in > 0.0:
		_save_in -= delta
		if _save_in <= 0.0:
			_save()


# The game is being closed.
func _exit_tree() -> void:
	if _save_in > 0.0:
		_save()


## A game inside of the editor can't fill the screen, and one without a window can't either.
func can_be_full_screen() -> bool:
	return DisplayServer.get_name() != "headless" and not Engine.is_embedded_in_editor()


func _on_changed() -> void:
	if _is_loading:
		return
	_apply()
	_save_in = SAVE_DELAY
	changed.emit()


func _apply() -> void:
	# Every sound runs through the Master bus in the end, so muting that one is enough.
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Master"), not is_sound_on)
	_set_volume(MUSIC_BUSES, music_volume)
	_set_volume(SOUND_BUSES, sound_volume)
	if can_be_full_screen():
		var mode: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_FULLSCREEN if is_full_screen else DisplayServer.WINDOW_MODE_WINDOWED
		var is_filled: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		if is_filled != is_full_screen:  # or a maximized window would shrink for no reason
			DisplayServer.window_set_mode(mode)


# Ears don't hear in even steps: at half the strength, a sound is still far more than half as loud. Squared, the middle of
# the slider sounds like the middle.
func _set_volume(buses: Array[StringName], volume: float) -> void:
	for bus: StringName in buses:
		var index: int = AudioServer.get_bus_index(bus)
		AudioServer.set_bus_mute(index, volume <= 0.0)
		AudioServer.set_bus_volume_db(index, _usual_db[bus] + linear_to_db(maxf(pow(volume / USUAL_VOLUME, 2.0), 0.0001)))


func _load() -> void:
	_is_loading = true
	var file: ConfigFile = SaveData.read(PATH)
	if not FileAccess.file_exists(PATH):
		# Before there were settings, the saved game remembered whether the sound was on.
		var old_file: ConfigFile = SaveData.read()
		if old_file.has_section_key("settings", "sound"):
			file.set_value("sound", "on", old_file.get_value("settings", "sound"))
			_save_in = SAVE_DELAY
	is_sound_on = _read_switch(file, "sound", "on", true)
	music_volume = _read_share(file, "sound", "music", USUAL_VOLUME)
	sound_volume = _read_share(file, "sound", "sounds", USUAL_VOLUME)
	shake = _read_share(file, "picture", "shake", 1.0)
	is_full_screen = _read_switch(file, "picture", "full_screen", false)
	_is_loading = false


func _save() -> void:
	_save_in = 0.0
	var file: ConfigFile = ConfigFile.new()
	file.set_value("sound", "on", is_sound_on)
	file.set_value("sound", "music", music_volume)
	file.set_value("sound", "sounds", sound_volume)
	file.set_value("picture", "shake", shake)
	file.set_value("picture", "full_screen", is_full_screen)
	SaveData.write(file, PATH)


# The file is a text file anyone can edit, so check what comes out of it.
func _read_switch(file: ConfigFile, section: String, key: String, usual: bool) -> bool:
	var value: Variant = file.get_value(section, key, usual)
	return value if value is bool else usual


func _read_share(file: ConfigFile, section: String, key: String, usual: float) -> float:
	var value: Variant = file.get_value(section, key, usual)
	if not (value is float or value is int) or not is_finite(value):
		return usual
	return clampf(value, 0.0, 1.0)
