class_name Dive
extends Node
## Swimming under water for as long as the air lasts. At the surface the lungs fill up again.
##
## This component only keeps count of the air. What it means to be under water is up to the owner,
## who listens to `went_under` and `surfaced`.

signal went_under
## Back up, because surface() was called or because there was no air left.
signal surfaced
## go_under() was called without enough air.
signal refused

## How long full lungs last.
@export_range(0.1, 60.0, 0.1, "suffix:s") var air_time: float = 4.0
## How long it takes to fill empty lungs again.
@export_range(0.1, 120.0, 0.1, "suffix:s") var refill_time: float = 12.0
## Every dive uses at least this share of the air, however short it is, so it also takes this much to go
## under. If short dives were cheap, ducking under every single volley would beat everything else.
@export_range(0.0, 1.0, 0.05) var least_air: float = 0.5

var _air: float = 1.0
var _air_before: float = 1.0  # how much there was when it went under
var _is_under: bool = false


func _physics_process(delta: float) -> void:
	if not _is_under:
		_air = minf(_air + delta / refill_time, 1.0)
		return
	_air = maxf(_air - delta / air_time, 0.0)
	if _air <= 0.0:
		surface()


## Goes under, or refuses.
func go_under() -> void:
	if _is_under:
		return
	if not can_go_under():
		refused.emit()
		return
	_is_under = true
	_air_before = _air
	went_under.emit()


## Comes up. Does nothing at the surface.
func surface() -> void:
	if not _is_under:
		return
	_is_under = false
	_air = clampf(_air_before - least_air, 0.0, _air)  # a short dive still costs its share
	surfaced.emit()


## Makes the air last longer, and changes how long it takes to get it back.
func train(more_air: float, more_refill: float) -> void:
	air_time = maxf(air_time + more_air, 0.5)
	refill_time = maxf(refill_time + more_refill, 1.0)


func is_under() -> bool:
	return _is_under


func can_go_under() -> bool:
	return _air >= least_air


## How full the lungs are, from 0 to 1.
func get_air() -> float:
	return _air
