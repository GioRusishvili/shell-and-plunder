class_name HitFlash
extends Node
## Makes a node's drawing flash a color for a moment, e.g. white when it is hit.
##
## Point `target` at the entity's Visuals node. HitFlash gives it a shader material
## of its own, so every entity flashes on its own. Child nodes of the target only
## flash if they have "Use Parent Material" turned on.

const FLASH_SHADER: Shader = preload("res://scripts/components/hit_flash.gdshader")

## The node that flashes. Pick the entity's Visuals node in the Inspector.
@export var target: CanvasItem
@export var flash_color: Color = Color.WHITE
## How long a flash takes to fade out.
@export_range(0.01, 2.0, 0.01, "suffix:s") var duration: float = 0.2
## How far toward flash_color the drawing goes at the start of a flash (1 = completely).
@export_range(0.0, 1.0, 0.05) var strength: float = 0.85

var _material: ShaderMaterial
var _time_left: float = 0.0


func _ready() -> void:
	if target == null:
		push_warning("HitFlash: no target node was picked in the Inspector.")
		return
	# A new material per entity: if they shared one, one hit would flash them all.
	_material = ShaderMaterial.new()
	_material.shader = FLASH_SHADER
	_material.set_shader_parameter(&"flash_color", flash_color)
	target.material = _material


## Starts a flash (or restarts it, if one is still fading).
func flash() -> void:
	_time_left = duration


func _process(delta: float) -> void:
	if _material == null or _time_left <= 0.0:
		return
	_time_left = maxf(_time_left - delta, 0.0)
	_material.set_shader_parameter(&"flash_amount", strength * _time_left / duration)
