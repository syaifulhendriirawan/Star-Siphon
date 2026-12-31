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


func step_pickup(
	delta: float,
	rig_pos: Vector2,
	magnet_radius: float,
	pickup_radius: float,
	accel_mult: float = 1.0,
	speed_mult: float = 1.0
) -> void:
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
		var eff_accel: float = pull_acceleration * maxf(1.0, accel_mult)
		var eff_max_speed: float = max_pull_speed * maxf(1.0, speed_mult)
		_velocity += pull_dir * eff_accel * delta
		if _velocity.length() > eff_max_speed:
			_velocity = _velocity.normalized() * eff_max_speed
	else:
		var drag_blend: float = 1.0 - exp(-scatter_drag * delta)
		_velocity = _velocity.lerp(Vector2.ZERO, drag_blend)

	var prev_pos: Vector2 = global_position
	global_position += _velocity * delta
	if Geometry2D.get_closest_point_to_segment(rig_pos, prev_pos, global_position).distance_to(rig_pos) <= pickup_radius:
		_collect()


func _collect() -> void:
	if _collected:
		return
	_collected = true
	collected.emit(shard_value)
	queue_free()
