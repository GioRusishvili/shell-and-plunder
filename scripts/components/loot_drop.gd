class_name LootDrop
extends Node
## Scatters gold coins on the water when its owner is destroyed. Give it to anything worth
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

## Where the coins are added. The owner hands this over.
var pickup_parent: Node


## Scatters the coins around a spot in the world.
func drop(at: Vector2) -> void:
	# Ships sink in the middle of a physics step (a cannonball hit them), and new physics
	# objects like coins can't be added there. Deferring waits for the end of the frame.
	_scatter.call_deferred(at)


func _scatter(at: Vector2) -> void:
	if coin_scene == null or not is_instance_valid(pickup_parent):
		push_warning("LootDrop: needs a coin_scene and a pickup_parent to drop gold.")
		return
	var coins: int = mini(coin_count, gold)  # every coin is worth at least 1
	var gold_left: int = gold
	var first_angle: float = randf() * TAU
	for i: int in coins:
		# An equal share of what is left, rounded up: 10 gold in 4 coins is 3, 3, 2, 2.
		var amount: int = ceili(float(gold_left) / float(coins - i))
		gold_left -= amount
		var angle: float = first_angle + TAU * i / coins + randf_range(-0.4, 0.4)
		var landing: Vector2 = at + Vector2.from_angle(angle) * randf_range(min_scatter, max_scatter)
		var coin: GoldCoin = coin_scene.instantiate() as GoldCoin
		coin.toss(at, landing, amount)
		pickup_parent.add_child(coin)
		coin.global_position = at
		coin.reset_physics_interpolation()
