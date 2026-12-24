class_name WaveSpawner
extends Node
## Sends in the crab navy in waves that get harder, with a short break between them.
##
## It moves between three phases:
## - BREAK: count down to the next wave.
## - FIGHT: send in this wave's crabs, a few at a time, until all of them are sunk.
## - STOPPED: Old Barnacle has sunk; no more crabs.
##
## It can also post guards somewhere. They don't belong to any wave.
##
## It only reports what happens (signals); the main scene decides what that means for
## the HUD, the camera and Old Barnacle.

## A new wave begins. The first wave is number 1.
signal wave_started(number: int)
## The last crab of a wave was sunk.
signal wave_cleared(number: int)
## Any crab was sunk, a guard too.
signal crab_sunk

enum Phase { BREAK, FIGHT, STOPPED }

## The enemy ship to spawn.
@export var crab_scene: PackedScene
## The boss, for post_flagship().
@export var flagship_scene: PackedScene
## The ship the crabs hunt, and appear around.
@export var target: Node2D
## The wind the crabs sail in.
@export var wind: Wind
## The current the crabs sail in.
@export var sea_current: SeaCurrent
## Where the crabs are added.
@export var enemy_parent: Node
## Where the crabs' cannonballs and smoke go.
@export var projectile_parent: Node
## Where the gold from sunken crabs goes.
@export var pickup_parent: Node

@export_group("Waves")
## Crabs in the first wave.
@export_range(1, 50, 1) var first_wave_crabs: int = 1
## Extra crabs in each wave after that.
@export_range(0, 20, 1) var crabs_added_per_wave: int = 1
## At most this many crabs are afloat at once. The rest sail in as others sink.
@export_range(1, 20, 1) var max_afloat: int = 4

@export_group("Timing")
## Calm water before the first wave.
@export_range(0.0, 60.0, 0.5, "suffix:s") var first_break: float = 15.0
## The break between waves.
@export_range(0.0, 60.0, 0.5, "suffix:s") var break_time: float = 25.0
## Pause between one crab sailing in and the next.
@export_range(0.0, 30.0, 0.1, "suffix:s") var spawn_interval: float = 1.5
## How far from the target a crab appears: out of sight, so it sails in.
@export_range(0.0, 5000.0, 10.0, "suffix:px") var spawn_distance: float = 1100.0
## Clear water a crab needs around the spot where it appears.
@export_range(0.0, 1000.0, 10.0, "suffix:px") var spawn_clearance: float = 150.0

@export_group("Tougher crabs")
## From this wave on, every wave's crabs are tougher than the last.
@export_range(1, 100, 1) var tougher_from_wave: int = 5
## Extra health per wave, as a share of a normal crab's health.
@export_range(0.0, 1.0, 0.01) var health_added_per_wave: float = 0.1
## Reload time taken off per wave, as a share of a normal crab's reload time.
@export_range(0.0, 1.0, 0.01) var reload_cut_per_wave: float = 0.05
## Reloads never get shorter than this share of a normal crab's.
@export_range(0.1, 1.0, 0.05) var min_reload_scale: float = 0.55

@export_group("Guards")
## A guard wakes up when its target comes closer than this.
@export_range(0.0, 5000.0, 10.0, "suffix:px") var guard_distance: float = 700.0

## The current wave, or the last one during a break. 0 before the first.
var wave: int = 0
var phase: Phase = Phase.BREAK
## While this is on, no more crabs come: a break doesn't end, and a wave gets no reinforcements.
var is_on_hold: bool = false

var _break_left: float = 0.0
var _crabs_to_spawn: int = 0
var _crabs_afloat: int = 0
var _next_spawn_in: float = 0.0
var _spawn_angle: float = 0.0


func _ready() -> void:
	_break_left = first_break
	_spawn_angle = randf() * TAU


func _physics_process(delta: float) -> void:
	match phase:
		Phase.BREAK:
			if is_on_hold:
				return
			_break_left -= delta
			if _break_left <= 0.0:
				_start_wave()
		Phase.FIGHT:
			if is_on_hold:
				return
			_next_spawn_in -= delta
			if _crabs_to_spawn > 0 and _crabs_afloat < max_afloat and _next_spawn_in <= 0.0:
				_spawn_crab()


## Seconds until the next wave; 0 when no break is running.
func get_break_time_left() -> float:
	return maxf(_break_left, 0.0) if phase == Phase.BREAK else 0.0


## True while no crab ship is after the target: a break, and no guard on the move.
func is_calm() -> bool:
	if phase == Phase.FIGHT:
		return false
	for child: Node in enemy_parent.get_children():
		var crab: CrabShip = child as CrabShip
		if crab != null and crab.is_afloat() and not crab.is_at_anchor():
			return false
	return true


## How many crabs the given wave has in total.
func get_crab_count(number: int) -> int:
	return first_wave_crabs + crabs_added_per_wave * (number - 1)


## Posts crabs at anchor in a ring around `middle`, evenly spread.
func post_guards(middle: Vector2, ring_radius: float, count: int) -> void:
	var first_angle: float = randf() * TAU
	for i: int in count:
		var outward: float = first_angle + TAU * i / count
		var crab: CrabShip = _make_crab(crab_scene)
		crab.guard_distance = guard_distance
		crab.position = middle + Vector2.from_angle(outward) * ring_radius
		crab.rotation = outward + PI / 2.0  # side-on, with the cannons pointing out to sea
		crab.sunk.connect(crab_sunk.emit)
		enemy_parent.add_child(crab)
		crab.reset_physics_interpolation()


## Puts the Crab Admiral's flagship at anchor at this spot, to guard the island around `island_middle`. It belongs to no
## wave.
func post_flagship(spot: Vector2, heading: float, island_middle: Vector2) -> Flagship:
	var flagship: Flagship = _make_crab(flagship_scene) as Flagship
	flagship.position = spot
	flagship.rotation = heading
	flagship.island_middle = island_middle
	flagship.sunk.connect(crab_sunk.emit)
	enemy_parent.add_child(flagship)
	flagship.reset_physics_interpolation()
	return flagship


## Sends in crab ships that belong to no wave, from different sides.
func send_escorts(count: int) -> void:
	for i: int in count:
		var crab: CrabShip = _make_crab(crab_scene)
		crab.sunk.connect(crab_sunk.emit)
		_let_in.call_deferred(crab)  # it may be a cannonball that calls them, and nothing can join the physics mid-hit


## A break that is already running starts over.
func restart_break() -> void:
	if phase == Phase.BREAK:
		_break_left = break_time


## Stops sending crabs. Those still afloat lose their target, lower their sails and idle.
func stop() -> void:
	phase = Phase.STOPPED
	for child: Node in enemy_parent.get_children():
		var crab: CrabShip = child as CrabShip
		if crab != null:
			crab.set_target(null)


func _start_wave() -> void:
	wave += 1
	phase = Phase.FIGHT
	_crabs_to_spawn = get_crab_count(wave)
	_next_spawn_in = 0.0
	wave_started.emit(wave)


func _spawn_crab() -> void:
	_crabs_to_spawn -= 1
	_crabs_afloat += 1
	_next_spawn_in = spawn_interval
	var crab: CrabShip = _make_crab(crab_scene)
	var tougher_waves: int = maxi(wave - tougher_from_wave + 1, 0)
	crab.health_scale = 1.0 + health_added_per_wave * tougher_waves
	crab.reload_scale = maxf(1.0 - reload_cut_per_wave * tougher_waves, min_reload_scale)
	crab.sunk.connect(_on_crab_sunk)
	_let_in(crab)


# Puts a crab on the water out of sight, sailing toward the target.
func _let_in(crab: CrabShip) -> void:
	var from_target: Vector2 = _find_open_side()
	crab.position = target.global_position + from_target * spawn_distance
	crab.rotation = (-from_target).angle()  # facing the target
	crab.velocity = -from_target * 100.0  # already under way
	enemy_parent.add_child(crab)
	crab.reset_physics_interpolation()


# Call down: hands a new crab everything it needs before it enters the scene.
func _make_crab(scene: PackedScene) -> CrabShip:
	var crab: CrabShip = scene.instantiate() as CrabShip
	crab.target = target
	crab.wind = wind
	crab.sea_current = sea_current
	crab.projectile_parent = projectile_parent
	crab.pickup_parent = pickup_parent
	return crab


# Picks the direction the next crab comes from. Turning by the "golden angle" (about 137.5°)
# every time keeps any few in a row well spread out. If there is land on that side, turn again.
func _find_open_side() -> Vector2:
	const MAX_TRIES: int = 16
	for i: int in MAX_TRIES:
		_spawn_angle += deg_to_rad(137.5)
		if OpenWater.is_at(self, target.global_position + Vector2.from_angle(_spawn_angle) * spawn_distance, spawn_clearance):
			break
	return Vector2.from_angle(_spawn_angle)


func _on_crab_sunk() -> void:
	_crabs_afloat -= 1
	crab_sunk.emit()
	# A last cannonball can still sink a crab after Old Barnacle has gone down.
	if phase == Phase.FIGHT and _crabs_to_spawn == 0 and _crabs_afloat == 0:
		phase = Phase.BREAK
		_break_left = break_time
		wave_cleared.emit(wave)
