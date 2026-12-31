class_name SiphonRunHud
extends CanvasLayer
## Responsive HUD for Siphon Run (16:9 and 1:1 friendly, zero Esc dependency,
## zero emoji icons, and MOUSE_FILTER_IGNORE on non-interactive root containers).

signal warp_requested()
signal restart_requested()

const TIMER_WARNING_THRESHOLD: float = 8.0
const TIMER_WARNING_COLOR: Color = Color(1.0, 0.68, 0.34, 1.0)

@onready var _hud_root: Control = $HudRoot
@onready var _shards_label: Label = %ShardsLabel
@onready var _timer_label: Label = %TimerLabel
@onready var _warp_button: Button = %WarpButton
@onready var _summary_overlay: Control = %SummaryOverlay
@onready var _summary_reason_label: Label = %SummaryReasonLabel
@onready var _summary_shards_label: Label = %SummaryShardsLabel
@onready var _restart_button: Button = %RestartButton
@onready var _pause_overlay: Control = %PauseOverlay

var _is_paused: bool = false
var _in_summary: bool = false
var _last_shards_displayed: int = -1
var _last_timer_text: String = ""
var _timer_warning_active: bool = false
var _consumed_touch_indices: Dictionary[int, bool] = {}


func _ready() -> void:
	_apply_scifi_theme()
	_warp_button.pressed.connect(_on_warp_pressed)
	_restart_button.pressed.connect(_on_restart_pressed)
	_connect_pointer_blocking(_warp_button)
	_connect_pointer_blocking(_restart_button)
	_connect_pointer_blocking(_summary_overlay)
	_connect_pointer_blocking(_pause_overlay)
	show_active_run()
	set_paused_visible(false)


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


func show_active_run() -> void:
	_in_summary = false
	if _summary_overlay != null:
		_summary_overlay.visible = false
	if _restart_button != null:
		_restart_button.disabled = true
		_restart_button.release_focus()
	if _warp_button != null:
		_warp_button.disabled = _is_paused


func show_run_summary(result: SiphonRunResult) -> void:
	_in_summary = true
	if _warp_button != null:
		_warp_button.disabled = true
		_warp_button.release_focus()
	if _summary_reason_label != null:
		_summary_reason_label.text = _format_end_reason(result.end_reason)
	if _summary_shards_label != null:
		_summary_shards_label.text = "Star Shards Harvested: %d" % result.star_shards_collected
	if _summary_overlay != null:
		_summary_overlay.visible = true
	if _restart_button != null:
		_restart_button.disabled = _is_paused
		if not _is_paused:
			_restart_button.grab_focus()


func set_paused_visible(paused: bool) -> void:
	_is_paused = paused
	if _pause_overlay != null:
		_pause_overlay.visible = paused
	if paused:
		_consumed_touch_indices.clear()
		if _warp_button != null:
			_warp_button.disabled = true
			_warp_button.release_focus()
		if _restart_button != null:
			_restart_button.disabled = true
			_restart_button.release_focus()
		var vp: Viewport = get_viewport()
		if vp != null:
			var owner_ctrl: Control = vp.gui_get_focus_owner()
			if owner_ctrl != null and _hud_root != null and _hud_root.is_ancestor_of(owner_ctrl):
				owner_ctrl.release_focus()
	else:
		if _in_summary:
			if _warp_button != null:
				_warp_button.disabled = true
			if _restart_button != null:
				_restart_button.disabled = false
				_restart_button.grab_focus()
		else:
			if _warp_button != null:
				_warp_button.disabled = false
			if _restart_button != null:
				_restart_button.disabled = true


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


func get_summary_overlay() -> Control:
	return _summary_overlay


func _on_warp_pressed() -> void:
	warp_requested.emit()


func _on_restart_pressed() -> void:
	restart_requested.emit()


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
	if _restart_button != null and _restart_button.is_visible_in_tree() and not _restart_button.disabled:
		if _restart_button.get_global_rect().has_point(pos):
			return true
	return false


func _mark_input_handled() -> void:
	var vp: Viewport = get_viewport()
	if vp != null:
		vp.set_input_as_handled()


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
