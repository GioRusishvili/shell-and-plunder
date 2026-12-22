class_name Castaway
extends Landmark
## A turtle who is stranded here and sends up smoke for help. A visit takes the turtle aboard, but
## only coming home makes a crew member of a castaway.

## The turtle has climbed aboard.
signal came_aboard(member: CrewMember)

## Who is stranded here. Whoever makes the landmark hands this over before adding it.
var member: CrewMember

@onready var _visuals: CastawayVisuals = $Visuals
@onready var _aboard_sound: EffectSound = $AboardSound


func _ready() -> void:
	_visuals.portrait = member.portrait


func visit() -> void:
	is_used = true
	_visuals.portrait = null
	_aboard_sound.play_varied()
	announced.emit("%s is aboard!" % member.name, "Sail home to keep %s in your crew" % member.name)
	came_aboard.emit(member)


func get_symbol() -> Symbol:
	return Symbol.NONE if is_used else Symbol.CASTAWAY
