## Dev tool (not part of the game): re-saves scenes through Godot so they are
## written in canonical form with uids, as if saved in the editor.
## Use it after creating or hand-editing a .tscn/.tres outside the editor, listing
## dependencies before the scenes that use them (run --import first for new scripts):
##   godot --headless --path . --script res://tools/resave_scenes.gd -- res://scenes/world/main.tscn
extends SceneTree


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
			err = _add_ext_resource_uids(path)
		if err != OK:
			printerr("resave_scenes: failed on ", path, ": ", error_string(err))
			continue
		print("resave_scenes: saved ", path, " (", ResourceUID.id_to_text(uid), ")")
	quit()


## Gives every [ext_resource] line a uid="..." (looked up from the target's uid),
## matching what the editor writes, so references survive files being moved.
func _add_ext_resource_uids(path: String) -> Error:
	var text: String = FileAccess.get_file_as_string(path)
	var pattern: RegEx = RegEx.create_from_string('^\\[ext_resource type="([^"]+)" path="([^"]+)"')
	var lines: PackedStringArray = text.split("\n")
	for i: int in lines.size():
		var found: RegExMatch = pattern.search(lines[i])
		if found == null:
			continue
		var target_uid: int = ResourceLoader.get_resource_uid(found.get_string(2))
		if target_uid == ResourceUID.INVALID_ID:
			printerr("resave_scenes: no uid for ", found.get_string(2), " (run --import first?)")
			continue
		lines[i] = lines[i].replace(' path="', ' uid="%s" path="' % ResourceUID.id_to_text(target_uid))
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string("\n".join(lines))
	return OK
