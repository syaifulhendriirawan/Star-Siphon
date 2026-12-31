class_name SiphonRunHud
extends CanvasLayer
## Responsive HUD for Siphon Run (16:9 and 1:1 friendly, adaptive desktop vs
## mobile touch controls, zero Esc dependency, zero emoji icons, and
## MOUSE_FILTER_IGNORE on non-interactive root containers).

enum HeatVisualState {
	IDLE,
	VENT_READY,
	OVERHEAT,
}

signal warp_requested()
signal restart_requested()
signal boost_held_changed(held: bool)
signal heat_vent_requested()

const TIMER_WARNING_THRESHOLD: float = 8.0
const SHIELD_WARNING_RATIO: float = 0.35

const TIMER_WARNING_COLOR: Color = Color(1.0, 0.68, 0.34, 1.0)
const SHIELD_WARNING_COLOR: Color = Color(1.0, 0.44, 0.34, 1.0)
const HEAT_READY_COLOR: Color = Color(1.0, 0.78, 0.32, 1.0)
const HEAT_OVERHEAT_COLOR: Color = Color(1.0, 0.40, 0.28, 1.0)
const VENT_BUTTON_IDLE_MODULATE: Color = Color(0.72, 0.78, 0.86, 0.80)

@onready var _hud_root: Control = $HudRoot
@onready var _shards_label: Label = %ShardsLabel
@onready var _timer_label: Label = %TimerLabel
@onready var _warp_button: Button = %WarpButton
@onready var _status_panel: Control = %StatusPanel
@onready var _shield_label: Label = %ShieldLabel
@onready var _shield_bar: ProgressBar = %ShieldBar
@onready var _heat_label: Label = %HeatLabel
@onready var _heat_bar: ProgressBar = %HeatBar
@onready var _desktop_hint_panel: Control = %DesktopHintPanel
@onready var _desktop_hint_label: Label = %DesktopHintLabel
@onready var _mobile_controls_box: Control = %MobileControlsBox
@onready var _vent_button: Button = %VentButton
@onready var _boost_button: Button = %BoostButton
@onready var _summary_overlay: Control = %SummaryOverlay
@onready var _summary_reason_label: Label = %SummaryReasonLabel
@onready var _summary_shards_label: Label = %SummaryShardsLabel
@onready var _restart_button: Button = %RestartButton
@onready var _pause_overlay: Control = %PauseOverlay

var _is_paused: bool = false
var _in_summary: bool = false
var _device_type: String = "desktop"
var _last_shards_displayed: int = -1
var _last_timer_text: String = ""
var _timer_warning_active: bool = false
var _shield_warning_active: bool = false
var _heat_visual_state: HeatVisualState = HeatVisualState.IDLE
var _consumed_touch_indices: Dictionary[int, bool] = {}
var _boost_touch_indices: Dictionary[int, bool] = {}
var _vent_touch_indices: Dictionary[int, bool] = {}
var _boost_button_down: bool = false
var _mobile_boost_emitted: bool = false
var _last_vent_emit_frame: int = -1

var _shield_warning_fill: StyleBoxFlat = null
var _heat_ready_fill: StyleBoxFlat = null
var _heat_overheat_fill: StyleBoxFlat = null


func _ready() -> void:
	_apply_scifi_theme()
	_warp_button.pressed.connect(_on_warp_pressed)
	_restart_button.pressed.connect(_on_restart_pressed)
	_boost_button.button_down.connect(_on_boost_button_down)
	_boost_button.button_up.connect(_on_boost_button_up)
	_vent_button.pressed.connect(_on_vent_button_pressed)
	_connect_pointer_blocking(_warp_button)
	_connect_pointer_blocking(_boost_button)
	_connect_pointer_blocking(_vent_button)
	_connect_pointer_blocking(_restart_button)
	_connect_pointer_blocking(_summary_overlay)
	_connect_pointer_blocking(_pause_overlay)
	if _vent_button != null:
		_vent_button.modulate = VENT_BUTTON_IDLE_MODULATE
	set_device_type(_device_type)
	set_shield(100.0, 100.0)
	set_siphon_heat(0.0, 100.0, false, 0.0, false)
	show_active_run()
	set_paused_visible(false)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_handle_mobile_button_touch_down(touch)
		else:
			_handle_mobile_button_touch_up(touch)
		return

	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if _boost_touch_indices.has(drag.index) or _vent_touch_indices.has(drag.index):
			_mark_input_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if _is_point_on_blocking_hud(touch.position):
				_consumed_touch_indices[touch.index] = true
				_mark_input_handled()
		elif _consumed_touch_indices.has(touch.index):
			_consumed_touch_indices.erase(touch.index)
			_mark_input_handled()
		return

	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if _consumed_touch_indices.has(drag.index) or _is_point_on_blocking_hud(drag.position):
			_mark_input_handled()
		return

	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if not _consumed_touch_indices.is_empty() or _is_point_on_blocking_hud(motion.position):
			_mark_input_handled()


func set_device_type(device_type: String) -> void:
	_device_type = "mobile" if device_type == "mobile" else "desktop"
	_consumed_touch_indices.clear()
	var is_mobile: bool = _device_type == "mobile"
	if _desktop_hint_panel != null:
		_desktop_hint_panel.visible = not is_mobile
	if _mobile_controls_box != null:
		_mobile_controls_box.visible = is_mobile
	if not is_mobile:
		_clear_mobile_touch_states()


func set_star_shards(total: int) -> void:
	if _shards_label == null or total == _last_shards_displayed:
		return
	_last_shards_displayed = total
	_shards_label.text = "STAR SHARDS: %d" % total


func set_time_remaining(remaining: float, _total: float = 35.0) -> void:
	if _timer_label == null:
		return
	var clamped: float = maxf(0.0, remaining)
	var formatted: String = "%.1fs" % clamped
	if formatted != _last_timer_text:
		_last_timer_text = formatted
		_timer_label.text = formatted
	var should_warn: bool = clamped <= TIMER_WARNING_THRESHOLD
	if should_warn != _timer_warning_active:
		_timer_warning_active = should_warn
		if should_warn:
			_timer_label.add_theme_color_override("font_color", TIMER_WARNING_COLOR)
		else:
			_timer_label.remove_theme_color_override("font_color")


func set_shield(current: float, max_shield: float = 100.0) -> void:
	var safe_max: float = maxf(1.0, max_shield)
	var clamped: float = clampf(current, 0.0, safe_max)
	var ratio: float = clamped / safe_max
	var pct: int = roundi(ratio * 100.0)
	if _shield_label != null:
		_shield_label.text = "SHIELD %d%%" % pct
	if _shield_bar != null:
		_shield_bar.max_value = safe_max
		_shield_bar.value = clamped
	var should_warn: bool = ratio <= SHIELD_WARNING_RATIO
	if should_warn != _shield_warning_active:
		_shield_warning_active = should_warn
		if _shield_label != null:
			if should_warn:
				_shield_label.add_theme_color_override("font_color", SHIELD_WARNING_COLOR)
			else:
				_shield_label.remove_theme_color_override("font_color")
		if _shield_bar != null:
			if should_warn and _shield_warning_fill != null:
				_shield_bar.add_theme_stylebox_override("fill", _shield_warning_fill)
			else:
				_shield_bar.remove_theme_stylebox_override("fill")


func set_siphon_heat(
	current: float,
	max_heat: float = 100.0,
	is_overheated: bool = false,
	overheat_remaining: float = 0.0,
	can_vent: bool = false
) -> void:
	var safe_max: float = maxf(1.0, max_heat)
	var clamped: float = clampf(current, 0.0, safe_max)
	var ratio: float = clamped / safe_max
	var pct: int = roundi(ratio * 100.0)
	if _heat_bar != null:
		_heat_bar.max_value = safe_max
		_heat_bar.value = clamped

	var next_state: HeatVisualState = HeatVisualState.IDLE
	if is_overheated:
		next_state = HeatVisualState.OVERHEAT
		if _heat_label != null:
			_heat_label.text = "OVERHEAT %.1fs" % maxf(0.0, overheat_remaining)
	elif can_vent:
		next_state = HeatVisualState.VENT_READY
		if _heat_label != null:
			_heat_label.text = "VENT %d%%" % pct
	else:
		next_state = HeatVisualState.IDLE
		if _heat_label != null:
			_heat_label.text = "HEAT %d%%" % pct

	if next_state != _heat_visual_state:
		_heat_visual_state = next_state
		if _heat_label != null:
			match next_state:
				HeatVisualState.OVERHEAT:
					_heat_label.add_theme_color_override("font_color", HEAT_OVERHEAT_COLOR)
				HeatVisualState.VENT_READY:
					_heat_label.add_theme_color_override("font_color", HEAT_READY_COLOR)
				_:
					_heat_label.remove_theme_color_override("font_color")
		if _heat_bar != null:
			match next_state:
				HeatVisualState.OVERHEAT:
					if _heat_overheat_fill != null:
						_heat_bar.add_theme_stylebox_override("fill", _heat_overheat_fill)
				HeatVisualState.VENT_READY:
					if _heat_ready_fill != null:
						_heat_bar.add_theme_stylebox_override("fill", _heat_ready_fill)
				_:
					_heat_bar.remove_theme_stylebox_override("fill")
		if _vent_button != null:
			_vent_button.modulate = (
				Color.WHITE
				if next_state == HeatVisualState.VENT_READY
				else VENT_BUTTON_IDLE_MODULATE
			)


func show_active_run() -> void:
	_in_summary = false
	_clear_mobile_touch_states()
	if _summary_overlay != null:
		_summary_overlay.visible = false
	_sync_button_states()


func show_run_summary(result: SiphonRunResult) -> void:
	_in_summary = true
	_clear_mobile_touch_states()
	if _summary_reason_label != null:
		_summary_reason_label.text = _format_end_reason(result.end_reason)
	if _summary_shards_label != null:
		_summary_shards_label.text = "Star Shards Harvested: %d" % result.star_shards_collected
	if _summary_overlay != null:
		_summary_overlay.visible = true
	_sync_button_states()


func set_paused_visible(paused: bool) -> void:
	_is_paused = paused
	if _pause_overlay != null:
		_pause_overlay.visible = paused
	if paused:
		_clear_mobile_touch_states()
	_sync_button_states()


func get_hud_root() -> Control:
	return _hud_root


func get_warp_button() -> Button:
	return _warp_button


func get_restart_button() -> Button:
	return _restart_button


func get_shards_label() -> Label:
	return _shards_label


func get_timer_label() -> Label:
	return _timer_label


func get_status_panel() -> Control:
	return _status_panel


func get_desktop_hint_panel() -> Control:
	return _desktop_hint_panel


func get_boost_button() -> Button:
	return _boost_button


func get_vent_button() -> Button:
	return _vent_button


func is_summary_visible() -> bool:
	return _summary_overlay != null and _summary_overlay.visible


func get_summary_reason_text() -> String:
	return _summary_reason_label.text if _summary_reason_label != null else ""


func is_desktop_hint_visible() -> bool:
	return _desktop_hint_panel != null and _desktop_hint_panel.is_visible_in_tree()


func get_desktop_hint_text() -> String:
	return _desktop_hint_label.text if _desktop_hint_label != null else ""


func is_mobile_controls_visible() -> bool:
	return _mobile_controls_box != null and _mobile_controls_box.is_visible_in_tree()


func get_shield_text() -> String:
	return _shield_label.text if _shield_label != null else ""


func get_shield_bar_value() -> float:
	return _shield_bar.value if _shield_bar != null else 0.0


func is_shield_warning_styled() -> bool:
	return (
		_shield_label != null
		and _shield_bar != null
		and _shield_label.has_theme_color_override("font_color")
		and _shield_bar.has_theme_stylebox_override("fill")
	)


func has_any_shield_override() -> bool:
	return (
		(_shield_label != null and _shield_label.has_theme_color_override("font_color"))
		or (_shield_bar != null and _shield_bar.has_theme_stylebox_override("fill"))
	)


func get_heat_text() -> String:
	return _heat_label.text if _heat_label != null else ""


func get_heat_bar_value() -> float:
	return _heat_bar.value if _heat_bar != null else 0.0


func is_heat_alert_styled() -> bool:
	return (
		_heat_label != null
		and _heat_bar != null
		and _heat_label.has_theme_color_override("font_color")
		and _heat_bar.has_theme_stylebox_override("fill")
	)


func has_any_heat_override() -> bool:
	return (
		(_heat_label != null and _heat_label.has_theme_color_override("font_color"))
		or (_heat_bar != null and _heat_bar.has_theme_stylebox_override("fill"))
	)


func _sync_button_states() -> void:
	var run_buttons_disabled: bool = _is_paused or _in_summary
	var restart_disabled: bool = _is_paused or not _in_summary
	if _warp_button != null:
		_warp_button.disabled = run_buttons_disabled
		if run_buttons_disabled:
			_warp_button.release_focus()
	if _boost_button != null:
		_boost_button.disabled = run_buttons_disabled
	if _vent_button != null:
		_vent_button.disabled = run_buttons_disabled
	if _restart_button != null:
		_restart_button.disabled = restart_disabled
		if restart_disabled:
			_restart_button.release_focus()
		else:
			_restart_button.grab_focus()
	if restart_disabled:
		_release_hud_focus()


func _on_warp_pressed() -> void:
	warp_requested.emit()


func _on_restart_pressed() -> void:
	restart_requested.emit()


func _on_boost_button_down() -> void:
	if _device_type != "mobile" or _is_paused or _in_summary:
		return
	_boost_button_down = true
	_sync_mobile_boost()


func _on_boost_button_up() -> void:
	_boost_button_down = false
	_sync_mobile_boost()


func _on_vent_button_pressed() -> void:
	if _device_type != "mobile" or _is_paused or _in_summary:
		return
	_emit_heat_vent_once()


func _handle_mobile_button_touch_down(touch: InputEventScreenTouch) -> bool:
	if _device_type != "mobile" or _is_paused or _in_summary:
		return false
	if _boost_button != null and _boost_button.is_visible_in_tree() and not _boost_button.disabled:
		if _boost_button.get_global_rect().has_point(touch.position):
			_consumed_touch_indices[touch.index] = true
			_boost_touch_indices[touch.index] = true
			_mark_input_handled()
			_sync_mobile_boost()
			return true
	if _vent_button != null and _vent_button.is_visible_in_tree() and not _vent_button.disabled:
		if _vent_button.get_global_rect().has_point(touch.position):
			_consumed_touch_indices[touch.index] = true
			_vent_touch_indices[touch.index] = true
			_mark_input_handled()
			return true
	return false


func _handle_mobile_button_touch_up(touch: InputEventScreenTouch) -> bool:
	if _boost_touch_indices.has(touch.index):
		_boost_touch_indices.erase(touch.index)
		_consumed_touch_indices.erase(touch.index)
		if touch.index == 0:
			_boost_button_down = false
		_mark_input_handled()
		_sync_mobile_boost()
		return true
	if _vent_touch_indices.has(touch.index):
		_vent_touch_indices.erase(touch.index)
		_consumed_touch_indices.erase(touch.index)
		_mark_input_handled()
		if _device_type == "mobile" and not _is_paused and not _in_summary:
			if _vent_button != null and _vent_button.is_visible_in_tree() and not _vent_button.disabled:
				if _vent_button.get_global_rect().has_point(touch.position):
					_emit_heat_vent_once()
		return true
	return false


func _clear_mobile_touch_states() -> void:
	_consumed_touch_indices.clear()
	_boost_touch_indices.clear()
	_vent_touch_indices.clear()
	_boost_button_down = false
	_sync_mobile_boost()


func _sync_mobile_boost() -> void:
	var should_boost: bool = (
		_device_type == "mobile"
		and not _is_paused
		and not _in_summary
		and (not _boost_touch_indices.is_empty() or _boost_button_down)
	)
	if should_boost != _mobile_boost_emitted:
		_mobile_boost_emitted = should_boost
		boost_held_changed.emit(_mobile_boost_emitted)


func _emit_heat_vent_once() -> void:
	var current_frame: int = Engine.get_process_frames()
	if current_frame == _last_vent_emit_frame:
		return
	_last_vent_emit_frame = current_frame
	heat_vent_requested.emit()


func _connect_pointer_blocking(ctrl: Control) -> void:
	if ctrl != null and not ctrl.gui_input.is_connected(_on_blocking_control_gui_input):
		ctrl.gui_input.connect(_on_blocking_control_gui_input)


func _on_blocking_control_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_consumed_touch_indices[touch.index] = true
		else:
			_consumed_touch_indices.erase(touch.index)


func _is_point_on_blocking_hud(pos: Vector2) -> bool:
	if _pause_overlay != null and _pause_overlay.is_visible_in_tree():
		return true
	if _summary_overlay != null and _summary_overlay.is_visible_in_tree():
		return true
	if _warp_button != null and _warp_button.is_visible_in_tree() and not _warp_button.disabled:
		if _warp_button.get_global_rect().has_point(pos):
			return true
	if _boost_button != null and _boost_button.is_visible_in_tree() and not _boost_button.disabled:
		if _boost_button.get_global_rect().has_point(pos):
			return true
	if _vent_button != null and _vent_button.is_visible_in_tree() and not _vent_button.disabled:
		if _vent_button.get_global_rect().has_point(pos):
			return true
	if _restart_button != null and _restart_button.is_visible_in_tree() and not _restart_button.disabled:
		if _restart_button.get_global_rect().has_point(pos):
			return true
	return false


func _mark_input_handled() -> void:
	var vp: Viewport = get_viewport()
	if vp != null:
		vp.set_input_as_handled()


func _release_hud_focus() -> void:
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var owner_ctrl: Control = vp.gui_get_focus_owner()
	if owner_ctrl != null and _hud_root != null and _hud_root.is_ancestor_of(owner_ctrl):
		owner_ctrl.release_focus()


func _format_end_reason(reason: SiphonRunResult.EndReason) -> String:
	match reason:
		SiphonRunResult.EndReason.MANUAL_WARP:
			return "Manual Warp to Orbital Station"
		SiphonRunResult.EndReason.TIMER_EXPIRED:
			return "Siphon Run Timer Complete"
		SiphonRunResult.EndReason.SHIELD_DEPLETED:
			return "Emergency Warp (100% Star Shards Safe)"
		_:
			return "Siphon Run Complete"


func _apply_scifi_theme() -> void:
	var hud_theme := Theme.new()
	hud_theme.default_font_size = 24
	hud_theme.set_type_variation(&"HudCompactLabel", &"Label")
	hud_theme.set_font_size("font_size", "HudCompactLabel", 20)

	var panel_box := StyleBoxFlat.new()
	panel_box.bg_color = Color(0.06, 0.09, 0.16, 0.86)
	panel_box.border_color = Color(0.28, 0.78, 0.94, 0.65)
	panel_box.set_border_width_all(2)
	panel_box.set_corner_radius_all(6)
	panel_box.content_margin_left = 14.0
	panel_box.content_margin_right = 14.0
	panel_box.content_margin_top = 8.0
	panel_box.content_margin_bottom = 8.0
	hud_theme.set_stylebox("panel", "PanelContainer", panel_box)

	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.05, 0.08, 0.14, 0.92)
	bar_bg.border_color = Color(0.24, 0.44, 0.58, 0.70)
	bar_bg.set_border_width_all(1)
	bar_bg.set_corner_radius_all(4)

	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color(0.28, 0.86, 1.0, 0.95)
	bar_fill.set_corner_radius_all(3)

	_shield_warning_fill = bar_fill.duplicate() as StyleBoxFlat
	_shield_warning_fill.bg_color = SHIELD_WARNING_COLOR

	_heat_ready_fill = bar_fill.duplicate() as StyleBoxFlat
	_heat_ready_fill.bg_color = HEAT_READY_COLOR

	_heat_overheat_fill = bar_fill.duplicate() as StyleBoxFlat
	_heat_overheat_fill.bg_color = HEAT_OVERHEAT_COLOR

	hud_theme.set_stylebox("background", "ProgressBar", bar_bg)
	hud_theme.set_stylebox("fill", "ProgressBar", bar_fill)

	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = Color(0.10, 0.22, 0.34, 0.92)
	btn_normal.border_color = Color(0.35, 0.88, 1.0, 0.85)
	btn_normal.set_border_width_all(2)
	btn_normal.set_corner_radius_all(6)
	btn_normal.content_margin_left = 16.0
	btn_normal.content_margin_right = 16.0
	btn_normal.content_margin_top = 8.0
	btn_normal.content_margin_bottom = 8.0

	var btn_hover := btn_normal.duplicate() as StyleBoxFlat
	btn_hover.bg_color = Color(0.15, 0.34, 0.50, 0.98)
	btn_hover.border_color = Color(0.60, 0.96, 1.0, 1.0)

	var btn_pressed := btn_normal.duplicate() as StyleBoxFlat
	btn_pressed.bg_color = Color(0.07, 0.16, 0.26, 0.98)

	var btn_disabled := btn_normal.duplicate() as StyleBoxFlat
	btn_disabled.bg_color = Color(0.08, 0.10, 0.15, 0.60)
	btn_disabled.border_color = Color(0.30, 0.38, 0.48, 0.45)

	hud_theme.set_stylebox("normal", "Button", btn_normal)
	hud_theme.set_stylebox("hover", "Button", btn_hover)
	hud_theme.set_stylebox("focus", "Button", btn_hover)
	hud_theme.set_stylebox("pressed", "Button", btn_pressed)
	hud_theme.set_stylebox("disabled", "Button", btn_disabled)
	hud_theme.set_color("font_color", "Button", Color(0.94, 0.99, 1.0, 1.0))
	hud_theme.set_color("font_hover_color", "Button", Color(1.0, 1.0, 1.0, 1.0))
	hud_theme.set_color("font_color", "Label", Color(0.92, 0.97, 1.0, 1.0))

	_hud_root.theme = hud_theme
