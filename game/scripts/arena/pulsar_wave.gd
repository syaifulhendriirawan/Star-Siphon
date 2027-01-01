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
	else:
		_sync_collision_enabled()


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

	var horiz: bool = _is_horizontal()
	_lane_half_width = horizontal_lane_half_width if horiz else vertical_lane_half_width
	var cross_min: float = (_arena_bounds.position.y if horiz else _arena_bounds.position.x) + _lane_half_width
	var cross_max: float = (_arena_bounds.end.y if horiz else _arena_bounds.end.x) - _lane_half_width
	_lane_center = clampf(desired_lane_center, cross_min, maxf(cross_min, cross_max))

	var half_thick: float = wave_thickness * 0.5
	var along_start: float = _arena_bounds.position.x if horiz else _arena_bounds.position.y
	var along_end: float = _arena_bounds.end.x if horiz else _arena_bounds.end.y
	var is_forward: bool = _direction == Direction.LEFT_TO_RIGHT or _direction == Direction.TOP_TO_BOTTOM
	if is_forward:
		_front_pos = along_start - half_thick
		_end_pos = along_end + half_thick
	else:
		_front_pos = along_end + half_thick
		_end_pos = along_start - half_thick
	_prev_front_pos = _front_pos

	_phase = Phase.TELEGRAPH
	_telegraph_remaining = telegraph_duration
	_pulse_time = 0.0
	_has_hit_rig = false
	_configured = true

	if is_node_ready():
		_apply_lane_visuals()
		_update_phase_visuals()


func step_wave(delta: float) -> bool:
	if _paused or _phase == Phase.FINISHED:
		return false

	_pulse_time += delta
	if _phase == Phase.TELEGRAPH:
		_telegraph_remaining = maxf(0.0, _telegraph_remaining - delta)
		_update_telegraph_pulse()
		if _telegraph_remaining <= 0.0:
			_phase = Phase.SWEEPING
			_prev_front_pos = _front_pos
			_update_phase_visuals()
		return false

	if _phase == Phase.SWEEPING:
		_prev_front_pos = _front_pos
		var step_dist: float = sweep_speed * delta
		var reached_end: bool = false
		if _direction == Direction.LEFT_TO_RIGHT or _direction == Direction.TOP_TO_BOTTOM:
			_front_pos += step_dist
			if _front_pos >= _end_pos:
				_front_pos = _end_pos
				reached_end = true
		else:
			_front_pos -= step_dist
			if _front_pos <= _end_pos:
				_front_pos = _end_pos
				reached_end = true
		_update_wave_front_visuals()
		return reached_end

	return false


func finalize_wave() -> void:
	if _phase == Phase.FINISHED:
		return
	_phase = Phase.FINISHED
	_update_phase_visuals()
	queue_free()


func set_paused(paused: bool) -> void:
	_paused = paused


func is_paused() -> bool:
	return _paused


func get_phase() -> Phase:
	return _phase


func is_telegraphing() -> bool:
	return _phase == Phase.TELEGRAPH


func is_sweeping() -> bool:
	return _phase == Phase.SWEEPING


func get_telegraph_remaining() -> float:
	return _telegraph_remaining


func is_telegraph_visual_visible() -> bool:
	return _telegraph_band != null and _telegraph_band.visible


func is_sweep_visual_visible() -> bool:
	return _wave_glow != null and _wave_glow.visible


func is_hitbox_active() -> bool:
	return _collision_shape != null and not _collision_shape.disabled


func get_hitbox_size() -> Vector2:
	if _collision_shape == null:
		return Vector2.ZERO
	var rect_shape := _collision_shape.shape as RectangleShape2D
	return rect_shape.size if rect_shape != null else Vector2.ZERO


func mark_rig_hit() -> void:
	_has_hit_rig = true
	_sync_collision_enabled()


func is_hitting_point(world_pos: Vector2, hit_radius: float) -> bool:
	if _phase != Phase.SWEEPING or _has_hit_rig or is_queued_for_deletion():
		return false
	var local_pos: Vector2 = to_local(world_pos)
	var swept_rect: Rect2 = _get_swept_front_rect().grow(maxf(0.0, hit_radius))
	return swept_rect.has_point(local_pos)


func _is_horizontal() -> bool:
	return _direction == Direction.LEFT_TO_RIGHT or _direction == Direction.RIGHT_TO_LEFT


func _lane_point(along: float, cross: float) -> Vector2:
	return Vector2(along, cross) if _is_horizontal() else Vector2(cross, along)


func _lane_rect(along_min: float, along_max: float, half_width: float) -> Rect2:
	var origin: Vector2 = _lane_point(along_min, _lane_center - half_width)
	var extent: Vector2 = _lane_point(along_max - along_min, half_width * 2.0)
	return Rect2(origin, extent)


func _get_swept_front_rect() -> Rect2:
	var half_thick: float = wave_thickness * 0.5
	return _lane_rect(
		minf(_prev_front_pos, _front_pos) - half_thick,
		maxf(_prev_front_pos, _front_pos) + half_thick,
		_lane_half_width
	)


func _get_current_front_rect() -> Rect2:
	var half_thick: float = wave_thickness * 0.5
	return _lane_rect(_front_pos - half_thick, _front_pos + half_thick, _lane_half_width)


func _apply_lane_visuals() -> void:
	var horiz: bool = _is_horizontal()
	var along_start: float = _arena_bounds.position.x if horiz else _arena_bounds.position.y
	var along_end: float = _arena_bounds.end.x if horiz else _arena_bounds.end.y
	var lane_rect: Rect2 = _lane_rect(along_start, along_end, _lane_half_width)

	if _telegraph_band != null:
		_telegraph_band.polygon = _rect_to_polygon(lane_rect)
	if _telegraph_border_a != null and _telegraph_border_b != null:
		_telegraph_border_a.points = PackedVector2Array([
			_lane_point(along_start, _lane_center - _lane_half_width),
			_lane_point(along_end, _lane_center - _lane_half_width),
		])
		_telegraph_border_b.points = PackedVector2Array([
			_lane_point(along_start, _lane_center + _lane_half_width),
			_lane_point(along_end, _lane_center + _lane_half_width),
		])
	_rebuild_chevrons(along_start, along_end)
	_update_wave_front_visuals()


func _rebuild_chevrons(along_start: float, along_end: float) -> void:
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
	var chevron_tex: AtlasTexture = AssetAtlas.get_world_region("pulsar_chevron_tile")
	for frac: float in fractions:
		if chevron_tex != null:
			var sprite := Sprite2D.new()
			sprite.texture = chevron_tex
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sprite.modulate = Color(1.0, 0.85, 0.72, 0.78)
			sprite.rotation = dir_angle + PI
			sprite.scale = Vector2(0.85, 0.85)
			sprite.position = _lane_point(lerpf(along_start, along_end, frac), _lane_center)
			_chevron_container.add_child(sprite)
		else:
			var chevron := Polygon2D.new()
			chevron.color = Color(1.0, 0.52, 0.24, 0.72)
			chevron.polygon = PackedVector2Array([
				Vector2(-12.0, -16.0),
				Vector2(14.0, 0.0),
				Vector2(-12.0, 16.0),
				Vector2(-4.0, 0.0),
			])
			chevron.rotation = dir_angle
			chevron.position = _lane_point(lerpf(along_start, along_end, frac), _lane_center)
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
	_sync_collision_enabled()


func _sync_collision_enabled() -> void:
	if _collision_shape != null:
		_collision_shape.disabled = _phase != Phase.SWEEPING or _has_hit_rig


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
		var core_half: float = wave_thickness * 0.17
		var core_rect: Rect2 = _lane_rect(_front_pos - core_half, _front_pos + core_half, _lane_half_width)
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
