class_name CrewShout
extends PanelContainer
## A crew member shouting something: its face and a few words, popping up above the ship.

## How long the words stay before they fade.
@export_range(0.1, 10.0, 0.1, "suffix:s") var hold_time: float = 0.5
## Extra time for every letter: more words take longer to read.
@export_range(0.0, 1.0, 0.01, "suffix:s") var time_per_letter: float = 0.04

var _spot: Vector2 = Vector2.ZERO  # where its bottom middle is now
var _tween: Tween

@onready var _face: TextureRect = $Line/Face
@onready var _words: Label = $Line/WordsLabel


func _ready() -> void:
	hide()


func say(member: CrewMember, words: String) -> void:
	_face.texture = member.portrait
	_words.text = words
	reset_size()  # shrink to fit the new words
	_spot = Vector2.INF
	show()
	modulate.a = 1.0
	pivot_offset = size * Vector2(0.5, 1.0)  # grow from the bottom middle, where the ship is
	scale = Vector2.ONE * 0.5
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	# TRANS_BACK overshoots a little and swings back, which gives the "pop".
	_tween.tween_property(self, ^"scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(hold_time + time_per_letter * words.length())
	_tween.tween_property(self, ^"modulate:a", 0.0, 0.3)
	_tween.tween_callback(hide)


## Keeps the shout above a spot on the screen. Call it every frame.
func follow(spot: Vector2, delta: float) -> void:
	# The ship only moves on physics frames, so sticking to it exactly would tremble on fast
	# screens. Going most of the way each time smooths that out.
	_spot = _spot.lerp(spot, 1.0 - exp(-18.0 * delta)) if _spot.is_finite() else spot
	position = _spot - Vector2(size.x * 0.5, size.y)
