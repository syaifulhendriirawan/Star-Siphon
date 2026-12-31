class_name SiphonRunHud
extends CanvasLayer
## Responsive HUD for Siphon Run (16:9 and 1:1 friendly, zero Esc dependency,
## zero emoji icons, and MOUSE_FILTER_IGNORE on non-interactive root containers).

signal warp_requested()
signal restart_requested()

@onready var _hud_root: Control = $HudRoot
@onready var _shards_label: Label = %ShardsLabel
@onready var _timer_label: Label = %TimerLabel
@onready var _warp_button: Button = %WarpButton
@onready var _summary_overlay: Control = %SummaryOverlay
@onready var _summary_reason_label: Label = %SummaryReasonLabel
@onready var _summary_shards_label: Label = %SummaryShardsLabel
@onready var _restart_button: Button = %RestartButton
@onready var _pause_overlay: Control = %PauseOverlay


func _ready() -> void:
	_apply_scifi_theme()
	_warp_button.pressed.connect(_on_warp_pressed)
	_restart_button.pressed.connect(_on_restart_pressed)
	show_active_run()
	set_paused_visible(false)


func set_star_shards(total: int) -> void:
	if _shards_label != null:
		_shards_label.text = "STAR SHARDS: %d" % total


func set_time_remaining(remaining: float, _total: float = 35.0) -> void:
	if _timer_label == null:
		return
	var clamped: float = maxf(0.0, remaining)
	_timer_label.text = "%.1fs" % clamped
	if clamped <= 8.0:
		_timer_label.add_theme_color_override("font_color", Color(1.0, 0.68, 0.34, 1.0))
	else:
		_timer_label.add_theme_color_override("font_color", Color(0.92, 0.97, 1.0, 1.0))


func show_active_run() -> void:
	if _summary_overlay != null:
		_summary_overlay.visible = false
	if _warp_button != null:
		_warp_button.disabled = false


func show_run_summary(result: SiphonRunResult) -> void:
	if _warp_button != null:
		_warp_button.disabled = true
	if _summary_reason_label != null:
		_summary_reason_label.text = _format_end_reason(result.end_reason)
	if _summary_shards_label != null:
		_summary_shards_label.text = "Star Shards Harvested: %d" % result.star_shards_collected
	if _summary_overlay != null:
		_summary_overlay.visible = true
	if _restart_button != null:
		_restart_button.grab_focus()


func set_paused_visible(paused: bool) -> void:
	if _pause_overlay != null:
		_pause_overlay.visible = paused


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


func _format_end_reason(reason: String) -> String:
	match reason:
		"manual_warp":
			return "Manual Warp to Orbital Station"
		"timer_expired":
			return "Siphon Run Timer Complete"
		"shield_depleted":
			return "Emergency Warp (100% Star Shards Safe)"
		_:
			return "Siphon Run Complete"


func _apply_scifi_theme() -> void:
	var hud_theme := Theme.new()
	hud_theme.default_font_size = 18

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
	hud_theme.set_color("font_color", "Label", Color(0.88, 0.96, 1.0, 1.0))

	_hud_root.theme = hud_theme
