## Dev tool (not part of the game): re-saves scenes through Godot so they are
## written in canonical form with uids, as if saved in the editor.
## Use it after creating or hand-editing a .tscn/.tres outside the editor, listing
## dependencies before the scenes that use them (run --import first for new scripts):
##   godot --headless --path . --script res://tools/resave_scenes.gd -- res://scenes/world/main.tscn
extends SceneTree

## Uids given out during this run. Godot's own uid lookup only sees them on the next run.
var _assigned_uids: Dictionary[String, int] = {}


func _initialize() -> void:
	for path: String in OS.get_cmdline_user_args():
		var resource: Resource = load(path)
		if resource == null:
			printerr("resave_scenes: could not load ", path)
			continue
		# Outside the editor, ResourceSaver.save() leaves every uid out of the file,
		# so remember the file's own uid first and write it back afterwards.
		var uid: int = ResourceLoader.get_resource_uid(path)
		if uid == ResourceUID.INVALID_ID:
			uid = ResourceUID.create_id()
		var err: Error = ResourceSaver.save(resource, path)
		if err == OK:
			err = ResourceSaver.set_uid(path, uid)
		if err == OK:
			_assigned_uids[path] = uid
			# Register it now, so scenes later in this run can load files that use it.
			if ResourceUID.has_id(uid):
				ResourceUID.set_id(uid, path)
			else:
				ResourceUID.add_id(uid, path)
			err = _match_editor_format(path)
		if err != OK:
			printerr("resave_scenes: failed on ", path, ": ", error_string(err))
			continue
		print("resave_scenes: saved ", path, " (", ResourceUID.id_to_text(uid), ")")
	quit()


## Edits the saved text to match what the editor writes:
## - every [ext_resource] line gets a uid="...", so references survive moved files;
## - shader parameters saved as "= null" (never set) are left out.
func _match_editor_format(path: String) -> Error:
	var ext_resource: RegEx = RegEx.create_from_string('^\\[ext_resource type="([^"]+)" path="([^"]+)"')
	var unset_shader_parameter: RegEx = RegEx.create_from_string("^shader_parameter/\\S+ = null$")
	var kept_lines: PackedStringArray = []
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		if unset_shader_parameter.search(line) != null:
			continue
		var found: RegExMatch = ext_resource.search(line)
		if found != null:
			var target_uid: int = _uid_for(found.get_string(2))
			if target_uid == ResourceUID.INVALID_ID:
				printerr("resave_scenes: no uid for ", found.get_string(2), " (run --import first?)")
			else:
				line = line.replace(' path="', ' uid="%s" path="' % ResourceUID.id_to_text(target_uid))
		kept_lines.append(line)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string("\n".join(kept_lines))
	return OK


func _uid_for(path: String) -> int:
	if _assigned_uids.has(path):
		return _assigned_uids[path]
	return ResourceLoader.get_resource_uid(path)
