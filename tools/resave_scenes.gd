## Dev tool (not part of the game): re-saves scenes through Godot so they are
## written in canonical form and keep (or get) a uid, as if saved in the editor.
## Use it after creating or hand-editing a .tscn/.tres outside the editor:
##   godot --headless --path . --script res://tools/resave_scenes.gd -- res://scenes/world/main.tscn
extends SceneTree


func _initialize() -> void:
	for path: String in OS.get_cmdline_user_args():
		var resource: Resource = load(path)
		if resource == null:
			printerr("resave_scenes: could not load ", path)
			continue
		# Outside the editor, ResourceSaver.save() drops the uid from the file,
		# so remember it first and write it back afterwards.
		var uid: int = ResourceLoader.get_resource_uid(path)
		if uid == ResourceUID.INVALID_ID:
			uid = ResourceUID.create_id()
		var err: Error = ResourceSaver.save(resource, path)
		if err == OK:
			err = ResourceSaver.set_uid(path, uid)
		if err != OK:
			printerr("resave_scenes: failed on ", path, ": ", error_string(err))
			continue
		print("resave_scenes: saved ", path, " (", ResourceUID.id_to_text(uid), ")")
	quit()
