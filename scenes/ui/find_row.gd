class_name FindRow
extends HBoxContainer
## One line in the pause menu's list of finds. It only shows things.

## The size of the picture when there is no description beside it.
const SMALL_ICON: float = 27.0

@onready var _icon: TextureRect = $Icon
@onready var _title: Label = $Words/TitleLabel
@onready var _description: Label = $Words/DescriptionLabel


func show_find(find: Find, count: int, with_description: bool) -> void:
	_icon.texture = find.icon
	_title.text = find.title if count == 1 else "%s x%d" % [find.title, count]
	_description.text = find.description
	_description.visible = with_description
	if not with_description:
		_icon.custom_minimum_size = Vector2(SMALL_ICON, SMALL_ICON)
