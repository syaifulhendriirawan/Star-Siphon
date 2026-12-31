class_name BlackoutOverlay
extends Control
## Compact unpaid-deadline card rendered inside StationHub (Layer 5), strictly
## below PauseOverlay (Layer 10). Keeps its outer container MOUSE_FILTER_IGNORE
## so FireBeamButton remains clickable for Last-Chance Orbital Strikes.

signal extra_run_ad_requested()
signal blackout_requested()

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
	striking: bool,
	last_chance_credit: int = 0
) -> void:
	visible = show_overlay and not striking
	_last_chance_mode = last_chance_strike_available
	_ad_offered = offer_extra_run_ad
	_is_paused = paused
	_is_striking = striking

	var safe_paid: int = maxi(0, quota_paid)
	var safe_target: int = maxi(1, quota_target)
	if _title_label != null:
		if last_chance_strike_available:
			var remaining: int = maxi(0, safe_target - safe_paid)
			if last_chance_credit > 0 and last_chance_credit < remaining:
				_title_label.text = "LAST STRIKE (%d/%d)" % [
					mini(safe_target, safe_paid + last_chance_credit),
					safe_target,
				]
			else:
				_title_label.text = "FINAL CALL: PAY QUOTA"
			_title_label.theme_type_variation = &"BlackoutTitleLastChanceLabel"
		else:
			_title_label.text = "QUOTA UNPAID"
			_title_label.theme_type_variation = &"BlackoutTitleUnpaidLabel"

	if _summary_label != null:
		_summary_label.text = "Paid %d / %d Aether" % [safe_paid, safe_target]

	if _keep_label != null:
		_keep_label.text = "Keep 100% Legacy & Biomes"

	_sync_buttons()


func set_interaction_state(paused: bool, striking: bool) -> void:
	_is_paused = paused
	_is_striking = striking
	_sync_buttons()


func _sync_buttons() -> void:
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


func get_primary_button() -> Button:
	if _extra_run_ad_button != null and _extra_run_ad_button.visible and not _extra_run_ad_button.disabled:
		return _extra_run_ad_button
	if _blackout_button != null and not _blackout_button.disabled:
		return _blackout_button
	return null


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


func _on_extra_run_ad_pressed() -> void:
	if _is_paused or _is_striking or not _ad_offered:
		return
	extra_run_ad_requested.emit()


func _on_blackout_pressed() -> void:
	if _is_paused or _is_striking:
		return
	blackout_requested.emit()
