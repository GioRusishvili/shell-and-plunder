## Dev tool (not part of the game): runs a scene for a number of frames, then saves
## a screenshot. It needs real rendering, so it briefly opens a game window:
##   godot --path . --script res://tools/screenshot.gd -- res://scenes/world/main.tscn /tmp/shot.png [frames]
extends SceneTree

var _output_path: String = ""
var _frames_left: int = 60


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 2:
		printerr("screenshot: usage: -- <scene.tscn> <output.png> [frames]")
		quit(1)
		return
	var scene: PackedScene = load(args[0]) as PackedScene
	if scene == null:
		printerr("screenshot: could not load ", args[0])
		quit(1)
		return
	_output_path = args[1]
	# A desktop can slow down a window that is covered by another one. So nothing is drawn to the
	# window, and the one picture that counts is drawn at the end.
	RenderingServer.render_loop_enabled = false
	if args.size() >= 3:
		_frames_left = maxi(args[2].to_int(), 1)
	root.add_child(scene.instantiate())


# Returning true from _process() ends the program.
func _process(_delta: float) -> bool:
	_frames_left -= 1
	if _frames_left > 0:
		return false
	RenderingServer.force_draw(false)
	var err: Error = root.get_texture().get_image().save_png(_output_path)
	if err != OK:
		printerr("screenshot: could not save ", _output_path, ": ", error_string(err))
	else:
		print("screenshot: saved ", _output_path)
	return true
