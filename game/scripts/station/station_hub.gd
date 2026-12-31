class_name StationHub
extends CanvasLayer
## Orbital station hub (Layer 5) shown between Siphon Runs.
## Owns the Aether Energy readout, last-run receipt badge, Layered 2.5D
## station backdrop placeholder, and action bar (Fire Beam / Launch Siphon Run).

signal launch_run_requested()
signal strike_fire_requested()
signal turbo_toggled(enabled: bool)
signal strike_impact_applied(target_restoration: float, target_depletion: float)
signal strike_sequence_finished()
signal vacuum_silence_changed(active: bool)

const HOLD_CHARGE_NORMAL_SEC: float = 0.45
const HOLD_CHARGE_TURBO_SEC: float = 0.20

@onready var _presenter: OrbitalStrikePresenter = $OrbitalStrikePresenter
@onready var _backdrop_base: ColorRect = $BackdropBase
@onready var _nebula_rect: ColorRect = %NebulaDepletionRect
@onready var _world_pivot: Control = %WorldPivot
@onready var _planet_rect: ColorRect = %PlanetRect
@onready var _beam_visual: Control = %BeamVisual
@onready var _charge_particles: CPUParticles2D = %ChargeParticles
@onready var _impact_flash: ColorRect = %ImpactFlash
@onready var _station_root: Control = $StationRoot
@onready var _aether_label: Label = %AetherLabel
@onready var _receipt_label: Label = %ReceiptLabel
@onready var _progress_label: Label = %ProgressLabel
@onready var _strikes_label: Label = %StrikesLabel
@onready var _turbo_toggle_button: Button = %TurboToggleButton
@onready var _fire_beam_button: Button = %FireBeamButton
@onready var _charge_progress_bar: ProgressBar = %ChargeProgressBar
@onready var _launch_run_button: Button = %LaunchRunButton

var _is_paused: bool = false
var _is_visible_state: bool = false
var _strike_affordable: bool = false
var _is_striking: bool = false
var _strike_cost: int = 15
var _strikes_fired: int = 0
var _turbo_unlocked: bool = false
var _turbo_enabled: bool = false
var _fire_button_down: bool = false
var _fire_touch_indices: Dictionary[int, bool] = {}
var _charge_progress: float = 0.0
var _fired_this_hold: bool = false


func _ready() -> void:
	var built: Dictionary = ScifiTheme.build_hud_theme()
	_station_root.theme = built["theme"] as Theme
	_launch_run_button.pressed.connect(_on_launch_run_pressed)
	_turbo_toggle_button.toggled.connect(_on_turbo_toggled)
	_fire_beam_button.button_down.connect(_on_fire_button_down)
	_fire_beam_button.button_up.connect(_on_fire_button_up)
	_fire_beam_button.mouse_exited.connect(_on_fire_button_mouse_exited)
	var planet_mat: ShaderMaterial = _planet_rect.material as ShaderMaterial if _planet_rect != null else null
	var nebula_mat: ShaderMaterial = _nebula_rect.material as ShaderMaterial if _nebula_rect != null else null
	if _presenter != null:
		_presenter.setup(_world_pivot, _impact_flash, _beam_visual, _charge_particles, planet_mat, nebula_mat)
		_presenter.impact_applied.connect(_on_presenter_impact_applied)
		_presenter.strike_finished.connect(_on_presenter_strike_finished)
		_presenter.vacuum_silence_changed.connect(_on_presenter_vacuum_silence_changed)
	_update_charge_ui()
	_update_strikes_ui()
	hide_station()


func _process(delta: float) -> void:
	if _is_holding_fire() and _can_charge_fire():
		step_charge(delta)


func _input(event: InputEvent) -> void:
	if not _is_visible_state:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if _can_charge_fire() and _fire_beam_button != null and _fire_beam_button.get_global_rect().has_point(touch.position):
				_fire_touch_indices[touch.index] = true
				_fired_this_hold = false
				var vp: Viewport = get_viewport()
				if vp != null:
					vp.set_input_as_handled()
		elif _fire_touch_indices.has(touch.index):
			_fire_touch_indices.erase(touch.index)
			if touch.index == 0:
				_fire_button_down = false
			if not _is_holding_fire():
				_reset_charge()
			var vp: Viewport = get_viewport()
			if vp != null:
				vp.set_input_as_handled()


func show_station(aether_energy: int, result: SiphonRunResult, aether_gained: int) -> void:
	_is_visible_state = true
	visible = true
	set_aether_energy(aether_energy)
	set_last_run_receipt(result, aether_gained)
	_sync_controls()


func hide_station() -> void:
	_is_visible_state = false
	_is_striking = false
	visible = false
	_reset_charge()
	if _presenter != null:
		_presenter.cancel_strike()
	_release_station_focus()
	_sync_controls()


func set_paused(paused: bool) -> void:
	_is_paused = paused
	if _presenter != null:
		_presenter.set_paused(paused)
	if paused:
		_reset_charge()
		_release_station_focus()
	_sync_controls()


func set_fire_button_held(held: bool) -> void:
	if held and _can_charge_fire():
		_fire_button_down = true
		_fired_this_hold = false
	else:
		_fire_button_down = false
		_reset_charge()


func step_charge(dt: float) -> void:
	if dt <= 0.0 or not _is_holding_fire() or not _can_charge_fire() or _fired_this_hold:
		return
	var duration: float = HOLD_CHARGE_TURBO_SEC if (_turbo_unlocked and _turbo_enabled) else HOLD_CHARGE_NORMAL_SEC
	_charge_progress = clampf(_charge_progress + dt / duration, 0.0, 1.0)
	_update_charge_ui()
	if _charge_progress >= 1.0:
		_fired_this_hold = true
		_reset_charge()
		strike_fire_requested.emit()


func get_charge_progress() -> float:
	return _charge_progress


func set_strike_cost(cost: int) -> void:
	_strike_cost = maxi(1, cost)
	_update_charge_ui()


func set_strikes_state(strikes_fired: int, turbo_unlocked: bool, turbo_enabled: bool) -> void:
	_strikes_fired = maxi(0, strikes_fired)
	_turbo_unlocked = turbo_unlocked
	_turbo_enabled = turbo_unlocked and turbo_enabled
	_update_strikes_ui()
	_sync_controls()


func play_orbital_strike(
	from_restoration: float,
	from_depletion: float,
	target_restoration: float,
	target_depletion: float,
	turbo: bool
) -> bool:
	if _presenter == null:
		return false
	_is_striking = true
	_sync_controls()
	var started: bool = _presenter.start_strike(
		from_restoration,
		from_depletion,
		target_restoration,
		target_depletion,
		turbo
	)
	if not started:
		_is_striking = false
		_sync_controls()
	return started


func get_presenter() -> OrbitalStrikePresenter:
	return _presenter


func set_aether_energy(total: int) -> void:
	if _aether_label != null:
		_aether_label.text = "AETHER: %d" % maxi(0, total)


func set_last_run_receipt(result: SiphonRunResult, aether_gained: int) -> void:
	if _receipt_label == null:
		return
	if result == null:
		_receipt_label.text = "READY | +0 Aether"
		return
	var reason_short: String = _format_end_reason_short(result.end_reason)
	_receipt_label.text = "%s | +%d -> +%d AE" % [
		reason_short,
		maxi(0, result.star_shards_collected),
		maxi(0, aether_gained),
	]


func set_progress_readout(restoration: float, depletion: float) -> void:
	if _progress_label != null:
		_progress_label.text = "EARTH %.1f%% | NEB %.1f%%" % [
			clampf(restoration, 0.0, 1.0) * 100.0,
			clampf(depletion, 0.0, 1.0) * 100.0,
		]
	if _presenter != null and not _presenter.is_striking():
		_presenter.set_progress_visuals(restoration, depletion)


func set_strike_affordable(affordable: bool) -> void:
	_strike_affordable = affordable
	if not affordable:
		_reset_charge()
	_sync_controls()


func get_station_root() -> Control:
	return _station_root


func get_aether_label() -> Label:
	return _aether_label


func get_aether_text() -> String:
	return _aether_label.text if _aether_label != null else ""


func get_receipt_label() -> Label:
	return _receipt_label


func get_receipt_text() -> String:
	return _receipt_label.text if _receipt_label != null else ""


func get_progress_label() -> Label:
	return _progress_label


func get_progress_text() -> String:
	return _progress_label.text if _progress_label != null else ""


func get_fire_beam_button() -> Button:
	return _fire_beam_button


func get_turbo_toggle_button() -> Button:
	return _turbo_toggle_button


func get_strikes_label() -> Label:
	return _strikes_label


func get_launch_run_button() -> Button:
	return _launch_run_button


func get_backdrop_base() -> ColorRect:
	return _backdrop_base


func _sync_controls() -> void:
	var active: bool = _is_visible_state and not _is_paused and not _is_striking
	var fire_enabled: bool = active and _strike_affordable
	var turbo_active: bool = active and _turbo_unlocked
	if _turbo_toggle_button != null:
		_turbo_toggle_button.disabled = not turbo_active
		if _turbo_toggle_button.button_pressed != _turbo_enabled:
			_turbo_toggle_button.set_pressed_no_signal(_turbo_enabled)
		if not turbo_active:
			_turbo_toggle_button.release_focus()
	if _fire_beam_button != null:
		_fire_beam_button.disabled = not fire_enabled
		if not fire_enabled:
			_fire_beam_button.release_focus()
	if _launch_run_button != null:
		_launch_run_button.disabled = not active
		if not active:
			_launch_run_button.release_focus()
	if active:
		var target_btn: Button = _fire_beam_button if fire_enabled else _launch_run_button
		if target_btn != null and is_inside_tree():
			target_btn.grab_focus()
	else:
		_release_station_focus()


func _can_charge_fire() -> bool:
	return _is_visible_state and not _is_paused and not _is_striking and _strike_affordable


func _is_holding_fire() -> bool:
	return _fire_button_down or not _fire_touch_indices.is_empty()


func _reset_charge() -> void:
	_fire_button_down = false
	_fire_touch_indices.clear()
	_charge_progress = 0.0
	_update_charge_ui()


func _update_charge_ui() -> void:
	if _charge_progress_bar != null:
		_charge_progress_bar.value = _charge_progress
	if _fire_beam_button != null:
		if _charge_progress > 0.0:
			_fire_beam_button.text = "CHARGING %d%%" % roundi(_charge_progress * 100.0)
		else:
			_fire_beam_button.text = "HOLD TO FIRE (%d)" % _strike_cost


func _update_strikes_ui() -> void:
	if _strikes_label != null:
		_strikes_label.text = "STRIKES: %d" % _strikes_fired
	if _turbo_toggle_button != null:
		if not _turbo_unlocked:
			_turbo_toggle_button.text = "TURBO (%d/3)" % mini(_strikes_fired, 3)
		elif _turbo_enabled:
			_turbo_toggle_button.text = "TURBO: ON"
		else:
			_turbo_toggle_button.text = "TURBO: OFF"


func _on_fire_button_down() -> void:
	if not _can_charge_fire():
		return
	_fire_button_down = true
	_fired_this_hold = false


func _on_fire_button_up() -> void:
	_fire_button_down = false
	_fired_this_hold = false
	if _fire_touch_indices.is_empty():
		_reset_charge()


func _on_fire_button_mouse_exited() -> void:
	if _fire_button_down and _fire_touch_indices.is_empty():
		_reset_charge()


func _on_turbo_toggled(toggled_on: bool) -> void:
	if not _turbo_unlocked or _is_paused or not _is_visible_state or _is_striking:
		if _turbo_toggle_button != null:
			_turbo_toggle_button.set_pressed_no_signal(_turbo_enabled)
		return
	_turbo_enabled = toggled_on
	_update_strikes_ui()
	turbo_toggled.emit(_turbo_enabled)


func _on_presenter_impact_applied(target_restoration: float, target_depletion: float) -> void:
	strike_impact_applied.emit(target_restoration, target_depletion)


func _on_presenter_strike_finished() -> void:
	_is_striking = false
	_sync_controls()
	strike_sequence_finished.emit()


func _on_presenter_vacuum_silence_changed(active: bool) -> void:
	vacuum_silence_changed.emit(active)


func _release_station_focus() -> void:
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var owner_ctrl: Control = vp.gui_get_focus_owner()
	if owner_ctrl != null and _station_root != null and _station_root.is_ancestor_of(owner_ctrl):
		owner_ctrl.release_focus()


func _on_launch_run_pressed() -> void:
	if _is_paused or not _is_visible_state:
		return
	launch_run_requested.emit()


func _format_end_reason_short(reason: SiphonRunResult.EndReason) -> String:
	match reason:
		SiphonRunResult.EndReason.MANUAL_WARP:
			return "WARP"
		SiphonRunResult.EndReason.TIMER_EXPIRED:
			return "TIMER COMPLETE"
		SiphonRunResult.EndReason.SHIELD_DEPLETED:
			return "EMERGENCY WARP"
		_:
			return "RUN COMPLETE"
