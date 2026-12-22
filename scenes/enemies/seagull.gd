class_name Seagull
extends Node2D
## A pilot of the seagull air force. It circles over Old Barnacle, picks a spot and comes down on it
## beak first. Up there, no cannon can reach it. But if it bumps into a closed shell, it lands on the
## water and is too dizzy to fly for a while. Then it can be hit, and it drops its gold.
##
## The game is flat, so height is only pretended: this node is the gull's place on the water, where its
## shadow falls, and the visuals draw the bird further up. It can only hurt anybody at the very moment
## it reaches the water.
##
## It moves between these phases:
## - CIRCLING: round and round, until it has had a good look.
## - AIMING: the mark on the water follows the ship, a little ahead of it.
## - LOCKED: the mark stays where it is. Now is the time to get away from it.
## - STRIKING: down it comes.
## - CLIMBING: back up, and it starts all over.
## - TUMBLING: it bumped into the shell, and falls head over tail onto the water.
## - DAZED: it floats there, and cannonballs can hit it.
## - LEAVING: the fight is over, and it flies off.

## It has landed on the water, dizzy.
signal dazed
## It was hit too often: it has dropped its gold and flies off for good.
signal defeated

enum Phase { CIRCLING, AIMING, LOCKED, STRIKING, CLIMBING, TUMBLING, DAZED, LEAVING }

@export_group("Flight")
## How far from its target it circles.
@export_range(0.0, 2000.0, 10.0, "suffix:px") var circle_radius: float = 270.0
## How fast it flies, on top of the speed of its target.
@export_range(0.0, 2000.0, 10.0, "suffix:px/s") var fly_speed: float = 260.0
## How quickly it changes course. Higher values make it more nimble.
@export_range(0.1, 20.0, 0.1) var agility: float = 2.5
@export_range(0.0, 500.0, 5.0, "suffix:px") var cruising_height: float = 130.0

@export_group("Attack")
## It circles for a time between these two before it takes aim.
@export_range(0.0, 60.0, 0.1, "suffix:s") var min_circle_time: float = 3.0
@export_range(0.0, 60.0, 0.1, "suffix:s") var max_circle_time: float = 5.0
@export_range(0.05, 10.0, 0.05, "suffix:s") var aim_time: float = 1.0
## How long the mark stays in one place before the gull comes down. This decides how fair it is: a ship
## without better sails needs all of it to turn away.
@export_range(0.05, 10.0, 0.05, "suffix:s") var lock_time: float = 1.4
## How long the way down takes.
@export_range(0.05, 10.0, 0.05, "suffix:s") var strike_time: float = 0.5
@export_range(0.05, 10.0, 0.05, "suffix:s") var climb_time: float = 1.0
## Whoever is this close to the middle of the mark gets hit.
@export_range(1.0, 500.0, 1.0, "suffix:px") var strike_radius: float = 24.0
## It never aims further up or down the screen than this, or the mark would be out of sight. So a fast ship
## can outrun the gull that way. To the left and right, the screen is wide enough.
@export_range(0.0, 2000.0, 10.0, "suffix:px") var max_lead: float = 520.0
@export_range(0, 1000, 1) var damage: int = 15
## The physics layers of the hurtboxes it can hit.
@export_flags_2d_physics var strike_mask: int = 1  # player

@export_group("Dazed")
## How long it takes to fall onto the water.
@export_range(0.05, 10.0, 0.05, "suffix:s") var tumble_time: float = 0.7
## How far beside the ship it lands: within reach of a broadside.
@export_range(0.0, 1000.0, 10.0, "suffix:px") var tumble_distance: float = 200.0
## It lands as far ahead as the ship sails in this time. The ship is still in its shell then, so it comes past
## the gull just when it can fire again.
@export_range(0.0, 10.0, 0.1, "suffix:s") var landing_lead: float = 1.0
## How long it stays dizzy.
@export_range(0.1, 60.0, 0.1, "suffix:s") var daze_time: float = 6.0

@export_group("Effects")
## The burst shown when it hits something.
@export var hit_effect_scene: PackedScene
## The splash shown when it hits nothing but water.
@export var splash_scene: PackedScene

## The ship it is after. Whoever makes the gull hands these three over before adding it.
var target: OldBarnacle
## Where its splashes and bursts go.
var effect_parent: Node
## Where its gold goes.
var pickup_parent: Node

var phase: Phase = Phase.CIRCLING
## Which way it circles: 1 = clockwise, -1 = the other way round.
var circle_side: float = 1.0
## Away from the gulls around it, 1 long when one is very close. The flock sets it, so they don't fly in one spot.
var push: Vector2 = Vector2.ZERO

var _phase_left: float = 0.0
var _velocity: Vector2 = Vector2.ZERO
var _height: float = 0.0
var _strike_from: Vector2 = Vector2.ZERO
var _tumble_from: Vector2 = Vector2.ZERO
var _tumble_to: Vector2 = Vector2.ZERO
var _is_called_off: bool = false  # it leaves as soon as it can fly

@onready var _visuals: SeagullVisuals = $Visuals
@onready var _mark: StrikeMark = $StrikeMark
@onready var _cry_sound: EffectSound = $CrySound
@onready var _swoop_sound: EffectSound = $SwoopSound
@onready var _dizzy_sound: EffectSound = $DizzySound
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _health: Health = $Health
@onready var _hit_flash: HitFlash = $HitFlash
@onready var _loot_drop: LootDrop = $LootDrop


func _ready() -> void:
	_height = cruising_height
	_mark.radius = strike_radius
	_loot_drop.pickup_parent = pickup_parent
	_hurtbox.hit.connect(_on_hurtbox_hit)
	_health.died.connect(_on_defeated)
	_enter(Phase.CIRCLING)


func _physics_process(delta: float) -> void:
	_phase_left -= delta
	if not _has_prey():
		leave()
	match phase:
		Phase.CIRCLING:
			_circle(delta)
			if not _can_take_aim():
				_phase_left = maxf(_phase_left, min_circle_time)  # it needs a good look first
		Phase.AIMING:
			_hover(delta)
			_mark.global_position = _predict_target()
			if not _can_take_aim():
				_enter(Phase.CIRCLING)
			elif _phase_left <= 0.0:
				_enter(Phase.LOCKED)
		Phase.LOCKED:
			_hover(delta)
			if _phase_left <= 0.0:
				_enter(Phase.STRIKING)
		Phase.STRIKING:
			_swoop()
			if _phase_left <= 0.0:
				_enter(_strike())
		Phase.CLIMBING:
			position += _velocity * delta
			_height = cruising_height * smoothstep(0.0, 1.0, 1.0 - _phase_left / climb_time)
			if _phase_left <= 0.0:
				_enter(Phase.CIRCLING)
		Phase.TUMBLING:
			_tumble()
			if _phase_left <= 0.0:
				_enter(Phase.DAZED)
		Phase.DAZED:
			if _phase_left <= 0.0:
				_enter(Phase.LEAVING if _is_called_off else Phase.CLIMBING)
		Phase.LEAVING:
			position += _velocity * delta
			_height = move_toward(_height, cruising_height * 1.5, cruising_height * delta)
			if _phase_left <= 0.0:
				queue_free()
	_visuals.height = _height
	_mark.show_countdown(_get_countdown(), phase != Phase.AIMING)


## Whether it has circled long enough and sees its target well.
func can_attack() -> bool:
	return phase == Phase.CIRCLING and _phase_left <= 0.0 and _can_take_aim()


## Starts an attack, if it can. The flock decides whose turn it is.
func attack() -> void:
	if can_attack():
		_enter(Phase.AIMING)


## Whether it is taking aim or already coming down.
func is_attacking() -> bool:
	return phase in [Phase.AIMING, Phase.LOCKED, Phase.STRIKING]


## How long it has been waiting for its turn, in seconds.
func get_waiting_time() -> float:
	return maxf(-_phase_left, 0.0) if phase == Phase.CIRCLING else 0.0


## Ends the attack: the gull flies off and is gone for good. A dizzy one has to recover first.
func leave() -> void:
	_is_called_off = true
	if phase not in [Phase.TUMBLING, Phase.DAZED, Phase.LEAVING]:
		_enter(Phase.LEAVING)


func _enter(new_phase: Phase) -> void:
	const LEAVE_TIME: float = 5.0
	phase = new_phase
	match phase:
		Phase.CIRCLING:
			_phase_left = randf_range(min_circle_time, max_circle_time)
		Phase.AIMING:
			_phase_left = aim_time
			_mark.global_position = _predict_target()
			_mark.reset_physics_interpolation()
			_cry_sound.play_varied()
		Phase.LOCKED:
			_phase_left = lock_time
		Phase.STRIKING:
			_phase_left = strike_time
			_strike_from = position
			_swoop_sound.play_varied()
		Phase.CLIMBING:
			_phase_left = climb_time
			_velocity = Vector2.from_angle(rotation) * fly_speed * 1.5
		Phase.TUMBLING:
			_phase_left = tumble_time
			_tumble_from = position
			_tumble_to = _find_landing()
		Phase.DAZED:
			_phase_left = daze_time
			_place_effect(splash_scene, position)
			_dizzy_sound.play_varied()
			dazed.emit()
		Phase.LEAVING:
			_phase_left = LEAVE_TIME
			# Straight on, or up and away from wherever it was hanging in the air.
			_velocity = Vector2.from_angle(rotation) * fly_speed * 1.5
	_visuals.is_alarmed = phase == Phase.LOCKED
	_visuals.is_swooping = phase == Phase.STRIKING
	_visuals.is_dizzy = phase in [Phase.TUMBLING, Phase.DAZED]
	_visuals.is_afloat = phase == Phase.DAZED
	_hurtbox.set_active(phase == Phase.DAZED)
	_mark.visible = phase in [Phase.AIMING, Phase.LOCKED, Phase.STRIKING]


func _has_prey() -> bool:
	return is_instance_valid(target) and not target.is_sunk and not target.is_moored


# It has to be close, and smoke hides a ship from above as well.
func _can_take_aim() -> bool:
	return position.distance_to(target.global_position) < circle_radius * 1.6 and not target.is_in_smoke


# Where the target will be when the beak arrives, if nobody touches the helm. A ship that keeps turning sails
# along a piece of a circle: it ends up half the turn to that side, and a bit nearer than the way it sailed.
func _predict_target() -> Vector2:
	var time: float = lock_time + strike_time
	var half_turn: float = target.get_turn_rate() * time * 0.5
	var shortcut: float = 1.0 if is_zero_approx(half_turn) else sin(half_turn) / half_turn
	return target.global_position + _keep_on_screen(target.velocity.rotated(half_turn) * time * shortcut)


# Shortens the way ahead of the ship if it leads too far up or down.
func _keep_on_screen(lead: Vector2) -> Vector2:
	return lead * minf(1.0, max_lead / maxf(absf(lead.y), 1.0))


# Around the target: sideways past it, and in or out when the distance isn't right.
func _circle(delta: float) -> void:
	var to_target: Vector2 = target.global_position - position
	var closer: float = clampf((to_target.length() - circle_radius) / circle_radius, -1.0, 1.0)
	var toward: Vector2 = to_target.normalized()
	var course: Vector2 = (toward.orthogonal() * circle_side * (1.0 - absf(closer)) + toward * closer).normalized()
	_fly(target.velocity + course * fly_speed, delta)
	rotation = lerp_angle(rotation, _velocity.angle(), 1.0 - exp(-8.0 * delta))
	_height = move_toward(_height, cruising_height, cruising_height * delta)


# Hangs in the air beside the target, looking at the mark, and rises a little to take a run-up.
func _hover(delta: float) -> void:
	var beside: Vector2 = target.global_position + target.global_position.direction_to(position) * circle_radius * 0.85
	_fly(target.velocity + (beside - position) * 2.0, delta)
	rotation = lerp_angle(rotation, position.angle_to_point(_mark.global_position), 1.0 - exp(-8.0 * delta))
	_height = move_toward(_height, cruising_height * 1.25, cruising_height * 0.5 * delta)


func _fly(wanted_velocity: Vector2, delta: float) -> void:
	_velocity = _velocity.lerp(wanted_velocity + push * fly_speed, 1.0 - exp(-agility * delta))
	position += _velocity * delta


# From where it was to the middle of the mark, faster and faster.
func _swoop() -> void:
	var t: float = clampf(1.0 - _phase_left / strike_time, 0.0, 1.0)
	position = _strike_from.lerp(_mark.global_position, pow(t, 1.5))
	rotation = _strike_from.angle_to_point(_mark.global_position)
	_height = cruising_height * 1.25 * (1.0 - t * t)


# The beak arrives. Is anybody there? Returns what the gull does next.
func _strike() -> Phase:
	var hurtbox: Hurtbox = _find_hurtbox()
	if hurtbox == null:
		_place_effect(splash_scene, _mark.global_position)
		return Phase.CLIMBING
	if hurtbox.take_hit(damage, Vector2.from_angle(rotation)):
		_place_effect(hit_effect_scene, _mark.global_position)
		return Phase.CLIMBING
	return Phase.TUMBLING  # the shell was closed. Bonk!


# From the shell to its landing place in a high arc, spinning.
func _tumble() -> void:
	var t: float = clampf(1.0 - _phase_left / tumble_time, 0.0, 1.0)
	position = _tumble_from.lerp(_tumble_to, t)
	rotation += TAU * 1.5 / tumble_time * get_physics_process_delta_time()
	_height = 80.0 * 4.0 * t * (1.0 - t)


# Beside the ship's course, where a broadside can reach it, and preferably on the side it came from. If
# there is land ahead, it lands beside the ship instead.
func _find_landing() -> Vector2:
	const CLEARANCE: float = 40.0
	var to_starboard: Vector2 = Vector2.from_angle(target.rotation + PI / 2.0) * tumble_distance
	var side: float = 1.0 if to_starboard.dot(_strike_from - target.global_position) >= 0.0 else -1.0
	for lead: float in [tumble_time + landing_lead, tumble_time]:
		var ship_then: Vector2 = target.global_position + _keep_on_screen(target.velocity * lead)
		for landing: Vector2 in [ship_then + to_starboard * side, ship_then - to_starboard * side]:
			if OpenWater.is_at(self, landing, CLEARANCE):
				return landing
	return target.global_position  # land all around, but there is water where a ship is


func _find_hurtbox() -> Hurtbox:
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = strike_radius
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, _mark.global_position)
	query.collision_mask = strike_mask
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for found: Dictionary in get_world_2d().direct_space_state.intersect_shape(query):
		var hurtbox: Hurtbox = found.collider as Hurtbox
		if hurtbox != null and hurtbox.monitorable:
			return hurtbox
	return null


func _on_hurtbox_hit(hit_damage: int, _direction: Vector2) -> void:
	_health.take_damage(hit_damage)
	_hit_flash.flash()


# Feathers and gold everywhere, and it has had enough.
func _on_defeated() -> void:
	const FEATHERS: PackedColorArray = [Palette.GULL, Palette.GULL_WING, Palette.WHITE]
	var burst: HitBurst = hit_effect_scene.instantiate() as HitBurst
	burst.power = 1.8
	burst.splinter_count = 20
	burst.splinter_colors = FEATHERS
	_add_effect.call_deferred(burst, position)  # it was hit in the middle of a physics step
	_loot_drop.drop(position)
	_cry_sound.play_varied(1.4)
	_enter(Phase.LEAVING)
	defeated.emit()


func _place_effect(scene: PackedScene, at: Vector2) -> void:
	if scene != null:
		_add_effect(scene.instantiate() as Node2D, at)


func _add_effect(effect: Node2D, at: Vector2) -> void:
	if not is_instance_valid(effect_parent):
		effect.free()
		return
	effect_parent.add_child(effect)
	effect.global_position = at
	effect.reset_physics_interpolation()


# How far the attack has come, from 0 (just taking aim) to 1 (the beak arrives).
func _get_countdown() -> float:
	var time_left: float = _phase_left
	match phase:
		Phase.AIMING:
			time_left += lock_time + strike_time
		Phase.LOCKED:
			time_left += strike_time
	return clampf(1.0 - time_left / (aim_time + lock_time + strike_time), 0.0, 1.0)
