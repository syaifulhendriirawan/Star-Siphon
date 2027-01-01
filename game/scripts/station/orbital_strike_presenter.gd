class_name OrbitalStrikePresenter
extends Node
## Drives the 4-Beat Orbital Strike sequence on the Station Hub without
## blocking loads, without audio bus filter effects, and with single-owner
## real-time Engine.time_scale hitstop management.

enum Beat {
	IDLE,
	WARP_SNAP_BACK,
	VACUUM_SILENCE,
	ORBITAL_STRIKE,
	SETTLE,
}

signal beat_changed(beat: Beat)
signal vacuum_silence_changed(active: bool)
signal impact_applied(target_restoration: float, target_depletion: float)
signal strike_finished()

const BEAT_WARP_DURATION: float = 0.60
const BEAT_VACUUM_DURATION: float = 0.40
const BEAT_STRIKE_DURATION: float = 1.40
const BEAT_SETTLE_DURATION: float = 0.60
const BEAT_SETTLE_EERIE_DURATION: float = 2.0
const EERIE_PULLBACK_SCALE: float = 0.88
const TURBO_TIME_SCALE: float = 0.35

const HITSTOP_DURATION_NORMAL: float = 0.06
const HITSTOP_DURATION_TURBO: float = 0.025
const HITSTOP_SLOW_SCALE: float = 0.05
const FLASH_DURATION_SEC: float = 0.034
const FLASH_PEAK_OVERLAY_ALPHA: float = 0.55
const REDUCED_FLASH_MULT: float = 0.20
const SHAKE_POS_AMPLITUDE: float = 14.0
const SHAKE_ROT_AMPLITUDE: float = 0.025
const VACUUM_DUCK_GAIN: float = 0.08
const MAX_STEP_DELTA: float = 0.05

@export var planet_spin_speed: float = 0.14
@export var nebula_drift_speed: float = 0.18

var _world_pivot: Control = null
var _impact_flash: ColorRect = null
var _beam_visual: Control = null
var _charge_particles: CPUParticles2D = null
var _planet_material: ShaderMaterial = null
var _nebula_material: ShaderMaterial = null

var _beat: Beat = Beat.IDLE
var _beat_elapsed: float = 0.0
var _turbo_active: bool = false
var _eerie_contrast_active: bool = false
var _paused: bool = false
var _auto_step_enabled: bool = true

var _from_restoration: float = 0.0
var _from_depletion: float = 0.0
var _target_restoration: float = 0.0
var _target_depletion: float = 0.0
var _current_restoration: float = 0.0
var _current_depletion: float = 0.0
var _impact_committed: bool = false

var _vacuum_active: bool = false
var _audio_duck_gain: float = 1.0
var _flash_remaining: float = 0.0
var _trauma: float = 0.0
var _shake_time: float = 0.0
var _spin_phase: float = 0.0
var _drift_phase: float = 0.0
var _strike_wave_progress: float = 0.0
var _strike_flash_uniform: float = 0.0
var _crystal_forest_active: float = 0.0
var _ion_aurora_active: float = 0.0
var _shake_scale: float = 1.0
var _reduced_flash: bool = false

var _last_tick_usec: int = 0
var _hitstop_until_usec: int = 0
var _hitstop_previous_scale: float = 1.0
var _uniforms_synced_in_enter: bool = false


func _ready() -> void:
	_last_tick_usec = Time.get_ticks_usec()


func _process(_delta: float) -> void:
	var now_usec: int = Time.get_ticks_usec()
	var raw_dt: float = maxf(0.0, float(now_usec - _last_tick_usec) / 1_000_000.0)
	_last_tick_usec = now_usec

	if _hitstop_until_usec > 0:
		if now_usec >= _hitstop_until_usec:
			_restore_hitstop()
		# Freeze ambient, beat clock, and impact flash through the entire hitstop frame.
		return

	if _paused:
		return

	var clamped_dt: float = minf(raw_dt, MAX_STEP_DELTA)
	_advance_ambient(clamped_dt)
	if _auto_step_enabled and _beat != Beat.IDLE:
		step_sequence(clamped_dt)


func _exit_tree() -> void:
	_restore_hitstop()
	_set_vacuum_silence(false)
	_reset_visuals()


func setup(
	world_pivot: Control,
	impact_flash: ColorRect,
	beam_visual: Control,
	charge_particles: CPUParticles2D,
	planet_material: ShaderMaterial,
	nebula_material: ShaderMaterial
) -> void:
	_world_pivot = world_pivot
	if _world_pivot != null:
		_world_pivot.pivot_offset_ratio = Vector2(0.5, 0.5)
	_impact_flash = impact_flash
	_beam_visual = beam_visual
	_charge_particles = charge_particles
	_planet_material = planet_material
	_nebula_material = nebula_material
	_reset_visuals()
	_apply_shader_uniforms()


func set_active(active: bool) -> void:
	set_process(active)
	if active:
		_last_tick_usec = Time.get_ticks_usec()


func set_auto_step_enabled(enabled: bool) -> void:
	_auto_step_enabled = enabled


func set_progress_visuals(restoration: float, depletion: float) -> void:
	_current_restoration = clampf(restoration, 0.0, 1.0)
	_current_depletion = clampf(depletion, 0.0, 1.0)
	_apply_shader_uniforms()


func set_biome_visuals(crystal_forest: float, ion_aurora: float) -> void:
	_crystal_forest_active = clampf(crystal_forest, 0.0, 1.0)
	_ion_aurora_active = clampf(ion_aurora, 0.0, 1.0)
	_apply_shader_uniforms()


func set_shake_scale(scale_value: float) -> void:
	_shake_scale = clampf(scale_value, 0.0, 1.0)
	if _shake_scale <= 0.0 and _world_pivot != null:
		_world_pivot.position = Vector2.ZERO
		_world_pivot.rotation = 0.0


func get_shake_scale() -> float:
	return _shake_scale


func set_reduced_flash(enabled: bool) -> void:
	_reduced_flash = enabled
	if _flash_remaining > 0.0:
		var flash_ratio: float = clampf(_flash_remaining / FLASH_DURATION_SEC, 0.0, 1.0)
		var flash_mult: float = REDUCED_FLASH_MULT if _reduced_flash else 1.0
		_strike_flash_uniform = flash_ratio * flash_mult
		if _impact_flash != null:
			_impact_flash.modulate.a = flash_ratio * FLASH_PEAK_OVERLAY_ALPHA * flash_mult
		_apply_shader_uniforms()


func is_reduced_flash() -> bool:
	return _reduced_flash


func get_total_duration(turbo: bool, eerie_contrast: bool = false) -> float:
	return (
		get_beat_duration(Beat.WARP_SNAP_BACK, turbo)
		+ get_beat_duration(Beat.VACUUM_SILENCE, turbo)
		+ get_beat_duration(Beat.ORBITAL_STRIKE, turbo)
		+ get_beat_duration(Beat.SETTLE, turbo, eerie_contrast)
	)


func get_beat_duration(beat: Beat, turbo: bool, eerie_contrast: bool = false) -> float:
	var scale: float = TURBO_TIME_SCALE if turbo else 1.0
	match beat:
		Beat.WARP_SNAP_BACK:
			return BEAT_WARP_DURATION * scale
		Beat.VACUUM_SILENCE:
			return BEAT_VACUUM_DURATION * scale
		Beat.ORBITAL_STRIKE:
			return BEAT_STRIKE_DURATION * scale
		Beat.SETTLE:
			var base_dur: float = BEAT_SETTLE_EERIE_DURATION if eerie_contrast else BEAT_SETTLE_DURATION
			return base_dur * scale
		_:
			return 0.0


func start_strike(
	from_restoration: float,
	from_depletion: float,
	target_restoration: float,
	target_depletion: float,
	turbo: bool,
	eerie_contrast: bool = false
) -> bool:
	if _beat != Beat.IDLE:
		return false
	_turbo_active = turbo
	_eerie_contrast_active = eerie_contrast
	_from_restoration = clampf(from_restoration, 0.0, 1.0)
	_from_depletion = clampf(from_depletion, 0.0, 1.0)
	_target_restoration = clampf(target_restoration, 0.0, 1.0)
	_target_depletion = clampf(target_depletion, 0.0, 1.0)
	_current_restoration = _from_restoration
	_current_depletion = _from_depletion
	_impact_committed = false
	_strike_wave_progress = 0.0
	_strike_flash_uniform = 0.0
	_flash_remaining = 0.0
	_trauma = 0.0
	_last_tick_usec = Time.get_ticks_usec()
	_enter_beat(Beat.WARP_SNAP_BACK)
	return true


func step_sequence(dt: float) -> void:
	if _paused or _beat == Beat.IDLE or dt < 0.0:
		return
	if _hitstop_until_usec > 0:
		if Time.get_ticks_usec() >= _hitstop_until_usec:
			_restore_hitstop()
		else:
			return

	_uniforms_synced_in_enter = false
	_beat_elapsed += dt
	_update_flash_and_shake(dt)

	while _beat != Beat.IDLE:
		var dur: float = get_beat_duration(_beat, _turbo_active, _eerie_contrast_active)
		if dur <= 0.0 or _beat_elapsed < dur:
			break
		_beat_elapsed -= dur
		_advance_to_next_beat()
		if _hitstop_until_usec > 0:
			# Freeze immediately on Beat 3 impact entry so leftover dt does not skip the freeze.
			_beat_elapsed = 0.0
			break

	_update_beat_visuals()
	if not _uniforms_synced_in_enter:
		_apply_shader_uniforms()
	_uniforms_synced_in_enter = false


func cancel_strike() -> void:
	_restore_hitstop()
	_set_vacuum_silence(false)
	_beat = Beat.IDLE
	_beat_elapsed = 0.0
	_eerie_contrast_active = false
	_impact_committed = false
	_reset_visuals()
	_apply_shader_uniforms()


func set_paused(paused: bool) -> void:
	if _paused == paused:
		return
	_paused = paused
	if _paused:
		_restore_hitstop()
		if _vacuum_active:
			_set_vacuum_silence(false)
		if _charge_particles != null:
			_charge_particles.emitting = false
	else:
		_last_tick_usec = Time.get_ticks_usec()
		if _beat == Beat.VACUUM_SILENCE:
			_set_vacuum_silence(true)
			if _charge_particles != null:
				_charge_particles.emitting = true


func trigger_hitstop(duration: float, slow_scale: float = HITSTOP_SLOW_SCALE) -> void:
	if _paused or duration <= 0.0 or not is_inside_tree():
		return
	if _hitstop_until_usec == 0:
		_hitstop_previous_scale = Engine.time_scale
	var deadline: int = Time.get_ticks_usec() + ceili(duration * 1_000_000.0)
	_hitstop_until_usec = maxi(_hitstop_until_usec, deadline)
	Engine.time_scale = minf(Engine.time_scale, maxf(slow_scale, 0.0))


func is_hitstop_active() -> bool:
	return _hitstop_until_usec > 0


func is_striking() -> bool:
	return _beat != Beat.IDLE


func is_eerie_contrast_active() -> bool:
	return _eerie_contrast_active


func get_current_beat() -> Beat:
	return _beat


func get_beat_elapsed() -> float:
	return _beat_elapsed


func get_audio_duck_gain() -> float:
	return _audio_duck_gain


func is_vacuum_silence_active() -> bool:
	return _vacuum_active


func _enter_beat(next_beat: Beat, sync_visuals: bool = true) -> void:
	_beat = next_beat
	_beat_elapsed = 0.0

	match next_beat:
		Beat.WARP_SNAP_BACK:
			_set_vacuum_silence(false)
			if _charge_particles != null:
				_charge_particles.emitting = false
			if _beam_visual != null:
				_beam_visual.visible = false
		Beat.VACUUM_SILENCE:
			_set_vacuum_silence(true)
			if _charge_particles != null:
				_charge_particles.restart()
				_charge_particles.emitting = true
			if _beam_visual != null:
				_beam_visual.visible = false
		Beat.ORBITAL_STRIKE:
			_set_vacuum_silence(false)
			if _charge_particles != null:
				_charge_particles.emitting = false
			if _beam_visual != null:
				_beam_visual.visible = true
				_beam_visual.modulate.a = 1.0
			_flash_remaining = FLASH_DURATION_SEC
			var flash_mult: float = REDUCED_FLASH_MULT if _reduced_flash else 1.0
			_strike_flash_uniform = flash_mult
			if _impact_flash != null:
				_impact_flash.modulate.a = FLASH_PEAK_OVERLAY_ALPHA * flash_mult
			_trauma = 0.85
			trigger_hitstop(HITSTOP_DURATION_TURBO if _turbo_active else HITSTOP_DURATION_NORMAL)
			if not _impact_committed:
				_impact_committed = true
				_current_restoration = _target_restoration
				_current_depletion = _target_depletion
				_apply_shader_uniforms()
				_uniforms_synced_in_enter = true
				impact_applied.emit(_target_restoration, _target_depletion)
		Beat.SETTLE:
			_flash_remaining = 0.0
			_strike_flash_uniform = 0.0
			if _impact_flash != null:
				_impact_flash.modulate.a = 0.0
			if _charge_particles != null:
				_charge_particles.emitting = false
		Beat.IDLE:
			_eerie_contrast_active = false
			_set_vacuum_silence(false)
			_reset_visuals()
			_apply_shader_uniforms()
			_uniforms_synced_in_enter = true

	beat_changed.emit(_beat)
	if sync_visuals:
		_update_beat_visuals()


func _advance_to_next_beat() -> void:
	match _beat:
		Beat.WARP_SNAP_BACK:
			_enter_beat(Beat.VACUUM_SILENCE, false)
		Beat.VACUUM_SILENCE:
			_enter_beat(Beat.ORBITAL_STRIKE, false)
		Beat.ORBITAL_STRIKE:
			_enter_beat(Beat.SETTLE, false)
		Beat.SETTLE:
			_enter_beat(Beat.IDLE, false)
			strike_finished.emit()
		_:
			pass


func _advance_ambient(dt: float) -> void:
	_spin_phase = fposmod(_spin_phase + planet_spin_speed * dt, TAU)
	_drift_phase = fposmod(_drift_phase + nebula_drift_speed * dt, TAU)
	if _beat == Beat.IDLE:
		_apply_shader_uniforms()


func _update_flash_and_shake(dt: float) -> void:
	if _flash_remaining > 0.0:
		_flash_remaining = maxf(0.0, _flash_remaining - dt)
		var flash_ratio: float = _flash_remaining / FLASH_DURATION_SEC
		var flash_mult: float = REDUCED_FLASH_MULT if _reduced_flash else 1.0
		_strike_flash_uniform = flash_ratio * flash_mult
		if _impact_flash != null:
			_impact_flash.modulate.a = flash_ratio * FLASH_PEAK_OVERLAY_ALPHA * flash_mult
	elif _impact_flash != null and _impact_flash.modulate.a != 0.0:
		_impact_flash.modulate.a = 0.0
		_strike_flash_uniform = 0.0

	if _trauma > 0.0:
		_trauma = maxf(0.0, _trauma - dt * 1.45)
		_shake_time += dt * 34.0


func _apply_camera_shake() -> void:
	if _shake_scale <= 0.0:
		_world_pivot.position = Vector2.ZERO
		_world_pivot.rotation = 0.0
		return
	var shake: float = _trauma * _trauma * _shake_scale
	_world_pivot.position = Vector2(sin(_shake_time * 1.7), sin(_shake_time * 2.3)) * (SHAKE_POS_AMPLITUDE * shake)
	_world_pivot.rotation = SHAKE_ROT_AMPLITUDE * shake * sin(_shake_time * 1.1)


func _update_beat_visuals() -> void:
	if _world_pivot == null:
		return

	match _beat:
		Beat.WARP_SNAP_BACK:
			var dur: float = maxf(0.001, get_beat_duration(Beat.WARP_SNAP_BACK, _turbo_active))
			var t: float = clampf(_beat_elapsed / dur, 0.0, 1.0)
			var ease_t: float = 1.0 - pow(1.0 - t, 3.0)
			var s: float = lerpf(1.18, 1.0, ease_t)
			_world_pivot.scale = Vector2(s, s)
			_world_pivot.position = Vector2.ZERO
			_world_pivot.rotation = 0.0
		Beat.VACUUM_SILENCE:
			var dur: float = maxf(0.001, get_beat_duration(Beat.VACUUM_SILENCE, _turbo_active))
			var t: float = clampf(_beat_elapsed / dur, 0.0, 1.0)
			var s: float = lerpf(1.0, 1.03, t)
			_world_pivot.scale = Vector2(s, s)
			_world_pivot.position = Vector2.ZERO
			_world_pivot.rotation = 0.0
		Beat.ORBITAL_STRIKE:
			var dur: float = maxf(0.001, get_beat_duration(Beat.ORBITAL_STRIKE, _turbo_active))
			var t: float = clampf(_beat_elapsed / dur, 0.0, 1.0)
			_strike_wave_progress = lerpf(0.0, 1.25, t)
			_apply_camera_shake()
			var s: float = lerpf(1.04, 1.0, t)
			_world_pivot.scale = Vector2(s, s)
			if _beam_visual != null:
				_beam_visual.visible = true
				_beam_visual.modulate.a = clampf(1.0 - maxf(0.0, t - 0.65) / 0.35, 0.0, 1.0)
		Beat.SETTLE:
			var dur: float = maxf(0.001, get_beat_duration(Beat.SETTLE, _turbo_active, _eerie_contrast_active))
			var t: float = clampf(_beat_elapsed / dur, 0.0, 1.0)
			var ease_t: float = 1.0 - pow(1.0 - t, 2.0)
			_apply_camera_shake()
			if _eerie_contrast_active:
				var pullback: float = lerpf(1.0, EERIE_PULLBACK_SCALE, ease_t)
				_world_pivot.scale = Vector2(pullback, pullback)
			else:
				_world_pivot.scale = Vector2.ONE
			if _beam_visual != null:
				_beam_visual.visible = t < 0.45
				_beam_visual.modulate.a = maxf(0.0, 1.0 - ease_t * 2.2)
			_strike_wave_progress = lerpf(1.25, 1.48, ease_t)
		Beat.IDLE:
			_world_pivot.scale = Vector2.ONE
			_world_pivot.position = Vector2.ZERO
			_world_pivot.rotation = 0.0


func _apply_shader_uniforms() -> void:
	if _planet_material != null:
		_planet_material.set_shader_parameter("spin_phase", _spin_phase)
		_planet_material.set_shader_parameter("restoration", _current_restoration)
		_planet_material.set_shader_parameter("strike_wave_progress", _strike_wave_progress)
		_planet_material.set_shader_parameter("strike_flash", _strike_flash_uniform)
		_planet_material.set_shader_parameter("crystal_forest_active", _crystal_forest_active)
		_planet_material.set_shader_parameter("ion_aurora_active", _ion_aurora_active)
	if _nebula_material != null:
		_nebula_material.set_shader_parameter("depletion", _current_depletion)
		_nebula_material.set_shader_parameter("drift_phase", _drift_phase)


func _set_vacuum_silence(active: bool) -> void:
	if _vacuum_active == active:
		return
	_vacuum_active = active
	_audio_duck_gain = VACUUM_DUCK_GAIN if active else 1.0
	vacuum_silence_changed.emit(active)


func _restore_hitstop() -> void:
	if _hitstop_until_usec > 0:
		Engine.time_scale = _hitstop_previous_scale
		_hitstop_until_usec = 0


func _reset_visuals() -> void:
	_strike_wave_progress = 0.0
	_strike_flash_uniform = 0.0
	_flash_remaining = 0.0
	_trauma = 0.0
	_shake_time = 0.0
	if _world_pivot != null:
		_world_pivot.scale = Vector2.ONE
		_world_pivot.position = Vector2.ZERO
		_world_pivot.rotation = 0.0
	if _impact_flash != null:
		_impact_flash.modulate.a = 0.0
	if _beam_visual != null:
		_beam_visual.visible = false
		_beam_visual.modulate.a = 0.0
	if _charge_particles != null:
		_charge_particles.emitting = false
