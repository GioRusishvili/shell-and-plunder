class_name CrabSailor
extends CrabOnFoot
## A sailor of the crab navy with a cutlass.
##
## It runs up to its target, winds up and lunges at where the target was. The long wind-up is the player's
## chance to get out of the way. A hit doesn't stop it any more: whoever only hammers the key gets hurt.
## But when the blow glances off a shell, the sailor staggers.

@export_group("Fighting")
## It starts to swing this close to its target.
@export_range(0.0, 500.0, 1.0, "suffix:px") var fight_distance: float = 72.0
## No two blows are alike: the wind-up takes this long at least...
@export_range(0.1, 5.0, 0.05, "suffix:s") var shortest_wind_up: float = 0.42
## ...and at most this long.
@export_range(0.1, 5.0, 0.05, "suffix:s") var longest_wind_up: float = 0.68
## For this share of the wind-up it still turns with its target. Whoever steps aside too early is hit all the same.
@export_range(0.0, 1.0, 0.05) var follow_share: float = 0.5
## How fast it jumps forward with the blow.
@export_range(0.0, 2000.0, 10.0, "suffix:px/s") var lunge_speed: float = 240.0
## How long it staggers when its blow glances off a shell.
@export_range(0.0, 5.0, 0.05, "suffix:s") var stagger_time: float = 1.0

@onready var _sailor_visuals: CrabSailorVisuals = $Visuals
@onready var _cutlass: Cutlass = $Cutlass
@onready var _swing_sound: EffectSound = $SwingSound


func _ready() -> void:
	super()  # first everything a crab on foot does when it is ready
	_cutlass.deflected.connect(_on_deflected)
	_sailor_visuals.warning_reach = CrabSailorVisuals.TIP + lunge_speed * _cutlass.swing_time


func _chase(delta: float) -> void:
	var way: Vector2 = _get_way_to_target()
	if way.length() > fight_distance or _is_target_hidden():
		_run_to(target.global_position, 1.0, delta)
		return
	_stand(delta)
	_face(way.angle(), delta)
	if absf(angle_difference(rotation, way.angle())) < 0.35:
		_enter(Phase.FIGHTING)
		_cutlass.wind_up_time = randf_range(shortest_wind_up, longest_wind_up)
		_cutlass.swing()
		_swing_sound.play_varied(0.75)


func _fight(delta: float) -> void:
	if _cutlass.phase == Cutlass.Phase.SWING:
		velocity = Vector2.from_angle(rotation) * lunge_speed
	else:
		_stand(delta)
		if _cutlass.phase == Cutlass.Phase.WIND_UP and _cutlass.get_wind_up() < follow_share and _has_target():
			_face(_get_way_to_target().angle(), delta)
	if _cutlass.phase == Cutlass.Phase.READY:
		_enter(Phase.CHASING)


func _drop_attack() -> void:
	_cutlass.stop()


func _is_committed() -> bool:
	return _cutlass.is_swinging()


# The blow comes back to it.
func _on_deflected(direction: Vector2) -> void:
	_reel(-direction, stagger_time)


func _update_visuals() -> void:
	_sailor_visuals.wind_up = _cutlass.get_wind_up()
	_sailor_visuals.show_blade(_cutlass.get_blade_angle(), _cutlass.get_sweep_start(), _cutlass.get_trail())
