class_name CrewAbility
extends Node2D
## What a crew member does when the captain calls. After that it needs a while to get ready again.
##
## This is the base class. It takes care of the waiting; every ability overrides _act(), and
## _is_useful() if there are moments when it would be wasted. It is a Node2D, so what an ability
## shows (smoke, wind) goes along with the ship.

## The ability has just been used.
signal used
## It was called too early, or when it would do nothing.
signal refused

## How long it takes until it can be used again.
@export_range(0.0, 300.0, 0.5, "suffix:s") var cooldown: float = 20.0

## Whose ability this is.
var member: CrewMember
## The Input Map action that calls it.
var action: StringName
## The ship it helps. Whoever makes the ability hands these over before adding it.
var ship: OldBarnacle

var _time_left: float = 0.0

@onready var _sound: AudioStreamPlayer = $Sound


func _physics_process(delta: float) -> void:
	_time_left = maxf(_time_left - delta, 0.0)


## Uses the ability, or refuses.
func use() -> void:
	if _time_left > 0.0 or not _is_useful():
		refused.emit()
		return
	_time_left = cooldown
	_sound.play()
	_act()
	used.emit()


## Ends whatever is still going on, e.g. when the ship sinks. Most abilities are over at once.
func stop() -> void:
	pass


## How far it is on the way to being ready: 0 just after use, 1 when it is.
func get_progress() -> float:
	return 1.0 - _time_left / cooldown if cooldown > 0.0 else 1.0


# Whether using it right now would do anything.
func _is_useful() -> bool:
	return true


# What the ability does.
func _act() -> void:
	pass
