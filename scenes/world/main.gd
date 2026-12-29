extends Node2D
## The main scene's own script. It wires its children together: children report
## upward with signals, and this script listens and calls down into the others.
## It also runs the game: the Archipelago makes a new map, the WaveSpawner sends in crab
## ships and Esc pauses. A run ends when Old Barnacle sinks or docks in the home harbour; then
## the game-over screen sums it up. R returns to the home cove from either screen.

## The scene to go back to when the run is over.
@export_file("*.tscn") var home_scene: String = ""

## Size of the round sea with the islands in it. At 250 px/s, crossing it takes about 35 s.
@export_range(1000.0, 20000.0, 100.0, "suffix:px") var map_radius: float = 4400.0

@export_group("Upgrades")
## The shop upgrade that adds health.
@export var hull_upgrade: Upgrade
## The shop upgrade that adds sailing speed.
@export var sails_upgrade: Upgrade
## The shop upgrade that takes seconds off the reload.
@export var reload_upgrade: Upgrade
## The shop upgrade that adds cannon damage.
@export var cannons_upgrade: Upgrade
## The shop upgrade that gives Captain Snap another heart.
@export var hearts_upgrade: Upgrade
## The shop upgrade for Snap's blade.
@export var cutlass_upgrade: Upgrade

@export_group("Fame")
## The more upgrades Old Barnacle has, the better the crab navy knows the name: for every this many levels, the waves
## start one wave later. Captain Snap's own upgrades don't count: they are no help at sea.
@export_range(1, 100, 1) var levels_per_wave: int = 4
## With every level, the flagship gets this much more health and damage, as a share of the normal ones.
@export_range(0.0, 1.0, 0.01) var flagship_added_per_level: float = 0.025
## The kraken's health and damage for a ship without any upgrades, as a share of the normal ones...
@export_range(0.0, 2.0, 0.05) var kraken_at_first: float = 0.8
## ...and how much is added with every level.
@export_range(0.0, 1.0, 0.005) var kraken_added_per_level: float = 0.04

## Every crown makes the name even better known: the waves start this many waves later...
@export_range(0, 20, 1) var waves_per_crown: int = 1
## ...up to `hardest_rematch`, and so many more crab sailors guard every camp...
@export_range(0, 20, 1) var sailors_per_crown: int = 2
## ...but never more than this many on top: a camp has only so much room.
@export_range(0, 20, 1) var most_extra_sailors: int = 4

@export_group("Crew")
## Everyone who can be in the crew. Who really sails is chosen in the cove.
@export var roster: CrewRoster
## Crabs guarding the very first castaway.
@export_range(0, 20, 1) var first_guards: int = 1
## Extra guards for everyone rescued before.
@export_range(0, 20, 1) var guards_added_per_rescue: int = 2
## How far from the shore the guards lie at anchor.
@export_range(0.0, 1000.0, 10.0, "suffix:px") var guards_from_shore: float = 170.0

@export_group("The Crab Admiral")
## How far from the shore of the admiral's island the flagship lies at anchor.
@export_range(0.0, 2000.0, 10.0, "suffix:px") var flagship_from_shore: float = 260.0
## The open water it needs around that spot.
@export_range(0.0, 1000.0, 10.0, "suffix:px") var flagship_clearance: float = 200.0

## Whoever beats the admiral meets a tougher one next time: for every crown, the flagship gets this much more health and
## damage, as a share of the normal ones. The admiral knows its own numbers.
@export_range(0.0, 1.0, 0.01) var flagship_added_per_crown: float = 0.03
## After this many crowns, it doesn't get any harder.
@export_range(0, 20, 1) var hardest_rematch: int = 3

@export_group("Music")
## How loud the drums are while Captain Snap is ashore, from 0 to 1. At sea, a wave turns them all the way up.
@export_range(0.0, 1.0, 0.05) var tension_ashore: float = 0.5

@export_group("Whirlpool")
@export var whirlpool_scene: PackedScene
## Nobody sees the whirlpool before winning this many crowns.
@export_range(0, 20, 1) var whirlpool_from_crowns: int = 1
## What happens when the kraken has had enough.
@export var finale_scene: PackedScene
## Who comes along after that, the first time.
@export var kraken_child: CrewMember
## Shown on the way home after the first time.
@export_file("*.tscn") var credits_scene: String = ""

@export_group("Finds")
## The player chooses one of this many.
@export_range(1, 5, 1) var cards_to_choose_from: int = 3
## Seconds between finding something and choosing, to see what happened first.
@export_range(0.0, 10.0, 0.1, "suffix:s") var find_delay: float = 1.4

@export_group("Rival")
## Captain Longleap has one of these, whichever is still of use on this voyage.
@export var rival_finds: Array[Find] = []
## The captain never comes before this wave is beaten.
@export_range(1, 100, 1) var first_rival_wave: int = 3
## How likely the captain is to come in each break after that, but only once per voyage.
@export_range(0.0, 1.0, 0.05) var rival_chance: float = 0.45
## Seconds between the end of a wave and the captain. The find from the wave is chosen first.
@export_range(0.0, 60.0, 0.5, "suffix:s") var rival_delay: float = 5.0

@export_group("Gold")
## A frog pirate snatches this share of the gold at risk, never any that is in the treasure already.
@export_range(0.0, 1.0, 0.05) var snatched_share: float = 0.25
## The share of a run's gold that is only yours once you bring it home. It is lost when Old
## Barnacle sinks or the run is given up.
@export_range(0.0, 1.0, 0.05) var share_at_risk: float = 0.25

@export_group("Waves")
## Health Old Barnacle gets back each time a wave is cleared.
@export_range(0, 1000, 1) var repair_per_wave: int = 15

@export_group("Screen shake")
## Shake added each time Old Barnacle is hit (0 to 1; shakes add up).
@export_range(0.0, 1.0, 0.05) var player_hit_shake: float = 0.45
## A hit with less damage than this shakes less, or flames would rattle the camera all the time.
@export_range(1, 100, 1) var full_shake_damage: int = 5
## The same for Captain Snap, on foot.
@export_range(0.0, 1.0, 0.05) var snap_hit_shake: float = 0.4
## How much the camera shakes when a cannonball bounces off the shell.
@export_range(0.0, 1.0, 0.05) var player_blocked_shake: float = 0.15
## Shake added when a crab ship is sunk.
@export_range(0.0, 1.0, 0.05) var crab_sunk_shake: float = 0.6
## Shake added when the flagship is beaten.
@export_range(0.0, 1.0, 0.05) var flagship_beaten_shake: float = 1.0
## Shake added when a crab fort falls.
@export_range(0.0, 1.0, 0.05) var fort_destroyed_shake: float = 0.9
## Shake added when something in the whirlpool wakes up.
@export_range(0.0, 1.0, 0.05) var den_shake: float = 0.7
## Shake added when an arm of the kraken comes down.
@export_range(0.0, 1.0, 0.05) var tentacle_shake: float = 0.3
## Shake added when a target is destroyed.
@export_range(0.0, 1.0, 0.05) var target_destroyed_shake: float = 0.55

@export_group("Game over")
## Seconds between Old Barnacle sinking and the game-over screen, to watch it go under.
@export_range(0.0, 10.0, 0.1, "suffix:s") var game_over_delay: float = 1.8
## Seconds between docking in the harbour and the game-over screen.
@export_range(0.0, 10.0, 0.1, "suffix:s") var came_home_delay: float = 0.7
## Shake when Old Barnacle sinks.
@export_range(0.0, 1.0, 0.05) var player_sunk_shake: float = 0.8

## How many crab ships have been sunk this run.
var ships_sunk: int = 0
## How much gold has been collected this run.
var gold: int = 0
## How long this run has lasted. Counted in _physics_process, so pausing stops it.
var time_afloat: float = 0.0

var _game_over: bool = false
var _came_home: bool = false
# Whether the Crab Admiral was beaten on this run.
var _has_won: bool = false
# Finds the player has yet to choose, and the seconds until the next choice.
var _finds_waiting: int = 0
var _next_find_in: float = 0.0
# Captain Longleap, while the fight goes on.
var _rival: FrogCaptain
var _has_met_rival: bool = false
var _rival_in: float = 0.0  # 0 while the captain isn't coming
# The whirlpool on this map, or null.
var _whirlpool: Whirlpool
# Whether the kraken got its pearl back on this run, and whether that was the first time.
var _has_calmed: bool = false
var _is_first_peace: bool = false
# While the bar of a boss is on the screen.
var _is_boss_fight: bool = false
# The story after the kraken has had enough, while it is told.
var _finale: KrakenFinale
# What the captain has lost and the player hasn't taken aboard yet.
var _prize: Find
# The castaway who was picked up on this run, or null.
var _passenger: CrewMember
# How much of this run's gold is already in the treasure.
var _gold_banked: int = 0

@onready var _camera: GameCamera = $GameCamera
@onready var _barnacle: OldBarnacle = $OldBarnacle
@onready var _ocean: Ocean = $Ocean
@onready var _sea_current: SeaCurrent = $SeaCurrent
@onready var _archipelago: Archipelago = $Archipelago
@onready var _targets: Node2D = $Targets
@onready var _waves: WaveSpawner = $WaveSpawner
@onready var _flock: SeagullFlock = $SeagullFlock
@onready var _hud: HUD = $HUD
@onready var _pause_menu: PauseMenu = $PauseMenu
@onready var _haul: Haul = $Haul
@onready var _find_screen: FindScreen = $FindScreen
@onready var _game_over_screen: GameOverScreen = $GameOverScreen
@onready var _victory_sound: AudioStreamPlayer = $VictorySound


func _ready() -> void:
	# The size of the map is set in one place. Everyone who needs it gets it from here.
	var castaway: CrewMember = _pick_castaway()
	_archipelago.extra_camp_sailors = mini(sailors_per_crown * GameState.crowns, most_extra_sailors)
	if GameState.crowns >= whirlpool_from_crowns:
		_whirlpool = whirlpool_scene.instantiate() as Whirlpool
	_archipelago.generate(map_radius, castaway, GameState.is_chart_complete(), _whirlpool.den_radius if _whirlpool != null else 0.0)
	_sea_current.radius = map_radius
	_ocean.show_edge(map_radius, _sea_current.width)
	_hud.show_map(map_radius, _archipelago.get_islands())
	if _whirlpool != null:
		_open_whirlpool()
	_apply_upgrades()
	_take_crew_aboard()
	_hud.show_crew(_barnacle.get_crew())
	Settings.changed.connect(_apply_settings)
	_apply_settings()
	_barnacle.damaged.connect(_on_player_damaged)
	_barnacle.died.connect(_on_player_died)
	_pause_menu.resume_requested.connect(_resume)
	_pause_menu.go_home_requested.connect(_go_home)
	_game_over_screen.go_home_requested.connect(_go_home)
	# The signal's arguments (current, maximum) match show_health's, so it connects directly.
	_barnacle.health_changed.connect(_hud.show_health)
	_hud.show_health(_barnacle.get_health(), _barnacle.get_max_health())
	for child: Node in _targets.get_children():
		var barrel: TargetBarrel = child as TargetBarrel
		if barrel != null:
			barrel.destroyed.connect(_on_target_destroyed)
	var fame: int = _get_fame()
	_waves.start_with_wave(1 + floori(float(fame) / levels_per_wave) + waves_per_crown * _get_rematch())
	_waves.flagship_scale = 1.0 + flagship_added_per_level * fame + flagship_added_per_crown * _get_rematch()
	_waves.wave_started.connect(_on_wave_started)
	_waves.wave_cleared.connect(_on_wave_cleared)
	_waves.crab_sunk.connect(_on_crab_sunk)
	_waves.frog_came.connect(_on_frog_came)
	_flock.gull_dazed.connect(_on_gull_dazed)
	_flock.gull_defeated.connect(_barnacle.cheer)
	_barnacle.gold_collected.connect(_on_gold_collected)
	_archipelago.announced.connect(_hud.announce)
	# Islands only announce good news. unbind() drops the title and detail, which cheer() can't take.
	_archipelago.announced.connect(_barnacle.cheer.unbind(2))
	_archipelago.came_home.connect(_on_came_home)
	_archipelago.castaway_came_aboard.connect(_on_castaway_came_aboard)
	_archipelago.raid_began.connect(_on_raid_began)
	_archipelago.raid_ended.connect(_on_raid_ended)
	_archipelago.chart_piece_found.connect(_on_chart_piece_found)
	_archipelago.find_found.connect(_on_find_found)
	_find_screen.chosen.connect(_on_find_chosen)
	_barnacle.blocked.connect(_camera.add_trauma.bind(player_blocked_shake))
	_archipelago.fort_destroyed.connect(_camera.add_trauma.bind(fort_destroyed_shake))
	_hud.show_ships_sunk(ships_sunk)
	_hud.show_gold(gold)
	_hud.show_chart(GameState.chart_pieces)
	if castaway != null:
		_post_guards()
	if GameState.is_chart_complete():
		_post_flagship()
		_hud.announce("The chart is complete!", "The crown on your map is the Crab Admiral's island")
	elif castaway != null:
		_hud.announce("Smoke on the horizon!", "Crabs guard a stranded turtle: look for the ! on your map")
	elif _whirlpool != null:
		_hud.announce("Dark water!", "There is a whirlpool on your map. Nobody knows what made it" if GameState.krakens_calmed == 0 else "The whirlpool is back. Have the crabs stolen the pearl again?")


# Every run, someone who isn't in the crew yet is stranded on an island. Null when nobody is
# missing any more.
func _pick_castaway() -> CrewMember:
	var missing: Array[CrewMember] = []
	for member: CrewMember in roster.members:
		if member.is_castaway and not GameState.is_rescued(member.id):
			missing.append(member)
	return null if missing.is_empty() else missing.pick_random()


# The more turtles got away, the better the crabs watch the next one.
func _post_guards() -> void:
	var island: Island = _archipelago.get_castaway_island()
	if island != null:
		var rescued: Array[CrewMember] = roster.members.filter(func(member: CrewMember) -> bool: return member.is_castaway and GameState.is_rescued(member.id))
		var count: int = first_guards + guards_added_per_rescue * rescued.size()
		_waves.post_guards(island.position, island.get_reach() + guards_from_shore, count)


# The archipelago has kept a spot free for it.
func _open_whirlpool() -> void:
	_whirlpool.position = _archipelago.get_whirlpool_spot()
	_whirlpool.explorer = _barnacle
	_whirlpool.ship_caught.connect(_on_ship_caught)
	# A parent's _ready() runs after its children's, so the kraken needs these before it enters the tree.
	var kraken: Kraken = _whirlpool.get_node(^"Kraken") as Kraken
	kraken.toughness = kraken_at_first + kraken_added_per_level * _get_fame()
	kraken.rematch = mini(GameState.krakens_calmed, hardest_rematch)
	kraken.effect_parent = $Projectiles
	kraken.pickup_parent = $Pickups
	kraken.health_changed.connect(_on_kraken_health_changed)
	kraken.arm_lost.connect(_on_arm_lost)
	kraken.head_rose.connect(_on_kraken_head_rose)
	kraken.enraged.connect(_on_kraken_enraged)
	kraken.slammed.connect(_camera.add_trauma.bind(tentacle_shake))
	kraken.caught.connect(_on_ship_grabbed)
	kraken.beaten.connect(_on_kraken_beaten)
	add_child(_whirlpool)
	_sea_current.whirlpool = _whirlpool
	_hud.show_whirlpool(_whirlpool.position)


# Every fight that has a bar at the top of the screen also gets music of its own.
func _begin_boss_fight(title: String, current: int, maximum: int, points: Array[float], badge: Texture2D = null) -> void:
	_is_boss_fight = true
	_hud.show_boss(title, current, maximum, points, badge)


func _end_boss_fight() -> void:
	_is_boss_fight = false
	_hud.hide_boss()


# What the band plays is worked out anew all the time, instead of remembering it at a dozen places. Asking for the same piece
# again changes nothing.
func _choose_music() -> void:
	if _finale != null:
		Music.play(&"cove")  # peace
	elif _is_boss_fight:
		Music.play(&"boss")
	else:
		Music.play(&"sea")
	if _barnacle.is_moored:
		Music.tension = tension_ashore
	else:
		Music.tension = 0.0 if _waves.is_calm() else 1.0


# How many upgrade levels Old Barnacle has.
func _get_fame() -> int:
	return GameState.get_total_level([hull_upgrade, sails_upgrade, reload_upgrade, cannons_upgrade])


# How much tougher than the first time the admiral is.
func _get_rematch() -> int:
	return mini(GameState.crowns, hardest_rematch)


# "The Crab Admiral", and from the second time on "The Crab Admiral No. 2".
func _number(title: String, times_beaten: int) -> String:
	return title if times_beaten == 0 else "%s No. %d" % [title, times_beaten + 1]


# The flagship guards the Crab Admiral's island.
func _post_flagship() -> void:
	var island: Island = _archipelago.get_admirals_island()
	if island == null:
		return
	var spot: Vector2 = _archipelago.find_anchorage(island, flagship_from_shore, flagship_clearance)
	var flagship: Flagship = _waves.post_flagship(spot, island.position.angle_to_point(spot) + PI / 2.0, island.position)
	flagship.fight_began.connect(_on_boss_fight_began.bind(flagship))
	flagship.health_changed.connect(_hud.show_boss_health)
	flagship.fight_broken_off.connect(_on_boss_fight_broken_off)
	flagship.mortar_loaded.connect(_on_mortar_loaded)
	flagship.escorts_called.connect(_on_escorts_called)
	flagship.sunk.connect(_on_flagship_beaten.unbind(1))
	flagship.ran_aground.connect(_on_flagship_ran_aground)
	var hideout: AdmiralsIsland = island.landmark as AdmiralsIsland
	hideout.rematch = _get_rematch()
	hideout.duel_began.connect(_on_duel_began)
	hideout.duel_won.connect(_on_duel_won)


func _apply_settings() -> void:
	_camera.shake_scale = Settings.shake


# Upgrades are bought between runs, so once at the start of a run is enough. The ship only
# hears "this much more health" or "this much faster"; it doesn't know there is a shop.
func _apply_upgrades() -> void:
	_barnacle.add_max_health(roundi(GameState.get_upgrade_bonus(hull_upgrade)))
	_barnacle.add_speed(GameState.get_upgrade_bonus(sails_upgrade))
	_barnacle.shorten_reload(GameState.get_upgrade_bonus(reload_upgrade))
	_barnacle.add_cannon_damage(roundi(GameState.get_upgrade_bonus(cannons_upgrade)))


func _take_crew_aboard() -> void:
	for place: int in GameState.CREW_PLACES:
		var member: CrewMember = roster.find(GameState.get_crew_id(place))
		if member != null:
			_barnacle.take_aboard(member, OldBarnacle.CREW_ACTIONS[place])


func _physics_process(delta: float) -> void:
	if _game_over:
		return
	_choose_music()
	time_afloat += delta
	if _whirlpool != null:
		_watch_whirlpool()
	if _finds_waiting > 0 and not _barnacle.is_moored:  # not in the middle of a raid
		_next_find_in -= delta
		if _next_find_in <= 0.0:
			_offer_find()
	elif _rival_in > 0.0 and _waves.is_calm() and not _waves.is_on_hold:
		_rival_in -= delta
		if _rival_in <= 0.0:
			_send_rival()


# While Old Barnacle is in the den, the waves wait. Whoever brings a fight along has to finish it first: otherwise the
# den would be a place to rest in the middle of a wave.
func _watch_whirlpool() -> void:
	var is_in_den: bool = _whirlpool.is_in_den(_barnacle.global_position)
	var kraken: Kraken = _whirlpool.get_kraken()
	if is_in_den and not _whirlpool.is_stirred_up and not kraken.is_beaten and _waves.is_calm():
		_whirlpool.stir_up()
		_waves.is_on_hold = true
		_camera.add_trauma(den_shake)
		_show_kraken_bar()
		_hud.announce("The Kraken!", "It is up already, and hasn't healed yet" if kraken.is_head_up() else "Its arms strike where you are heading. Shoot them off")
	elif not is_in_den and _whirlpool.is_stirred_up:
		_leave_kraken()
		_hud.announce("You got away!", "The kraken sleeps again, and everything heals and grows back")


func _leave_kraken() -> void:
	_whirlpool.calm_down()
	_waves.is_on_hold = false
	_end_boss_fight()


func _show_kraken_bar() -> void:
	var kraken: Kraken = _whirlpool.get_kraken()
	_begin_boss_fight(_number("The Kraken", GameState.krakens_calmed), kraken.get_health(), kraken.get_max_health(), kraken.get_turning_points())
	_hud.show_boss_parts(kraken.get_arms_left(), kraken.arm_count)


# The bar is only there during the fight. The kraken also heals while nobody is looking.
func _on_kraken_health_changed(current: int, maximum: int) -> void:
	if _whirlpool.is_stirred_up:
		_hud.show_boss_health(current, maximum)


func _on_arm_lost(arms_left: int) -> void:
	_camera.add_trauma(crab_sunk_shake)
	_barnacle.cheer()
	_hud.show_boss_parts(arms_left, _whirlpool.get_kraken().arm_count)
	_hud.announce("An arm less!", "%d left" % arms_left if arms_left > 0 else "That was the last one")


# The second part of the fight, with a new bar.
func _on_kraken_head_rose() -> void:
	_show_kraken_bar()
	_camera.add_trauma(den_shake)
	_hud.announce("The head comes up!", "It takes a deep breath before a wave. Hold your fire then, and dive")


func _on_kraken_enraged(arms_back: int) -> void:
	var kraken: Kraken = _whirlpool.get_kraken()
	_hud.show_boss_parts(kraken.get_arms_left(), kraken.arm_count)
	_camera.add_trauma(den_shake)
	_hud.announce("It is furious!", "Everything comes faster now" + (", and lost arms grow back" if arms_back > 0 else ""))


func _on_ship_grabbed() -> void:
	_hud.announce("It has got you!", "Dive, hide in the shell, or shoot the arm")


func _on_kraken_beaten() -> void:
	_leave_kraken()
	_camera.add_trauma(fort_destroyed_shake)
	# Everything is won right now. The story that follows is only for show, so nobody loses anything by closing the game.
	_has_calmed = true
	_is_first_peace = not GameState.is_rescued(kraken_child.id)
	GameState.calm_kraken()
	GameState.rescue(kraken_child.id)
	_waves.give_up()  # nobody picks a fight with a friend of the kraken
	_rival_in = 0.0
	_barnacle.moor()
	_hud.hide()
	$Pickups.process_mode = Node.PROCESS_MODE_DISABLED  # or the gold on the water would be gone before the story is over
	_finale = finale_scene.instantiate() as KrakenFinale
	_finale.position = _whirlpool.position
	add_child(_finale)
	_finale.play(_whirlpool.get_kraken(), _whirlpool, _barnacle, _camera, kraken_child if _is_first_peace else null)
	await _finale.finished
	_finale.queue_free()
	_finale = null
	$Pickups.process_mode = Node.PROCESS_MODE_INHERIT
	_whirlpool.get_kraken().say_goodbye()
	_hud.show()
	_hud.show_whirlpool(Vector2.INF)
	_barnacle.cast_off()
	_barnacle.cheer()
	_hud.announce("Friends!", "The sea is yours now. Sail home whenever you like")


# Opening the pause menu. Closing it is the menu's job: this script is paused along
# with the game, so it no longer hears any keys.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and not _game_over:
		get_viewport().set_input_as_handled()
		get_tree().paused = true
		_pause_menu.open(gold - _gold_banked, _passenger, _haul)


func _resume() -> void:
	_pause_menu.close()
	get_tree().paused = false


func _go_home() -> void:
	# Pausing belongs to the whole scene tree, not to this scene, so the cove would start
	# frozen: unpause first.
	get_tree().paused = false
	get_tree().change_scene_to_file(credits_scene if _is_first_peace else home_scene)


func _on_player_damaged(amount: int) -> void:
	_camera.add_trauma(player_hit_shake * minf(float(amount) / full_shake_damage, 1.0))


func _on_wave_started(number: int) -> void:
	_rival_in = 0.0  # too late for this break
	var gulls: int = _flock.get_gull_count(number)
	_flock.send(gulls)
	_hud.show_wave_started(number, _waves.get_crab_count(number), _waves.get_ram_count(number), _waves.get_ketch_count(number), gulls)


func _on_wave_cleared(number: int) -> void:
	_on_find_found()
	if not _has_met_rival and number >= first_rival_wave and randf() < rival_chance:
		_rival_in = maxf(rival_delay, 0.01)
	var health_before: int = _barnacle.get_health()
	_barnacle.repair(repair_per_wave)
	_flock.call_off()
	_hud.show_wave_cleared(number, _barnacle.get_health() - health_before)
	_barnacle.cheer()
	if not _barnacle.get_crew().is_empty():
		var member: CrewMember = _barnacle.get_crew().pick_random().member
		_hud.show_shout(member, member.cheer)


# Two finds at almost the same time are chosen one after the other.
func _on_find_found() -> void:
	if _finds_waiting == 0:
		_next_find_in = find_delay
	_finds_waiting += 1


func _offer_find() -> void:
	_finds_waiting -= 1
	_next_find_in = find_delay
	if _prize != null and _haul.can_take(_prize):
		var prize: Array[Find] = [_prize]
		_prize = null
		get_tree().paused = true
		_find_screen.open(prize, _haul, "Captain Longleap's treasure!")
		return
	_prize = null  # of no use any more, so there is something else in the wreck
	var cards: Array[Find] = _haul.draw_cards(cards_to_choose_from)
	if cards.is_empty():
		return  # the ship has everything there is
	get_tree().paused = true
	_find_screen.open(cards, _haul)


func _on_find_chosen(find: Find) -> void:
	get_tree().paused = false
	_haul.take(find, _barnacle)
	_hud.add_find(find)
	_barnacle.cheer()


# The moment to strike back is short, so somebody points it out.
func _on_gull_dazed() -> void:
	if _barnacle.get_crew().is_empty():
		_hud.announce("Bonk!", "The seagull is dizzy: shoot it before it wakes up")
	else:
		_hud.show_shout(_barnacle.get_crew().pick_random().member, "It's dizzy! Shoot it!")


func _on_crab_sunk(at: Vector2) -> void:
	_barnacle.notice_sinking(at)
	ships_sunk += 1
	_hud.show_ships_sunk(ships_sunk)
	_camera.add_trauma(crab_sunk_shake)
	_barnacle.cheer()


func _on_frog_came(frog: FrogRaider) -> void:
	frog.alongside.connect(_on_frog_alongside.bind(frog))
	frog.got_away.connect(_on_frog_got_away)
	_hud.announce("Frog pirate!", "It is after the gold. Sink it before it gets away")


# The frog doesn't know how much gold there is, and the ship doesn't either.
func _on_frog_alongside(frog: FrogRaider) -> void:
	var loot: int = mini(ceili((gold - _gold_banked) * snatched_share), frog.get_room())
	frog.snatch(loot, _barnacle.global_position)
	if loot == 0:
		return
	gold -= loot
	_hud.show_gold(gold)
	_hud.announce("Snatched!", "%d gold. Sink the frog to get it back" % loot)


func _on_frog_got_away(loot: int) -> void:
	if loot > 0 and not _game_over:
		_hud.announce("The frog got away", "It took %d gold along" % loot)


# A duel: the waves wait until one of them is gone.
func _send_rival() -> void:
	var finds: Array[Find] = rival_finds.filter(_haul.can_take)
	if finds.is_empty():
		return
	var find: Find = finds.pick_random()
	_has_met_rival = true
	_rival_in = 0.0
	_rival = _waves.send_rival(find, _haul.count_taken(find))
	_rival.health_changed.connect(_on_rival_health_changed)
	_rival.sunk.connect(_on_rival_sunk.bind(find).unbind(1))
	_rival.got_away.connect(_on_rival_got_away.unbind(1))
	_waves.is_on_hold = true
	_begin_boss_fight("Captain Longleap", _rival.get_health(), _rival.get_max_health(), [], find.icon)
	_hud.announce("Captain Longleap!", "A rival with a find: %s. Win, and it is yours" % find.title)


func _on_ship_caught() -> void:
	_hud.announce("Caught in the whirlpool!", "Full sails take you out, and a dive passes below it")


func _on_rival_health_changed(current: int, maximum: int) -> void:
	if _rival != null:
		_hud.show_boss_health(current, maximum)


func _on_rival_sunk(find: Find) -> void:
	_prize = find
	_on_find_found()
	_end_duel_at_sea()
	_hud.announce("Longleap is beaten!", "The captain swims away and leaves the treasure behind")


func _on_rival_got_away() -> void:
	if _rival != null and not _game_over:
		_hud.announce("Captain Longleap is gone", "Maybe you will meet again on another voyage")
	_end_duel_at_sea()


# Does nothing if the flagship has already driven the captain away.
func _end_duel_at_sea() -> void:
	if _rival == null:
		return
	_rival = null
	_waves.is_on_hold = false
	_waves.restart_break()
	_end_boss_fight()


# A boss deserves all the attention: the waves wait, the seagulls leave, and so does a rival.
func _on_boss_fight_began(flagship: Flagship) -> void:
	if _rival != null:
		_rival.withdraw()
		_end_duel_at_sea()
	_waves.is_on_hold = true
	_flock.call_off()
	_begin_boss_fight(_number("The Royal Pincer", GameState.crowns), flagship.get_health(), flagship.get_max_health(), flagship.get_turning_points())
	_hud.announce("The Royal Pincer!", "The Crab Admiral's flagship weighs anchor")


func _on_boss_fight_broken_off() -> void:
	_waves.is_on_hold = false
	_end_boss_fight()
	_hud.announce("You got away!", "The flagship turns back, and its crew mends the hull")


func _on_mortar_loaded() -> void:
	_camera.add_trauma(crab_sunk_shake)
	_hud.announce("Mortar!", "Get out of the red circles before the shots land")


func _on_escorts_called(count: int) -> void:
	_camera.add_trauma(crab_sunk_shake)
	_waves.send_escorts(count)
	_hud.announce("Reinforcements!", "The flagship is burning and calls for help")


func _on_flagship_beaten() -> void:
	_end_boss_fight()
	_hud.announce("The flagship is beaten!", "It is burning, and limps to the shore")
	_camera.add_trauma(flagship_beaten_shake)


# A full break before the next wave: enough time to follow the admiral.
func _on_flagship_ran_aground() -> void:
	_waves.is_on_hold = false
	_waves.restart_break()
	_hud.announce("Aground!", "The Crab Admiral flees ashore. After them!")
	var hideout: AdmiralsIsland = _archipelago.get_admirals_island().landmark as AdmiralsIsland
	var admiral: CrabAdmiral = hideout.let_admiral_ashore()
	admiral.health_changed.connect(_hud.show_boss_health)
	admiral.crashed.connect(_camera.add_trauma.bind(snap_hit_shake))


func _on_duel_began(admiral: CrabAdmiral) -> void:
	_begin_boss_fight(_number("The Crab Admiral", GameState.crowns), admiral.get_health(), admiral.get_max_health(), [admiral.furious_below])
	_hud.announce("The Crab Admiral!", "That shell is hard. Strike when the admiral is dizzy")


# The crown is won for good, whatever happens on the way home. Without their admiral, the crabs send no more waves.
func _on_duel_won() -> void:
	_has_won = true
	GameState.win_crown()
	_waves.give_up()
	_victory_sound.play()
	_hud.show_chart(GameState.chart_pieces)
	_end_boss_fight()
	_camera.add_trauma(fort_destroyed_shake)


func _on_gold_collected(amount: int) -> void:
	gold += amount
	_hud.show_gold(gold)
	_bank_gold()


# Puts gold into the treasure, which outlives this run. At sea that is only the safe share, and
# coming home adds the rest. So sinking, giving up and even closing the game need no rule of
# their own: whatever ends the run, the part at risk was never banked.
func _bank_gold() -> void:
	var safe_gold: int = gold if _came_home else ceili(gold * (1.0 - share_at_risk))
	safe_gold = maxi(safe_gold, _gold_banked)  # a frog may have been in the hold, but what is safe stays safe
	GameState.add_gold(safe_gold - _gold_banked)
	_gold_banked = safe_gold


func _on_player_died() -> void:
	_camera.add_trauma(player_sunk_shake)
	_end_run(game_over_delay)


func _on_came_home() -> void:
	if _game_over:
		return  # sank in the very moment of docking
	_came_home = true
	_bank_gold()
	if _passenger != null:
		GameState.rescue(_passenger.id)
	_barnacle.moor()
	_barnacle.cheer()
	_end_run(came_home_delay)


# Being aboard isn't enough: only coming home counts. Whatever else ends the run, nothing was
# saved yet, so the castaway is simply stranded again.
func _on_castaway_came_aboard(member: CrewMember) -> void:
	_passenger = member
	_barnacle.take_passenger(member)
	_hud.show_passenger(member)
	_hud.show_shout(member, "Thank you!")


# Captain Snap goes ashore, so the sea stands still: the ship lies safe at anchor and the next wave waits.
func _on_raid_began(snap: CaptainSnap) -> void:
	_waves.is_on_hold = true
	_barnacle.moor()
	_barnacle.set_captain_aboard(false)
	snap.add_max_hearts(roundi(GameState.get_upgrade_bonus(hearts_upgrade)))
	snap.sharpen_cutlass(roundi(GameState.get_upgrade_bonus(cutlass_upgrade)))
	snap.gold_collected.connect(_on_gold_collected)
	snap.health_changed.connect(_on_snap_health_changed)
	snap.blocked.connect(_camera.add_trauma.bind(player_blocked_shake))
	_hud.show_hearts(snap.get_hearts(), snap.get_max_hearts())
	_camera.follow(snap, true)
	_hud.show_ashore(snap)
	_hud.announce("Ashore!", "Walk with %s, swing with %s, hide with %s" % [InputHints.key_names([&"walk_up", &"walk_left", &"walk_down", &"walk_right"], " "), InputHints.key_name(&"swing"), InputHints.key_name(&"tuck")])


func _on_snap_health_changed(current: int, maximum: int) -> void:
	_hud.show_hearts(current, maximum)
	_camera.add_trauma(snap_hit_shake)


# The admiral's island isn't on this run's map: the islands are already where they are.
func _on_chart_piece_found() -> void:
	GameState.add_chart_piece()
	_hud.show_chart(GameState.chart_pieces)
	if GameState.is_chart_complete():
		_hud.announce("The chart is complete!", "On your next voyage, it leads to the Crab Admiral")
	else:
		_hud.announce("A piece of a sea chart!", "%d of %d: they lead to the Crab Admiral" % [GameState.chart_pieces, GameState.CHART_PIECES])


func _on_raid_ended(was_knocked_out: bool) -> void:
	_waves.is_on_hold = false
	_end_boss_fight()  # in case it was the admiral
	_barnacle.cast_off()
	_barnacle.set_captain_aboard(true)
	if _has_won:
		_barnacle.crown_captain()
	if not was_knocked_out:
		_barnacle.cheer()
	_camera.follow(_barnacle, false)
	_hud.show_ashore(null)


func _end_run(delay: float) -> void:
	_game_over = true
	Music.fade_out()  # the end has a tune of its own
	_waves.stop()
	_flock.call_off()
	# A one-off timer from the scene tree: no Timer node needed. `false` keeps it from
	# running while the game is paused.
	get_tree().create_timer(delay, false).timeout.connect(_show_game_over)


func _show_game_over() -> void:
	if _passenger != null:
		_game_over_screen.show_crew_news(_passenger, _came_home)
	if _has_won:
		_game_over_screen.show_victory(GameState.crowns)
	if _has_calmed:
		_game_over_screen.show_peace()
	if _is_first_peace and _passenger == null:
		_game_over_screen.show_crew_news(kraken_child, true)
	_game_over_screen.open(_came_home, _waves.get_wave_reached(), ships_sunk, time_afloat, gold, gold - _gold_banked, GameState.gold)


func _on_target_destroyed() -> void:
	_camera.add_trauma(target_destroyed_shake)
