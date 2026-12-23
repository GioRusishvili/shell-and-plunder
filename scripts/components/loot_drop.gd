class_name LootDrop
extends Node
## Scatters gold coins on the water (or on land) when its owner is destroyed. Give it to anything worth
## plundering; the owner calls drop().

## The coin to scatter.
@export var coin_scene: PackedScene
## How much gold there is in total, shared out over the coins.
@export_range(0, 10000, 1) var gold: int = 10
## How many coins it comes in.
@export_range(1, 50, 1) var coin_count: int = 5
## The coins land between these two distances from the wreck.
@export_range(0.0, 500.0, 1.0, "suffix:px") var min_scatter: float = 45.0
@export_range(0.0, 500.0, 1.0, "suffix:px") var max_scatter: float = 110.0

## Whether the coins land on an island instead of on the water.
@export var is_on_land: bool = false

## Where the coins are added. The owner hands this over.
var pickup_parent: Node


## Scatters the coins around a spot in the world.
func drop(at: Vector2) -> void:
	# Ships sink in the middle of a physics step (a cannonball hit them), and new physics
	# objects like coins can't be added there. Deferring waits for the end of the frame.
	_scatter.call_deferred(at, at)


## Throws the coins from one spot to land around another, e.g. from a chest on the beach to a
## ship.
func throw(from: Vector2, around: Vector2) -> void:
	_scatter.call_deferred(from, around)


# A spot on the water (or on land) about this way from `at`. If it isn't, any other way will do.
func _find_landing(at: Vector2, angle: float) -> Vector2:
	const MAX_TRIES: int = 12
	const CLEARANCE: float = 20.0  # keeps the whole coin off the beach
	for i: int in MAX_TRIES:
		var landing: Vector2 = at + Vector2.from_angle(angle + randf_range(-0.4, 0.4)) * randf_range(min_scatter, max_scatter)
		if is_on_land and OpenWater.is_land_at(pickup_parent, landing):
			return landing
		if not is_on_land and OpenWater.is_at(pickup_parent, landing, CLEARANCE):
			return landing
		angle = randf() * TAU
	return at  # a ship floats there or somebody stands there, so it will do


func _scatter(from: Vector2, around: Vector2) -> void:
	if coin_scene == null or not is_instance_valid(pickup_parent):
		push_warning("LootDrop: needs a coin_scene and a pickup_parent to drop gold.")
		return
	if not pickup_parent.is_inside_tree():
		return  # the scene is being left in this very frame: no sea to drop gold in
	var coins: int = mini(coin_count, gold)  # every coin is worth at least 1
	var gold_left: int = gold
	var first_angle: float = randf() * TAU
	for i: int in coins:
		# An equal share of what is left, rounded up: 10 gold in 4 coins is 3, 3, 2, 2.
		var amount: int = ceili(float(gold_left) / float(coins - i))
		gold_left -= amount
		var landing: Vector2 = _find_landing(around, first_angle + TAU * i / coins)
		var coin: GoldCoin = coin_scene.instantiate() as GoldCoin
		coin.toss(from, landing, amount)
		pickup_parent.add_child(coin)
		coin.global_position = from
		coin.reset_physics_interpolation()
