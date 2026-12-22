class_name LastingAbility
extends CrewAbility
## An ability that goes on for a while and then wears off.
##
## Abilities of this kind override _begin(), _go_on() and _end(), whichever they need. The scene
## has a CPUParticles2D called Effect, which runs for as long as the ability does.

## How long it lasts. The cooldown starts at the same moment.
@export_range(0.1, 60.0, 0.1, "suffix:s") var duration: float = 5.0

var _active_left: float = 0.0

@onready var _effect: CPUParticles2D = $Effect


func _physics_process(delta: float) -> void:
	super(delta)  # the base class still has its cooldown to count down
	if _active_left <= 0.0:
		return
	_active_left = maxf(_active_left - delta, 0.0)
	_go_on()
	if _active_left <= 0.0:
		_finish()


## How much of its time is left: 1 when it starts, 0 when it is over.
func get_active_share() -> float:
	return _active_left / duration


func stop() -> void:
	if _active_left > 0.0:
		_active_left = 0.0
		_finish()


func _act() -> void:
	_active_left = duration
	_effect.emitting = true
	_begin()


func _finish() -> void:
	_effect.emitting = false  # no new particles; those already there fade out
	_end()


# It starts.
func _begin() -> void:
	pass


# Every physics frame while it lasts.
func _go_on() -> void:
	pass


# It has worn off, or was stopped.
func _end() -> void:
	pass
