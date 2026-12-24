class_name WaveSpawner
extends Node
## Sends in the crab navy in waves that get harder, with a short break between them.
##
## It moves between three phases:
## - BREAK: count down to the next wave.
## - FIGHT: send in this wave's crabs, a few at a time, until all of them are sunk.
## - STOPPED: Old Barnacle has sunk, or the navy has given up; no more crabs.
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
signal crab_sunk(at: Vector2)
## A frog pirate has smelled gold.
signal frog_came(frog: FrogRaider)

enum Phase { BREAK, FIGHT, STOPPED }

## The enemy ship to spawn.
@export var crab_scene: PackedScene
## A ship without cannons that rams.
@export var ram_scene: PackedScene
## A ship with a mortar that keeps its distance.
@export var ketch_scene: PackedScene
## A pirate who is after the gold.
@export var frog_scene: PackedScene
## The rival, for send_rival().
@export var rival_scene: PackedScene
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
## In this wave the first ram takes the place of an ordinary crab...
@export_range(1, 100, 1) var first_ram_wave: int = 4
## ...and one more every this many waves.
@export_range(1, 100, 1) var waves_per_ram: int = 3
@export_range(1, 100, 1) var first_ketch_wave: int = 5
@export_range(1, 100, 1) var waves_per_ketch: int = 3

@export_group("Frog pirates")
## From this wave on, a frog pirate comes for the gold of the first crab that sinks...
@export_range(1, 100, 1) var first_frog_wave: int = 3
## ...and one more every this many waves.
@export_range(1, 100, 1) var waves_per_frog: int = 6
## Seconds between a sinking crab and the frog.
@export_range(0.0, 60.0, 0.5, "suffix:s") var frog_delay: float = 1.0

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
@export_range(1, 100, 1) var tougher_from_wave: int = 4
## Extra health per wave, as a share of a normal crab's health.
@export_range(0.0, 1.0, 0.01) var health_added_per_wave: float = 0.15
## Extra damage per wave, as a share of a normal crab's damage.
@export_range(0.0, 1.0, 0.01) var damage_added_per_wave: float = 0.08
## On top of that, for every wave that was beaten on this voyage: whoever comes that far has found something, too.
@export_range(0.0, 1.0, 0.01) var health_added_per_wave_beaten: float = 0.08
@export_range(0.0, 1.0, 0.01) var damage_added_per_wave_beaten: float = 0.05
## Reload time taken off per wave, as a share of a normal crab's reload time.
@export_range(0.0, 1.0, 0.01) var reload_cut_per_wave: float = 0.05
## Reloads never get shorter than this share of a normal crab's.
@export_range(0.1, 1.0, 0.05) var min_reload_scale: float = 0.55

@export_group("Guards")
## A guard wakes up when its target comes closer than this.
@export_range(0.0, 5000.0, 10.0, "suffix:px") var guard_distance: float = 700.0

## The current wave, or the last one during a break. Before the first, one less than that.
var wave: int = 0
## How much stronger than usual the flagship is: 1 is normal. Set it before post_flagship().
var flagship_scale: float = 1.0
var phase: Phase = Phase.BREAK
## While this is on, no more crabs come: a break doesn't end, and a wave gets no reinforcements.
var is_on_hold: bool = false
## True once the crab navy has lost its admiral. See give_up().
var has_given_up: bool = false

var _break_left: float = 0.0
var _first_wave: int = 1
var _ships_to_spawn: Array[PackedScene] = []
var _crabs_afloat: int = 0
var _next_spawn_in: float = 0.0
var _spawn_angle: float = 0.0
var _frogs_to_come: int = 0
var _next_frog_in: float = 0.0  # 0 while nothing has attracted one


func _ready() -> void:
	_break_left = first_break
	_spawn_angle = randf() * TAU


func _physics_process(delta: float) -> void:
	if _next_frog_in > 0.0 and not is_on_hold:
		_next_frog_in -= delta
		if _next_frog_in <= 0.0:
			_send_frog()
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
			if not _ships_to_spawn.is_empty() and _crabs_afloat < max_afloat and _next_spawn_in <= 0.0:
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


## The waves begin with this one. Call it before the first.
func start_with_wave(number: int) -> void:
	_first_wave = number
	wave = number - 1


## The last wave that has come, or 0 if there was none yet.
func get_wave_reached() -> int:
	return wave if wave >= _first_wave else 0


## How many ships the given wave has in total, rams and ketches included.
func get_crab_count(number: int) -> int:
	return first_wave_crabs + crabs_added_per_wave * (number - 1)


## How many of them are rams.
func get_ram_count(number: int) -> int:
	return _count_since(number, first_ram_wave, waves_per_ram)


## How many of them are bomb ketches.
func get_ketch_count(number: int) -> int:
	return _count_since(number, first_ketch_wave, waves_per_ketch)


## How many frog pirates come during it. They belong to no wave: it can be over while they are still around.
func get_frog_count(number: int) -> int:
	return _count_since(number, first_frog_wave, waves_per_frog)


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
	flagship.health_scale = flagship_scale
	flagship.damage_scale = flagship_scale
	flagship.sunk.connect(crab_sunk.emit)
	enemy_parent.add_child(flagship)
	flagship.reset_physics_interpolation()
	return flagship


## Sends in crab ships that belong to no wave, from different sides.
func send_escorts(count: int) -> void:
	for i: int in count:
		var crab: CrabShip = _make_crab(crab_scene)
		_toughen(crab)
		crab.sunk.connect(crab_sunk.emit)
		_let_in.call_deferred(crab)  # it may be a cannonball that calls them, and nothing can join the physics mid-hit


## Sends in the frog captain, who fights with this find. `owned` is how many of it Old Barnacle has already.
func send_rival(find: Find, owned: int) -> FrogCaptain:
	var rival: FrogCaptain = _make_crab(rival_scene) as FrogCaptain
	rival.find = find
	rival.owned = owned
	_toughen(rival)
	rival.sunk.connect(crab_sunk.emit)
	_let_in(rival)
	return rival


## A break that is already running starts over.
func restart_break() -> void:
	if phase == Phase.BREAK:
		_break_left = break_time


## No more waves on this voyage. Guards stay at their posts: nobody has told them.
func give_up() -> void:
	phase = Phase.STOPPED
	has_given_up = true
	_frogs_to_come = 0
	_next_frog_in = 0.0


## Stops sending crabs. Those still afloat lose their target, lower their sails and idle.
func stop() -> void:
	phase = Phase.STOPPED
	_frogs_to_come = 0
	_next_frog_in = 0.0
	for child: Node in enemy_parent.get_children():
		var crab: CrabShip = child as CrabShip
		if crab != null:
			crab.set_target(null)


func _start_wave() -> void:
	wave += 1
	phase = Phase.FIGHT
	_ships_to_spawn = _pick_ships(wave)
	_frogs_to_come = get_frog_count(wave)
	_next_spawn_in = 0.0
	wave_started.emit(wave)


func _spawn_crab() -> void:
	_crabs_afloat += 1
	_next_spawn_in = spawn_interval
	var crab: CrabShip = _make_crab(_ships_to_spawn.pop_back())
	_toughen(crab)
	crab.sunk.connect(_on_crab_sunk)
	_let_in(crab)


func _send_frog() -> void:
	_next_frog_in = 0.0
	_frogs_to_come -= 1
	var frog: FrogRaider = _make_crab(frog_scene) as FrogRaider
	_toughen(frog)
	frog.sunk.connect(crab_sunk.emit)
	_let_in(frog)
	frog_came.emit(frog)


# None before `first`, then one, and one more every `step` waves.
func _count_since(number: int, first: int, step: int) -> int:
	return 0 if number < first else 1 + floori(float(number - first) / step)


# What a wave is made of, in a random order.
func _pick_ships(number: int) -> Array[PackedScene]:
	var ships: Array[PackedScene] = []
	for i: int in get_ram_count(number):
		ships.append(ram_scene)
	for i: int in get_ketch_count(number):
		ships.append(ketch_scene)
	while ships.size() < get_crab_count(number):
		ships.append(crab_scene)
	ships.shuffle()
	return ships


# The later the wave, the tougher the crab.
func _toughen(crab: CrabShip) -> void:
	var tougher_waves: int = maxi(wave - tougher_from_wave + 1, 0)
	var beaten: int = maxi(wave - _first_wave, 0) if tougher_waves > 0 else 0
	crab.health_scale = 1.0 + health_added_per_wave * tougher_waves + health_added_per_wave_beaten * beaten
	crab.damage_scale = 1.0 + damage_added_per_wave * tougher_waves + damage_added_per_wave_beaten * beaten
	crab.reload_scale = maxf(1.0 - reload_cut_per_wave * tougher_waves, min_reload_scale)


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


func _on_crab_sunk(at: Vector2) -> void:
	_crabs_afloat -= 1
	crab_sunk.emit(at)
	if _frogs_to_come > 0 and _next_frog_in <= 0.0:
		_next_frog_in = maxf(frog_delay, 0.01)
	# A last cannonball can still sink a crab after Old Barnacle has gone down.
	if phase == Phase.FIGHT and _ships_to_spawn.is_empty() and _crabs_afloat == 0:
		phase = Phase.BREAK
		_break_left = break_time
		wave_cleared.emit(wave)
