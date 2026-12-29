class_name KrakenHead
extends Node2D
## The head of the kraken, in the eye of the whirlpool. Like an arm, it only does what the Kraken tells it:
## rise(), spit_ink(), make_wave() and go_under(). It stays where it is, so the ship can circle around it.
##
## It is never killed. Without any health left, it is CALM, until somebody sends it home with go_under().
##
## Below `furious_below` of its health it gets furious: faster, and red in the face.

## Its health has changed.
signal health_changed
## It gets furious.
signal enraged
## Its wave has broken loose.
signal waved
## It has lost all its health.
signal beaten

enum Phase { UNDER, RISING, WATCHING, SPITTING, BREATHING, BLOWING, SINKING, CALM }

@export_range(0.1, 10.0, 0.1, "suffix:s") var rise_time: float = 1.8
@export_range(0.1, 10.0, 0.1, "suffix:s") var sink_time: float = 1.2
## At this share of its health it gets furious.
@export_range(0.0, 1.0, 0.05) var furious_below: float = 0.4
## The share of its health that grows back every second while it sleeps.
@export_range(0.0, 1.0, 0.01, "suffix:/s") var mending: float = 0.04

@export_group("Ink")
@export var ink_scene: PackedScene
@export_range(0.05, 10.0, 0.05, "suffix:s") var spit_time: float = 0.7
@export_range(1, 20, 1) var ink_clouds: int = 3
## The first cloud lands on the ship's way, and the others this far from it.
@export_range(0.0, 1000.0, 10.0, "suffix:px") var ink_spread: float = 190.0

@export_group("Wave")
@export var wave_scene: PackedScene
## How long it draws breath: the time to stop firing and get ready to dive.
@export_range(0.05, 10.0, 0.05, "suffix:s") var breath_time: float = 1.5
@export_range(0.05, 10.0, 0.05, "suffix:s") var blow_time: float = 0.6

@export_group("Effects")
@export var splash_scene: PackedScene

## The kraken hands these over.
var prey: OldBarnacle
var effect_parent: Node
var pickup_parent: Node
## Where the ink goes: a node that is drawn after the arms and their marks, so that it covers them.
var ink_parent: Node2D
## How the water runs, for the ink (see InkCloud).
var flow: Callable

var phase: Phase = Phase.UNDER

var _phase_left: float = 0.0
var _phase_time: float = 1.0
var _mended: float = 0.0  # health is a whole number, so this collects the fractions
var _wave: KrakenWave
var _was_furious: bool = false
var _damage_scale: float = 1.0

@onready var _visuals: KrakenHeadVisuals = $Visuals
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _body_shape: CollisionShape2D = $Body/BodyShape
@onready var _health: Health = $Health
@onready var _hit_flash: HitFlash = $HitFlash
@onready var _status_effects: StatusEffects = $StatusEffects
@onready var _loot_drop: LootDrop = $LootDrop
## Never fires by itself: it only says what a cannonball is like that the wave has thrown back.
@onready var _thrower: CannonBattery = $Thrower
@onready var _roar_sound: EffectSound = $RoarSound
@onready var _squelch_sound: EffectSound = $SquelchSound


func _ready() -> void:
	_status_effects.health = _health
	_hurtbox.hit.connect(_on_hurtbox_hit)
	_hurtbox.afflicted.connect(_status_effects.suffer)
	_health.health_changed.connect(_on_health_changed)
	_health.died.connect(_on_died)
	_enter(Phase.UNDER, 0.0)


func _physics_process(delta: float) -> void:
	if phase == Phase.UNDER:
		return
	_phase_left -= delta
	var progress: float = clampf(1.0 - _phase_left / _phase_time, 0.0, 1.0)
	match phase:
		Phase.RISING:
			_visuals.emerged = ease(progress, 0.4)
		Phase.SPITTING, Phase.BREATHING:
			_visuals.puff = smoothstep(0.0, 1.0, progress)
		Phase.BLOWING:
			_visuals.puff = 1.0 - ease(progress, 0.3)
		Phase.SINKING:
			_visuals.emerged = 1.0 - smoothstep(0.0, 1.0, progress)
	if is_instance_valid(prey):
		_visuals.prey_at = to_local(prey.global_position)
	if _phase_left <= 0.0:
		_end_phase()


## Comes up out of the water.
func rise() -> void:
	if phase not in [Phase.UNDER, Phase.SINKING] or _health.is_dead():
		return
	_enter(Phase.RISING, rise_time)
	_splash(200.0)
	_roar_sound.play_varied(0.7)


## Disappears again.
func go_under() -> void:
	if phase in [Phase.UNDER, Phase.SINKING]:
		return
	_enter(Phase.SINKING, sink_time)
	_splash(170.0)


## Spits ink onto the water around the ship.
func spit_ink() -> void:
	if can_act():
		_enter(Phase.SPITTING, spit_time)


## Draws breath for a wave.
func make_wave() -> void:
	if not can_act():
		return
	_enter(Phase.BREATHING, breath_time)
	_wave = wave_scene.instantiate() as KrakenWave
	_wave.breath_time = breath_time
	_wave.prey = prey
	_wave.damage = roundi(_wave.damage * _damage_scale)
	_wave.thrower = _thrower
	_wave.broke.connect(waved.emit)
	add_child(_wave)


## Whether it is up and has nothing to do.
func can_act() -> bool:
	return phase == Phase.WATCHING


func is_up() -> bool:
	return phase not in [Phase.UNDER, Phase.SINKING]


func is_furious() -> bool:
	return _health.get_ratio() <= furious_below


func is_hurt() -> bool:
	return _health.current_health < _health.max_health


func get_health() -> int:
	return _health.current_health


func get_max_health() -> int:
	return _health.max_health


## Makes it tougher: 1.15 is 15% more health.
func scale_health(share: float) -> void:
	_health.max_health = roundi(_health.max_health * share)
	_health.restore()


## Makes its waves hit harder: 1.15 is 15% more damage.
func scale_damage(share: float) -> void:
	_damage_scale *= share


## The pearl is back in its place.
func take_pearl() -> void:
	_visuals.has_pearl = true


## Throws gold to the ship, and some more on top if there is an `extra`.
func give_gift(extra: int) -> void:
	_loot_drop.pickup_parent = pickup_parent
	_loot_drop.gold += extra
	_loot_drop.throw(global_position, prey.global_position)


## Heals for a moment.
func mend(delta: float) -> void:
	_mended += _health.max_health * mending * delta
	var whole: int = floori(_mended)
	_mended -= whole
	_health.heal(whole)


func _enter(new_phase: Phase, time: float) -> void:
	phase = new_phase
	_phase_left = time
	_phase_time = maxf(time, 0.001)
	visible = phase != Phase.UNDER
	if phase in [Phase.UNDER, Phase.RISING, Phase.WATCHING, Phase.SINKING]:
		_visuals.puff = 0.0
	if not is_up() and is_instance_valid(_wave):
		_wave.call_off()
	_hurtbox.set_active(is_up() and phase != Phase.CALM)
	_visuals.is_calm = _health.is_dead()
	# It can go under in the middle of a hit, and physics settings can't change then.
	_body_shape.set_deferred(&"disabled", not is_up())


# What comes after a phase whose time is up.
func _end_phase() -> void:
	match phase:
		Phase.RISING, Phase.BLOWING:
			_enter(Phase.WATCHING, 0.0)
		Phase.SPITTING:
			_throw_ink()
			_enter(Phase.BLOWING, blow_time)
		Phase.BREATHING:
			_enter(Phase.BLOWING, blow_time)
		Phase.SINKING:
			_enter(Phase.UNDER, 0.0)


func _throw_ink() -> void:
	if not is_instance_valid(prey):
		return
	_squelch_sound.play_varied(0.6)
	var turned: float = randf() * TAU
	for i: int in ink_clouds:
		var cloud: InkCloud = ink_scene.instantiate() as InkCloud
		var at: Vector2 = prey.global_position + Foresight.get_way(prey.velocity, prey.get_turn_rate(), cloud.flight_time)
		if i > 0:
			at += Vector2.from_angle(turned + TAU * i / maxi(ink_clouds - 1, 1)) * ink_spread
		cloud.flow = flow
		cloud.launch(global_position + Vector2(0.0, -40.0) - at)
		ink_parent.add_child(cloud)
		cloud.global_position = at
		cloud.reset_physics_interpolation()


func _on_hurtbox_hit(damage: int, _direction: Vector2) -> void:
	if _health.is_dead():
		return
	_hit_flash.flash()
	_health.take_damage(damage)


func _on_health_changed(_current: int, _maximum: int) -> void:
	health_changed.emit()
	var has_turned: bool = is_furious() and not _was_furious and not _health.is_dead()
	_was_furious = is_furious()
	_visuals.is_furious = is_furious()
	if has_turned:
		_roar_sound.play_varied(1.2)
		enraged.emit()


func _on_died() -> void:
	_status_effects.stop()
	_enter(Phase.CALM, 0.0)
	beaten.emit()


func _splash(ring_radius: float) -> void:
	var splash: Splash = splash_scene.instantiate() as Splash
	splash.ring_radius = ring_radius
	effect_parent.add_child(splash)
	splash.global_position = global_position
	splash.reset_physics_interpolation()
