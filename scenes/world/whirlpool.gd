class_name Whirlpool
extends Node2D
## A hole in the sea. The water runs around it and into it, and carries ships along.
##
## It has two rings. Inside `reach` the water pulls. Inside `den_radius` lives the Kraken, who made the hole: the
## main scene wakes it with stir_up() and lets it sleep again with calm_down().
##
## Nobody is ever caught for good. Inward and around together, the water never runs faster than Old Barnacle sails into a
## storm without any upgrades: 157 px/s. Crab ships are a bit slower, so the worst wind can hold them for a few
## seconds, until it turns.

## The ship has come close enough to feel the pull, for the first time.
signal ship_caught

## The ship whose coming is noticed.
@export var explorer: OldBarnacle

@export_group("Pull")
## The water starts to run this far from the middle.
@export_range(100.0, 3000.0, 10.0, "suffix:px") var reach: float = 800.0
## How fast it runs inward where it is at its worst. The two speeds add up like the
## sides of a right triangle: 95 and 120 make 153.
@export_range(0.0, 300.0, 1.0, "suffix:px/s") var pull_speed: float = 95.0
## How fast it runs around the middle where it is at its worst.
@export_range(0.0, 500.0, 1.0, "suffix:px/s") var swirl_speed: float = 120.0
## Distance from the middle where it is at its worst. Closer in, it calms down again: the eye of the storm.
@export_range(10.0, 1000.0, 5.0, "suffix:px") var worst_at: float = 260.0

@export_group("Den")
## Whoever comes this close is noticed from below.
@export_range(50.0, 2000.0, 10.0, "suffix:px") var den_radius: float = 500.0
## Whoever wants to get away has to go this much farther out again. A fast ship needs a lot of room to fight, and shouldn't
## get away by accident.
@export_range(0.0, 1000.0, 10.0, "suffix:px") var den_margin: float = 400.0

## Whether something down there is awake.
var is_stirred_up: bool = false

var _has_caught: bool = false

@onready var _visuals: WhirlpoolVisuals = $Visuals
@onready var _kraken: Kraken = $Kraken
@onready var _rushing: AudioStreamPlayer2D = $RushingSound
@onready var _growl: AudioStreamPlayer2D = $GrowlSound


## The current at a spot in the world, in pixels per second. Zero outside of `reach`.
func get_current(at: Vector2) -> Vector2:
	var outward: Vector2 = at - global_position
	var distance: float = outward.length()
	if distance >= reach or distance < 1.0:
		return Vector2.ZERO
	# From 0 at the rim up to 1 where it is at its worst, and back to 0 in the middle.
	var strength: float = distance / worst_at
	if distance > worst_at:
		strength = 1.0 - (distance - worst_at) / (reach - worst_at)
	strength = smoothstep(0.0, 1.0, strength)
	var away: Vector2 = outward / distance
	# orthogonal() turns an arrow by a quarter: from "away from the middle" to "around it".
	return (-away * pull_speed - away.orthogonal() * swirl_speed) * strength


## Whether somebody at this spot is in the den. Once it is awake, it takes a bit more to be out of it. Without that, a
## ship right on the line would wake it and lull it many times a second.
func is_in_den(at: Vector2) -> bool:
	return at.distance_to(global_position) < den_radius + (den_margin if is_stirred_up else 0.0)


## Who lives in here.
func get_kraken() -> Kraken:
	return _kraken


## The kraken wakes up and is after the ship.
func stir_up() -> void:
	is_stirred_up = true
	_kraken.wake_up(explorer)
	_visuals.is_stirred_up = true
	_growl.play()


## It goes back to sleep.
func calm_down() -> void:
	is_stirred_up = false
	_kraken.fall_asleep()
	_visuals.is_stirred_up = false


## The water comes to rest and the hole closes. It takes a few seconds.
func settle(seconds: float) -> void:
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(self, ^"pull_speed", 0.0, seconds)
	tween.tween_property(self, ^"swirl_speed", 0.0, seconds)
	tween.tween_property(_visuals, ^"modulate:a", 0.0, seconds)
	tween.tween_property(_rushing, ^"volume_db", -60.0, seconds)
	tween.chain().tween_callback(_rushing.stop)
	tween.tween_callback(_visuals.hide)


func _ready() -> void:
	_kraken.flow = get_current


func _physics_process(_delta: float) -> void:
	_visuals.is_head_up = _kraken.is_head_up()
	if not is_instance_valid(explorer):
		return
	_visuals.prey_at = explorer.global_position - global_position
	if not _has_caught and explorer.global_position.distance_to(global_position) < reach:
		_has_caught = true
		ship_caught.emit()
