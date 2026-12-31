class_name PulsarWave
extends Area2D
## Telegraphed nebula hazard band for Cozy Tension in Siphon Run.
## Displays a pulsing directional warning lane before sweeping across the arena
## to damage the MiningRig's Shield at most once per pass.

enum Phase {
	TELEGRAPH,
	SWEEPING,
	FINISHED,
}

enum Direction {
	LEFT_TO_RIGHT,
	RIGHT_TO_LEFT,
	TOP_TO_BOTTOM,
	BOTTOM_TO_TOP,
}

signal phase_changed(new_phase: Phase)
signal finished()

@export var telegraph_duration: float = 1.35
@export var sweep_speed: float = 680.0
@export var wave_thickness: float = 56.0
@export var horizontal_lane_half_width: float = 105.0
@export var vertical_lane_half_width: float = 175.0
@export var wave_damage: float = 35.0

@onready var _telegraph_band: Polygon2D = $TelegraphBand
@onready var _telegraph_border_a: Line2D = $TelegraphBorderA
@onready var _telegraph_border_b: Line2D = $TelegraphBorderB
@onready var _chevron_container: Node2D = $ChevronContainer
@onready var _wave_glow: Polygon2D = $WaveGlow
@onready var _wave_core: Polygon2D = $WaveCore
@onready var _collision_shape: CollisionShape2D = $CollisionShape2D

var _phase: Phase = Phase.TELEGRAPH
var _direction: Direction = Direction.LEFT_TO_RIGHT
var _arena_bounds: Rect2 = Rect2(-460.0, -210.0, 920.0, 470.0)
var _lane_center: float = 0.0
var _lane_half_width: float = 105.0
var _telegraph_remaining: float = 1.35
var _pulse_time: float = 0.0
var _front_pos: float = 0.0
var _prev_front_pos: float = 0.0
var _end_pos: float = 0.0
var _paused: bool = false
var _has_hit_rig: bool = false
var _configured: bool = false


func _ready() -> void:
	collision_layer = 8
	collision_mask = 0
	monitoring = false
	if _configured:
		_apply_lane_visuals()
		_update_phase_visuals()


func configure(
	bounds: Rect2,
	direction: Direction,
	desired_lane_center: float,
	telegraph_override: float = -1.0,
	speed_override: float = -1.0,
	damage_override: float = -1.0
) -> void:
	_arena_bounds = bounds
	_direction = direction
	if telegraph_override > 0.0:
		telegraph_duration = telegraph_override
	if speed_override > 0.0:
		sweep_speed = speed_override
	if damage_override > 0.0:
		wave_damage = damage_override

	_lane_half_width = horizontal_lane_half_width if _is_horizontal() else vertical_lane_half_width
	if _is_horizontal():
		var min_y: float = _arena_bounds.position.y + _lane_half_width
		var max_y: float = _arena_bounds.end.y - _lane_half_width
		_lane_center = clampf(desired_lane_center, min_y, maxf(min_y, max_y))
	else:
		var min_x: float = _arena_bounds.position.x + _lane_half_width
		var max_x: float = _arena_bounds.end.x - _lane_half_width
		_lane_center = clampf(desired_lane_center, min_x, maxf(min_x, max_x))

	var half_thick: float = wave_thickness * 0.5
	match _direction:
		Direction.LEFT_TO_RIGHT:
			_front_pos = _arena_bounds.position.x - half_thick
			_end_pos = _arena_bounds.end.x + half_thick
		Direction.RIGHT_TO_LEFT:
			_front_pos = _arena_bounds.end.x + half_thick
			_end_pos = _arena_bounds.position.x - half_thick
		Direction.TOP_TO_BOTTOM:
			_front_pos = _arena_bounds.position.y - half_thick
			_end_pos = _arena_bounds.end.y + half_thick
		Direction.BOTTOM_TO_TOP:
			_front_pos = _arena_bounds.end.y + half_thick
			_end_pos = _arena_bounds.position.y - half_thick
	_prev_front_pos = _front_pos

	_phase = Phase.TELEGRAPH
	_telegraph_remaining = telegraph_duration
	_pulse_time = 0.0
	_has_hit_rig = false
	_configured = true

	if is_node_ready():
		_apply_lane_visuals()
		_update_phase_visuals()


func _physics_process(delta: float) -> void:
	if _paused or _phase == Phase.FINISHED:
		return

	_pulse_time += delta
	if _phase == Phase.TELEGRAPH:
		_telegraph_remaining = maxf(0.0, _telegraph_remaining - delta)
		_update_telegraph_pulse()
		if _telegraph_remaining <= 0.0:
			_phase = Phase.SWEEPING
			_prev_front_pos = _front_pos
			_update_phase_visuals()
			phase_changed.emit(_phase)
		return

	if _phase == Phase.SWEEPING:
		_prev_front_pos = _front_pos
		var step_dist: float = sweep_speed * delta
		match _direction:
			Direction.LEFT_TO_RIGHT, Direction.TOP_TO_BOTTOM:
				_front_pos += step_dist
				if _front_pos >= _end_pos:
					_complete_wave()
					return
			Direction.RIGHT_TO_LEFT, Direction.BOTTOM_TO_TOP:
				_front_pos -= step_dist
				if _front_pos <= _end_pos:
					_complete_wave()
					return
		_update_wave_front_visuals()


func set_paused(paused: bool) -> void:
	_paused = paused


func get_phase() -> Phase:
	return _phase


func get_direction() -> Direction:
	return _direction


func get_telegraph_remaining() -> float:
	return _telegraph_remaining


func has_hit_rig() -> bool:
	return _has_hit_rig


func mark_rig_hit() -> void:
	_has_hit_rig = true


func is_hitting_point(world_pos: Vector2, hit_radius: float) -> bool:
	if _phase != Phase.SWEEPING or _has_hit_rig or is_queued_for_deletion():
		return false
	var local_pos: Vector2 = to_local(world_pos)
	var swept_rect: Rect2 = _get_swept_front_rect().grow(maxf(0.0, hit_radius))
	return swept_rect.has_point(local_pos)


func _complete_wave() -> void:
	_phase = Phase.FINISHED
	_update_phase_visuals()
	phase_changed.emit(_phase)
	finished.emit()
	queue_free()


func _is_horizontal() -> bool:
	return _direction == Direction.LEFT_TO_RIGHT or _direction == Direction.RIGHT_TO_LEFT


func _get_swept_front_rect() -> Rect2:
	var half_thick: float = wave_thickness * 0.5
	var min_front: float = minf(_prev_front_pos, _front_pos) - half_thick
	var max_front: float = maxf(_prev_front_pos, _front_pos) + half_thick
	if _is_horizontal():
		return Rect2(
			min_front,
			_lane_center - _lane_half_width,
			max_front - min_front,
			_lane_half_width * 2.0
		)
	return Rect2(
		_lane_center - _lane_half_width,
		min_front,
		_lane_half_width * 2.0,
		max_front - min_front
	)


func _get_current_front_rect() -> Rect2:
	var half_thick: float = wave_thickness * 0.5
	if _is_horizontal():
		return Rect2(
			_front_pos - half_thick,
			_lane_center - _lane_half_width,
			wave_thickness,
			_lane_half_width * 2.0
		)
	return Rect2(
		_lane_center - _lane_half_width,
		_front_pos - half_thick,
		_lane_half_width * 2.0,
		wave_thickness
	)


func _apply_lane_visuals() -> void:
	var lane_rect: Rect2
	if _is_horizontal():
		lane_rect = Rect2(
			_arena_bounds.position.x,
			_lane_center - _lane_half_width,
			_arena_bounds.size.x,
			_lane_half_width * 2.0
		)
	else:
		lane_rect = Rect2(
			_lane_center - _lane_half_width,
			_arena_bounds.position.y,
			_lane_half_width * 2.0,
			_arena_bounds.size.y
		)

	if _telegraph_band != null:
		_telegraph_band.polygon = _rect_to_polygon(lane_rect)
	if _telegraph_border_a != null and _telegraph_border_b != null:
		if _is_horizontal():
			_telegraph_border_a.points = PackedVector2Array([
				Vector2(lane_rect.position.x, lane_rect.position.y),
				Vector2(lane_rect.end.x, lane_rect.position.y),
			])
			_telegraph_border_b.points = PackedVector2Array([
				Vector2(lane_rect.position.x, lane_rect.end.y),
				Vector2(lane_rect.end.x, lane_rect.end.y),
			])
		else:
			_telegraph_border_a.points = PackedVector2Array([
				Vector2(lane_rect.position.x, lane_rect.position.y),
				Vector2(lane_rect.position.x, lane_rect.end.y),
			])
			_telegraph_border_b.points = PackedVector2Array([
				Vector2(lane_rect.end.x, lane_rect.position.y),
				Vector2(lane_rect.end.x, lane_rect.end.y),
			])
	_rebuild_chevrons(lane_rect)
	_update_wave_front_visuals()


func _rebuild_chevrons(lane_rect: Rect2) -> void:
	if _chevron_container == null:
		return
	for child: Node in _chevron_container.get_children():
		child.queue_free()
	var dir_angle: float = 0.0
	match _direction:
		Direction.LEFT_TO_RIGHT:
			dir_angle = 0.0
		Direction.RIGHT_TO_LEFT:
			dir_angle = PI
		Direction.TOP_TO_BOTTOM:
			dir_angle = PI * 0.5
		Direction.BOTTOM_TO_TOP:
			dir_angle = -PI * 0.5
	var fractions: Array[float] = [0.22, 0.50, 0.78]
	for frac: float in fractions:
		var chevron := Polygon2D.new()
		chevron.color = Color(1.0, 0.52, 0.24, 0.72)
		chevron.polygon = PackedVector2Array([
			Vector2(-12.0, -16.0),
			Vector2(14.0, 0.0),
			Vector2(-12.0, 16.0),
			Vector2(-4.0, 0.0),
		])
		chevron.rotation = dir_angle
		if _is_horizontal():
			chevron.position = Vector2(
				lerpf(lane_rect.position.x, lane_rect.end.x, frac),
				_lane_center
			)
		else:
			chevron.position = Vector2(
				_lane_center,
				lerpf(lane_rect.position.y, lane_rect.end.y, frac)
			)
		_chevron_container.add_child(chevron)


func _update_phase_visuals() -> void:
	var in_telegraph: bool = _phase == Phase.TELEGRAPH
	var in_sweep: bool = _phase == Phase.SWEEPING
	if _telegraph_band != null:
		_telegraph_band.visible = in_telegraph or in_sweep
		if in_sweep:
			_telegraph_band.color = Color(1.0, 0.34, 0.20, 0.08)
	if _telegraph_border_a != null:
		_telegraph_border_a.visible = in_telegraph or in_sweep
	if _telegraph_border_b != null:
		_telegraph_border_b.visible = in_telegraph or in_sweep
	if _chevron_container != null:
		_chevron_container.visible = in_telegraph
	if _wave_glow != null:
		_wave_glow.visible = in_sweep
	if _wave_core != null:
		_wave_core.visible = in_sweep
	if in_telegraph:
		_update_telegraph_pulse()
	elif in_sweep:
		_update_wave_front_visuals()


func _update_telegraph_pulse() -> void:
	# Smooth visual pulse capped at ~2.5 Hz (within WCAG 2.3.1 safety).
	var pulse: float = 0.5 + 0.5 * sin(_pulse_time * TAU * 2.2)
	var urgency: float = 1.0 - clampf(_telegraph_remaining / maxf(0.01, telegraph_duration), 0.0, 1.0)
	if _telegraph_band != null:
		_telegraph_band.color = Color(1.0, 0.36, 0.18, lerpf(0.10, 0.24, pulse * 0.6 + urgency * 0.4))
	var border_color := Color(1.0, 0.54, 0.24, lerpf(0.45, 0.92, pulse))
	if _telegraph_border_a != null:
		_telegraph_border_a.default_color = border_color
	if _telegraph_border_b != null:
		_telegraph_border_b.default_color = border_color


func _update_wave_front_visuals() -> void:
	var front_rect: Rect2 = _get_current_front_rect()
	if _wave_glow != null:
		_wave_glow.polygon = _rect_to_polygon(front_rect)
	if _wave_core != null:
		var core_rect: Rect2
		if _is_horizontal():
			var core_w: float = front_rect.size.x * 0.34
			core_rect = Rect2(
				front_rect.get_center().x - core_w * 0.5,
				front_rect.position.y,
				core_w,
				front_rect.size.y
			)
		else:
			var core_h: float = front_rect.size.y * 0.34
			core_rect = Rect2(
				front_rect.position.x,
				front_rect.get_center().y - core_h * 0.5,
				front_rect.size.x,
				core_h
			)
		_wave_core.polygon = _rect_to_polygon(core_rect)
	if _collision_shape != null:
		_collision_shape.position = front_rect.get_center()
		var rect_shape := _collision_shape.shape as RectangleShape2D
		if rect_shape != null:
			rect_shape.size = front_rect.size


func _rect_to_polygon(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y),
	])
