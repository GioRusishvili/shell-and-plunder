class_name PickupMagnet
extends Area2D
## Pulls in gold coins that come within reach. Give it to a ship, with a CollisionShape2D
## child holding a CircleShape2D.
##
## It is on no layer (nothing needs to find it) and its mask is `pickup`.

## A coin has arrived.
signal gold_collected(amount: int)

## How far away coins are pulled in from.
@export_range(1.0, 2000.0, 5.0, "suffix:px") var reach: float = 170.0

@onready var _reach_shape: CollisionShape2D = $ReachShape


func _ready() -> void:
	(_reach_shape.shape as CircleShape2D).radius = reach
	area_entered.connect(_on_area_entered)


## Turns the magnet on or off, e.g. off when its ship sinks. Coins already on their way
## still arrive.
func set_active(active: bool) -> void:
	set_deferred(&"monitoring", active)


func _on_area_entered(area: Area2D) -> void:
	var coin: GoldCoin = area as GoldCoin
	if coin == null or coin.is_claimed():
		return
	coin.collected.connect(gold_collected.emit)
	coin.attract(self)
