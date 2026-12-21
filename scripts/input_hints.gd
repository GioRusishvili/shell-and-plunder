class_name InputHints
extends RefCounted
## Names of the keys bound to Input Map actions, for on-screen hints like "R" or
## "W / S". Asking the Input Map instead of typing the letters keeps every hint right
## if the controls are ever rebound.
##
## Only static functions: call them on the class, e.g. InputHints.key_name(&"pause").


## The first keyboard key bound to `action`, e.g. "Q" or "Escape". "?" if none.
static func key_name(action: StringName) -> String:
	if not InputMap.has_action(action):
		return "?"
	for event: InputEvent in InputMap.action_get_events(action):
		var key: InputEventKey = event as InputEventKey
		if key != null:
			return key.as_text_physical_keycode()
	return "?"


## The keys for several actions, joined: e.g. "W / S" for sail_up and sail_down.
static func key_names(actions: Array[StringName], separator: String = " / ") -> String:
	var names: PackedStringArray = PackedStringArray()
	for action: StringName in actions:
		names.append(key_name(action))
	return separator.join(names)
