extends Node2D
## The main scene's own script. It wires its children together: children report
## upward with signals, and this script listens and calls down into the others.
## It also runs the game: crab ships come one at a time, Esc pauses, and when Old
## Barnacle sinks the game-over screen shows the score. R restarts from either screen.

@export_group("Crab ships")
## The enemy ship to spawn.
@export var crab_scene: PackedScene
## How far from Old Barnacle a new crab ship appears: out of sight, so it sails in.
@export_range(0.0, 5000.0, 10.0, "suffix:px") var spawn_distance: float = 1100.0
## Seconds after a sinking before the next crab ship appears.
@export_range(0.0, 60.0, 0.5, "suffix:s") var respawn_delay: float = 3.0

@export_group("Screen shake")
## Shake added each time Old Barnacle is hit (0 to 1; shakes add up).
@export_range(0.0, 1.0, 0.05) var player_hit_shake: float = 0.45
## Shake added when a crab ship is sunk.
@export_range(0.0, 1.0, 0.05) var crab_sunk_shake: float = 0.6
## Shake added when a target is destroyed.
@export_range(0.0, 1.0, 0.05) var target_destroyed_shake: float = 0.55

@export_group("Game over")
## Seconds between Old Barnacle sinking and the game-over screen, to watch it go under.
@export_range(0.0, 10.0, 0.1, "suffix:s") var game_over_delay: float = 1.8
## Shake when Old Barnacle sinks.
@export_range(0.0, 1.0, 0.05) var player_sunk_shake: float = 0.8

## How many crab ships have been sunk this run.
var ships_sunk: int = 0
## How long this run has lasted. Counted in _physics_process, so pausing stops it.
var time_afloat: float = 0.0

var _game_over: bool = false

@onready var _camera: GameCamera = $GameCamera
@onready var _barnacle: OldBarnacle = $OldBarnacle
@onready var _wind: Wind = $Wind
@onready var _targets: Node2D = $Targets
@onready var _enemies: Node2D = $Enemies
@onready var _projectiles: Node2D = $Projectiles
@onready var _hud: HUD = $HUD
@onready var _pause_menu: PauseMenu = $PauseMenu
@onready var _game_over_screen: GameOverScreen = $GameOverScreen


func _ready() -> void:
	_barnacle.damaged.connect(_on_player_damaged)
	_barnacle.died.connect(_on_player_died)
	_pause_menu.resume_requested.connect(_resume)
	_pause_menu.restart_requested.connect(_restart)
	_game_over_screen.restart_requested.connect(_restart)
	# The signal's arguments (current, maximum) match show_health's, so it connects directly.
	_barnacle.health_changed.connect(_hud.show_health)
	_hud.show_health(_barnacle.get_health(), _barnacle.get_max_health())
	for child: Node in _targets.get_children():
		var barrel: TargetBarrel = child as TargetBarrel
		if barrel != null:
			barrel.destroyed.connect(_on_target_destroyed)
	_hud.show_ships_sunk(ships_sunk)
	_spawn_crab()


func _physics_process(delta: float) -> void:
	if not _game_over:
		time_afloat += delta


# Opening the pause menu. Closing it is the menu's job: this script is paused along
# with the game, so it no longer hears any keys.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and not _game_over:
		get_viewport().set_input_as_handled()
		get_tree().paused = true
		_pause_menu.open()


func _resume() -> void:
	_pause_menu.close()
	get_tree().paused = false


func _restart() -> void:
	# Pausing belongs to the whole scene tree, not to this scene, so it would survive
	# the reload: unpause first.
	get_tree().paused = false
	get_tree().reload_current_scene()


func _spawn_crab() -> void:
	if crab_scene == null or _game_over:
		return
	var crab: CrabShip = crab_scene.instantiate() as CrabShip
	# Call down: hand the new crab everything it needs before it enters the scene.
	crab.target = _barnacle
	crab.wind = _wind
	crab.projectile_parent = _projectiles
	var from_player: Vector2 = Vector2.from_angle(randf() * TAU)
	crab.position = _barnacle.global_position + from_player * spawn_distance
	crab.rotation = (-from_player).angle()  # facing Old Barnacle
	crab.velocity = -from_player * 100.0  # already under way
	crab.sunk.connect(_on_crab_sunk)
	_enemies.add_child(crab)
	crab.reset_physics_interpolation()


func _on_player_damaged(_amount: int) -> void:
	_camera.add_trauma(player_hit_shake)


func _on_crab_sunk() -> void:
	ships_sunk += 1
	_hud.show_ships_sunk(ships_sunk)
	_camera.add_trauma(crab_sunk_shake)
	# A one-off timer from the scene tree: no Timer node needed. `false` keeps it from
	# running while the game is paused; `true` makes it fire during a physics frame.
	get_tree().create_timer(respawn_delay, false, true).timeout.connect(_spawn_crab)


func _on_player_died() -> void:
	_game_over = true
	_camera.add_trauma(player_sunk_shake)
	# Nothing left to hunt: the crabs lower their sails and idle.
	for child: Node in _enemies.get_children():
		var crab: CrabShip = child as CrabShip
		if crab != null:
			crab.set_target(null)
	get_tree().create_timer(game_over_delay, false).timeout.connect(_show_game_over)


func _show_game_over() -> void:
	_game_over_screen.open(ships_sunk, time_afloat)


func _on_target_destroyed() -> void:
	_camera.add_trauma(target_destroyed_shake)
