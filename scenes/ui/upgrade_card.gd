class_name UpgradeCard
extends PanelContainer
## One upgrade for sale: what it does, how many levels are owned and a button to buy the
## next one. It only shows things and reports clicks; the shop decides whether to sell.

## The player pressed the buy button.
signal buy_requested(upgrade: Upgrade)

## What this card sells. Set it before adding the card to the scene.
var upgrade: Upgrade

@onready var _icon: TextureRect = %Icon
@onready var _title: Label = %TitleLabel
@onready var _description: Label = %DescriptionLabel
@onready var _pips: LevelPips = %Pips
@onready var _bonus: Label = %BonusLabel
@onready var _buy_button: Button = %BuyButton


func _ready() -> void:
	_icon.texture = upgrade.icon
	_title.text = upgrade.title
	_description.text = upgrade.description
	# A button's `pressed` signal covers a mouse click, Enter and a gamepad's A alike.
	_buy_button.pressed.connect(buy_requested.emit.bind(upgrade))


## Shows how many levels are owned, and whether the next one can be bought right now.
func show_level(level: int, can_buy: bool) -> void:
	_icon.modulate = Color.WHITE
	_pips.show_level(level, upgrade.get_max_level())
	_buy_button.disabled = not can_buy
	if upgrade.is_maxed(level):
		_buy_button.text = "Maxed"
		_bonus.text = upgrade.describe_bonus(level)
		return
	_buy_button.text = "%d gold" % upgrade.get_price(level)
	if level == 0:
		_bonus.text = upgrade.describe_bonus(1)
	else:
		_bonus.text = "%s → %s" % [upgrade.describe_bonus(level), upgrade.describe_bonus(level + 1)]


## Shows that it isn't for sale yet, and what for.
func show_locked(reason: String) -> void:
	_pips.show_level(0, upgrade.get_max_level())
	_icon.modulate = Color(Palette.INK, 0.45)
	_buy_button.disabled = true
	_buy_button.text = "Locked"
	_bonus.text = reason
