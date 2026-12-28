class_name GameOverScreen
extends CanvasLayer
## Shown when a run is over, because Old Barnacle sank or came home: a summary of the run, the
## gold it added to the player's treasure, and how to get back to the home cove.
## The game keeps running behind it (the sea still moves); it is not paused.

## The player pressed the go-home key: return to the cove.
signal go_home_requested

## How long the screen takes to fade in.
@export_range(0.0, 5.0, 0.05, "suffix:s") var fade_time: float = 0.6
## How long the treasure takes to count up by the gold this run brought in.
@export_range(0.0, 10.0, 0.05, "suffix:s") var count_time: float = 1.0

@onready var _screen: Control = $Screen
@onready var _title: Label = %Title
@onready var _subtitle: Label = %Subtitle
@onready var _wave: Label = %WaveValue
@onready var _ships: Label = %ShipsValue
@onready var _time: Label = %TimeValue
@onready var _gold: Label = %GoldValue
@onready var _lost_label: Label = %LostLabel
@onready var _lost: Label = %LostValue
@onready var _tip: Label = %Tip
@onready var _crew_news: HBoxContainer = %CrewNews
@onready var _crew_news_face: TextureRect = %CrewNewsFace
@onready var _crew_news_label: Label = %CrewNewsLabel
@onready var _crown_news: HBoxContainer = %CrownNews
@onready var _crown_row: CrownRow = %CrownRow
@onready var _crown_label: Label = %CrownLabel
@onready var _fireworks: Fireworks = %Fireworks
@onready var _treasure: GoldCounter = %Treasure
@onready var _go_home_key: Label = %GoHomeKey
@onready var _came_home_sound: AudioStreamPlayer = $CameHomeSound
@onready var _shipwrecked_sound: AudioStreamPlayer = $ShipwreckedSound
@onready var _victory_sound: AudioStreamPlayer = $VictorySound

var _is_victory: bool = false
var _is_peace: bool = false


func _ready() -> void:
	hide()
	_go_home_key.text = InputHints.key_name(&"go_home")


## Fades in with the run's results. `gold_lost` is the part of `gold` that went down with the
## ship. `treasure` is all the player's gold, with what is left of this run's already in it.
func open(came_home: bool, wave: int, ships_sunk: int, seconds_afloat: float, gold: int, gold_lost: int, treasure: int) -> void:
	if came_home and _is_peace:
		_title.text = "Peace at sea!"
		_subtitle.text = "The kraken has its pearl back, and the whirlpool is gone."
		_fireworks.start()
		_victory_sound.play()
	elif came_home and _is_victory:
		_title.text = "Victory!"
		_subtitle.text = "The Crab Admiral is beaten, and the crown is yours."
		_fireworks.start()
		_victory_sound.play()
	elif came_home:
		_title.text = "Home safe!"
		_subtitle.text = "Old Barnacle is back at the pier... and fell fast asleep."
		_came_home_sound.play()
	else:
		_title.text = "Shipwrecked!"
		_subtitle.text = "Old Barnacle sank to the sea floor... and fell fast asleep."
		_shipwrecked_sound.play()
	_wave.text = str(wave)
	_ships.text = str(ships_sunk)
	_time.text = _format_time(seconds_afloat)
	_gold.text = "+%d" % gold
	_lost.text = "-%d" % gold_lost
	for node: Label in [_lost_label, _lost, _tip]:
		node.visible = gold_lost > 0
	var treasure_before: int = treasure - (gold - gold_lost)
	_treasure.show_gold(treasure_before)
	show()
	_screen.modulate.a = 0.0
	# A Tween changes a property smoothly over time: here from see-through to solid.
	var tween: Tween = create_tween()
	tween.tween_property(_screen, ^"modulate:a", 1.0, fade_time)
	if treasure > treasure_before:
		# tween_method() calls a function with every value on the way, so the number counts up.
		tween.tween_method(_treasure.show_gold, treasure_before, treasure, count_time)


## Adds what became of the castaway who was aboard. Call it before open().
func show_crew_news(member: CrewMember, came_home: bool) -> void:
	_crew_news_face.texture = member.portrait
	_crew_news_label.text = ("%s joins your crew!" if came_home else "%s swam to another island.") % member.name
	_crew_news.show()


## The Crab Admiral was beaten on this run: the end that the whole chart leads to. `crowns` counts every victory so far.
## Call it before open().
func show_victory(crowns: int) -> void:
	_is_victory = true
	_crown_row.crowns = crowns
	_crown_label.text = "Your first crown!" if crowns == 1 else "%d crowns won" % crowns
	_crown_news.show()


## The kraken has its pearl back: the end of the whole story. Call it before open().
func show_peace() -> void:
	_is_peace = true


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"go_home"):
		get_viewport().set_input_as_handled()
		go_home_requested.emit()


# 102.4 seconds -> "1:42"
static func _format_time(seconds: float) -> String:
	var whole_seconds: int = floori(seconds)
	return "%d:%02d" % [floori(seconds / 60.0), whole_seconds % 60]
