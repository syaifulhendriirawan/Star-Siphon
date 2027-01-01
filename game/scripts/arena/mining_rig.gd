class_name MiningRig
extends Node2D
## Player-controlled mining rig for Siphon Runs.
## Steers with smooth frame-rate-independent inertia toward mouse or single-finger
## touch input, manages Boost/Overdrive and Siphon Heat, and banks visually
## without tilting collision nodes.

signal heat_changed(
	current: float,
	max_heat: float,
	is_overheated: bool,
	overheat_remaining: float,
	can_vent: bool
)
signal overheat_started(duration: float)
signal overheat_ended()
signal heat_vented(
	origin_world_pos: Vector2,
	vented_heat: float,
	heat_ratio: float,
	radius: float,
	damage: float
)
signal shield_changed(current: float, max_shield: float)
signal shield_damaged(amount: float, remaining: float)
signal shield_depleted()

const LASER_GLOW_COLOR_NORMAL: Color = Color(0.18, 0.82, 1.0, 0.36)
const LASER_CORE_COLOR_NORMAL: Color = Color(0.86, 0.99, 1.0, 0.98)
const LASER_IMPACT_COLOR_NORMAL: Color = Color(0.75, 0.98, 1.0, 0.95)
const LASER_GLOW_COLOR_BOOST: Color = Color(0.45, 0.95, 1.0, 0.56)
const LASER_GLOW_COLOR_HOT: Color = Color(1.0, 0.58, 0.22, 0.62)
const LASER_CORE_COLOR_BOOST: Color = Color(1.0, 0.98, 0.84, 1.0)
const LASER_IMPACT_COLOR_BOOST: Color = Color(1.0, 0.92, 0.55, 1.0)
const LASER_GLOW_COLOR_OVERHEAT: Color = Color(1.0, 0.36, 0.22, 0.30)
const LASER_CORE_COLOR_OVERHEAT: Color = Color(1.0, 0.62, 0.44, 0.78)
const LASER_IMPACT_COLOR_OVERHEAT: Color = Color(1.0, 0.50, 0.32, 0.72)
const RICOCHET_GLOW_COLOR: Color = Color(0.14, 0.98, 0.62, 0.48)
const RICOCHET_CORE_COLOR: Color = Color(0.76, 1.0, 0.92, 0.96)
const HIT_FLASH_COLOR_NORMAL: Color = Color(1.0, 0.55, 0.45, 1.0)
const HIT_FLASH_COLOR_REDUCED: Color = Color(1.0, 0.88, 0.84, 1.0)

@export var follow_gain: float = 8.0
@export var max_speed: float = 760.0
@export var inertia_damping: float = 11.0
@export var base_laser_range: float = 210.0
@export var base_laser_dps: float = 70.0
@export var bonus_laser_width: float = 0.0
@export var base_magnet_radius: float = 150.0
@export var pickup_radius: float = 28.0
@export var boost_dps_multiplier: float = 1.75
@export var boost_range_multiplier: float = 1.35
@export var boost_magnet_multiplier: float = 1.65
@export var max_siphon_heat: float = 100.0
@export var heat_rise_rate: float = 34.0
@export var heat_cool_rate: float = 24.0
@export var overheat_duration: float = 2.5
@export var overheat_dps_multiplier: float = 0.35
@export var heat_vent_min_heat: float = 25.0
@export var heat_vent_min_radius: float = 135.0
@export var heat_vent_max_radius: float = 240.0
@export var heat_vent_min_damage: float = 24.0
@export var heat_vent_max_damage: float = 90.0
@export var heat_vent_radius_multiplier: float = 1.0
@export var heat_vent_damage_multiplier: float = 1.0
@export var max_shield: float = 100.0
@export var rig_hit_radius: float = 18.0
@export var hit_invulnerability_duration: float = 0.75

@onready var _rig_visual: Node2D = $RigVisual
@onready var _thruster_glow: Polygon2D = $RigVisual/ThrusterGlow
@onready var _rig_sprite: Sprite2D = get_node_or_null("RigVisual/RigSprite") as Sprite2D
@onready var _thruster_sprite: Sprite2D = get_node_or_null("RigVisual/ThrusterSprite") as Sprite2D
@onready var _laser_glow: Line2D = $LaserGlow
@onready var _laser_core: Line2D = $LaserCore
@onready var _laser_impact: Polygon2D = $LaserImpact

var _arena_bounds: Rect2 = Rect2()
var _pointer_target: Vector2 = Vector2.ZERO
var _velocity: Vector2 = Vector2.ZERO
var _active: bool = false
var _paused: bool = false
var _active_touch_index: int = -1
var _device_type: String = "desktop"
var _desktop_boost_held: bool = false
var _mobile_boost_held: bool = false
var _siphon_heat: float = 0.0
var _is_overheated: bool = false
var _overheat_remaining: float = 0.0
var _shield: float = 100.0
var _invuln_timer: float = 0.0
var _ricochet_glow_lines: Array[Line2D] = []
var _ricochet_core_lines: Array[Line2D] = []
var _active_ricochet_count: int = 0
var magnetic_surge_active: bool = false
var reduced_flash: bool = false
var _magnet_pulse_phase: float = 0.0
var _rig_frames: Array[AtlasTexture] = []
var _thruster_normal_tex: AtlasTexture = null
var _thruster_overdrive_tex: AtlasTexture = null
var _current_bank_index: int = 2


func _ready() -> void:
	_load_sprites()
	_clear_laser_visuals()


func _load_sprites() -> void:
	_rig_frames = [
		AssetAtlas.get_world_region("rig_hard_left"),
		AssetAtlas.get_world_region("rig_tilt_left"),
		AssetAtlas.get_world_region("rig_neutral"),
		AssetAtlas.get_world_region("rig_tilt_right"),
		AssetAtlas.get_world_region("rig_hard_right"),
	]
	_thruster_normal_tex = AssetAtlas.get_world_region("thruster_normal")
	_thruster_overdrive_tex = AssetAtlas.get_world_region("thruster_overdrive")
	_current_bank_index = 2
	if _rig_sprite != null and _rig_frames[2] != null:
		_rig_sprite.texture = _rig_frames[2]
		_rig_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _thruster_sprite != null and _thruster_normal_tex != null:
		_thruster_sprite.texture = _thruster_normal_tex
		_thruster_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _input(event: InputEvent) -> void:
	if _desktop_boost_held and event.is_action_released("boost_overdrive"):
		_desktop_boost_held = false


func _unhandled_input(event: InputEvent) -> void:
	if not _active or _paused:
		return

	if _device_type != "mobile" and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.is_action_pressed("boost_overdrive"):
			_desktop_boost_held = true
			return
		if event.is_action_pressed("heat_vent") and not event.is_echo():
			try_heat_vent()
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

	if (
		event is InputEventMouseMotion
		and _active_touch_index == -1
		and event.device != InputEvent.DEVICE_ID_EMULATION
	):
		var motion := event as InputEventMouseMotion
		set_pointer_target(_screen_to_world(motion.position))


func _process(delta: float) -> void:
	if _paused or _rig_visual == null:
		return
	if _invuln_timer > 0.0:
		var freq: float = 1.0 if reduced_flash else 2.5
		var pulse: float = 0.5 + 0.5 * sin(_invuln_timer * TAU * freq)
		var hit_tint: Color = HIT_FLASH_COLOR_REDUCED if reduced_flash else HIT_FLASH_COLOR_NORMAL
		_rig_visual.modulate = hit_tint.lerp(Color.WHITE, pulse)
	elif _rig_visual.modulate != Color.WHITE:
		_rig_visual.modulate = Color.WHITE
	if magnetic_surge_active and is_boosting():
		_magnet_pulse_phase = fposmod(_magnet_pulse_phase + delta * 3.0, 1.0)
		queue_redraw()
	elif _magnet_pulse_phase > 0.0:
		_magnet_pulse_phase = 0.0
		queue_redraw()


func _draw() -> void:
	if not (magnetic_surge_active and is_boosting()):
		return
	var r: float = lerpf(82.0, 28.0, _magnet_pulse_phase)
	var a: float = (1.0 - _magnet_pulse_phase) * 0.55
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(0.32, 0.96, 1.0, a), 2.5, true)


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

	_step_thermal(delta)
	_step_invulnerability(delta)
	_update_visual_banking(delta)


func configure_bounds(bounds: Rect2) -> void:
	_arena_bounds = bounds
	global_position = _clamp_to_bounds(global_position)
	_pointer_target = _clamp_to_bounds(_pointer_target)


func reset_for_run(start_world_pos: Vector2) -> void:
	_active_touch_index = -1
	_desktop_boost_held = false
	_mobile_boost_held = false
	_siphon_heat = 0.0
	_is_overheated = false
	_overheat_remaining = 0.0
	_shield = max_shield
	_invuln_timer = 0.0
	_velocity = Vector2.ZERO
	_magnet_pulse_phase = 0.0
	queue_redraw()
	global_position = _clamp_to_bounds(start_world_pos)
	_pointer_target = global_position
	if _rig_visual != null:
		_rig_visual.rotation = 0.0
		_rig_visual.scale = Vector2.ONE
		_rig_visual.modulate = Color.WHITE
	_current_bank_index = 2
	if _rig_sprite != null and _rig_frames.size() == 5 and _rig_frames[2] != null:
		_rig_sprite.texture = _rig_frames[2]
	_clear_laser_visuals()
	reset_physics_interpolation()
	heat_changed.emit(_siphon_heat, max_siphon_heat, false, 0.0, false)
	shield_changed.emit(_shield, max_shield)


func set_active(active: bool) -> void:
	_active = active
	if not _active:
		_active_touch_index = -1
		_desktop_boost_held = false
		_mobile_boost_held = false
		_velocity = Vector2.ZERO
		_clear_laser_visuals()


func set_paused(paused: bool) -> void:
	_paused = paused
	if _paused:
		_active_touch_index = -1
		_desktop_boost_held = false
		_mobile_boost_held = false
		queue_redraw()


func set_device_type(device_type: String) -> void:
	_device_type = "mobile" if device_type == "mobile" else "desktop"
	if _device_type == "mobile":
		_desktop_boost_held = false
	else:
		_mobile_boost_held = false


func set_mobile_boost_held(held: bool) -> void:
	if not _active or _paused:
		_mobile_boost_held = false
		return
	_mobile_boost_held = held


func is_boosting() -> bool:
	return _active and not _paused and not _is_overheated and (_desktop_boost_held or _mobile_boost_held)


func is_laser_firing() -> bool:
	return _laser_glow != null and _laser_glow.visible


func get_laser_beam_width() -> float:
	return _laser_glow.width if _laser_glow != null else 0.0


func is_overheated() -> bool:
	return _is_overheated


func get_overheat_remaining() -> float:
	return _overheat_remaining


func get_siphon_heat() -> float:
	return _siphon_heat


func get_max_siphon_heat() -> float:
	return max_siphon_heat


func can_heat_vent() -> bool:
	return _active and not _paused and not _is_overheated and _siphon_heat >= heat_vent_min_heat


func try_heat_vent() -> bool:
	if not can_heat_vent():
		return false
	var vented_heat: float = _siphon_heat
	var heat_span: float = max_siphon_heat - heat_vent_min_heat
	var heat_ratio: float = (
		1.0
		if heat_span <= 0.001
		else clampf((vented_heat - heat_vent_min_heat) / heat_span, 0.0, 1.0)
	)
	var radius: float = lerpf(heat_vent_min_radius, heat_vent_max_radius, heat_ratio) * maxf(0.1, heat_vent_radius_multiplier)
	var damage: float = lerpf(heat_vent_min_damage, heat_vent_max_damage, heat_ratio) * maxf(0.1, heat_vent_damage_multiplier)
	_siphon_heat = 0.0
	heat_changed.emit(_siphon_heat, max_siphon_heat, false, 0.0, false)
	heat_vented.emit(global_position, vented_heat, heat_ratio, radius, damage)
	return true


func get_shield() -> float:
	return _shield


func take_shield_damage(amount: float) -> bool:
	if not _active or _paused or _invuln_timer > 0.0 or _shield <= 0.0 or amount <= 0.0:
		return false
	_shield = maxf(0.0, _shield - amount)
	_invuln_timer = hit_invulnerability_duration
	shield_changed.emit(_shield, max_shield)
	shield_damaged.emit(amount, _shield)
	if _shield <= 0.0:
		shield_depleted.emit()
	return true


func get_effective_laser_dps() -> float:
	if _is_overheated:
		return base_laser_dps * overheat_dps_multiplier
	if is_boosting():
		return base_laser_dps * boost_dps_multiplier
	return base_laser_dps


func get_effective_laser_range() -> float:
	if is_boosting():
		return base_laser_range * boost_range_multiplier
	return base_laser_range


func get_effective_magnet_radius() -> float:
	if is_boosting():
		return base_magnet_radius * boost_magnet_multiplier
	return base_magnet_radius


func set_pointer_target(world_pos: Vector2) -> void:
	_pointer_target = _clamp_to_bounds(world_pos)


func update_laser_beam(has_target: bool, target_world_pos: Vector2 = Vector2.ZERO) -> void:
	if not has_target:
		_clear_laser_visuals()
		return
	var local_end: Vector2 = to_local(target_world_pos)
	var muzzle := Vector2(0.0, -14.0)
	var pts := PackedVector2Array([muzzle, local_end])
	var boosting: bool = is_boosting()
	var heat_ratio: float = clampf(_siphon_heat / maxf(1.0, max_siphon_heat), 0.0, 1.0)
	var glow_width: float = 10.0
	var core_width: float = 3.5
	var impact_scale: float = 1.0
	var glow_color: Color = LASER_GLOW_COLOR_NORMAL
	var core_color: Color = LASER_CORE_COLOR_NORMAL
	var impact_color: Color = LASER_IMPACT_COLOR_NORMAL
	if _is_overheated:
		glow_width = 5.5
		core_width = 1.8
		impact_scale = 0.65
		glow_color = LASER_GLOW_COLOR_OVERHEAT
		core_color = LASER_CORE_COLOR_OVERHEAT
		impact_color = LASER_IMPACT_COLOR_OVERHEAT
	elif boosting:
		glow_width = 18.0
		core_width = 6.5
		impact_scale = 1.45
		var hot_blend: float = clampf((heat_ratio - 0.7) / 0.3, 0.0, 1.0)
		glow_color = LASER_GLOW_COLOR_BOOST.lerp(LASER_GLOW_COLOR_HOT, hot_blend)
		core_color = LASER_CORE_COLOR_BOOST
		impact_color = LASER_IMPACT_COLOR_BOOST
	if _laser_glow != null:
		_laser_glow.width = glow_width + bonus_laser_width
		_laser_glow.default_color = glow_color
		_laser_glow.points = pts
		_laser_glow.visible = true
	if _laser_core != null:
		_laser_core.width = core_width + bonus_laser_width * 0.45
		_laser_core.default_color = core_color
		_laser_core.points = pts
		_laser_core.visible = true
	if _laser_impact != null:
		_laser_impact.position = local_end
		_laser_impact.scale = Vector2(impact_scale, impact_scale)
		_laser_impact.color = impact_color
		_laser_impact.visible = true


func _step_thermal(delta: float) -> void:
	var prev_heat: float = _siphon_heat
	var prev_overheated: bool = _is_overheated
	var prev_remaining: float = _overheat_remaining
	var prev_can_vent: bool = can_heat_vent()

	if _is_overheated:
		_overheat_remaining = maxf(0.0, _overheat_remaining - delta)
		var duration: float = maxf(0.01, overheat_duration)
		_siphon_heat = max_siphon_heat * (_overheat_remaining / duration)
		if _overheat_remaining <= 0.0:
			_is_overheated = false
			_overheat_remaining = 0.0
			_siphon_heat = 0.0
			overheat_ended.emit()
	elif is_boosting():
		_siphon_heat = minf(max_siphon_heat, _siphon_heat + heat_rise_rate * delta)
		if _siphon_heat >= max_siphon_heat:
			_is_overheated = true
			_overheat_remaining = overheat_duration
			overheat_started.emit(overheat_duration)
	else:
		_siphon_heat = maxf(0.0, _siphon_heat - heat_cool_rate * delta)

	var current_can_vent: bool = can_heat_vent()
	var changed: bool = (
		not is_equal_approx(_siphon_heat, prev_heat)
		or _is_overheated != prev_overheated
		or not is_equal_approx(_overheat_remaining, prev_remaining)
		or current_can_vent != prev_can_vent
	)
	if changed:
		heat_changed.emit(
			_siphon_heat,
			max_siphon_heat,
			_is_overheated,
			_overheat_remaining,
			current_can_vent
		)


func _step_invulnerability(delta: float) -> void:
	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)


func update_ricochet_beams(segments: Array[PackedVector2Array]) -> void:
	_active_ricochet_count = segments.size()
	while _ricochet_glow_lines.size() < _active_ricochet_count:
		var glow := Line2D.new()
		glow.z_index = -1
		glow.begin_cap_mode = Line2D.LINE_CAP_ROUND
		glow.end_cap_mode = Line2D.LINE_CAP_ROUND
		glow.default_color = RICOCHET_GLOW_COLOR
		glow.width = 7.0
		glow.visible = false
		add_child(glow)
		_ricochet_glow_lines.append(glow)

		var core := Line2D.new()
		core.z_index = 1
		core.begin_cap_mode = Line2D.LINE_CAP_ROUND
		core.end_cap_mode = Line2D.LINE_CAP_ROUND
		core.default_color = RICOCHET_CORE_COLOR
		core.width = 2.6
		core.visible = false
		add_child(core)
		_ricochet_core_lines.append(core)

	for i: int in range(_ricochet_glow_lines.size()):
		if i < _active_ricochet_count and segments[i].size() >= 2:
			var local_pts := PackedVector2Array([
				to_local(segments[i][0]),
				to_local(segments[i][1]),
			])
			_ricochet_glow_lines[i].points = local_pts
			_ricochet_glow_lines[i].visible = true
			_ricochet_core_lines[i].points = local_pts
			_ricochet_core_lines[i].visible = true
		else:
			_ricochet_glow_lines[i].visible = false
			_ricochet_core_lines[i].visible = false


func get_active_ricochet_beam_count() -> int:
	return _active_ricochet_count


func _clear_laser_visuals() -> void:
	if _laser_glow != null:
		_laser_glow.visible = false
	if _laser_core != null:
		_laser_core.visible = false
	if _laser_impact != null:
		_laser_impact.visible = false
	_active_ricochet_count = 0
	for glow: Line2D in _ricochet_glow_lines:
		glow.visible = false
	for core: Line2D in _ricochet_core_lines:
		core.visible = false


func _update_visual_banking(delta: float) -> void:
	if _rig_visual == null:
		return
	var norm_vx: float = clampf(_velocity.x / max_speed, -1.0, 1.0)
	var speed_ratio: float = clampf(_velocity.length() / max_speed, 0.0, 1.0)
	var visual_blend: float = 1.0 - exp(-14.0 * delta)
	var has_sprite_bank: bool = _rig_sprite != null and _rig_frames.size() == 5 and _rig_frames[2] != null
	if has_sprite_bank:
		var next_bank: int = 2
		if norm_vx <= -0.58:
			next_bank = 0
		elif norm_vx <= -0.18:
			next_bank = 1
		elif norm_vx >= 0.58:
			next_bank = 4
		elif norm_vx >= 0.18:
			next_bank = 3
		if next_bank != _current_bank_index and _rig_frames[next_bank] != null:
			_current_bank_index = next_bank
			_rig_sprite.texture = _rig_frames[next_bank]
		var subtle_angle: float = norm_vx * 0.09
		_rig_visual.rotation = lerpf(_rig_visual.rotation, subtle_angle, visual_blend)
		_rig_visual.scale = Vector2.ONE
	else:
		var bank_angle: float = norm_vx * 0.32
		_rig_visual.rotation = lerpf(_rig_visual.rotation, bank_angle, visual_blend)
		var tilt_x: float = 1.0 - absf(norm_vx) * 0.12
		_rig_visual.scale = Vector2(lerpf(_rig_visual.scale.x, tilt_x, visual_blend), 1.0)
	if _thruster_sprite != null:
		var hot_or_boost: bool = is_boosting() or _siphon_heat >= max_siphon_heat * 0.65
		var target_tex: AtlasTexture = _thruster_overdrive_tex if (hot_or_boost and _thruster_overdrive_tex != null) else _thruster_normal_tex
		if target_tex != null and _thruster_sprite.texture != target_tex:
			_thruster_sprite.texture = target_tex
		var flame_scale_y: float = 0.65 + speed_ratio * 0.72 + (0.32 if is_boosting() else 0.0)
		var flame_scale_x: float = 0.85 + (0.20 if is_boosting() else 0.0)
		_thruster_sprite.scale = Vector2(flame_scale_x, flame_scale_y)
		_thruster_sprite.modulate.a = 0.62 + speed_ratio * 0.38
	elif _thruster_glow != null:
		_thruster_glow.scale = Vector2(1.0, 0.65 + speed_ratio * 0.95)
		_thruster_glow.color = Color(0.28, 0.88, 1.0, 0.45 + speed_ratio * 0.5)


func _screen_to_world(screen_pos: Vector2) -> Vector2:
	var vp: Viewport = get_viewport()
	if vp == null:
		return screen_pos
	return vp.get_canvas_transform().affine_inverse() * screen_pos


func _clamp_to_bounds(pos: Vector2) -> Vector2:
	if _arena_bounds.size == Vector2.ZERO:
		return pos
	return Vector2(
		clampf(pos.x, _arena_bounds.position.x, _arena_bounds.end.x),
		clampf(pos.y, _arena_bounds.position.y, _arena_bounds.end.y)
	)
