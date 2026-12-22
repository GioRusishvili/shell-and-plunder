class_name CrewBoard
extends VBoxContainer
## The list in the cove where you choose who sails with you: a card for every crew member, also for
## those who are still stranded somewhere.
##
## The ship has a fixed number of places, each with its own key. Whoever goes ashore leaves an
## empty place, and the next one to come aboard takes it. So nobody else changes keys.

## Someone went aboard or ashore.
signal crew_changed

## The card shown for each crew member.
@export var card_scene: PackedScene

## Everyone there is to choose from. Whoever owns the board hands it over with show_roster().
var _roster: CrewRoster
var _cards: Array[CrewCard] = []


func show_roster(roster: CrewRoster) -> void:
	_roster = roster
	for member: CrewMember in roster.members:
		var card: CrewCard = card_scene.instantiate() as CrewCard
		card.member = member
		card.chosen.connect(_on_card_chosen)
		add_child(card)
		_cards.append(card)
	_refresh()


func _refresh() -> void:
	var has_room: bool = _find_free_place() >= 0
	for card: CrewCard in _cards:
		if GameState.is_rescued(card.member.id):
			card.show_place(GameState.get_crew_place(card.member.id), has_room)
		else:
			card.show_stranded()


# The first empty place, or -1. A place taken by somebody the game doesn't know counts as empty,
# or it could never be used again.
func _find_free_place() -> int:
	for place: int in GameState.CREW_PLACES:
		if _roster.find(GameState.get_crew_id(place)) == null:
			return place
	return -1


func _on_card_chosen(member: CrewMember) -> void:
	var place: int = GameState.get_crew_place(member.id)
	if place >= 0:
		GameState.set_crew(place, &"")
	else:
		place = _find_free_place()
		if place < 0:
			return
		GameState.set_crew(place, member.id)
	_refresh()
	crew_changed.emit()
