class_name StarShardPickup
extends Area2D
## Collectible Star Shard spawned when a StarCrystal shatters.
## Scatters briefly, then accelerates magnetically into the MiningRig.

signal collected(amount: int)

@export var shard_value: int = 1
@export var pull_acceleration: float = 1750.0
@export var max_pull_speed: float = 840.0
@export var scatter_drag: float = 4.5

@onready var _visual: Node2D = $ShardVisual

var _velocity: Vector2 = Vector2.ZERO
var _collected: bool = false


func launch(initial_velocity: Vector2) -> void:
	_velocity = initial_velocity


func step_pickup(delta: float, rig_pos: Vector2, magnet_radius: float, pickup_radius: float) -> void:
	if _collected or is_queued_for_deletion():
		return

	if _visual != null:
		_visual.rotation += 3.2 * delta

	var to_rig: Vector2 = rig_pos - global_position
	var dist: float = to_rig.length()
	if dist <= pickup_radius:
		_collect()
		return

	if dist <= magnet_radius and dist > 0.001:
		var pull_dir: Vector2 = to_rig / dist
		_velocity += pull_dir * pull_acceleration * delta
		if _velocity.length() > max_pull_speed:
			_velocity = _velocity.normalized() * max_pull_speed
	else:
		var drag_blend: float = 1.0 - exp(-scatter_drag * delta)
		_velocity = _velocity.lerp(Vector2.ZERO, drag_blend)

	global_position += _velocity * delta
	if global_position.distance_to(rig_pos) <= pickup_radius:
		_collect()


func _collect() -> void:
	if _collected:
		return
	_collected = true
	collected.emit(shard_value)
	queue_free()
