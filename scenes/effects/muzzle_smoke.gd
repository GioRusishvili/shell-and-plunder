class_name MuzzleSmoke
extends Node2D
## A cannon's bang: a quick yellow flash, then a few puffs of smoke that billow out
## along the firing direction (+X) and fade away. Plays once, then removes itself.

@export_range(0.05, 5.0, 0.05, "suffix:s") var duration: float = 0.6
## How far the smoke drifts out from the muzzle.
@export_range(0.0, 200.0, 1.0, "suffix:px") var drift_distance: float = 22.0

const FLASH_TIME: float = 0.08
const SMOKE_COLOR: Color = Color(0.93, 0.93, 0.9)

var _age: float = 0.0
var _puffs: Array[Vector3] = []  # per puff: x = direction offset, y = speed, z = size

@onready var _sound: EffectSound = $Sound


func _ready() -> void:
	_sound.play_varied()
	for i: int in 3:
		_puffs.append(Vector3(randf_range(-0.5, 0.5), randf_range(0.5, 1.0), randf_range(6.0, 10.0)))


func _process(delta: float) -> void:
	_age += delta
	if _age >= duration:
		hide()  # nothing left to see, but the sound may still be going
		if _age >= _sound.get_play_time():
			queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t: float = _age / duration
	if _age < FLASH_TIME:
		var flash: float = 1.0 - _age / FLASH_TIME
		draw_circle(Vector2(6.0, 0.0), 11.0 * flash + 4.0, Color(Palette.GOLD, flash))
		draw_circle(Vector2(4.0, 0.0), 5.0 * flash + 2.0, Color(Palette.WHITE, flash))
	var billow: float = 1.0 - pow(1.0 - t, 2.0)  # fast at first, then slowing
	for puff: Vector3 in _puffs:
		var direction: Vector2 = Vector2.from_angle(puff.x)
		var center: Vector2 = direction * drift_distance * puff.y * billow
		var radius: float = puff.z * lerpf(0.6, 1.6, billow)
		draw_circle(center, radius, Color(SMOKE_COLOR, (1.0 - t) * 0.8), true, -1.0, true)
