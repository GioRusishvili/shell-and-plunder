class_name SeagullFlock
extends Node2D
## Sends seagulls to help the crab navy, and calls them off again. The gulls are its children, and it
## comes after the ships in the main scene, so they fly over everything.
##
## It doesn't know about waves starting or ending; the main scene tells it.

## A gull has bumped into the shell and floats on the water, dizzy.
signal gull_dazed
## A gull was shot, dropped its gold and has had enough.
signal gull_defeated

@export var gull_scene: PackedScene
## The ship the gulls are after.
@export var target: OldBarnacle
## Where their splashes and bursts go.
@export var effect_parent: Node
## Where their gold goes.
@export var pickup_parent: Node
## The first wave that brings a seagull.
@export_range(1, 100, 1) var first_wave: int = 3
## How far from the target they appear: out of sight.
@export_range(0.0, 5000.0, 10.0, "suffix:px") var arrive_distance: float = 950.0


## How many gulls come with a wave.
func get_gull_count(wave: int) -> int:
	return 1 if wave >= first_wave else 0


## Sends this many gulls, each from another side.
func send(count: int) -> void:
	var first_angle: float = randf() * TAU
	for i: int in count:
		var from_target: Vector2 = Vector2.from_angle(first_angle + TAU * i / count)
		var gull: Seagull = gull_scene.instantiate() as Seagull
		gull.target = target
		gull.effect_parent = effect_parent
		gull.pickup_parent = pickup_parent
		gull.dazed.connect(gull_dazed.emit)
		gull.defeated.connect(gull_defeated.emit)
		gull.position = target.global_position + from_target * arrive_distance
		gull.rotation = (-from_target).angle()
		add_child(gull)
		gull.reset_physics_interpolation()


## All of them fly off.
func call_off() -> void:
	for child: Node in get_children():
		var gull: Seagull = child as Seagull
		if gull != null:
			gull.leave()
