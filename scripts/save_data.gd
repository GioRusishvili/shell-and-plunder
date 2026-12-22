class_name SaveData
extends RefCounted
## Reads and writes the save file. It only knows about files; GameState decides what goes
## in them.
##
## `user://` is a folder Godot gives each game for its own data. On Linux it is
## ~/.local/share/godot/app_userdata/Shell & Plunder/.

const PATH: String = "user://save.cfg"
## A new save is written here first, then takes the old one's place.
const TEMP_PATH: String = "user://save.cfg.tmp"
## An unreadable save is kept here instead of being overwritten.
const BROKEN_PATH: String = "user://save_broken.cfg"


## The save file's contents, or an empty ConfigFile if there is nothing (readable) saved.
static func read() -> ConfigFile:
	var file: ConfigFile = ConfigFile.new()
	if not FileAccess.file_exists(PATH):
		return file  # a first launch, not a problem
	var error: Error = file.load(PATH)
	if error != OK:
		push_warning("SaveData: can't read %s (%s). Kept a copy as %s and started fresh." % [PATH, error_string(error), BROKEN_PATH])
		DirAccess.copy_absolute(PATH, BROKEN_PATH)
		return ConfigFile.new()
	return file


## Replaces the save file. Returns OK, or what went wrong.
static func write(file: ConfigFile) -> Error:
	# If the game dies halfway through writing, only the temporary file is damaged. Renaming
	# is a single step for the disk, so the real save is always either the old or the new one.
	var error: Error = file.save(TEMP_PATH)
	if error == OK:
		error = DirAccess.rename_absolute(TEMP_PATH, PATH)
	if error != OK:
		push_warning("SaveData: can't write %s (%s)." % [PATH, error_string(error)])
	return error
