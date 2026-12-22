class_name SeagullFlock
extends Node2D
## Sends seagulls to help the crab navy, and calls them off again. The gulls are its children, and it
## comes after the ships in the main scene, so they fly over everything.
##
## The gulls take turns: while one attacks, the others circle and wait. Two marks at once would leave no
## way out.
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
## How far from the target they appear: out of sight.
@export_range(0.0, 5000.0, 10.0, "suffix:px") var arrive_distance: float = 950.0

## They keep this far apart, or two of them would look like one.
@export_range(0.0, 1000.0, 10.0, "suffix:px") var elbow_room: float = 160.0

@export_group("Waves")
## The first wave that brings a seagull.
@export_range(1, 100, 1) var first_wave: int = 3
## After this many waves, one more comes along.
@export_range(1, 100, 1) var waves_per_gull: int = 2
## There are never more than this.
@export_range(0, 20, 1) var max_gulls: int = 3

@export_group("Taking turns")
## The pause between the end of one attack and the start of the next.
@export_range(0.0, 60.0, 0.1, "suffix:s") var attack_gap: float = 1.5

var _next_attack_in: float = 0.0


# Keeps the gulls apart, and sends in the one that has waited longest once the last attack is over.
func _physics_process(delta: float) -> void:
	_next_attack_in -= delta
	var next: Seagull = null
	var gulls: Array[Seagull] = get_gulls()
	for gull: Seagull in gulls:
		gull.push = _find_push(gull, gulls)
		if gull.is_attacking():
			_next_attack_in = attack_gap
		elif gull.can_attack() and (next == null or gull.get_waiting_time() > next.get_waiting_time()):
			next = gull
	if next != null and _next_attack_in <= 0.0:
		next.attack()


## How many gulls come with a wave.
func get_gull_count(wave: int) -> int:
	if wave < first_wave:
		return 0
	@warning_ignore("integer_division")  # rounding down is what we want: one more every few waves
	return mini(1 + (wave - first_wave) / waves_per_gull, max_gulls)


## Every gull that is around, also one that is just leaving.
func get_gulls() -> Array[Seagull]:
	var gulls: Array[Seagull] = []
	for child: Node in get_children():
		var gull: Seagull = child as Seagull
		if gull != null and not gull.is_queued_for_deletion():
			gulls.append(gull)
	return gulls


## Sends this many gulls, each from another side. They all circle the same way, or they would keep meeting.
func send(count: int) -> void:
	var first_angle: float = randf() * TAU
	var circle_side: float = 1.0 if randf() < 0.5 else -1.0
	for i: int in count:
		var from_target: Vector2 = Vector2.from_angle(first_angle + TAU * i / count)
		var gull: Seagull = gull_scene.instantiate() as Seagull
		gull.target = target
		gull.circle_side = circle_side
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
	for gull: Seagull in get_gulls():
		gull.leave()


# Away from every gull that is too close, and harder the closer it is.
func _find_push(gull: Seagull, gulls: Array[Seagull]) -> Vector2:
	var push: Vector2 = Vector2.ZERO
	for other: Seagull in gulls:
		var distance: float = gull.position.distance_to(other.position)
		if other != gull and distance < elbow_room:
			push += other.position.direction_to(gull.position) * (1.0 - distance / elbow_room)
	return push
