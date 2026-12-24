class_name FindScreen
extends CanvasLayer
## Lets the player choose one of a few finds, while the game is paused behind it.
##
## Its Process Mode is Always, like the pause menu's. It only reports the choice; the main scene pauses the game and puts
## the find to use.

## The player has chosen.
signal chosen(find: Find)

## The card shown for each find.
@export var card_scene: PackedScene
## Whoever is still hammering the keys of a fight shouldn't choose by accident: the cards don't react for this long.
@export_range(0.0, 5.0, 0.05, "suffix:s") var lock_time: float = 0.6

var _lock_left: float = 0.0

@onready var _screen: Control = $Screen
@onready var _title: Label = $Screen/Panel/Content/Title
@onready var _subtitle: Label = $Screen/Panel/Content/Subtitle
@onready var _cards: HBoxContainer = %Cards
@onready var _open_sound: AudioStreamPlayer = $OpenSound
@onready var _tick_sound: AudioStreamPlayer = $TickSound
@onready var _choose_sound: AudioStreamPlayer = $ChooseSound


func _ready() -> void:
	hide()
	set_process(false)


## Shows these finds under a headline. `haul` knows how many of each the player has.
func open(finds: Array[Find], haul: Haul, headline: String = "Look what we found!") -> void:
	_title.text = headline
	_subtitle.text = "It stays aboard until this voyage ends." if finds.size() == 1 else "Choose one. It stays aboard until this voyage ends."
	for find: Find in finds:
		var card: FindCard = card_scene.instantiate() as FindCard
		card.find = find
		card.count = haul.count_taken(find)
		card.disabled = true
		card.chosen.connect(_on_chosen)
		_cards.add_child(card)
	_lead_round_in_a_circle()
	_lock_left = lock_time
	_open_sound.play()
	_screen.modulate.a = 0.0
	show()
	set_process(true)


func _process(delta: float) -> void:
	_lock_left -= delta
	_screen.modulate.a = 1.0 - clampf(_lock_left / maxf(lock_time, 0.001), 0.0, 1.0)
	if _lock_left > 0.0:
		return
	set_process(false)
	for card: FindCard in _get_cards():
		card.disabled = false
	_get_cards()[0].grab_focus()
	for card: FindCard in _get_cards():
		card.focus_entered.connect(_tick_sound.play)


# The hands are still on the keys of the ship. Arrow keys work by themselves; this adds the other keys for steering.
func _unhandled_input(event: InputEvent) -> void:
	if not visible or is_processing():
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused == null:
		return
	if event.is_action_pressed(&"steer_left"):
		focused.find_valid_focus_neighbor(SIDE_LEFT).grab_focus()
	elif event.is_action_pressed(&"steer_right"):
		focused.find_valid_focus_neighbor(SIDE_RIGHT).grab_focus()
	else:
		return
	get_viewport().set_input_as_handled()


func _get_cards() -> Array[FindCard]:
	var cards: Array[FindCard] = []
	for child: Node in _cards.get_children():
		cards.append(child as FindCard)
	return cards


# Right of the last card comes the first one again.
func _lead_round_in_a_circle() -> void:
	var cards: Array[FindCard] = _get_cards()
	for i: int in cards.size():
		cards[i].focus_neighbor_left = cards[i].get_path_to(cards[i - 1])
		cards[i - 1].focus_neighbor_right = cards[i - 1].get_path_to(cards[i])


func _on_chosen(find: Find) -> void:
	_choose_sound.play()
	hide()
	# Taken out at once, not only at the end of the frame, in case the next find is opened right away.
	for card: FindCard in _get_cards():
		_cards.remove_child(card)
		card.queue_free()
	chosen.emit(find)
