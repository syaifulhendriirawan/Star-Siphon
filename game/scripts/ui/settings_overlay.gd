class_name SettingsOverlay
extends CanvasLayer
## Zero-Esc accessibility settings modal (Layer 11).
## Temporarily hides when platform pause or ads take precedence (Layer 10)
## while preserving open state so resume restores this panel seamlessly.

signal close_requested()
signal shake_scale_changed(value: float, persist: bool)
signal reduced_flash_toggled(enabled: bool)
signal master_volume_changed(value: float, persist: bool)
signal muted_toggled(muted: bool)
signal turbo_strike_toggled(enabled: bool)

const MAX_CARD_WIDTH: float = 440.0
const CARD_SIDE_MARGIN: float = 12.0

@onready var _overlay_root: Control = $OverlayRoot
@onready var _card_panel: PanelContainer = %CardPanel
@onready var _title_label: Label = $OverlayRoot/CenterWrap/CardPanel/CardVBox/TitleRow/TitleLabel
@onready var _close_button: Button = %CloseButton
@onready var _shake_label: Label = $OverlayRoot/CenterWrap/CardPanel/CardVBox/ShakeRow/ShakeLabel
@onready var _shake_slider: HSlider = %ShakeSlider
@onready var _shake_value_label: Label = %ShakeValueLabel
@onready var _flash_button: Button = %FlashButton
@onready var _volume_label: Label = $OverlayRoot/CenterWrap/CardPanel/CardVBox/VolumeRow/VolumeLabel
@onready var _volume_slider: HSlider = %VolumeSlider
@onready var _volume_value_label: Label = %VolumeValueLabel
@onready var _mute_button: Button = %MuteButton
@onready var _turbo_button: Button = %TurboButton

var _is_open: bool = false
var _is_suspended: bool = false
var _suppress_signals: bool = false
var _shake_pointer_dragging: bool = false
var _volume_pointer_dragging: bool = false
var _reduced_flash: bool = false
var _muted: bool = false
var _turbo_unlocked: bool = false
var _turbo_enabled: bool = false
var _strikes_fired: int = 0


func _ready() -> void:
	layer = 11
	var built: ScifiTheme.ThemeBundle = ScifiTheme.build_hud_theme()
	if _overlay_root != null:
		_overlay_root.theme = built.theme
		_overlay_root.visible = false
		_overlay_root.resized.connect(_layout_card)
	if _close_button != null:
		_close_button.pressed.connect(_on_close_pressed)
	if _shake_slider != null:
		_shake_slider.drag_started.connect(_on_shake_drag_started)
		_shake_slider.value_changed.connect(_on_shake_value_changed)
		_shake_slider.drag_ended.connect(_on_shake_drag_ended)
	if _flash_button != null:
		_flash_button.pressed.connect(_on_flash_pressed)
	if _volume_slider != null:
		_volume_slider.drag_started.connect(_on_volume_drag_started)
		_volume_slider.value_changed.connect(_on_volume_value_changed)
		_volume_slider.drag_ended.connect(_on_volume_drag_ended)
	if _mute_button != null:
		_mute_button.pressed.connect(_on_mute_pressed)
	if _turbo_button != null:
		_turbo_button.pressed.connect(_on_turbo_pressed)
	_layout_card()
	_refresh_labels()


func open_overlay(suspended: bool = false) -> void:
	_is_open = true
	_is_suspended = suspended
	_sync_visibility_and_focus()


func close_overlay() -> void:
	_is_open = false
	_is_suspended = false
	_shake_pointer_dragging = false
	_volume_pointer_dragging = false
	_release_overlay_focus()
	if _overlay_root != null:
		_overlay_root.visible = false


func set_suspended(suspended: bool) -> void:
	if _is_suspended == suspended:
		return
	_is_suspended = suspended
	if suspended:
		_shake_pointer_dragging = false
		_volume_pointer_dragging = false
	_sync_visibility_and_focus()


func sync_values(
	shake_scale: float,
	reduced_flash: bool,
	master_volume: float,
	muted: bool,
	turbo_unlocked: bool,
	turbo_enabled: bool,
	strikes_fired: int
) -> void:
	_suppress_signals = true
	var clamped_shake: float = clampf(shake_scale, 0.0, 1.0)
	var clamped_volume: float = clampf(master_volume, 0.0, 1.0)
	_reduced_flash = reduced_flash
	_muted = muted
	_turbo_unlocked = turbo_unlocked
	_turbo_enabled = turbo_unlocked and turbo_enabled
	_strikes_fired = maxi(0, strikes_fired)
	if _shake_slider != null:
		_shake_slider.value = clamped_shake
	if _volume_slider != null:
		_volume_slider.value = clamped_volume
	_suppress_signals = false
	_refresh_labels()


func is_overlay_visible() -> bool:
	return _overlay_root != null and _overlay_root.visible


func get_overlay_root() -> Control:
	return _overlay_root


func get_card_panel() -> PanelContainer:
	return _card_panel


func get_title_label() -> Label:
	return _title_label


func get_close_button() -> Button:
	return _close_button


func get_shake_label() -> Label:
	return _shake_label


func get_shake_slider() -> HSlider:
	return _shake_slider


func get_shake_value_label() -> Label:
	return _shake_value_label


func get_flash_button() -> Button:
	return _flash_button


func get_volume_label() -> Label:
	return _volume_label


func get_volume_slider() -> HSlider:
	return _volume_slider


func get_volume_value_label() -> Label:
	return _volume_value_label


func get_mute_button() -> Button:
	return _mute_button


func get_turbo_button() -> Button:
	return _turbo_button


func _sync_visibility_and_focus() -> void:
	var should_show: bool = _is_open and not _is_suspended
	if _overlay_root != null:
		_overlay_root.visible = should_show
	_layout_card()
	if should_show:
		_refresh_labels()
		if _close_button != null and not _close_button.disabled and is_inside_tree():
			_close_button.grab_focus()
	else:
		_release_overlay_focus()


func _release_overlay_focus() -> void:
	var vp: Viewport = get_viewport()
	if vp == null or _overlay_root == null:
		return
	var owner_ctrl: Control = vp.gui_get_focus_owner()
	if owner_ctrl != null and _overlay_root.is_ancestor_of(owner_ctrl):
		owner_ctrl.release_focus()


func _layout_card() -> void:
	if _overlay_root == null or _card_panel == null:
		return
	var vp_w: float = _overlay_root.size.x
	if vp_w <= 0.0:
		return
	var avail_w: float = maxf(0.0, vp_w - CARD_SIDE_MARGIN * 2.0)
	_card_panel.custom_minimum_size = Vector2(minf(avail_w, MAX_CARD_WIDTH), 0.0)


func _refresh_labels() -> void:
	if _shake_value_label != null and _shake_slider != null:
		_shake_value_label.text = "%d%%" % roundi(clampf(_shake_slider.value, 0.0, 1.0) * 100.0)
	if _volume_value_label != null and _volume_slider != null:
		_volume_value_label.text = "%d%%" % roundi(clampf(_volume_slider.value, 0.0, 1.0) * 100.0)
	if _flash_button != null:
		_flash_button.text = "ON" if _reduced_flash else "OFF"
	if _mute_button != null:
		_mute_button.text = "MUTED" if _muted else "ON"
	if _turbo_button != null:
		_turbo_button.disabled = not _turbo_unlocked
		if not _turbo_unlocked:
			var req_strikes: int = UpgradeCatalog.TURBO_UNLOCK_STRIKE_COUNT
			_turbo_button.text = "LOCKED (%d/%d)" % [mini(_strikes_fired, req_strikes), req_strikes]
		else:
			_turbo_button.text = "ON" if _turbo_enabled else "OFF"


func _on_close_pressed() -> void:
	if not _is_open or _is_suspended:
		return
	close_requested.emit()


func _on_shake_drag_started() -> void:
	if not _is_open or _is_suspended:
		return
	_shake_pointer_dragging = true


func _on_shake_value_changed(new_value: float) -> void:
	if not _is_open or _is_suspended:
		return
	_refresh_labels()
	if _suppress_signals:
		return
	shake_scale_changed.emit(clampf(new_value, 0.0, 1.0), not _shake_pointer_dragging)


func _on_shake_drag_ended(value_changed: bool) -> void:
	_shake_pointer_dragging = false
	if not _is_open or _is_suspended:
		return
	if _suppress_signals or not value_changed or _shake_slider == null:
		return
	shake_scale_changed.emit(clampf(_shake_slider.value, 0.0, 1.0), true)


func _on_flash_pressed() -> void:
	if not _is_open or _is_suspended:
		return
	_reduced_flash = not _reduced_flash
	_refresh_labels()
	reduced_flash_toggled.emit(_reduced_flash)


func _on_volume_drag_started() -> void:
	if not _is_open or _is_suspended:
		return
	_volume_pointer_dragging = true


func _on_volume_value_changed(new_value: float) -> void:
	if not _is_open or _is_suspended:
		return
	_refresh_labels()
	if _suppress_signals:
		return
	master_volume_changed.emit(clampf(new_value, 0.0, 1.0), not _volume_pointer_dragging)


func _on_volume_drag_ended(value_changed: bool) -> void:
	_volume_pointer_dragging = false
	if not _is_open or _is_suspended:
		return
	if _suppress_signals or not value_changed or _volume_slider == null:
		return
	master_volume_changed.emit(clampf(_volume_slider.value, 0.0, 1.0), true)


func _on_mute_pressed() -> void:
	if not _is_open or _is_suspended:
		return
	_muted = not _muted
	_refresh_labels()
	muted_toggled.emit(_muted)


func _on_turbo_pressed() -> void:
	if not _is_open or _is_suspended or not _turbo_unlocked:
		return
	_turbo_enabled = not _turbo_enabled
	_refresh_labels()
	turbo_strike_toggled.emit(_turbo_enabled)
