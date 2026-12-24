class_name FindCard
extends Button
## One find to choose. The whole card is the button. It only shows things and reports the click.

## The player wants this one.
signal chosen(find: Find)

## What is on the card. Set it before adding the card to the scene.
var find: Find
## How often the player has it already.
var count: int = 0

@onready var _icon: TextureRect = %Icon
@onready var _title: Label = %TitleLabel
@onready var _description: Label = %DescriptionLabel
@onready var _count_label: Label = %CountLabel


func _ready() -> void:
	_icon.texture = find.icon
	_title.text = find.title
	_description.text = find.description
	_count_label.text = find.note if count == 0 else "You have %d" % count
	pressed.connect(chosen.emit.bind(find))
