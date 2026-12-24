class_name RamCrab
extends CrabShip
## A crab ship without cannons. Its weapon is the iron horn on its bow.
##
## It moves through these phases:
## - HUNTING: it sails up to its target.
## - AIMING: it stops and turns, and a red lane shows where it will rush. The lane follows its target at first, pale
##   and thin. When it turns bright, it stays where it is.
## - RAMMING: it rushes along the lane, and whoever is in the way is hit.
## - DAZED: it lies there and can't do anything. Best of all after it has struck a shell.

enum Phase { HUNTING, AIMING, RAMMING, DAZED }

@export_group("Ramming")
@export_range(0, 1000, 1) var ram_damage: int = 15
## It stops to aim this close to its target.
@export_range(0.0, 3000.0, 10.0, "suffix:px") var ram_from: float = 430.0
## How long the red lane is there before the rush.
@export_range(0.1, 5.0, 0.05, "suffix:s") var aim_time: float = 1.8
## For this share of that time, the lane still follows its target. Then it stays where it is: time to turn away.
@export_range(0.0, 1.0, 0.05) var follow_share: float = 0.45
@export_range(0.0, 3000.0, 10.0, "suffix:px/s") var ram_speed: float = 700.0
@export_range(0.0, 3000.0, 10.0, "suffix:px") var ram_length: float = 900.0
@export_range(0.0, 200.0, 1.0, "suffix:px") var ram_radius: float = 36.0
## The horn is this far ahead of its middle.
@export_range(0.0, 300.0, 1.0, "suffix:px") var horn_distance: float = 50.0
## Dazed for this long after a rush...
@export_range(0.0, 10.0, 0.1, "suffix:s") var dazed_time: float = 1.8
## ...and for this long if a shell has stopped it.
@export_range(0.0, 10.0, 0.1, "suffix:s") var blocked_dazed_time: float = 3.5
## It keeps its distance for this long before the next try.
@export_range(0.0, 20.0, 0.1, "suffix:s") var rest_time: float = 2.0

const PLAYER_LAYER: int = 1  # the `player` physics layer

var phase: Phase = Phase.HUNTING

var _phase_time: float = 0.0
var _dazed_for: float = 0.0
var _rest_left: float = 0.0
var _way_done: float = 0.0  # how far this rush has come

@onready var _ram_visuals: RamCrabVisuals = $Visuals
@onready var _rush_sound: EffectSound = $RushSound
@onready var _crash_sound: EffectSound = $CrashSound


func _ready() -> void:
	super()
	_ram_visuals.lane_radius = ram_radius


## True while there is a red lane to get out of.
func is_ramming() -> bool:
	return is_afloat() and phase in [Phase.AIMING, Phase.RAMMING]


## True once the lane has stopped following its target.
func is_lane_set() -> bool:
	return phase == Phase.RAMMING or phase == Phase.AIMING and _phase_time >= aim_time * follow_share


func _physics_process(delta: float) -> void:
	_phase_time += delta
	if phase == Phase.RAMMING and is_afloat():
		_rush(delta)  # no ship sails that fast, so the motor has a rest
	else:
		super(delta)
	_ram_visuals.is_dazed = phase == Phase.DAZED and is_afloat()
	_ram_visuals.show_lane(minf(_phase_time / aim_time, 1.0) if phase == Phase.AIMING else 1.0, ram_length - _way_done if is_ramming() else 0.0, is_lane_set())


func _give_orders(delta: float) -> void:
	match phase:
		Phase.HUNTING:
			super(delta)
			_ai.wants_fire_left = false
			_ai.wants_fire_right = false
			_rest_left -= delta
			if not is_instance_valid(_ai.target) or _rest_left > 0.0:
				return
			_ai.head_for(target.global_position, global_position, rotation, _motor.turn_rate)
			if global_position.distance_to(target.global_position) < ram_from and not _course_finder.is_land_between(target.global_position):
				_way_done = 0.0
				_enter(Phase.AIMING)
				_visuals.play_alarm()
		Phase.AIMING:
			_aim(delta)
		Phase.DAZED:
			_ai.throttle = 0.0
			_ai.steer = 0.0
			if _phase_time >= _dazed_for:
				_rest_left = rest_time
				_enter(Phase.HUNTING)


# On the spot, a ship turns too slowly to aim with the helm, so it paddles round with its legs.
func _aim(delta: float) -> void:
	_ai.throttle = 0.0
	_ai.steer = 0.0
	if not is_instance_valid(target) or _has_lost_sight():
		_enter(Phase.HUNTING)
		return
	if _phase_time < aim_time * follow_share:
		var ship: OldBarnacle = target as OldBarnacle
		var arrives_in: float = aim_time - _phase_time + global_position.distance_to(ship.global_position) / ram_speed
		var spot: Vector2 = ship.global_position + Foresight.get_way(ship.velocity, ship.get_turn_rate(), arrives_in)
		rotation = rotate_toward(rotation, global_position.angle_to_point(spot), 4.0 * delta)
	elif _phase_time >= aim_time:
		_rush_sound.play_varied()
		_enter(Phase.RAMMING)


func _rush(delta: float) -> void:
	var way: Vector2 = Vector2.from_angle(rotation)
	velocity = way * ram_speed * (1.0 - _motor.hold)  # chains hold it back even now
	_way_done += velocity.length() * delta
	var victim: Hurtbox = Hurtbox.find_at(self, global_position + way * horn_distance, ram_radius, PLAYER_LAYER)
	if victim != null:
		var has_hurt: bool = victim.take_hit(roundi(ram_damage * damage_scale), way)
		_stop_rush(dazed_time if has_hurt else blocked_dazed_time)
		return
	move_and_slide()
	if get_slide_collision_count() > 0 or _way_done >= ram_length:
		_stop_rush(dazed_time)


func _stop_rush(seconds: float) -> void:
	velocity = Vector2.from_angle(rotation) * -90.0  # thrown back
	_dazed_for = seconds
	_crash_sound.play_varied()
	_enter(Phase.DAZED)


func _on_died() -> void:
	velocity = velocity.limit_length(100.0)
	super()


func _enter(new_phase: Phase) -> void:
	phase = new_phase
	_phase_time = 0.0
