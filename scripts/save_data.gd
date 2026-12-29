class_name SaveData
extends RefCounted
## Reads and writes the saved game and the settings. It only knows about files; GameState and Settings decide what goes
## in them.
##
## `user://` is a folder Godot gives each game for its own data. On Linux it is
## ~/.local/share/godot/app_userdata/Shell & Plunder/.

## Where the game is saved.
const PATH: String = "user://save.cfg"


## A file's contents, or an empty ConfigFile if there is nothing (readable) saved.
static func read(path: String = PATH) -> ConfigFile:
	var file: ConfigFile = ConfigFile.new()
	if not FileAccess.file_exists(path):
		return file  # a first launch, not a problem
	var error: Error = file.load(path)
	if error != OK:
		# An unreadable file is kept under this name instead of being overwritten.
		var broken_path: String = path.get_basename() + "_broken.cfg"
		push_warning("SaveData: can't read %s (%s). Kept a copy as %s and started fresh." % [path, error_string(error), broken_path])
		DirAccess.copy_absolute(path, broken_path)
		return ConfigFile.new()
	return file


## Replaces a file. Returns OK, or what went wrong.
static func write(file: ConfigFile, path: String = PATH) -> Error:
	var temp_path: String = path + ".tmp"
	# If the game dies halfway through writing, only the temporary file is damaged. Renaming
	# is a single step for the disk, so the real save is always either the old or the new one.
	var error: Error = file.save(temp_path)
	if error == OK:
		error = DirAccess.rename_absolute(temp_path, path)
	if error != OK:
		push_warning("SaveData: can't write %s (%s)." % [path, error_string(error)])
	return error
