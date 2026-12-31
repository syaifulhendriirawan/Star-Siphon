class_name BlackoutOverlay
extends Control
## Compact unpaid-deadline card rendered inside StationHub (Layer 5), strictly
## below PauseOverlay (Layer 10). Keeps its outer container MOUSE_FILTER_IGNORE
## so FireBeamButton remains clickable for Last-Chance Orbital Strikes.

signal extra_run_ad_requested()
signal blackout_requested()

const TITLE_LAST_CHANCE_COLOR: Color = Color(1.0, 0.80, 0.36, 1.0)
const TITLE_UNPAID_COLOR: Color = Color(1.0, 0.48, 0.38, 1.0)

@onready var _card: PanelContainer = %CardPanel
@onready var _title_label: Label = %TitleLabel
@onready var _summary_label: Label = %SummaryLabel
@onready var _keep_label: Label = %KeepLabel
@onready var _extra_run_ad_button: Button = %ExtraRunAdButton
@onready var _blackout_button: Button = %BlackoutButton

var _is_paused: bool = false
var _is_striking: bool = false
var _ad_offered: bool = false
var _last_chance_mode: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_card_style()
	_extra_run_ad_button.pressed.connect(_on_extra_run_ad_pressed)
	_blackout_button.pressed.connect(_on_blackout_pressed)
	visible = false


func configure_state(
	show_overlay: bool,
	quota_paid: int,
	quota_target: int,
	last_chance_strike_available: bool,
	offer_extra_run_ad: bool,
	paused: bool,
	striking: bool
) -> void:
	visible = show_overlay and not striking
	_last_chance_mode = last_chance_strike_available
	_ad_offered = offer_extra_run_ad
	_is_paused = paused
	_is_striking = striking

	if _title_label != null:
		if last_chance_strike_available:
			_title_label.text = "FINAL CALL: PAY QUOTA"
			_title_label.add_theme_color_override("font_color", TITLE_LAST_CHANCE_COLOR)
		else:
			_title_label.text = "QUOTA UNPAID"
			_title_label.add_theme_color_override("font_color", TITLE_UNPAID_COLOR)

	if _summary_label != null:
		_summary_label.text = "Paid %d / %d Aether" % [maxi(0, quota_paid), maxi(1, quota_target)]

	if _keep_label != null:
		_keep_label.text = "Keep 100% Legacy & Biomes"

	var controls_disabled: bool = _is_paused or _is_striking or not visible
	if _extra_run_ad_button != null:
		_extra_run_ad_button.visible = _ad_offered
		_extra_run_ad_button.disabled = controls_disabled or not _ad_offered
		if _extra_run_ad_button.disabled:
			_extra_run_ad_button.release_focus()
	if _blackout_button != null:
		_blackout_button.disabled = controls_disabled
		if _blackout_button.disabled:
			_blackout_button.release_focus()


func set_interaction_state(paused: bool, striking: bool) -> void:
	_is_paused = paused
	_is_striking = striking
	var controls_disabled: bool = _is_paused or _is_striking or not visible
	if _extra_run_ad_button != null:
		_extra_run_ad_button.disabled = controls_disabled or not _ad_offered
		if _extra_run_ad_button.disabled:
			_extra_run_ad_button.release_focus()
	if _blackout_button != null:
		_blackout_button.disabled = controls_disabled
		if _blackout_button.disabled:
			_blackout_button.release_focus()


func get_card_panel() -> PanelContainer:
	return _card


func get_title_text() -> String:
	return _title_label.text if _title_label != null else ""


func is_last_chance_mode() -> bool:
	return _last_chance_mode


func is_extra_run_ad_button_visible() -> bool:
	return _extra_run_ad_button != null and _extra_run_ad_button.visible


func get_extra_run_ad_button() -> Button:
	return _extra_run_ad_button


func get_blackout_button() -> Button:
	return _blackout_button


func _apply_card_style() -> void:
	if _card == null:
		return
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.08, 0.14, 0.94)
	style.border_color = Color(1.0, 0.56, 0.36, 0.85)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	_card.add_theme_stylebox_override("panel", style)


func _on_extra_run_ad_pressed() -> void:
	if _is_paused or _is_striking or not _ad_offered:
		return
	extra_run_ad_requested.emit()


func _on_blackout_pressed() -> void:
	if _is_paused or _is_striking:
		return
	blackout_requested.emit()
