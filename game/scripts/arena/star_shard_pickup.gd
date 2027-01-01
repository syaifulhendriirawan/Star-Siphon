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
@onready var _shard_sprite: Sprite2D = get_node_or_null("ShardVisual/ShardSprite") as Sprite2D

var _velocity: Vector2 = Vector2.ZERO
var _collected: bool = false
var _glint_frames: Array[AtlasTexture] = []
var _glint_timer: float = 0.0
var _glint_index: int = 0


func _ready() -> void:
	_glint_frames = [
		AssetAtlas.get_world_region("shard_glint_a"),
		AssetAtlas.get_world_region("shard_glint_b"),
	]
	if _shard_sprite != null and _glint_frames[0] != null:
		_shard_sprite.texture = _glint_frames[0]
		_shard_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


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
	if _shard_sprite != null and _glint_frames.size() == 2:
		_glint_timer += delta
		if _glint_timer >= 0.18:
			_glint_timer = fposmod(_glint_timer, 0.18)
			_glint_index = 1 - _glint_index
			if _glint_frames[_glint_index] != null:
				_shard_sprite.texture = _glint_frames[_glint_index]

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
