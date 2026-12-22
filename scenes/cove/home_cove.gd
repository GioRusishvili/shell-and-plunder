class_name HomeCove
extends Node2D
## Home between runs, and the first thing you see: Old Barnacle naps at the pier while you
## spend your treasure on upgrades. "Set sail" starts a run.

## What the shop sells, from top to bottom.
@export var upgrades: Array[Upgrade] = []
## The card shown for each upgrade.
@export var card_scene: PackedScene
## The scene to sail out to.
@export_file("*.tscn") var sea_scene: String = ""

var _cards: Array[UpgradeCard] = []

@onready var _barnacle: OldBarnacleVisuals = $OldBarnacle
@onready var _gold_counter: GoldCounter = %GoldCounter
@onready var _card_list: VBoxContainer = %CardList
@onready var _set_sail_button: Button = %SetSailButton
@onready var _tick_sound: AudioStreamPlayer = $TickSound
@onready var _buy_sound: AudioStreamPlayer = $BuySound


func _ready() -> void:
	# Only the turtle's drawing is here, not the whole ship: moored, with the sails furled.
	_barnacle.set_sail_level(0, 3, true)
	_barnacle.local_wind = Vector2(0.35, 0.2)
	for upgrade: Upgrade in upgrades:
		var card: UpgradeCard = card_scene.instantiate() as UpgradeCard
		card.upgrade = upgrade
		card.buy_requested.connect(_on_buy_requested)
		_card_list.add_child(card)
		_cards.append(card)
	_refresh()
	_set_sail_button.pressed.connect(_on_set_sail_pressed)
	# Keyboards and gamepads need a starting point: the button that has the focus.
	_set_sail_button.grab_focus()
	# From here on, a tick for every move from button to button.
	get_viewport().gui_focus_changed.connect(_tick_sound.play.unbind(1))


# Every purchase changes the gold, and with it what else can be bought, so show it all again.
func _refresh() -> void:
	_gold_counter.show_gold(GameState.gold)
	for card: UpgradeCard in _cards:
		card.show_level(GameState.get_upgrade_level(card.upgrade), GameState.can_buy(card.upgrade))


func _on_buy_requested(upgrade: Upgrade) -> void:
	if GameState.buy_upgrade(upgrade):
		_buy_sound.play()
		_refresh()


func _on_set_sail_pressed() -> void:
	get_tree().change_scene_to_file(sea_scene)
