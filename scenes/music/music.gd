extends Node
## The band. It plays one piece at a time and fades from one to the next.
##
## This is an autoload, like GameState: the scene changes when the ship sets sail, and everything in the old one is thrown
## away. Music should play on, so it can't belong to any scene. Any script can ask for a piece: Music.play(&"cove").
##
## The piece for the sea has two tracks that always run in step: the tune, and the drums. While nothing happens, nobody
## hears the drums. `tension` turns them up, so the tune doesn't break off when a fight begins.

## All pieces, by name.
@export var pieces: Dictionary[StringName, AudioStream] = {}
## How long it takes to get from one piece to the next.
@export_range(0.05, 20.0, 0.05, "suffix:s") var fade_time: float = 1.6
## How fast the drums come in...
@export_range(0.05, 20.0, 0.05, "suffix:s") var drums_in_time: float = 1.2
## ...and how slowly they go again.
@export_range(0.05, 20.0, 0.05, "suffix:s") var drums_out_time: float = 5.0
## How loud the music is while the game is paused, compared to usual.
@export_range(0.0, 1.0, 0.05) var paused_volume: float = 0.45

const DRUM_TRACK: int = 1
const SILENCE_DB: float = -60.0

## From 0, nothing going on, to 1, a fight. Every new piece sets it back to 0.
var tension: float = 0.0

var _piece: StringName = &""  # empty = nothing
var _drums: float = 0.0
var _hush: float = 1.0  # what the pause leaves of the volume

# Two players, so that the old piece can still be heard while the new one begins.
@onready var _current: AudioStreamPlayer = $PlayerA
@onready var _last: AudioStreamPlayer = $PlayerB
# How loud each of them is, from 0 to 1.
@onready var _volumes: Dictionary[AudioStreamPlayer, float] = {_current: 0.0, _last: 0.0}


# Not in _physics_process: music has nothing to do with the physics. This node also works while the game is paused.
func _process(delta: float) -> void:
	delta /= Engine.time_scale  # a story in a hurry doesn't make the music hurry
	_hush = move_toward(_hush, paused_volume if get_tree().paused else 1.0, delta * 3.0)
	_fade(_current, 1.0 if _piece != &"" else 0.0, delta)
	_fade(_last, 0.0, delta)
	var way: float = delta / (drums_in_time if tension > _drums else drums_out_time)
	_drums = move_toward(_drums, tension, way)
	var layers: AudioStreamSynchronized = _current.stream as AudioStreamSynchronized
	if layers != null:
		layers.set_sync_stream_volume(DRUM_TRACK, _to_db(_drums))


## Fades over to another piece. Nothing happens if it is playing already.
func play(piece: StringName) -> void:
	if piece == _piece:
		return
	_piece = piece
	tension = 0.0  # a new piece begins calmly, whatever happened before
	if piece == &"":
		return
	var player: AudioStreamPlayer = _last
	_last = _current
	_current = player
	if _current.playing and _current.stream == pieces[piece]:
		return  # it hasn't faded out completely yet, so it just comes back
	_current.stream = pieces[piece]
	_volumes[_current] = 0.0
	_drums = 0.0
	_current.play()


## Fades out, so that something else can be heard.
func fade_out() -> void:
	play(&"")


## The name of the piece that is playing, or empty.
func get_piece() -> StringName:
	return _piece


func _fade(player: AudioStreamPlayer, goal: float, delta: float) -> void:
	_volumes[player] = move_toward(_volumes[player], goal, delta / fade_time)
	# Ears notice a change from quiet to less quiet much more than one from loud to louder. The root makes up for it, and the
	# sum of both pieces stays about equally loud all the way.
	player.volume_db = _to_db(sqrt(_volumes[player]) * _hush)
	if _volumes[player] <= 0.0 and player.playing:
		player.stop()


# Loudspeakers think in decibels: every 6 less is half as much. Zero would be minus infinity.
func _to_db(volume: float) -> float:
	return maxf(linear_to_db(volume), SILENCE_DB)
