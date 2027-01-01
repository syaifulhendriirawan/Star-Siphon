class_name StarCrystal
extends Area2D
## Breakable nebula crystal that shatters into collectible Star Shards
## when mined by the MiningRig auto-fire laser.

signal shattered(world_pos: Vector2, shard_count: int)

const HIT_FLASH_DURATION: float = 0.09
const LARGE_VISUAL_SCALE: float = 1.28
const LARGE_BODY_COLOR: Color = Color(0.96, 0.36, 0.72, 1.0)
const REDUCED_FLASH_LERP_CAP: float = 0.25
const REDUCED_FLASH_POP_SCALE: float = 0.04
const NORMAL_FLASH_POP_SCALE: float = 0.12

@export var max_hp: float = 42.0
@export var shard_reward: int = 3
@export var drift_spin_speed: float = 0.28
@export var is_large: bool = false

@onready var _visual: Node2D = $CrystalVisual
@onready var _outer_body: Polygon2D = $CrystalVisual/OuterBody
@onready var _hp_bar_bg: Polygon2D = $HpBarBg
@onready var _hp_bar_fill: Polygon2D = $HpBarFill

var _hp: float = 42.0
var _broken: bool = false
var _paused: bool = false
var _flash_timer: float = 0.0
var _base_body_color: Color = Color(0.95, 0.66, 0.24, 1.0)
var _base_scale: Vector2 = Vector2.ONE
var reduced_flash: bool = false


func _ready() -> void:
	_hp = max_hp
	if _outer_body != null:
		_base_body_color = LARGE_BODY_COLOR if is_large else _outer_body.color
		_outer_body.color = _base_body_color
	_base_scale = Vector2(LARGE_VISUAL_SCALE, LARGE_VISUAL_SCALE) if is_large else Vector2.ONE
	if _visual != null:
		_visual.scale = _base_scale
	if is_large:
		if _hp_bar_bg != null:
			_hp_bar_bg.position.y = -38.0
		if _hp_bar_fill != null:
			_hp_bar_fill.position.y = -38.0
	_update_hp_visual()


func _process(delta: float) -> void:
	if _broken or _paused or _visual == null:
		return
	_visual.rotation += drift_spin_speed * delta
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		var flash_ratio: float = minf(1.0, _flash_timer / HIT_FLASH_DURATION)
		var pop_scale: float = REDUCED_FLASH_POP_SCALE if reduced_flash else NORMAL_FLASH_POP_SCALE
		var color_weight: float = flash_ratio * (REDUCED_FLASH_LERP_CAP if reduced_flash else 1.0)
		var pulse: float = 1.0 + flash_ratio * pop_scale
		_visual.scale = _base_scale * pulse
		if _outer_body != null:
			_outer_body.color = _base_body_color.lerp(Color(1.0, 0.98, 0.88, 1.0), color_weight)
	else:
		_visual.scale = _base_scale
		if _outer_body != null:
			_outer_body.color = _base_body_color


func set_paused(paused: bool) -> void:
	_paused = paused


func apply_damage(amount: float) -> bool:
	if _broken or amount <= 0.0:
		return false
	_hp = maxf(0.0, _hp - amount)
	_flash_timer = HIT_FLASH_DURATION
	_update_hp_visual()
	if _hp <= 0.0:
		_broken = true
		shattered.emit(global_position, shard_reward)
		queue_free()
		return true
	return false


func is_alive() -> bool:
	return not _broken and _hp > 0.0 and not is_queued_for_deletion()


func get_hp_ratio() -> float:
	if max_hp <= 0.0:
		return 0.0
	return clampf(_hp / max_hp, 0.0, 1.0)


func _update_hp_visual() -> void:
	var ratio: float = get_hp_ratio()
	var show_bar: bool = ratio < 0.999 and ratio > 0.0
	if _hp_bar_bg != null:
		_hp_bar_bg.visible = show_bar
	if _hp_bar_fill != null:
		_hp_bar_fill.visible = show_bar
		_hp_bar_fill.scale = Vector2(maxf(0.02, ratio), 1.0)
