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
## The seagulls, for their place on the map. Pick it in the Inspector.
@export var flock: SeagullFlock
## The node that holds the crab ships, to show them on the map. Pick it in the Inspector.
@export var enemies: Node
## The islands, for the hint beside one where the ship can dock. Pick it in the Inspector.
@export var archipelago: Archipelago
## The badge shown for each crew member.
@export var badge_scene: PackedScene

## How far above the middle of the ship the crew's shouts appear, in pixels on the screen.
const SHOUT_HEIGHT: float = 95.0

var _snap: CaptainSnap  # only while ashore
var _crew: Array[CrewAbility] = []
var _crew_badges: Array[AbilityBadge] = []

@onready var _health_bar: HealthBar = $HealthBar
@onready var _heart_row: HeartRow = $HeartRow
@onready var _ships_sunk_label: Label = $ShipsSunkLabel
@onready var _gold_counter: GoldCounter = $GoldCounter
@onready var _wave_label: Label = $WaveLabel
@onready var _wave_banner: WaveBanner = $WaveBanner
@onready var _wind_indicator: WindIndicator = $WindIndicator
@onready var _minimap: Minimap = $Minimap
@onready var _dock_prompt: DockPrompt = $DockPrompt
@onready var _broadsides: HBoxContainer = $Broadsides
@onready var _left_gauge: ReloadGauge = $Broadsides/LeftGauge
@onready var _right_gauge: ReloadGauge = $Broadsides/RightGauge
@onready var _passenger: HBoxContainer = $Passenger
@onready var _passenger_face: TextureRect = $Passenger/Face
@onready var _passenger_label: Label = $Passenger/WordsLabel
@onready var _move_row: HBoxContainer = $MoveRow
@onready var _tuck_badge: AbilityBadge = $MoveRow/TuckBadge
@onready var _dive_badge: AbilityBadge = $MoveRow/DiveBadge
@onready var _snap_tuck_badge: AbilityBadge = $SnapTuckBadge
@onready var _boss_bar: BossBar = $BossBar
@onready var _boss_sound: AudioStreamPlayer = $BossSound
@onready var _chart_view: ChartView = $ChartView
@onready var _find_row: HBoxContainer = $FindRow
@onready var _crew_row: HBoxContainer = $CrewRow
@onready var _crew_shout: CrewShout = $CrewShout
@onready var _wave_started_sound: AudioStreamPlayer = $WaveStartedSound
@onready var _wave_cleared_sound: AudioStreamPlayer = $WaveClearedSound


func _ready() -> void:
	if is_instance_valid(player):
		player.get_shell_tuck().refused.connect(_tuck_badge.shake)
		player.get_dive().refused.connect(_dive_badge.shake)


func _process(delta: float) -> void:
	# The wind changes a little every frame, so the HUD simply reads it each frame.
	if is_instance_valid(wind):
		_wind_indicator.show_wind(wind.get_direction(), wind.strength)
	if is_instance_valid(player):
		_left_gauge.show_reload(player.get_reload_progress(-1))
		_right_gauge.show_reload(player.get_reload_progress(1))
		_tuck_badge.show_progress(player.get_shell_tuck().get_progress())
		var dive: Dive = player.get_dive()
		_dive_badge.show_supply(dive.get_air(), dive.is_under() or dive.can_go_under())
		_minimap.show_ships(player.global_position, player.rotation, _find_ships(false), _find_gulls(), _find_ships(true))
		# The canvas transform is what the camera does: it turns a spot in the world into one on
		# the screen.
		var on_screen: Vector2 = player.get_canvas_transform() * player.global_position
		_crew_shout.follow(on_screen + Vector2.UP * SHOUT_HEIGHT, delta)
	if is_instance_valid(_snap):
		_snap_tuck_badge.show_progress(_snap.get_shell_tuck().get_progress())
	for i: int in _crew.size():
		_crew_badges[i].show_progress(_crew[i].get_progress())
	if is_instance_valid(waves):
		_show_wave_status()
	if is_instance_valid(archipelago):
		_dock_prompt.show_docking(archipelago.get_nearby_island())


## Puts a new map in the corner. Called by the main scene once the islands are there.
func show_map(map_radius: float, islands: Array[Island]) -> void:
	_minimap.show_map(map_radius, islands)


## Marks the whirlpool on the map.
func show_whirlpool(at: Vector2) -> void:
	_minimap.show_whirlpool(at)


## Shows the pieces of the sea chart, once there are any.
func show_chart(pieces: int) -> void:
	_chart_view.pieces = pieces
	_chart_view.visible = pieces > 0


## Adds the picture of a find to the row of everything found on this voyage.
func add_find(find: Find) -> void:
	const ICON_SIZE: float = 34.0
	var picture: TextureRect = TextureRect.new()
	picture.texture = find.icon
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_find_row.add_child(picture)


## Lets somebody on deck say something.
func show_shout(member: CrewMember, words: String) -> void:
	_crew_shout.say(member, words)


## Shows who has to be brought home.
func show_passenger(member: CrewMember) -> void:
	_passenger_face.texture = member.portrait
	_passenger_label.text = "Bring %s home!" % member.name
	_passenger.show()


## While Captain Snap is ashore, everything that only matters for sailing disappears, and Snap's hearts take
## the place of the ship's health.
## `snap` is null once Snap is back aboard.
func show_ashore(snap: CaptainSnap) -> void:
	var is_ashore: bool = snap != null
	_snap = snap
	_heart_row.visible = is_ashore
	_snap_tuck_badge.visible = is_ashore
	if is_ashore:
		snap.get_shell_tuck().refused.connect(_snap_tuck_badge.shake)
	for part: Control in [_health_bar, _wind_indicator, _broadsides, _move_row, _crew_row]:
		part.visible = not is_ashore


## Shows a badge for everyone aboard.
func show_crew(crew: Array[CrewAbility]) -> void:
	_crew = crew
	for i: int in crew.size():
		var badge: AbilityBadge = badge_scene.instantiate() as AbilityBadge
		_crew_row.add_child(badge)
		badge.show_member(crew[i].member, crew[i].action)
		_crew_badges.append(badge)
		crew[i].used.connect(_crew_shout.say.bind(crew[i].member, crew[i].member.shout))
		crew[i].refused.connect(badge.shake)


## Shows the player's health. Called by the main scene whenever it changes.
func show_health(current: int, maximum: int) -> void:
	_health_bar.show_health(current, maximum)


## A boss fight begins: the boss's health takes the place of the wave counter. `turning_points` are the shares of its health
## at which it starts something new, and `badge` a picture to show instead of a crown.
func show_boss(boss_name: String, current: int, maximum: int, turning_points: Array[float], badge: Texture2D = null) -> void:
	_boss_bar.boss_name = boss_name
	_boss_bar.notches = turning_points
	_boss_bar.badge = badge
	_boss_bar.parts = 0
	show_boss_health(current, maximum)
	_boss_bar.show()
	_wave_label.hide()
	_boss_sound.play()


## Shows the boss's health. Called by the main scene whenever it changes.
func show_boss_health(current: int, maximum: int) -> void:
	_boss_bar.show_health(current, maximum)


## Shows dots below the bar: so many parts of the boss are left. Call it after show_boss().
func show_boss_parts(left: int, all: int) -> void:
	_boss_bar.parts_left = left
	_boss_bar.parts = all


## The boss is beaten or has turned back.
func hide_boss() -> void:
	_boss_bar.hide()
	_wave_label.show()


## Shows Captain Snap's hearts. Called by the main scene whenever they change.
func show_hearts(current: int, maximum: int) -> void:
	_heart_row.show_hearts(current, maximum)


## Shows how many crab ships have been sunk. Called by the main scene when it changes.
func show_ships_sunk(count: int) -> void:
	_ships_sunk_label.text = "Ships sunk: %d" % count


## Shows how much gold this run has brought in. Called by the main scene when it changes.
func show_gold(amount: int) -> void:
	_gold_counter.show_gold(amount)


## Announces a new wave.
func show_wave_started(number: int, crab_count: int, ram_count: int, ketch_count: int, gull_count: int) -> void:
	var coming: PackedStringArray = PackedStringArray(["1 crab ship" if crab_count == 1 else "%d crab ships" % crab_count])
	if ram_count > 0:
		coming.append("1 of them a ram" if ram_count == 1 else "%d of them rams" % ram_count)
	if ketch_count > 0:
		coming.append("1 bomb ketch" if ketch_count == 1 else "%d bomb ketches" % ketch_count)
	if gull_count > 0:
		coming.append("a seagull" if gull_count == 1 else "%d seagulls" % gull_count)
	_wave_banner.announce("Wave %d" % number, ", ".join(coming))
	_wave_started_sound.play()


## Announces that a wave is beaten, and how much the crew repaired.
func show_wave_cleared(number: int, repaired: int) -> void:
	var detail: String = "Hull repaired: +%d" % repaired if repaired > 0 else "The sea is calm..."
	_wave_banner.announce("Wave %d cleared!" % number, detail)
	_wave_cleared_sound.play()


## Shows news in the middle of the screen: a title and a line under it.
func announce(title: String, detail: String) -> void:
	_wave_banner.announce(title, detail)


# Where the frog pirates are, or everybody else of the enemy.
func _find_ships(are_frogs: bool) -> PackedVector2Array:
	var positions: PackedVector2Array = PackedVector2Array()
	if is_instance_valid(enemies):
		for child: Node in enemies.get_children():
			var crab: CrabShip = child as CrabShip
			if crab != null and crab.is_afloat() and (crab is FrogRaider) == are_frogs:
				positions.append(crab.global_position)
	return positions


func _find_gulls() -> PackedVector2Array:
	var gull_positions: PackedVector2Array = PackedVector2Array()
	if is_instance_valid(flock):
		for gull: Seagull in flock.get_gulls():
			gull_positions.append(gull.global_position)
	return gull_positions


# "Wave 3" during a fight, "Next wave in 4" during a break (rounded up, so it never says 0).
func _show_wave_status() -> void:
	if waves.has_given_up:
		_wave_label.text = "The crab navy has given up"
		return
	if waves.is_on_hold:
		_wave_label.text = "The next wave waits"
		return
	var seconds_left: int = ceili(waves.get_break_time_left())
	if seconds_left > 0:
		_wave_label.text = "Next wave in %d" % seconds_left
	else:
		_wave_label.text = "Wave %d" % waves.wave if waves.wave > 0 else ""
