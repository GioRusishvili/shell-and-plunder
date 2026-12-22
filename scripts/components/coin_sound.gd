class_name CoinSound
extends AudioStreamPlayer
## The ring of a coin coming aboard. Coins that follow each other quickly climb up a scale.
##
## Several coins can ring at once, each at its own pitch. A normal player has one pitch for
## everything it plays, so this one uses an AudioStreamPolyphonic: a stream that other sounds
## are played into.

@export var coin_stream: AudioStream
## A coin within this time of the last one goes on up the scale.
@export_range(0.0, 5.0, 0.05, "suffix:s") var streak_time: float = 0.6

## Half-tone steps above the first coin. These five notes sound good in any order.
const SCALE: Array[int] = [0, 2, 4, 7, 9, 12, 14, 16]

var _streak: int = 0
var _since_last: float = INF


func _ready() -> void:
	stream = AudioStreamPolyphonic.new()
	play()


func _process(delta: float) -> void:
	_since_last += delta


func ring() -> void:
	_streak = _streak + 1 if _since_last < streak_time else 0
	_since_last = 0.0
	var pitch: float = pow(2.0, SCALE[mini(_streak, SCALE.size() - 1)] / 12.0)  # 12 half tones double it
	(get_stream_playback() as AudioStreamPlaybackPolyphonic).play_stream(coin_stream, 0.0, 0.0, pitch)
