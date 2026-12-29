class_name HomeCove
extends Node2D
## Home between runs, and the first thing you see: Old Barnacle naps at the pier while you
## spend your treasure on upgrades and choose your crew. "Set sail" starts a run.

## What the shop sells for the ship, from top to bottom.
@export var upgrades: Array[Upgrade] = []
## What it sells for Captain Snap.
@export var captain_upgrades: Array[Upgrade] = []
## The card shown for each upgrade.
@export var card_scene: PackedScene
## Everyone who can be in the crew.
@export var roster: CrewRoster
## The scene to sail out to.
@export_file("*.tscn") var sea_scene: String = ""

## The end of the story, for those who want to see it again.
@export_file("*.tscn") var credits_scene: String = ""

var _cards: Array[UpgradeCard] = []

@onready var _barnacle: OldBarnacleVisuals = $OldBarnacle
@onready var _gold_counter: GoldCounter = %GoldCounter
@onready var _shore: CoveVisuals = $Shore
@onready var _shop_tab: Button = %ShopTab
@onready var _card_list: VBoxContainer = %CardList
@onready var _captain_tab: Button = %CaptainTab
@onready var _captain_list: VBoxContainer = %CaptainList
@onready var _crew_tab: Button = %CrewTab
@onready var _crew_board: CrewBoard = %CrewBoard
@onready var _crew_row: HBoxContainer = %CrewRow
@onready var _chart_view: ChartView = %ChartView
@onready var _chart_label: Label = %ChartLabel
@onready var _set_sail_button: Button = %SetSailButton
@onready var _settings_button: Button = %SettingsButton
@onready var _settings_screen: SettingsScreen = $SettingsScreen
@onready var _credits_button: Button = %CreditsButton
@onready var _tick_sound: AudioStreamPlayer = $TickSound
@onready var _buy_sound: AudioStreamPlayer = $BuySound
@onready var _aboard_sound: AudioStreamPlayer = $AboardSound


func _ready() -> void:
	# Only the turtle's drawing is here, not the whole ship: moored, with the sails furled.
	Music.play(&"cove")
	_barnacle.set_sail_level(0, 3, true)
	_barnacle.local_wind = Vector2(0.35, 0.2)
	_shore.crowns = GameState.crowns
	_put_up_for_sale(upgrades, _card_list)
	_put_up_for_sale(captain_upgrades, _captain_list)
	_refresh()
	_show_chart()
	_crew_board.show_roster(roster)
	_crew_board.crew_changed.connect(_on_crew_changed)
	_show_crew()
	# The tabs share a ButtonGroup: pressing one lets go of the others. So each of them only has to show and hide
	# its own list.
	var lists: Dictionary[Button, Control] = {_shop_tab: _card_list, _captain_tab: _captain_list, _crew_tab: _crew_board}
	for tab: Button in lists:
		tab.toggled.connect(lists[tab].set_visible)
		lists[tab].visible = tab.button_pressed
	_lead_left_to_set_sail()
	_set_sail_button.pressed.connect(_on_set_sail_pressed)
	_settings_button.pressed.connect(_settings_screen.open)
	_settings_screen.closed.connect(_settings_button.grab_focus)
	# Another treasure, other upgrades, another crew: the easiest way to show all of it is to come home once more.
	_settings_screen.game_changed.connect(get_tree().reload_current_scene)
	_credits_button.visible = GameState.krakens_calmed > 0
	_credits_button.pressed.connect(_on_credits_pressed)
	# Keyboards and gamepads need a starting point: the button that has the focus.
	_set_sail_button.grab_focus()
	# From here on, a tick for every move from button to button.
	get_viewport().gui_focus_changed.connect(_tick_sound.play.unbind(1))


func _put_up_for_sale(goods: Array[Upgrade], list: VBoxContainer) -> void:
	for upgrade: Upgrade in goods:
		var card: UpgradeCard = card_scene.instantiate() as UpgradeCard
		card.upgrade = upgrade
		card.buy_requested.connect(_on_buy_requested)
		list.add_child(card)
		_cards.append(card)


# Every purchase changes the gold, and with it what else can be bought, so show it all again.
func _refresh() -> void:
	_gold_counter.show_gold(GameState.gold)
	for card: UpgradeCard in _cards:
		if GameState.is_unlocked(card.upgrade):
			card.show_level(GameState.get_upgrade_level(card.upgrade), GameState.can_buy(card.upgrade))
		else:
			card.show_locked("Beat the Crab Admiral first")


# With arrow keys, Godot moves the focus to the nearest button in that direction. Left from a card
# that would be a tab, but the way out should be the shortest one.
func _lead_left_to_set_sail() -> void:
	for list: Control in [_card_list, _captain_list, _crew_board]:
		for button: Node in list.find_children("*", "Button", true, false):
			(button as Button).focus_neighbor_left = button.get_path_to(_set_sail_button)


# The way to the Crab Admiral, as far as it is known.
func _show_chart() -> void:
	_chart_view.pieces = GameState.chart_pieces
	if GameState.is_chart_complete():
		_chart_label.text = "The crown on your map is the Crab Admiral!"
	elif GameState.crowns > 0:
		_chart_label.text = "A tougher admiral hides somewhere: %d of %d pieces found" % [GameState.chart_pieces, GameState.CHART_PIECES]
	else:
		_chart_label.text = "Sea chart: %d of %d. Big crab camps hide the pieces" % [GameState.chart_pieces, GameState.CHART_PIECES]


# Who sails on the next run: on deck, and on the badges beside the ship with the key for each.
func _show_crew() -> void:
	var on_deck: Array[CrewMember] = []
	for place: int in GameState.CREW_PLACES:
		var member: CrewMember = roster.find(GameState.get_crew_id(place))
		var badge: AbilityBadge = _crew_row.get_child(place) as AbilityBadge
		badge.show_member(member, OldBarnacle.CREW_ACTIONS[place])
		if member != null:
			on_deck.append(member)
	_barnacle.show_crew(on_deck)


func _on_crew_changed() -> void:
	_aboard_sound.play()
	_show_crew()
	_barnacle.play_cheer()


func _on_buy_requested(upgrade: Upgrade) -> void:
	if GameState.buy_upgrade(upgrade):
		_buy_sound.play()
		_refresh()


func _on_credits_pressed() -> void:
	get_tree().change_scene_to_file(credits_scene)


func _on_set_sail_pressed() -> void:
	get_tree().change_scene_to_file(sea_scene)
