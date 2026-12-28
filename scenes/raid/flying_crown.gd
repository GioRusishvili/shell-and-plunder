class_name FlyingCrown
extends Node2D
## The Crab Admiral's crown. When the admiral falls, it flies through the air in a high arc and lands on the head of
## whoever has won.

## The crown has landed.
signal caught

@export_range(0.1, 5.0, 0.1, "suffix:s") var fly_time: float = 1.1
## How high it flies.
@export_range(0.0, 500.0, 5.0, "suffix:px") var height: float = 95.0

var _catcher: Node2D
var _from: Vector2 = Vector2.ZERO
var _age: float = 0.0


func _ready() -> void:
	hide()
	set_physics_process(false)


## Flies from a spot in the world to `catcher`, wherever they run in the meantime.
func fly(from: Vector2, catcher: Node2D) -> void:
	_from = from
	_catcher = catcher
	_age = 0.0
	global_position = from
	reset_physics_interpolation()
	show()
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= fly_time or not is_instance_valid(_catcher):
		set_physics_process(false)
		hide()
		caught.emit()
		return
	global_position = _from.lerp(_catcher.global_position, _age / fly_time)
	queue_redraw()


# The node moves along the ground, and the crown is drawn above it. The shadow shows where the ground is.
func _draw() -> void:
	var share: float = clampf(_age / fly_time, 0.0, 1.0)
	var up: float = height * 4.0 * share * (1.0 - share)  # a parabola: 0 at both ends, `height` in the middle
	draw_circle(Vector2.ZERO, 9.0, Palette.SHADOW, true, -1.0, true)
	_draw_prize(up)


# Whatever is flying, `up` pixels above the ground. Other prizes override this.
func _draw_prize(up: float) -> void:
	draw_set_transform(Vector2(0.0, -up), 0.5 * sin(_age * 9.0), Vector2.ONE * (1.0 + up / height))
	CrownArt.draw_crown(self, Vector2.ZERO, 9.0)
	draw_set_transform(Vector2.ZERO)
