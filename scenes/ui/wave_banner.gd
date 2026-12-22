class_name WaveBanner
extends VBoxContainer
## Big news in the middle of the screen: a title and a smaller line under it. It pops
## in, stays for a moment and fades away. Call announce() to show one.

## How long the banner stays before it fades.
@export_range(0.1, 10.0, 0.1, "suffix:s") var hold_time: float = 1.6
@export_range(0.05, 3.0, 0.05, "suffix:s") var fade_in_time: float = 0.25
@export_range(0.05, 3.0, 0.05, "suffix:s") var fade_out_time: float = 0.6

var _tween: Tween

@onready var _title: Label = $TitleLabel
@onready var _detail: Label = $DetailLabel


func _ready() -> void:
	modulate.a = 0.0


## Shows a message, replacing any that is still up.
func announce(title: String, detail: String) -> void:
	_title.text = title
	_detail.text = detail
	if _tween != null:
		_tween.kill()  # or the old message's fade-out would hide the new one
	# A tween runs its steps one after another: fade in, wait, fade out.
	_tween = create_tween()
	_tween.tween_property(self, ^"modulate:a", 1.0, fade_in_time)
	_tween.tween_interval(hold_time)
	_tween.tween_property(self, ^"modulate:a", 0.0, fade_out_time)
