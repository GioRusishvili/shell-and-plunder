@tool
class_name GoldCounter
extends Control
## A gold coin with a number beside it. Call show_gold() when the amount changes; the coin
## pops when it goes up.

const COIN_RADIUS: float = 15.0
const POP_TIME: float = 0.25

var _gold: int = 0
var _pop: float = 0.0

@onready var _label: Label = $AmountLabel


## Shows an amount of gold.
func show_gold(amount: int) -> void:
	if amount > _gold:
		_pop = 1.0
	_gold = amount
	_label.text = str(amount)


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _pop <= 0.0:
		return
	_pop = maxf(_pop - delta / POP_TIME, 0.0)
	queue_redraw()


func _draw() -> void:
	var center: Vector2 = Vector2(COIN_RADIUS + 4.0, size.y * 0.5)
	GoldCoinVisuals.draw_coin(self, center, COIN_RADIUS * (1.0 + 0.35 * sin(_pop * PI)))
