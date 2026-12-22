class_name HUD
extends CanvasLayer
## Everything drawn on top of the game. A CanvasLayer ignores the camera, so these
## stay fixed on the screen while the world scrolls underneath.
##
## It shows Old Barnacle's health (top left), the ships sunk and gold collected, the wind
## (top right), how loaded each broadside is (bottom) and a map (bottom right). Health, ships
## and gold change now and then, so the main scene calls show_health(), show_ships_sunk() and
## show_gold() when they do, and show_wave_started() / show_wave_cleared() for the waves. The
## wind, the reloads, the ships on the map and the countdown to the next wave change every
## frame, so the HUD reads them itself.

## The wind to show. Pick it in the Inspector.
@export var wind: Wind
## The player's ship, for its broadside reloads and its place on the map. Pick it in the Inspector.
@export var player: OldBarnacle
## The waves, for the countdown between them. Pick it in the Inspector.
@export var waves: WaveSpawner
## The node that holds the crab ships, to show them on the map. Pick it in the Inspector.
@export var enemies: Node
## The islands, for the hint beside one where the ship can dock. Pick it in the Inspector.
@export var archipelago: Archipelago

@onready var _health_bar: HealthBar = $HealthBar
@onready var _ships_sunk_label: Label = $ShipsSunkLabel
@onready var _gold_counter: GoldCounter = $GoldCounter
@onready var _wave_label: Label = $WaveLabel
@onready var _wave_banner: WaveBanner = $WaveBanner
@onready var _wind_indicator: WindIndicator = $WindIndicator
@onready var _minimap: Minimap = $Minimap
@onready var _dock_prompt: DockPrompt = $DockPrompt
@onready var _left_gauge: ReloadGauge = $Broadsides/LeftGauge
@onready var _right_gauge: ReloadGauge = $Broadsides/RightGauge
@onready var _wave_started_sound: AudioStreamPlayer = $WaveStartedSound
@onready var _wave_cleared_sound: AudioStreamPlayer = $WaveClearedSound


func _process(_delta: float) -> void:
	# The wind changes a little every frame, so the HUD simply reads it each frame.
	if is_instance_valid(wind):
		_wind_indicator.show_wind(wind.get_direction(), wind.strength)
	if is_instance_valid(player):
		_left_gauge.show_reload(player.get_reload_progress(-1))
		_right_gauge.show_reload(player.get_reload_progress(1))
		_minimap.show_ships(player.global_position, player.rotation, _find_crabs())
	if is_instance_valid(waves):
		_show_wave_status()
	if is_instance_valid(archipelago):
		_dock_prompt.show_docking(archipelago.get_nearby_island())


## Puts a new map in the corner. Called by the main scene once the islands are there.
func show_map(map_radius: float, islands: Array[Island]) -> void:
	_minimap.show_map(map_radius, islands)


## Shows the player's health. Called by the main scene whenever it changes.
func show_health(current: int, maximum: int) -> void:
	_health_bar.show_health(current, maximum)


## Shows how many crab ships have been sunk. Called by the main scene when it changes.
func show_ships_sunk(count: int) -> void:
	_ships_sunk_label.text = "Ships sunk: %d" % count


## Shows how much gold this run has brought in. Called by the main scene when it changes.
func show_gold(amount: int) -> void:
	_gold_counter.show_gold(amount)


## Announces a new wave.
func show_wave_started(number: int, crab_count: int) -> void:
	var ships: String = "1 crab ship" if crab_count == 1 else "%d crab ships" % crab_count
	_wave_banner.announce("Wave %d" % number, ships)
	_wave_started_sound.play()


## Announces that a wave is beaten, and how much the crew repaired.
func show_wave_cleared(number: int, repaired: int) -> void:
	var detail: String = "Hull repaired: +%d" % repaired if repaired > 0 else "The sea is calm..."
	_wave_banner.announce("Wave %d cleared!" % number, detail)
	_wave_cleared_sound.play()


## Shows news in the middle of the screen: a title and a line under it.
func announce(title: String, detail: String) -> void:
	_wave_banner.announce(title, detail)


func _find_crabs() -> PackedVector2Array:
	var positions: PackedVector2Array = PackedVector2Array()
	if is_instance_valid(enemies):
		for child: Node in enemies.get_children():
			var crab: CrabShip = child as CrabShip
			if crab != null and crab.is_afloat():
				positions.append(crab.global_position)
	return positions


# "Wave 3" during a fight, "Next wave in 4" during a break (rounded up, so it never says 0).
func _show_wave_status() -> void:
	var seconds_left: int = ceili(waves.get_break_time_left())
	if seconds_left > 0:
		_wave_label.text = "Next wave in %d" % seconds_left
	else:
		_wave_label.text = "Wave %d" % waves.wave if waves.wave > 0 else ""
