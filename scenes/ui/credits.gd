class_name Credits
extends Node2D
## The end of the film: Old Barnacle sails on with everybody aboard, while the names go by.
##
## The texts are lines in the Inspector. A line that begins with # is a heading, and "@crew" stands for the faces of
## everyone who is in the crew.

## Where to go afterwards.
@export_file("*.tscn") var home_scene: String = ""
@export var roster: CrewRoster
@export_multiline var lines: String = ""
## How fast the lines go up.
@export_range(1.0, 1000.0, 1.0, "suffix:px/s") var roll_speed: float = 62.0
## How much faster while the player is in a hurry.
@export_range(1.0, 50.0, 0.5) var hurry: float = 6.0
@export_range(0.0, 500.0, 1.0, "suffix:px/s") var sail_speed: float = 90.0

const FACE_SIZE: float = 64.0

@onready var _sailing: Node2D = $Sailing
@onready var _barnacle: OldBarnacleVisuals = $Sailing/OldBarnacle
@onready var _screen: Control = %Screen
@onready var _roll: VBoxContainer = %Roll
@onready var _hint: Label = %Hint


func _ready() -> void:
	Music.play(&"credits")
	_barnacle.set_sail_level(2, 3, true)
	_barnacle.local_wind = Vector2(0.8, 0.1)
	_barnacle.speed_ratio = 0.8
	_barnacle.has_crown = GameState.crowns > 0
	_barnacle.show_crew(_find_crew())
	_barnacle.play_cheer()
	for line: String in lines.split("\n"):
		_add_line(line.strip_edges())
	_roll.position.y = _screen.size.y
	_hint.text = "Hold %s to hurry, %s to go home" % [InputHints.key_name(&"tuck"), InputHints.key_name(&"go_home")]


func _physics_process(delta: float) -> void:
	_sailing.position.x += sail_speed * delta


func _process(delta: float) -> void:
	_roll.position.y -= roll_speed * delta * (hurry if Input.is_action_pressed(&"tuck") else 1.0)
	if _roll.position.y + _roll.size.y < 0.0:
		_leave()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"go_home") or event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		_leave()


func _leave() -> void:
	set_process(false)
	get_tree().change_scene_to_file(home_scene)


func _find_crew() -> Array[CrewMember]:
	return roster.members.filter(func(member: CrewMember) -> bool: return GameState.is_rescued(member.id))


func _add_line(line: String) -> void:
	if line == "@crew":
		_add_faces()
	elif line == "@license":
		_add_label(Engine.get_license_text(), 13)
	elif line.begins_with("#"):
		_add_label(line.trim_prefix("#").strip_edges(), 34).add_theme_color_override(&"font_color", Palette.GOLD)
	else:
		_add_label(line, 21)


func _add_label(text: String, font_size: int) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", Palette.WHITE)
	_roll.add_child(label)
	return label


func _add_faces() -> void:
	for member: CrewMember in _find_crew():
		var face: TextureRect = TextureRect.new()
		face.texture = member.portrait
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.custom_minimum_size = Vector2(FACE_SIZE, FACE_SIZE)
		_roll.add_child(face)
		_add_label("%s the %s" % [member.name, member.job.to_lower()], 21)
