class_name CrewRoster
extends Resource
## Everyone who can join the crew. The cove and the sea both use the same file,
## data/crew/roster.tres, so a new crew member only has to be added in one place.

@export var members: Array[CrewMember] = []


## The member with this id, or null if there is none (an empty place, or an id from a save file
## that this version of the game doesn't know).
func find(id: StringName) -> CrewMember:
	for member: CrewMember in members:
		if member.id == id:
			return member
	return null
