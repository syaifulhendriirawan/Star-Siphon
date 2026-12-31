class_name MiningRig
extends Node2D
## Player-controlled mining rig for Siphon Runs.
## Steers with smooth frame-rate-independent inertia toward mouse or single-finger
## touch input, banks visually without tilting collision nodes, and exposes stat
## multipliers ready for Siphon Heat, upgrades, and Mutation Perks.

@export var follow_gain: float = 8.0
@export var max_speed: float = 760.0
@export var inertia_damping: float = 11.0
@export var base_laser_range: float = 210.0
@export var base_laser_dps: float = 70.0
@export var base_magnet_radius: float = 150.0
@export var pickup_radius: float = 28.0

var damage_multiplier: float = 1.0
var range_multiplier: float = 1.0
var magnet_multiplier: float = 1.0
var laser_width_multiplier: float = 1.0

@onready var _rig_visual: Node2D = $RigVisual
@onready var _thruster_glow: Polygon2D = $RigVisual/ThrusterGlow
@onready var _laser_glow: Line2D = $LaserGlow
@onready var _laser_core: Line2D = $LaserCore
@onready var _laser_impact: Polygon2D = $LaserImpact

var _arena_bounds: Rect2 = Rect2(-460.0, -210.0, 920.0, 470.0)
var _pointer_target: Vector2 = Vector2.ZERO
var _velocity: Vector2 = Vector2.ZERO
var _active: bool = false
var _paused: bool = false
var _active_touch_index: int = -1


func _ready() -> void:
	_clear_laser_visuals()


func _unhandled_input(event: InputEvent) -> void:
	if not _active or _paused:
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if _active_touch_index == -1:
				_active_touch_index = touch.index
			if touch.index == _active_touch_index:
				set_pointer_target(_screen_to_world(touch.position))
		elif touch.index == _active_touch_index:
			_active_touch_index = -1
		return

	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if _active_touch_index == -1 or drag.index == _active_touch_index:
			_active_touch_index = drag.index
			set_pointer_target(_screen_to_world(drag.position))
		return

	if event is InputEventMouseMotion and _active_touch_index == -1:
		var motion := event as InputEventMouseMotion
		set_pointer_target(_screen_to_world(motion.position))


func _physics_process(delta: float) -> void:
	if not _active or _paused:
		return

	var clamped_target: Vector2 = _clamp_to_bounds(_pointer_target)
	var offset: Vector2 = clamped_target - global_position
	var desired_velocity: Vector2 = offset * follow_gain
	if desired_velocity.length() > max_speed:
		desired_velocity = desired_velocity.normalized() * max_speed

	var blend: float = 1.0 - exp(-inertia_damping * delta)
	_velocity = _velocity.lerp(desired_velocity, blend)
	var next_pos: Vector2 = _clamp_to_bounds(global_position + _velocity * delta)
	global_position = next_pos

	_update_visual_banking(delta)


func configure_bounds(bounds: Rect2) -> void:
	_arena_bounds = bounds
	global_position = _clamp_to_bounds(global_position)
	_pointer_target = _clamp_to_bounds(_pointer_target)


func reset_for_run(start_world_pos: Vector2) -> void:
	_active_touch_index = -1
	_velocity = Vector2.ZERO
	global_position = _clamp_to_bounds(start_world_pos)
	_pointer_target = global_position
	_rig_visual.rotation = 0.0
	_rig_visual.scale = Vector2.ONE
	_clear_laser_visuals()
	reset_physics_interpolation()


func set_active(active: bool) -> void:
	_active = active
	if not _active:
		_active_touch_index = -1
		_velocity = Vector2.ZERO
		_clear_laser_visuals()


func set_paused(paused: bool) -> void:
	_paused = paused


func set_pointer_target(world_pos: Vector2) -> void:
	_pointer_target = _clamp_to_bounds(world_pos)


func get_pointer_target() -> Vector2:
	return _pointer_target


func get_velocity() -> Vector2:
	return _velocity


func get_effective_laser_range() -> float:
	return base_laser_range * range_multiplier


func get_effective_laser_dps() -> float:
	return base_laser_dps * damage_multiplier


func get_effective_magnet_radius() -> float:
	return base_magnet_radius * magnet_multiplier


func update_laser_beam(has_target: bool, target_world_pos: Vector2 = Vector2.ZERO) -> void:
	if not has_target:
		_clear_laser_visuals()
		return
	var local_end: Vector2 = to_local(target_world_pos)
	var muzzle := Vector2(0.0, -14.0)
	var pts := PackedVector2Array([muzzle, local_end])
	_laser_glow.width = 10.0 * laser_width_multiplier
	_laser_core.width = 3.5 * laser_width_multiplier
	_laser_glow.points = pts
	_laser_core.points = pts
	_laser_glow.visible = true
	_laser_core.visible = true
	_laser_impact.position = local_end
	_laser_impact.visible = true


func _clear_laser_visuals() -> void:
	if _laser_glow != null:
		_laser_glow.visible = false
	if _laser_core != null:
		_laser_core.visible = false
	if _laser_impact != null:
		_laser_impact.visible = false


func _update_visual_banking(delta: float) -> void:
	if _rig_visual == null:
		return
	var speed_ratio: float = clampf(_velocity.length() / max_speed, 0.0, 1.0)
	var bank_angle: float = clampf(_velocity.x / max_speed, -1.0, 1.0) * 0.32
	var visual_blend: float = 1.0 - exp(-14.0 * delta)
	_rig_visual.rotation = lerpf(_rig_visual.rotation, bank_angle, visual_blend)
	var tilt_x: float = 1.0 - absf(_velocity.x / max_speed) * 0.12
	_rig_visual.scale = Vector2(lerpf(_rig_visual.scale.x, tilt_x, visual_blend), 1.0)
	if _thruster_glow != null:
		_thruster_glow.scale = Vector2(1.0, 0.65 + speed_ratio * 0.95)
		_thruster_glow.color = Color(0.28, 0.88, 1.0, 0.45 + speed_ratio * 0.5)


func _screen_to_world(screen_pos: Vector2) -> Vector2:
	var vp: Viewport = get_viewport()
	if vp == null:
		return screen_pos
	return vp.get_canvas_transform().affine_inverse() * screen_pos


func _clamp_to_bounds(pos: Vector2) -> Vector2:
	return Vector2(
		clampf(pos.x, _arena_bounds.position.x, _arena_bounds.end.x),
		clampf(pos.y, _arena_bounds.position.y, _arena_bounds.end.y)
	)
