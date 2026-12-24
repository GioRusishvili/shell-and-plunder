class_name ShellTuck
extends Node
## The turtle's oldest trick: pulling everything into the shell. For a moment nothing gets through,
## then it takes a while before it can be done again.
##
## It moves between three phases:
## - READY: tuck() works.
## - TUCKED: everything is inside.
## - RESTING: out again, and catching its breath.
##
## This component only keeps the time. What it means to be tucked in is up to the owner, who listens
## to `tucked_in` and `came_out`.

## Head and flippers have just gone in.
signal tucked_in
## They are out again.
signal came_out
## tuck() was called too early.
signal refused

enum Phase { READY, TUCKED, RESTING }

## How long it stays in its shell.
@export_range(0.1, 10.0, 0.1, "suffix:s") var duration: float = 1.5
## How long it has to rest afterwards.
@export_range(0.1, 120.0, 0.1, "suffix:s") var rest_time: float = 8.0

var phase: Phase = Phase.READY

var _time_left: float = 0.0


func _physics_process(delta: float) -> void:
	if phase == Phase.READY:
		return
	_time_left -= delta
	if _time_left > 0.0:
		return
	if phase == Phase.TUCKED:
		stop()
	else:
		phase = Phase.READY


## Pulls everything in, or refuses.
func tuck() -> void:
	if phase != Phase.READY:
		refused.emit()
		return
	phase = Phase.TUCKED
	_time_left = duration
	tucked_in.emit()


## Comes out, also before the time is up. Does nothing when it isn't tucked in.
func stop() -> void:
	if phase != Phase.TUCKED:
		return
	phase = Phase.RESTING
	_time_left = rest_time
	came_out.emit()


## Changes how long it can stay inside, and how long it has to rest afterwards.
func train(more_time: float, more_rest: float) -> void:
	duration = maxf(duration + more_time, 0.2)
	rest_time = maxf(rest_time + more_rest, 1.0)


func is_tucked() -> bool:
	return phase == Phase.TUCKED


## How far it is on the way to being ready: 0 while tucked in, 1 when it is.
func get_progress() -> float:
	match phase:
		Phase.READY:
			return 1.0
		Phase.TUCKED:
			return 0.0
	return 1.0 - _time_left / rest_time
