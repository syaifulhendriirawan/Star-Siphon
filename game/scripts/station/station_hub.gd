class_name StationHub
extends CanvasLayer
## Orbital station hub (Layer 5) shown between Siphon Runs.
## Owns the Aether Energy readout, last-run receipt badge, Layered 2.5D
## station backdrop placeholder, and action bar (Fire Beam / Launch Siphon Run).

signal launch_run_requested()
signal settings_requested()
signal strike_fire_requested()
signal turbo_toggled(enabled: bool)
signal strike_impact_applied(target_restoration: float, target_depletion: float)
signal strike_sequence_finished()
signal upgrade_purchase_requested(upgrade_id: String)
signal extra_run_ad_requested()
signal blackout_requested()
signal perk_selected_requested(perk_id: String)
signal continue_endless_requested()
signal new_cycle_requested()
signal steam_link_requested()

const HOLD_CHARGE_NORMAL_SEC: float = 0.45
const HOLD_CHARGE_TURBO_SEC: float = 0.20
const ORBITAL_STAGE_TOP_GAP: float = 6.0
const ORBITAL_CANNON_PLANET_GAP: float = 8.0
const ORBITAL_STAGE_BOTTOM_GAP: float = 6.0
const ORBITAL_BEAM_MIN_WIDTH: float = 32.0
const ORBITAL_BEAM_MAX_WIDTH: float = 72.0
const DEFAULT_STRIKE_ORIGIN_UV: Vector2 = Vector2(0.5, 0.36)

@onready var _presenter: OrbitalStrikePresenter = $OrbitalStrikePresenter
@onready var _nebula_rect: ColorRect = %NebulaDepletionRect
@onready var _world_pivot: Control = %WorldPivot
@onready var _planet_stage: Control = %PlanetStage
@onready var _planet_rect: ColorRect = %PlanetRect
@onready var _cannon_anchor: Control = %CannonAnchor
@onready var _station_sprite: TextureRect = get_node_or_null("%StationSprite") as TextureRect
@onready var _emitter_core: ColorRect = %EmitterCore
@onready var _beam_visual: Control = %BeamVisual
@onready var _charge_particles: CPUParticles2D = %ChargeParticles
@onready var _impact_flash: ColorRect = %ImpactFlash
@onready var _station_root: Control = $StationRoot
@onready var _top_margin: MarginContainer = %TopMargin
@onready var _sub_top_bar: BoxContainer = %SubTopBar
@onready var _bottom_margin: MarginContainer = %BottomMargin
@onready var _aether_label: Label = %AetherLabel
@onready var _legacy_label: Label = %LegacyLabel
@onready var _quota_label: Label = %QuotaLabel
@onready var _receipt_label: Label = %ReceiptLabel
@onready var _progress_label: Label = %ProgressLabel
@onready var _strikes_label: Label = %StrikesLabel
@onready var _upgrades_button: Button = %UpgradesButton
@onready var _upgrade_panel: UpgradePanel = %UpgradePanel
@onready var _blackout_overlay: BlackoutOverlay = %BlackoutOverlay
@onready var _perk_draft_overlay: PerkDraftOverlay = %PerkDraftOverlay
@onready var _act1_complete_overlay: Act1CompleteOverlay = %Act1CompleteOverlay
@onready var _turbo_toggle_button: Button = %TurboToggleButton
@onready var _fire_beam_button: Button = %FireBeamButton
@onready var _charge_progress_bar: ProgressBar = %ChargeProgressBar
@onready var _launch_run_button: Button = %LaunchRunButton
@onready var _settings_button: Button = %SettingsButton

var _is_paused: bool = false
var _is_visible_state: bool = false
var _strike_affordable: bool = false
var _is_striking: bool = false
var _is_perk_draft: bool = false
var _is_act1_complete: bool = false
var _strike_cost: int = 15
var _strike_credit: int = 15
var _strikes_fired: int = 0
var _turbo_unlocked: bool = false
var _turbo_enabled: bool = false
var _quota_index: int = 1
var _quota_paid: int = 0
var _quota_target: int = 45
var _runs_remaining: int = 3
var _legacy_points: int = 0
var _deadline_reached: bool = false
var _offer_extra_run_ad: bool = false
var _last_chance_credit: int = 0
var _fire_button_down: bool = false
var _fire_touch_indices: Dictionary[int, bool] = {}
var _charge_progress: float = 0.0
var _fired_this_hold: bool = false


func _ready() -> void:
	var built: ScifiTheme.ThemeBundle = ScifiTheme.build_hud_theme()
	_station_root.theme = built.theme
	_apply_station_visuals()
	_launch_run_button.pressed.connect(_on_launch_run_pressed)
	_settings_button.pressed.connect(_on_settings_button_pressed)
	_upgrades_button.pressed.connect(_on_upgrades_button_pressed)
	_turbo_toggle_button.toggled.connect(_on_turbo_toggled)
	_fire_beam_button.button_down.connect(_on_fire_button_down)
	_fire_beam_button.button_up.connect(_on_fire_button_up)
	_fire_beam_button.mouse_exited.connect(_on_fire_button_mouse_exited)
	if _upgrade_panel != null:
		_upgrade_panel.upgrade_purchase_requested.connect(_on_upgrade_panel_purchase_requested)
		_upgrade_panel.close_requested.connect(_on_upgrade_panel_close_requested)
	if _blackout_overlay != null:
		_blackout_overlay.extra_run_ad_requested.connect(_on_blackout_extra_run_ad_requested)
		_blackout_overlay.blackout_requested.connect(_on_blackout_requested)
	if _perk_draft_overlay != null:
		_perk_draft_overlay.perk_selected_requested.connect(_on_perk_draft_selected_requested)
	if _act1_complete_overlay != null:
		_act1_complete_overlay.continue_endless_requested.connect(_on_act1_continue_endless_requested)
		_act1_complete_overlay.new_cycle_requested.connect(_on_act1_new_cycle_requested)
		_act1_complete_overlay.steam_link_requested.connect(_on_act1_steam_link_requested)
	_station_root.resized.connect(_layout_orbital_rig)
	_top_margin.resized.connect(_layout_orbital_rig)
	_bottom_margin.resized.connect(_layout_orbital_rig)
	_planet_rect.resized.connect(_align_cannon_and_beam_to_planet)
	var planet_mat: ShaderMaterial = _planet_rect.material as ShaderMaterial if _planet_rect != null else null
	var nebula_mat: ShaderMaterial = _nebula_rect.material as ShaderMaterial if _nebula_rect != null else null
	if _presenter != null:
		_presenter.setup(_world_pivot, _impact_flash, _beam_visual, _charge_particles, planet_mat, nebula_mat)
		_presenter.impact_applied.connect(_on_presenter_impact_applied)
		_presenter.strike_finished.connect(_on_presenter_strike_finished)
	_update_charge_ui()
	_update_strikes_ui()
	call_deferred("_layout_orbital_rig")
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
				if not _is_holding_fire():
					_fired_this_hold = false
				_fire_touch_indices[touch.index] = true
				_mark_input_handled()
		elif _fire_touch_indices.has(touch.index):
			_fire_touch_indices.erase(touch.index)
			if touch.index == 0:
				_fire_button_down = false
			if not _is_holding_fire():
				_fired_this_hold = false
				_reset_charge()
			_mark_input_handled()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if _fire_touch_indices.has(drag.index):
			if _fire_beam_button == null or not _fire_beam_button.get_global_rect().has_point(drag.position):
				_fire_touch_indices.erase(drag.index)
				if drag.index == 0:
					_fire_button_down = false
				if not _is_holding_fire():
					_fired_this_hold = false
					_reset_charge()
				_mark_input_handled()


func open_station(
	aether_energy: int,
	result: SiphonRunResult,
	aether_gained: int,
	paused: bool,
	strike_cost: int,
	strikes_fired: int,
	turbo_unlocked: bool,
	turbo_enabled: bool,
	restoration: float,
	depletion: float,
	strike_affordable: bool,
	emergency_bonus: int = 0
) -> void:
	_is_visible_state = true
	visible = true
	_is_paused = paused
	_strike_cost = maxi(1, strike_cost)
	_strikes_fired = maxi(0, strikes_fired)
	_turbo_unlocked = turbo_unlocked
	_turbo_enabled = turbo_unlocked and turbo_enabled
	_strike_affordable = strike_affordable
	if not strike_affordable or paused:
		_reset_charge()
	if _presenter != null:
		_presenter.set_paused(paused)
		_presenter.set_active(true)
	set_aether_energy(aether_energy)
	set_last_run_receipt(result, aether_gained, emergency_bonus)
	set_progress_readout(restoration, depletion)
	_update_charge_ui()
	_update_strikes_ui()
	_layout_orbital_rig()
	_sync_controls()
	if paused:
		_release_station_focus()
	else:
		_focus_primary_button()


func show_station(aether_energy: int, result: SiphonRunResult, aether_gained: int) -> void:
	_is_visible_state = true
	visible = true
	if _presenter != null:
		_presenter.set_active(true)
	set_aether_energy(aether_energy)
	set_last_run_receipt(result, aether_gained)
	_layout_orbital_rig()
	_sync_controls()
	_focus_primary_button()


func hide_station() -> void:
	_is_visible_state = false
	_is_striking = false
	_is_perk_draft = false
	_is_act1_complete = false
	visible = false
	_fired_this_hold = false
	close_upgrade_panel(false)
	if _blackout_overlay != null:
		_blackout_overlay.visible = false
	if _perk_draft_overlay != null:
		_perk_draft_overlay.hide_draft()
	if _act1_complete_overlay != null:
		_act1_complete_overlay.hide_overlay()
	_reset_charge()
	if _presenter != null:
		_presenter.cancel_strike()
		_presenter.set_active(false)
	_release_station_focus()
	_sync_controls()


func set_paused(paused: bool) -> void:
	var was_paused: bool = _is_paused
	_is_paused = paused
	if _presenter != null:
		_presenter.set_paused(paused)
	if paused:
		_fired_this_hold = false
		_reset_charge()
		_release_station_focus()
	_sync_controls()
	if was_paused and not paused and _is_visible_state and not _is_striking:
		_focus_primary_button()


func set_fire_button_held(held: bool) -> void:
	if held and _can_charge_fire():
		if not _is_holding_fire():
			_fired_this_hold = false
		_fire_button_down = true
	else:
		_fire_button_down = false
		if not _is_holding_fire():
			_fired_this_hold = false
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


func set_strike_cost(cost: int, credit: int = -1) -> void:
	_strike_cost = maxi(1, cost)
	_strike_credit = _strike_cost if credit < 0 else maxi(_strike_cost, credit)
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
	turbo: bool,
	eerie_contrast: bool = false
) -> bool:
	if _presenter == null:
		return false
	close_upgrade_panel(false)
	_is_striking = true
	_layout_orbital_rig()
	_sync_controls()
	_presenter.set_active(true)
	var started: bool = _presenter.start_strike(
		from_restoration,
		from_depletion,
		target_restoration,
		target_depletion,
		turbo,
		eerie_contrast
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


func set_legacy_points(total: int) -> void:
	_legacy_points = maxi(0, total)
	if _legacy_label != null:
		_legacy_label.text = "LEGACY: %d" % _legacy_points


func set_quota_state(
	quota_index: int,
	quota_paid: int,
	quota_target: int,
	runs_remaining: int
) -> void:
	_quota_index = maxi(1, quota_index)
	_quota_paid = maxi(0, quota_paid)
	_quota_target = maxi(1, quota_target)
	_runs_remaining = maxi(0, runs_remaining)
	if _quota_label != null:
		_quota_label.text = "Q%d: %d/%d | RUNS %d/%d" % [
			_quota_index,
			_quota_paid,
			_quota_target,
			_runs_remaining,
			UpgradeCatalog.RUNS_PER_QUOTA,
		]
	_sync_blackout_overlay()
	_sync_controls()


func set_deadline_state(
	deadline_reached: bool,
	last_chance_strike_available: bool,
	offer_extra_run_ad: bool,
	last_chance_credit: int = 0
) -> void:
	_deadline_reached = deadline_reached
	_offer_extra_run_ad = offer_extra_run_ad
	_last_chance_credit = maxi(0, last_chance_credit)
	if _blackout_overlay != null:
		_sync_blackout_overlay()
	_sync_controls()


func refresh_upgrade_panel(economy: EconomyState) -> void:
	if _upgrade_panel != null:
		_upgrade_panel.refresh_from_economy(economy)


func open_perk_draft(
	options: Array[String],
	pending_count: int,
	economy: EconomyState
) -> void:
	_is_perk_draft = true
	close_upgrade_panel(false)
	_layout_orbital_rig()
	_sync_blackout_overlay()
	_sync_controls()
	if _perk_draft_overlay != null:
		_perk_draft_overlay.configure_draft(options, pending_count, economy, _is_paused)


func close_perk_draft(restore_focus: bool = true) -> void:
	_is_perk_draft = false
	if _perk_draft_overlay != null:
		_perk_draft_overlay.hide_draft()
	_sync_blackout_overlay()
	_sync_controls()
	if restore_focus:
		_focus_primary_button()


func get_perk_draft_overlay() -> PerkDraftOverlay:
	return _perk_draft_overlay


func open_act1_complete(
	restoration: float,
	depletion: float,
	legacy_points: int,
	discovered_biome_count: int,
	is_repeat_cycle: bool,
	external_links_allowed: bool
) -> void:
	_is_act1_complete = true
	_is_perk_draft = false
	close_upgrade_panel(false)
	if _perk_draft_overlay != null:
		_perk_draft_overlay.hide_draft()
	_layout_orbital_rig()
	_sync_blackout_overlay()
	_sync_controls()
	if _act1_complete_overlay != null:
		_act1_complete_overlay.configure_overlay(
			restoration,
			depletion,
			legacy_points,
			discovered_biome_count,
			is_repeat_cycle,
			external_links_allowed,
			_is_paused
		)


func close_act1_complete(restore_focus: bool = true) -> void:
	_is_act1_complete = false
	if _act1_complete_overlay != null:
		_act1_complete_overlay.hide_overlay()
	_sync_blackout_overlay()
	_sync_controls()
	if restore_focus:
		_focus_primary_button()


func get_act1_complete_overlay() -> Act1CompleteOverlay:
	return _act1_complete_overlay


func open_upgrade_panel() -> void:
	if _upgrade_panel == null or not _is_station_interactable():
		return
	_upgrade_panel.visible = true
	if _upgrades_button != null:
		_upgrades_button.set_pressed_no_signal(true)
	_sync_blackout_overlay()
	_layout_orbital_rig()
	_upgrade_panel.set_interaction_state(_is_paused, _is_striking)
	_upgrade_panel.focus_first_interactive()


func close_upgrade_panel(restore_focus: bool = true) -> void:
	var was_open: bool = _upgrade_panel != null and _upgrade_panel.visible
	if _upgrade_panel != null:
		_upgrade_panel.visible = false
	if _upgrades_button != null:
		_upgrades_button.set_pressed_no_signal(false)
	if was_open:
		_sync_blackout_overlay()
	if restore_focus:
		_focus_primary_button()


func focus_current_primary() -> void:
	_focus_primary_button()


func set_last_run_receipt(
	result: SiphonRunResult,
	aether_gained: int,
	emergency_bonus: int = 0
) -> void:
	if _receipt_label == null:
		return
	if result == null:
		_receipt_label.text = "READY | +0 Aether"
		return
	var reason_short: String = _format_end_reason_short(result.end_reason)
	var warp_suffix: String = (
		" (+%d warp)" % emergency_bonus
		if result.end_reason == SiphonRunResult.EndReason.SHIELD_DEPLETED and emergency_bonus > 0
		else ""
	)
	_receipt_label.text = "%s | +%d -> +%d Aether%s" % [
		reason_short,
		maxi(0, result.star_shards_collected),
		maxi(0, aether_gained),
		warp_suffix,
	]


func set_progress_readout(restoration: float, depletion: float) -> void:
	if _progress_label != null:
		_progress_label.text = "EARTH %.1f%% | NEB %.1f%%" % [
			clampf(restoration, 0.0, 1.0) * 100.0,
			clampf(depletion, 0.0, 1.0) * 100.0,
		]
	if _presenter != null and not _presenter.is_striking():
		_presenter.set_progress_visuals(restoration, depletion)


func set_biome_visuals(crystal_forest: float, ion_aurora: float) -> void:
	if _presenter != null:
		_presenter.set_biome_visuals(crystal_forest, ion_aurora)


func set_accessibility(shake_scale: float, reduced_flash: bool) -> void:
	if _presenter != null:
		_presenter.set_shake_scale(shake_scale)
		_presenter.set_reduced_flash(reduced_flash)


func set_strike_affordable(affordable: bool) -> void:
	_strike_affordable = affordable
	if not affordable:
		_reset_charge()
	_sync_blackout_overlay()
	_sync_controls()


func get_station_root() -> Control:
	return _station_root


func get_aether_label() -> Label:
	return _aether_label


func get_aether_text() -> String:
	return _aether_label.text if _aether_label != null else ""


func get_legacy_label() -> Label:
	return _legacy_label


func get_legacy_text() -> String:
	return _legacy_label.text if _legacy_label != null else ""


func get_quota_label() -> Label:
	return _quota_label


func get_quota_text() -> String:
	return _quota_label.text if _quota_label != null else ""


func get_upgrades_button() -> Button:
	return _upgrades_button


func get_upgrade_panel() -> UpgradePanel:
	return _upgrade_panel


func get_blackout_overlay() -> BlackoutOverlay:
	return _blackout_overlay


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


func get_settings_button() -> Button:
	return _settings_button


func get_world_pivot_scale() -> Vector2:
	return _world_pivot.scale if _world_pivot != null else Vector2.ONE


func is_nebula_backdrop_full_bleed() -> bool:
	if _nebula_rect == null or _station_root == null:
		return false
	if _world_pivot != null and _world_pivot.is_ancestor_of(_nebula_rect):
		return false
	var expected_size: Vector2 = _station_root.size
	var rect: Rect2 = _nebula_rect.get_global_rect()
	return (
		is_equal_approx(_nebula_rect.anchor_left, 0.0)
		and is_equal_approx(_nebula_rect.anchor_top, 0.0)
		and is_equal_approx(_nebula_rect.anchor_right, 1.0)
		and is_equal_approx(_nebula_rect.anchor_bottom, 1.0)
		and absf(rect.position.x) <= 0.5
		and absf(rect.position.y) <= 0.5
		and absf(rect.size.x - expected_size.x) <= 0.5
		and absf(rect.size.y - expected_size.y) <= 0.5
	)


func _layout_orbital_rig() -> void:
	if _world_pivot == null or _planet_stage == null or _top_margin == null or _bottom_margin == null:
		return
	var pivot_size: Vector2 = _world_pivot.size
	if pivot_size.x <= 0.0 or pivot_size.y <= 0.0:
		return
	if _sub_top_bar != null:
		_sub_top_bar.vertical = pivot_size.x < ScifiTheme.NARROW_WIDTH_THRESHOLD
	var is_narrow: bool = pivot_size.x < ScifiTheme.NARROW_WIDTH_THRESHOLD
	var top_bar_node := _top_margin.get_node_or_null("TopVBox/TopBar") as HBoxContainer
	if top_bar_node != null:
		top_bar_node.add_theme_constant_override("separation", 2 if is_narrow else 4)
	_top_margin.add_theme_constant_override("margin_left", 4 if is_narrow else 8)
	_top_margin.add_theme_constant_override("margin_right", 4 if is_narrow else 8)
	var aether_icon_row := _top_margin.find_child("Icon_icon_aether", true, false) as Control
	var legacy_icon_row := _top_margin.find_child("Icon_icon_legacy", true, false) as Control
	if aether_icon_row != null:
		aether_icon_row.visible = not is_narrow
	if legacy_icon_row != null:
		legacy_icon_row.visible = not is_narrow
	if _fire_beam_button != null:
		_fire_beam_button.icon = null if is_narrow else AssetAtlas.get_ui_region("icon_orbital_beam")
		_fire_beam_button.custom_minimum_size.x = 190.0 if is_narrow else 216.0
	if _turbo_toggle_button != null:
		_turbo_toggle_button.icon = null if is_narrow else AssetAtlas.get_ui_region("icon_turbo")
		_turbo_toggle_button.custom_minimum_size.x = 134.0 if is_narrow else 152.0
	if _launch_run_button != null:
		_launch_run_button.icon = null if is_narrow else AssetAtlas.get_ui_region("icon_star_shard")
		_launch_run_button.custom_minimum_size.x = 136.0 if is_narrow else 156.0
	if _settings_button != null:
		_settings_button.icon = null if is_narrow else AssetAtlas.get_ui_region("icon_settings")
		_settings_button.custom_minimum_size.x = 68.0 if is_narrow else 80.0
	var top_end: float = maxf(_top_margin.position.y + _top_margin.size.y, _top_margin.get_combined_minimum_size().y)
	var bot_height: float = maxf(_bottom_margin.size.y, _bottom_margin.get_combined_minimum_size().y)
	var bot_start: float = minf(_bottom_margin.position.y, pivot_size.y - bot_height)
	var cannon_h: float = clampf(pivot_size.y * 0.16, 68.0, 108.0)
	var cannon_w: float = cannon_h * 2.0
	if _cannon_anchor != null:
		_cannon_anchor.size = Vector2(cannon_w, cannon_h)
		if _emitter_core != null:
			_emitter_core.position = Vector2(cannon_w * 0.5 - 6.0, cannon_h * 0.89 - 6.0)
			_emitter_core.size = Vector2(12.0, 12.0)

	var stage_top: float = top_end + ORBITAL_STAGE_TOP_GAP + cannon_h + ORBITAL_CANNON_PLANET_GAP
	var stage_bottom: float = bot_start - ORBITAL_STAGE_BOTTOM_GAP
	var stage_height: float = maxf(140.0, stage_bottom - stage_top)
	_planet_stage.anchor_left = 0.0
	_planet_stage.anchor_right = 0.0
	_planet_stage.anchor_top = 0.0
	_planet_stage.anchor_bottom = 0.0
	_planet_stage.position = Vector2(0.0, stage_top)
	_planet_stage.size = Vector2(pivot_size.x, stage_height)

	var band_top: float = top_end + ORBITAL_STAGE_TOP_GAP
	var band_height: float = maxf(140.0, stage_bottom - band_top)
	_place_overlay_in_band(_blackout_overlay, band_top, band_height, pivot_size.x, 0.0)
	if _upgrade_panel != null:
		var panel_min: Vector2 = _upgrade_panel.get_combined_minimum_size()
		var panel_h: float = clampf(panel_min.y, 0.0, band_height)
		var panel_w: float = clampf(maxf(360.0, panel_min.x), 0.0, maxf(0.0, pivot_size.x - 32.0))
		_upgrade_panel.anchor_left = 0.0
		_upgrade_panel.anchor_right = 0.0
		_upgrade_panel.anchor_top = 0.0
		_upgrade_panel.anchor_bottom = 0.0
		_upgrade_panel.position = Vector2(16.0, band_top + maxf(0.0, (band_height - panel_h) * 0.5))
		_upgrade_panel.size = Vector2(panel_w, panel_h)
	_place_overlay_in_band(_perk_draft_overlay, band_top, band_height, pivot_size.x, 10.0)
	_place_overlay_in_band(_act1_complete_overlay, band_top, band_height, pivot_size.x, 10.0)

	var side: float = minf(pivot_size.x, stage_height)
	var expected_planet_rect := Rect2(
		Vector2((pivot_size.x - side) * 0.5, stage_top + (stage_height - side) * 0.5),
		Vector2(side, side)
	)
	_position_cannon_and_beam(expected_planet_rect)


func _place_overlay_in_band(
	overlay: Control,
	band_top: float,
	band_height: float,
	pivot_width: float,
	margin_x: float = 0.0
) -> void:
	if overlay == null:
		return
	overlay.anchor_left = 0.0
	overlay.anchor_right = 0.0
	overlay.anchor_top = 0.0
	overlay.anchor_bottom = 0.0
	overlay.position = Vector2(margin_x, band_top)
	overlay.size = Vector2(maxf(0.0, pivot_width - margin_x * 2.0), band_height)


func _align_cannon_and_beam_to_planet() -> void:
	if _planet_rect == null or _world_pivot == null:
		return
	if _planet_rect.size.x <= 0.0 or _planet_rect.size.y <= 0.0:
		return
	var offset: Vector2 = Vector2.ZERO
	var cur: Node = _planet_rect
	while cur != null and cur != _world_pivot:
		if cur is Control:
			offset += (cur as Control).position
		cur = cur.get_parent()
	_position_cannon_and_beam(Rect2(offset, _planet_rect.size))


func _position_cannon_and_beam(planet_local: Rect2) -> void:
	if _cannon_anchor == null or _beam_visual == null:
		return
	var origin_uv: Vector2 = DEFAULT_STRIKE_ORIGIN_UV
	var planet_mat := _planet_rect.material as ShaderMaterial if _planet_rect != null else null
	if planet_mat != null:
		var uv_val: Variant = planet_mat.get_shader_parameter("strike_origin_uv")
		if uv_val is Vector2:
			origin_uv = uv_val as Vector2
	var target_pt: Vector2 = planet_local.position + planet_local.size * origin_uv

	var cannon_w: float = _cannon_anchor.size.x if _cannon_anchor.size.x > 0.0 else 160.0
	var cannon_h: float = _cannon_anchor.size.y if _cannon_anchor.size.y > 0.0 else 44.0
	var cannon_x: float = target_pt.x - cannon_w * 0.5
	var cannon_y: float = planet_local.position.y - ORBITAL_CANNON_PLANET_GAP - cannon_h
	_cannon_anchor.position = Vector2(cannon_x, cannon_y)

	var emitter_x: float = cannon_w * 0.5
	var emitter_end_y: float = cannon_h
	if _emitter_core != null:
		emitter_x = _emitter_core.position.x + _emitter_core.size.x * 0.5
		emitter_end_y = _emitter_core.position.y + _emitter_core.size.y
	if _charge_particles != null:
		_charge_particles.position = Vector2(emitter_x, emitter_end_y)

	var nozzle_pt := Vector2(cannon_x + emitter_x, cannon_y + emitter_end_y)
	var beam_w: float = clampf(planet_local.size.x * 0.14, ORBITAL_BEAM_MIN_WIDTH, ORBITAL_BEAM_MAX_WIDTH)
	var beam_h: float = maxf(1.0, target_pt.y - nozzle_pt.y)
	_beam_visual.anchor_left = 0.0
	_beam_visual.anchor_right = 0.0
	_beam_visual.anchor_top = 0.0
	_beam_visual.anchor_bottom = 0.0
	_beam_visual.position = Vector2(nozzle_pt.x - beam_w * 0.5, nozzle_pt.y)
	_beam_visual.size = Vector2(beam_w, beam_h)


func _focus_primary_button() -> void:
	var active: bool = _is_visible_state and not _is_paused and not _is_striking
	if not active or not is_inside_tree():
		return
	if _is_act1_complete and _act1_complete_overlay != null and _act1_complete_overlay.visible:
		_act1_complete_overlay.focus_primary_button()
		return
	if _is_perk_draft and _perk_draft_overlay != null and _perk_draft_overlay.visible:
		_perk_draft_overlay.focus_first_button()
		return
	if _upgrade_panel != null and _upgrade_panel.visible:
		_upgrade_panel.focus_first_interactive()
		return
	var target_btn: Button = null
	if _strike_affordable:
		target_btn = _fire_beam_button
	elif _runs_remaining > 0:
		target_btn = _launch_run_button
	elif _blackout_overlay != null and _blackout_overlay.visible:
		target_btn = _blackout_overlay.get_primary_button()
	elif _upgrades_button != null and not _upgrades_button.disabled:
		target_btn = _upgrades_button
	if target_btn != null and not target_btn.disabled:
		target_btn.grab_focus()


func _mark_input_handled() -> void:
	var vp: Viewport = get_viewport()
	if vp != null:
		vp.set_input_as_handled()


func _sync_controls() -> void:
	var active: bool = _is_station_interactable()
	var fire_enabled: bool = active and _strike_affordable
	var turbo_active: bool = active and _turbo_unlocked
	var launch_enabled: bool = active and _runs_remaining > 0
	if _upgrades_button != null:
		_upgrades_button.disabled = not active
		if not active:
			_upgrades_button.release_focus()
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
		_launch_run_button.disabled = not launch_enabled
		if not launch_enabled:
			_launch_run_button.release_focus()
	if _settings_button != null:
		var settings_enabled: bool = _is_visible_state and not _is_paused and not _is_striking
		_settings_button.disabled = not settings_enabled
		if not settings_enabled:
			_settings_button.release_focus()
	if _upgrade_panel != null:
		_upgrade_panel.set_interaction_state(_is_paused, _is_striking)
	if _blackout_overlay != null:
		_blackout_overlay.set_interaction_state(_is_paused, _is_striking)
	if _perk_draft_overlay != null:
		_perk_draft_overlay.set_paused(_is_paused)
	if _act1_complete_overlay != null:
		_act1_complete_overlay.set_paused(_is_paused)
	if not active and not _is_perk_draft and not _is_act1_complete:
		_release_station_focus()


func _sync_blackout_overlay() -> void:
	if _blackout_overlay == null:
		return
	var panel_open: bool = _upgrade_panel != null and _upgrade_panel.visible
	_blackout_overlay.configure_state(
		_deadline_reached and not panel_open and not _is_perk_draft and not _is_act1_complete,
		_quota_paid,
		_quota_target,
		_strike_affordable,
		_offer_extra_run_ad,
		_is_paused,
		_is_striking,
		_last_chance_credit
	)


func _is_station_interactable() -> bool:
	return _is_visible_state and not _is_paused and not _is_striking and not _is_perk_draft and not _is_act1_complete


func _can_charge_fire() -> bool:
	return _is_station_interactable() and _strike_affordable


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
		elif _strike_credit > _strike_cost:
			_fire_beam_button.text = "FIRE %d (->%d)" % [_strike_cost, _strike_credit]
		else:
			_fire_beam_button.text = "HOLD TO FIRE (%d)" % _strike_cost


func _update_strikes_ui() -> void:
	if _strikes_label != null:
		_strikes_label.text = "STRIKES: %d" % _strikes_fired
	if _turbo_toggle_button != null:
		if not _turbo_unlocked:
			var req_strikes: int = UpgradeCatalog.TURBO_UNLOCK_STRIKE_COUNT
			_turbo_toggle_button.text = "TURBO (%d/%d)" % [mini(_strikes_fired, req_strikes), req_strikes]
		elif _turbo_enabled:
			_turbo_toggle_button.text = "TURBO: ON"
		else:
			_turbo_toggle_button.text = "TURBO: OFF"


func _on_fire_button_down() -> void:
	if not _can_charge_fire():
		return
	if not _is_holding_fire():
		_fired_this_hold = false
	_fire_button_down = true


func _on_fire_button_up() -> void:
	_fire_button_down = false
	if not _is_holding_fire():
		_fired_this_hold = false
		_reset_charge()


func _on_fire_button_mouse_exited() -> void:
	if _fire_button_down and _fire_touch_indices.is_empty():
		_fired_this_hold = false
		_reset_charge()


func _on_turbo_toggled(toggled_on: bool) -> void:
	if not _turbo_unlocked or not _is_station_interactable():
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
	strike_sequence_finished.emit()


func _release_station_focus() -> void:
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var owner_ctrl: Control = vp.gui_get_focus_owner()
	if owner_ctrl != null and _station_root != null and _station_root.is_ancestor_of(owner_ctrl):
		owner_ctrl.release_focus()


func _on_launch_run_pressed() -> void:
	if not _is_station_interactable() or _runs_remaining <= 0:
		return
	close_upgrade_panel(false)
	launch_run_requested.emit()


func _on_settings_button_pressed() -> void:
	if not _is_visible_state or _is_paused or _is_striking:
		return
	settings_requested.emit()


func _on_upgrades_button_pressed() -> void:
	if not _is_station_interactable():
		return
	if _upgrade_panel != null and _upgrade_panel.visible:
		close_upgrade_panel(true)
	else:
		open_upgrade_panel()


func _on_upgrade_panel_close_requested() -> void:
	close_upgrade_panel(true)


func _on_upgrade_panel_purchase_requested(upgrade_id: String) -> void:
	upgrade_purchase_requested.emit(upgrade_id)


func _on_blackout_extra_run_ad_requested() -> void:
	extra_run_ad_requested.emit()


func _on_blackout_requested() -> void:
	close_upgrade_panel(false)
	blackout_requested.emit()


func _on_perk_draft_selected_requested(perk_id: String) -> void:
	if _is_paused or not _is_perk_draft:
		return
	perk_selected_requested.emit(perk_id)


func _on_act1_continue_endless_requested() -> void:
	if _is_paused or not _is_act1_complete:
		return
	continue_endless_requested.emit()


func _on_act1_new_cycle_requested() -> void:
	if _is_paused or not _is_act1_complete:
		return
	new_cycle_requested.emit()


func _on_act1_steam_link_requested() -> void:
	if _is_paused or not _is_act1_complete:
		return
	steam_link_requested.emit()


func _apply_station_visuals() -> void:
	if _station_sprite != null:
		_station_sprite.texture = AssetAtlas.get_world_region("station_aether_relay")
		_station_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _fire_beam_button != null:
		_fire_beam_button.icon = AssetAtlas.get_ui_region("icon_orbital_beam")
		_fire_beam_button.expand_icon = true
		_fire_beam_button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_fire_beam_button.custom_minimum_size.x = 216.0
	if _turbo_toggle_button != null:
		_turbo_toggle_button.icon = AssetAtlas.get_ui_region("icon_turbo")
		_turbo_toggle_button.expand_icon = true
		_turbo_toggle_button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_turbo_toggle_button.custom_minimum_size.x = 152.0
	if _launch_run_button != null:
		_launch_run_button.icon = AssetAtlas.get_ui_region("icon_star_shard")
		_launch_run_button.expand_icon = true
		_launch_run_button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_launch_run_button.custom_minimum_size.x = 156.0
	if _settings_button != null:
		_settings_button.icon = AssetAtlas.get_ui_region("icon_settings")
		_settings_button.expand_icon = true
		_settings_button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_settings_button.custom_minimum_size.x = 80.0
	_prepend_station_icon(_aether_label, "icon_aether", 16.0)
	_prepend_station_icon(_legacy_label, "icon_legacy", 16.0)


func _prepend_station_icon(label: Label, icon_id: String, icon_px: float) -> void:
	if label == null:
		return
	var parent_node: Node = label.get_parent()
	if not (parent_node is PanelContainer) or parent_node.get_node_or_null("IconRow_" + icon_id) != null:
		return
	var tex: AtlasTexture = AssetAtlas.get_ui_region(icon_id)
	if tex == null:
		return
	var hbox := HBoxContainer.new()
	hbox.name = "IconRow_" + icon_id
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 3)
	var icon := TextureRect.new()
	icon.name = "Icon_" + icon_id
	icon.texture = tex
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(icon_px, icon_px)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var idx: int = label.get_index()
	parent_node.remove_child(label)
	hbox.add_child(icon)
	hbox.add_child(label)
	parent_node.add_child(hbox)
	parent_node.move_child(hbox, idx)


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
