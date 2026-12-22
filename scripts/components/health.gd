class_name Health
extends Node
## Hit points for anything that can be damaged and destroyed.
##
## The owner calls take_damage() (usually when its Hurtbox is hit) and listens to the
## signals: `damaged` for hit feedback, `health_changed` for health bars, and `died`,
## which is emitted once when health reaches zero.

## Emitted whenever the health value changes.
signal health_changed(current: int, maximum: int)
## Emitted when damage is taken, before `died` if the damage was fatal.
signal damaged(amount: int)
## Emitted once when health reaches zero.
signal died

@export_range(1, 10000, 1) var max_health: int = 100

var current_health: int = 0


func _ready() -> void:
	# Filled in here, not in the `var` line above: when that line runs, the max_health
	# set in the Inspector hasn't been applied yet, so it would still be the default 100.
	current_health = max_health


## Takes `amount` health away. Does nothing once dead.
func take_damage(amount: int) -> void:
	if amount <= 0 or is_dead():
		return
	current_health = maxi(current_health - amount, 0)
	damaged.emit(amount)
	health_changed.emit(current_health, max_health)
	if current_health == 0:
		died.emit()


## Gives `amount` health back, up to the maximum. Does nothing once dead.
func heal(amount: int) -> void:
	if amount <= 0 or is_dead():
		return
	current_health = mini(current_health + amount, max_health)
	health_changed.emit(current_health, max_health)


## Back to full health, also after dying (e.g. when something respawns).
func restore() -> void:
	current_health = max_health
	health_changed.emit(current_health, max_health)


func is_dead() -> bool:
	return current_health <= 0


## Health left as a share of the maximum: 1 = full, 0 = dead.
func get_ratio() -> float:
	return float(current_health) / float(max_health)
