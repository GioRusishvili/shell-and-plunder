class_name CrewCard
extends PanelContainer
## One crew member on the crew board: who it is, what it does and a button to take it aboard or
## leave it ashore. Like the UpgradeCard, it only shows things and reports clicks.

## The player pressed the button.
signal chosen(member: CrewMember)

## Whose card this is. Set it before adding the card to the scene.
var member: CrewMember

@onready var _portrait: TextureRect = %Portrait
@onready var _name: Label = %NameLabel
@onready var _key: Label = %KeyLabel
@onready var _description: Label = %DescriptionLabel
@onready var _ability: Label = %AbilityLabel
@onready var _button: Button = %ChooseButton


func _ready() -> void:
	_portrait.texture = member.portrait
	_name.text = "%s the %s" % [member.name, member.job.to_lower()]
	_description.text = member.description
	_ability.text = "%s, every %d s" % [member.ability_name, roundi(member.get_cooldown())]
	_button.pressed.connect(chosen.emit.bind(member))


## Shows that this one isn't in the crew yet: most of them have to be found and brought home.
func show_stranded() -> void:
	_portrait.modulate = Color(Palette.INK, 0.6)  # only a dark shape
	_description.text = "Stranded! Find %s and sail home." % member.name
	_key.hide()
	_button.text = "Stranded"
	if not member.is_castaway:  # a surprise
		_name.text = "???"
		_description.text = member.before_joining
		_ability.text = ""
		_button.text = "Not yet"
	_button.disabled = true


## Shows which place on the ship this one has (-1 = ashore), and whether there is room.
func show_place(place: int, has_room: bool) -> void:
	var is_aboard: bool = place >= 0
	_key.visible = is_aboard
	if is_aboard:
		_key.text = InputHints.key_name(OldBarnacle.CREW_ACTIONS[place])
		_button.text = "Go ashore"
	else:
		_button.text = "Come aboard" if has_room else "Ship is full"
	_button.disabled = not is_aboard and not has_room
