class_name Haul
extends Node
## Everything found on this voyage, and everything that can still be found. It dies with the scene, so every voyage
## starts with an empty one.

## All finds there are.
@export var pool: Array[Find] = []

## What was taken so far, in this order. The same find can be in it more than once.
var taken: Array[Find] = []


## Picks up to `count` different finds that can still be taken, in a random order.
func draw_cards(count: int) -> Array[Find]:
	var cards: Array[Find] = []
	for find: Find in pool:
		if can_take(find):
			cards.append(find)
	cards.shuffle()
	return cards.slice(0, count)


## Whether there is still a use for this find.
func can_take(find: Find) -> bool:
	return count_taken(find) < find.most and not _is_ruled_out(find)


## Puts a find to use.
func take(find: Find, ship: OldBarnacle) -> void:
	taken.append(find)
	find.apply(ship)


## Every kind of find that was taken, each only once.
func get_kinds() -> Array[Find]:
	var kinds: Array[Find] = []
	for find: Find in taken:
		if not kinds.has(find):
			kinds.append(find)
	return kinds


## How often this find was taken already.
func count_taken(find: Find) -> int:
	return taken.count(find)


# Whether another find of the same group is aboard already.
func _is_ruled_out(find: Find) -> bool:
	if find.group == &"":
		return false
	for other: Find in taken:
		if other != find and other.group == find.group:
			return true
	return false
