class_name EffectSound
extends AudioStreamPlayer2D
## A sound that comes from a place in the world: quieter when it is far from the middle of the
## screen, and more to the left or right. Every time it plays a little higher or lower, because
## the same bang over and over sounds like a machine.

## How much the pitch can differ: 0.1 means up to 10% higher or lower.
@export_range(0.0, 0.5, 0.01) var pitch_variation: float = 0.1


## Plays the sound. A `pitch` below 1 makes it deeper and slower, for something bigger.
func play_varied(pitch: float = 1.0) -> void:
	pitch_scale = pitch * randf_range(1.0 - pitch_variation, 1.0 + pitch_variation)
	play()


## How many seconds the sound takes at its current pitch.
func get_play_time() -> float:
	return stream.get_length() / pitch_scale
