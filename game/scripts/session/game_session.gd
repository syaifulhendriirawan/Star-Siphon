class_name GameSession
extends Node
## Top-level game coordinator for Star-Siphon (Working Title).
## Boots directly into a playable Siphon Run without long tutorial walls and
## bridges run lifecycle signals to PlatformServices.

enum State {
	TITLE,
	SIPHON_RUN,
	STATION_HUB,
	ORBITAL_STRIKE,
	PERK_DRAFT,
	BLACKOUT,
	ACT1_COMPLETE,
}

signal state_changed(new_state: State)
signal run_started()
signal run_completed(result: SiphonRunResult)
signal aether_energy_changed(total: int)
signal legacy_points_changed(total: int)
signal quota_changed(quota_index: int, quota_paid: int, quota_target: int, runs_remaining: int)
signal quota_paid_completed(quota_index: int, legacy_gained: int)
signal perk_draft_opened(options: Array[String], pending_count: int)
signal perk_selected(perk_id: String, stacks: int)
signal biome_discovered(biome_id: String)
signal upgrade_purchased(upgrade_id: String, new_level: int)
signal blackout_triggered()
signal act1_completed()
signal new_cycle_started()
signal narrative_beat_triggered(beat_id: String, line_text: String)
signal orbital_strike_completed(
	energy_spent: int,
	restoration: float,
	depletion: float,
	strikes_fired: int
)
signal planet_progress_changed(restoration: float, depletion: float)

const TURBO_UNLOCK_STRIKE_COUNT: int = UpgradeCatalog.TURBO_UNLOCK_STRIKE_COUNT
# Working-title placeholder; replace with final Steam store URL after registration.
const STEAM_PAGE_URL: String = "https://store.steampowered.com/"

@export var orbital_strike_cost: int = UpgradeCatalog.DEFAULT_STRIKE_COST

@onready var _arena: SiphonRunArena = $SiphonRunArena
@onready var _station_hub: StationHub = $StationHub
@onready var _narrative_toast: NarrativeToast = $NarrativeToast
@onready var _hud: SiphonRunHud = $SiphonRunHud
@onready var _settings_overlay: SettingsOverlay = $SettingsOverlay

var _state: State = State.TITLE
var _economy := EconomyState.new()
var _last_run_result: SiphonRunResult = null
var _last_aether_gained: int = 0
var _last_emergency_warp_bonus: int = 0
var _pending_strike: Dictionary = {}
var _deferred_toast_beat_id: String = ""
var _game_ready_notified: bool = false
var _gameplay_session_notified: bool = false
var _platform_paused: bool = false
var _ad_active: bool = false
var _settings_open: bool = false
var _settings_dirty: bool = false
var _settings_previous_focus: Control = null
var _save_blocked_newer_schema: bool = false
var _services: PlatformServicesNode = null


func _ready() -> void:
	_services = _resolve_platform_services()
	_connect_signals()
	_sync_device_type()
	_sync_audio_mute()
	_apply_economy_modifiers()
	call_deferred("_begin_initial_boot")


func _exit_tree() -> void:
	if _services != null:
		if _services.pause_changed.is_connected(_on_platform_pause_changed):
			_services.pause_changed.disconnect(_on_platform_pause_changed)
		if _services.audio_enabled_changed.is_connected(_on_platform_audio_enabled_changed):
			_services.audio_enabled_changed.disconnect(_on_platform_audio_enabled_changed)
		if _services.ad_state_changed.is_connected(_on_platform_ad_state_changed):
			_services.ad_state_changed.disconnect(_on_platform_ad_state_changed)
	if AudioServer.get_bus_count() > 0:
		AudioServer.set_bus_volume_db(0, 0.0)
		AudioServer.set_bus_mute(0, false)


func start_siphon_run(duration_override: float = -1.0) -> void:
	if _is_run_launch_blocked():
		return
	if _economy.runs_remaining <= 0:
		return
	_notify_game_ready_once()
	_sync_device_type()
	_apply_economy_modifiers()
	_set_state(State.SIPHON_RUN)
	if _station_hub != null:
		_station_hub.hide_station()
	_hud.show_active_run()
	if _narrative_toast != null:
		_narrative_toast.set_layout_context(false)
	_arena.visible = true
	_arena.set_nebula_depletion(_economy.nebula_depletion)
	_arena.start_run(duration_override)
	_arena.set_paused(_is_gameplay_suspended())
	_hud.set_paused_visible(_is_platform_or_ad_suspended())
	_hud.set_modal_blocked(_is_gameplay_suspended())
	if not _is_gameplay_suspended():
		_notify_gameplay_start_if_needed()
	_trigger_narrative_beat(NarrativeCatalog.BEAT_RUN_START)
	_flush_deferred_toast()
	run_started.emit()


func get_aether_energy() -> int:
	return _economy.aether_energy


func get_legacy_points() -> int:
	return _economy.legacy_points


func get_quota_index() -> int:
	return _economy.quota_index


func get_quota_paid() -> int:
	return _economy.quota_paid


func get_quota_target() -> int:
	return _economy.quota_target


func get_runs_remaining() -> int:
	return _economy.runs_remaining


func get_pending_perk_drafts() -> int:
	return _economy.pending_perk_drafts


func get_current_draft_options() -> Array[String]:
	return _economy.current_draft_options.duplicate()


func get_perk_stacks(perk_id: String) -> int:
	return _economy.get_perk_stacks(perk_id)


func get_discovered_biomes() -> Array[String]:
	return _economy.discovered_biomes.duplicate()


func select_perk(perk_id: String) -> bool:
	if _state != State.PERK_DRAFT or _is_gameplay_suspended():
		return false
	var res: Dictionary = _economy.apply_perk_choice(perk_id)
	if not bool(res["accepted"]):
		return false
	_apply_economy_modifiers()
	perk_selected.emit(perk_id, int(res["stacks"]))
	if bool(res["newly_discovered"]):
		biome_discovered.emit(str(res["biome_id"]))
		if _economy.discovered_biomes.size() == 1:
			_trigger_narrative_beat(NarrativeCatalog.BEAT_FIRST_BIOME, true, false)
	if _economy.pending_perk_drafts > 0:
		_open_next_perk_draft(true)
	else:
		_set_state(State.STATION_HUB)
		if _station_hub != null:
			_station_hub.close_perk_draft(false)
		_sync_station_full_ui()
		_sync_toast_modal_visibility()
		if _station_hub != null:
			_station_hub.focus_current_primary()
	save_progress()
	return true


func is_extra_run_ad_used() -> bool:
	return _economy.extra_run_ad_used


func is_deadline_reached() -> bool:
	return _economy.is_deadline_reached()


func can_offer_extra_run_ad() -> bool:
	if not _economy.is_deadline_reached() or _economy.extra_run_ad_used:
		return false
	return _services != null and _services.is_rewarded_supported()


func request_extra_run_ad() -> bool:
	if not _is_station_interactable():
		return false
	if not can_offer_extra_run_ad():
		return false
	var rewarded: bool = _services.show_rewarded("extra_run")
	if not rewarded:
		return false
	_economy.runs_remaining += 1
	_economy.extra_run_ad_used = true
	_sync_station_economy_ui()
	_sync_toast_modal_visibility()
	if _station_hub != null:
		_station_hub.focus_current_primary()
	save_progress()
	_emit_quota_changed()
	return true


func trigger_blackout() -> bool:
	if not _is_station_interactable():
		return false
	if not _economy.is_deadline_reached():
		return false
	_perform_cycle_reset(true)
	return true


func save_progress() -> bool:
	if _services == null or _save_blocked_newer_schema:
		return false
	if not _pending_strike.is_empty() and not bool(_pending_strike.get("committed", false)):
		return false
	var payload: String = JSON.stringify(_economy.to_save_dict())
	var saved_ok: bool = _services.save_data(payload)
	if not saved_ok:
		push_warning("GameSession: failed to persist progress via PlatformServices")
	return saved_ok


func export_save_snapshot() -> Dictionary:
	return _economy.to_save_dict()


func is_external_links_allowed() -> bool:
	return _services != null and _services.is_external_links_allowed()


func continue_endless() -> bool:
	if _state != State.ACT1_COMPLETE or _is_gameplay_suspended():
		return false
	_economy.start_endless_mode()
	if _station_hub != null:
		_station_hub.close_act1_complete(false)
	if _economy.pending_perk_drafts > 0:
		_open_next_perk_draft(true)
	else:
		_set_state(State.STATION_HUB)
		_sync_station_full_ui()
		_sync_toast_modal_visibility()
		if _station_hub != null:
			_station_hub.focus_current_primary()
	save_progress()
	return true


func start_new_cycle() -> bool:
	if _state != State.ACT1_COMPLETE or _is_gameplay_suspended():
		return false
	_perform_cycle_reset(false)
	return true


func _perform_cycle_reset(is_blackout: bool) -> void:
	if is_blackout:
		_set_state(State.BLACKOUT)
		_economy.reset_cycle_for_blackout()
	else:
		_economy.start_new_cycle()
	_deferred_toast_beat_id = ""
	if _narrative_toast != null:
		_narrative_toast.hide_toast()
	_last_run_result = null
	_last_aether_gained = 0
	_last_emergency_warp_bonus = 0
	_apply_economy_modifiers()
	if _arena != null:
		_arena.set_nebula_depletion(0.0)
	if _station_hub != null:
		if not is_blackout:
			_station_hub.close_act1_complete(false)
		_station_hub.set_last_run_receipt(null, 0)
		_station_hub.close_upgrade_panel(false)
	_sync_station_full_ui()
	aether_energy_changed.emit(_economy.aether_energy)
	legacy_points_changed.emit(_economy.legacy_points)
	planet_progress_changed.emit(0.0, 0.0)
	_emit_quota_changed()
	if is_blackout:
		blackout_triggered.emit()
	else:
		new_cycle_started.emit()
	_set_state(State.STATION_HUB)
	if _station_hub != null:
		_station_hub.focus_current_primary()
	save_progress()


func open_steam_page() -> bool:
	if _state != State.ACT1_COMPLETE or _is_gameplay_suspended():
		return false
	if _services == null or not _services.is_external_links_allowed():
		return false
	return _services.open_external_url(STEAM_PAGE_URL)


func import_save_snapshot(data: Dictionary) -> bool:
	if not _economy.from_save_dict(data):
		return false
	_save_blocked_newer_schema = false
	_settings_dirty = false
	_apply_economy_modifiers()
	if _settings_open:
		_sync_settings_overlay_values()
	if _arena != null:
		_arena.set_nebula_depletion(_economy.nebula_depletion)
	_sync_station_full_ui()
	if _economy.pending_act1_complete and _state in [State.TITLE, State.SIPHON_RUN, State.STATION_HUB, State.PERK_DRAFT, State.ACT1_COMPLETE]:
		_ensure_station_open_for_import()
		_open_act1_complete()
	elif not _economy.pending_act1_complete and _state == State.ACT1_COMPLETE:
		if _station_hub != null:
			_station_hub.close_act1_complete(false)
		if _economy.pending_perk_drafts > 0:
			_open_next_perk_draft(false)
		else:
			_set_state(State.STATION_HUB)
			if _station_hub != null:
				_station_hub.focus_current_primary()
	elif _economy.pending_perk_drafts > 0 and _state in [State.TITLE, State.SIPHON_RUN, State.STATION_HUB, State.PERK_DRAFT]:
		_ensure_station_open_for_import()
		_open_next_perk_draft(false)
	elif _economy.pending_perk_drafts <= 0 and _state == State.PERK_DRAFT:
		_set_state(State.STATION_HUB)
		if _station_hub != null:
			_station_hub.close_perk_draft(true)
	_sync_toast_modal_visibility()
	return true


func _ensure_station_open_for_import() -> void:
	if _state != State.TITLE and _state != State.SIPHON_RUN:
		return
	if _arena != null:
		_arena.set_paused(true)
		_arena.visible = false
	if _hud != null:
		_hud.show_station_mode()
	if _narrative_toast != null:
		_narrative_toast.set_layout_context(true)
	_notify_gameplay_stop_if_needed()
	if _station_hub != null:
		_station_hub.open_station(
			_economy.aether_energy,
			null,
			0,
			_is_gameplay_suspended(),
			get_orbital_strike_cost(),
			_economy.strikes_fired_count,
			_economy.turbo_strike_unlocked,
			is_turbo_strike_enabled(),
			_economy.planet_restoration,
			_economy.nebula_depletion,
			can_afford_orbital_strike()
		)
		_sync_station_economy_ui()


func get_orbital_strike_cost() -> int:
	return _economy.get_effective_strike_cost(orbital_strike_cost)


func can_afford_orbital_strike(energy_amount: int = -1) -> bool:
	var projection: Dictionary = _economy.project_orbital_strike(energy_amount, orbital_strike_cost)
	return bool(projection["valid"])


func get_upgrade_level(upgrade_id: String) -> int:
	return _economy.get_upgrade_level(upgrade_id)


func can_purchase_upgrade(upgrade_id: String) -> bool:
	if not _is_station_interactable():
		return false
	return _economy.can_purchase_upgrade(upgrade_id)


func purchase_upgrade(upgrade_id: String) -> bool:
	if not _is_station_interactable():
		return false
	var def: UpgradeCatalog.UpgradeDef = UpgradeCatalog.get_upgrade_def(upgrade_id)
	if def == null:
		return false
	if not _economy.purchase_upgrade(upgrade_id):
		return false
	_apply_economy_modifiers()
	var new_level: int = _economy.get_upgrade_level(upgrade_id)
	if _station_hub != null:
		_station_hub.set_aether_energy(_economy.aether_energy)
		_station_hub.set_strike_cost(get_orbital_strike_cost())
		_station_hub.set_strike_affordable(can_afford_orbital_strike())
		_sync_station_economy_ui()
	if def.currency == UpgradeCatalog.CURRENCY_LEGACY:
		legacy_points_changed.emit(_economy.legacy_points)
	else:
		aether_energy_changed.emit(_economy.aether_energy)
	save_progress()
	upgrade_purchased.emit(upgrade_id, new_level)
	return true


func fire_orbital_strike(energy_amount: int = -1) -> bool:
	if not _is_station_interactable():
		return false
	var projection: Dictionary = _economy.project_orbital_strike(energy_amount, orbital_strike_cost)
	if not bool(projection["valid"]):
		return false
	var spend: int = int(projection["spend"])
	var credit: int = int(projection["credit"])
	var target_rest: float = float(projection["target_restoration"])
	var target_depl: float = float(projection["target_depletion"])
	var will_complete_act1: bool = _economy.would_complete_quota(credit, UpgradeCatalog.ACT1_QUOTA_COUNT)
	_economy.aether_energy -= spend
	aether_energy_changed.emit(_economy.aether_energy)
	_pending_strike = {
		"energy": spend,
		"credit": credit,
		"target_restoration": target_rest,
		"target_depletion": target_depl,
		"committed": false,
	}
	if _station_hub != null:
		_station_hub.set_aether_energy(_economy.aether_energy)
		_set_state(State.ORBITAL_STRIKE)
		var started: bool = _station_hub.play_orbital_strike(
			_economy.planet_restoration,
			_economy.nebula_depletion,
			target_rest,
			target_depl,
			is_turbo_strike_enabled(),
			will_complete_act1
		)
		if not started:
			_commit_orbital_strike(spend, credit, target_rest, target_depl)
			_pending_strike.clear()
			_route_post_strike_state()
			save_progress()
		return true
	_commit_orbital_strike(spend, credit, target_rest, target_depl)
	_pending_strike.clear()
	_route_post_strike_state()
	save_progress()
	return true


func get_planet_restoration() -> float:
	return _economy.planet_restoration


func get_nebula_depletion() -> float:
	return _economy.nebula_depletion


func get_strikes_fired_count() -> int:
	return _economy.strikes_fired_count


func is_turbo_strike_unlocked() -> bool:
	return _economy.turbo_strike_unlocked


func is_turbo_strike_enabled() -> bool:
	return _economy.turbo_strike_unlocked and _economy.turbo_strike_enabled


func set_turbo_strike_enabled(enabled: bool) -> void:
	if _is_run_launch_blocked():
		return
	_apply_turbo_strike_enabled(enabled)


func set_turbo_strike_from_settings(enabled: bool) -> void:
	if not _settings_open or _is_platform_or_ad_suspended() or _state == State.ORBITAL_STRIKE:
		return
	_apply_turbo_strike_enabled(enabled)


func _apply_turbo_strike_enabled(enabled: bool) -> void:
	if not _economy.turbo_strike_unlocked:
		_economy.turbo_strike_enabled = false
		_sync_settings_overlay_values()
		return
	var changed: bool = _economy.turbo_strike_enabled != enabled or _economy.settings_turbo_strike != enabled
	_economy.settings_turbo_strike = enabled
	_economy.turbo_strike_enabled = enabled
	if _station_hub != null:
		_station_hub.set_strikes_state(
			_economy.strikes_fired_count,
			_economy.turbo_strike_unlocked,
			_economy.turbo_strike_enabled
		)
	_sync_settings_overlay_values()
	if changed:
		save_progress()


func open_settings() -> bool:
	if _state == State.TITLE or _state == State.ORBITAL_STRIKE or _is_platform_or_ad_suspended() or _settings_open:
		return false
	var was_suspended: bool = _is_gameplay_suspended()
	var vp: Viewport = get_viewport()
	_settings_previous_focus = vp.gui_get_focus_owner() if vp != null else null
	_settings_open = true
	_settings_dirty = false
	_sync_settings_overlay_values()
	_sync_toast_modal_visibility()
	_sync_suspension_state(was_suspended)
	if _settings_overlay != null:
		_settings_overlay.open_overlay(false)
	return true


func close_settings() -> bool:
	if not _settings_open:
		return false
	var was_suspended: bool = _is_gameplay_suspended()
	var prev_focus: Control = _settings_previous_focus
	_settings_previous_focus = null
	_settings_open = false
	if _settings_overlay != null:
		_settings_overlay.close_overlay()
	if _settings_dirty:
		_settings_dirty = false
		save_progress()
	_sync_suspension_state(was_suspended)
	_sync_toast_modal_visibility()
	if (
		prev_focus != null
		and is_instance_valid(prev_focus)
		and prev_focus.is_inside_tree()
		and prev_focus.is_visible_in_tree()
	):
		if not (prev_focus is BaseButton and (prev_focus as BaseButton).disabled):
			prev_focus.grab_focus()
	return true


func is_settings_open() -> bool:
	return _settings_open


func get_settings_overlay() -> SettingsOverlay:
	return _settings_overlay


func get_shard_to_aether_ratio() -> float:
	return _economy.get_effective_shard_to_aether_ratio()


func get_last_aether_gained() -> int:
	return _last_aether_gained


func get_last_emergency_warp_bonus() -> int:
	return _last_emergency_warp_bonus


func get_station_hub() -> StationHub:
	return _station_hub


func get_economy_state() -> EconomyState:
	return _economy


func request_manual_warp() -> void:
	if _state != State.SIPHON_RUN or _is_gameplay_suspended():
		return
	_arena.warp_out(SiphonRunResult.EndReason.MANUAL_WARP)


func get_state() -> State:
	return _state


func is_platform_paused() -> bool:
	return _platform_paused


func is_ad_active() -> bool:
	return _ad_active


static func linear_volume_to_db(linear: float) -> float:
	var clamped: float = clampf(linear, 0.0, 1.0)
	if clamped <= 0.0001:
		return -80.0
	return maxf(-80.0, linear_to_db(clamped))


func _commit_setting_change(changed: bool, persist: bool) -> void:
	if persist and (changed or _settings_dirty):
		_settings_dirty = false
		save_progress()
	elif changed:
		_settings_dirty = true


func set_shake_scale(scale_value: float, persist: bool = true) -> void:
	var clamped: float = clampf(scale_value, 0.0, 1.0)
	var changed: bool = not is_equal_approx(_economy.settings_shake_scale, clamped)
	_economy.settings_shake_scale = clamped
	if _arena != null:
		_arena.set_shake_scale(clamped)
	if _station_hub != null:
		_station_hub.set_accessibility(clamped, _economy.settings_reduced_flash)
	_commit_setting_change(changed, persist)


func set_reduced_flash(enabled: bool, persist: bool = true) -> void:
	var changed: bool = _economy.settings_reduced_flash != enabled
	_economy.settings_reduced_flash = enabled
	if _arena != null:
		_arena.set_reduced_flash(enabled)
	if _station_hub != null:
		_station_hub.set_accessibility(_economy.settings_shake_scale, enabled)
	_commit_setting_change(changed, persist)


func set_master_volume(volume: float, persist: bool = true) -> void:
	var clamped: float = clampf(volume, 0.0, 1.0)
	var changed: bool = not is_equal_approx(_economy.settings_master_volume, clamped)
	_economy.settings_master_volume = clamped
	_sync_audio_mute()
	_commit_setting_change(changed, persist)


func set_muted(muted: bool, persist: bool = true) -> void:
	var changed: bool = _economy.settings_muted != muted
	_economy.settings_muted = muted
	_sync_audio_mute()
	_commit_setting_change(changed, persist)


func is_audio_suppressed() -> bool:
	return (
		_platform_paused
		or _ad_active
		or _economy.settings_muted
		or _economy.settings_master_volume <= 0.0001
		or (_services != null and not _services.is_audio_enabled())
	)


func _is_platform_or_ad_suspended() -> bool:
	return _platform_paused or _ad_active


func _is_gameplay_suspended() -> bool:
	return _platform_paused or _ad_active or _settings_open


func _is_station_interactable() -> bool:
	return _state == State.STATION_HUB and not _is_gameplay_suspended()


func _is_run_launch_blocked() -> bool:
	return _state in [State.ORBITAL_STRIKE, State.PERK_DRAFT, State.ACT1_COMPLETE] or _is_gameplay_suspended()


func _is_toast_blocked_by_modal() -> bool:
	if _state in [State.PERK_DRAFT, State.BLACKOUT, State.ACT1_COMPLETE]:
		return true
	if _state == State.ORBITAL_STRIKE and (
		_economy.pending_perk_drafts > 0
		or _economy.pending_act1_complete
		or _economy.is_deadline_reached()
	):
		return true
	if _state == State.STATION_HUB and _economy.is_deadline_reached():
		return true
	return false


func get_last_run_result() -> SiphonRunResult:
	return _last_run_result


func get_arena() -> SiphonRunArena:
	return _arena


func get_hud() -> SiphonRunHud:
	return _hud


func get_narrative_toast() -> NarrativeToast:
	return _narrative_toast


func _resolve_platform_services() -> PlatformServicesNode:
	var tree: SceneTree = get_tree()
	if tree == null:
		return null
	return tree.root.get_node_or_null("PlatformServices") as PlatformServicesNode


func _begin_initial_boot() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	_sync_device_type()
	_notify_game_ready_once()
	if _state != State.TITLE:
		return
	var loaded: bool = _load_progress_from_platform()
	if loaded and _state == State.TITLE and _economy.has_station_progress():
		_ensure_station_open_for_import()
		_set_state(State.STATION_HUB)
		_sync_station_full_ui()
		_sync_toast_modal_visibility()
		if _station_hub != null:
			_station_hub.focus_current_primary()
		return
	if _state == State.TITLE:
		start_siphon_run()


func _load_progress_from_platform() -> bool:
	if _services == null:
		return false
	var raw: String = _services.load_data()
	if raw.strip_edges().is_empty():
		return false
	var parser := JSON.new()
	if parser.parse(raw) != OK or not (parser.data is Dictionary):
		if _looks_like_newer_schema_payload(raw):
			_save_blocked_newer_schema = true
		print("GameSession: ignoring invalid persisted save payload")
		return false
	if not import_save_snapshot(parser.data as Dictionary):
		_save_blocked_newer_schema = true
		print("GameSession: refused incompatible persisted save schema")
		return false
	return true


func _looks_like_newer_schema_payload(raw: String) -> bool:
	var regex := RegEx.new()
	if regex.compile("\"schema_version\"\\s*:\\s*(-?[0-9]+(?:\\.[0-9]+)?)") != OK:
		return false
	var found: RegExMatch = regex.search(raw)
	if found == null:
		return false
	return float(found.get_string(1)) > float(EconomyState.SAVE_SCHEMA_VERSION)


func _sync_device_type() -> void:
	var device_type: String = _services.get_device_type() if _services != null else "desktop"
	if _hud != null:
		_hud.set_device_type(device_type)
	if _arena != null:
		_arena.set_device_type(device_type)


func _apply_economy_modifiers() -> void:
	if _arena != null:
		_arena.run_duration = _economy.get_effective_run_duration()
		_arena.crystal_forest_stacks = _economy.get_perk_stacks(PerkCatalog.ID_CRYSTAL_FOREST)
		_arena.ion_aurora_stacks = _economy.get_perk_stacks(PerkCatalog.ID_ION_AURORA)
		_arena.overcharge_chain_stacks = _economy.get_perk_stacks(PerkCatalog.ID_OVERCHARGE_CHAIN)
		_arena.magnetic_surge_stacks = _economy.get_perk_stacks(PerkCatalog.ID_MAGNETIC_SURGE)
		var vent_stacks: int = _economy.get_perk_stacks(PerkCatalog.ID_SHOCKWAVE_VENT)
		var rig: MiningRig = _arena.get_mining_rig()
		if rig != null:
			rig.base_laser_dps = _economy.get_effective_laser_dps()
			rig.bonus_laser_width = _economy.get_effective_laser_width_bonus()
			rig.max_siphon_heat = _economy.get_effective_max_heat()
			rig.heat_cool_rate = _economy.get_effective_heat_cool_rate()
			rig.heat_vent_radius_multiplier = PerkCatalog.get_shockwave_vent_radius_mult(vent_stacks)
			rig.heat_vent_damage_multiplier = PerkCatalog.get_shockwave_vent_damage_mult(vent_stacks)
			rig.magnetic_surge_active = _arena.magnetic_surge_stacks > 0
			rig.max_shield = _economy.get_effective_max_shield()
			rig.base_magnet_radius = _economy.get_effective_magnet_radius()
			rig.boost_dps_multiplier = _economy.get_effective_boost_dps_mult()
			rig.boost_range_multiplier = _economy.get_effective_boost_range_mult()
	if _station_hub != null:
		var cf_active: float = 1.0 if _economy.has_biome_active(PerkCatalog.BIOME_CRYSTAL_FOREST) else 0.0
		var ia_active: float = 1.0 if _economy.has_biome_active(PerkCatalog.BIOME_ION_AURORA) else 0.0
		_station_hub.set_biome_visuals(cf_active, ia_active)
		_station_hub.set_accessibility(_economy.settings_shake_scale, _economy.settings_reduced_flash)
	if _arena != null:
		_arena.set_shake_scale(_economy.settings_shake_scale)
		_arena.set_reduced_flash(_economy.settings_reduced_flash)
	_sync_audio_mute()


func _connect_signals() -> void:
	_arena.star_shards_changed.connect(_on_arena_star_shards_changed)
	_arena.time_remaining_changed.connect(_on_arena_time_remaining_changed)
	_arena.siphon_heat_changed.connect(_on_arena_siphon_heat_changed)
	_arena.shield_changed.connect(_on_arena_shield_changed)
	_arena.run_finished.connect(_on_arena_run_finished)
	_hud.warp_requested.connect(request_manual_warp)
	_hud.settings_requested.connect(_on_settings_requested)
	_hud.boost_held_changed.connect(_on_hud_boost_held_changed)
	_hud.heat_vent_requested.connect(_on_hud_heat_vent_requested)
	if _settings_overlay != null:
		_settings_overlay.close_requested.connect(_on_settings_close_requested)
		_settings_overlay.shake_scale_changed.connect(_on_settings_shake_scale_changed)
		_settings_overlay.reduced_flash_toggled.connect(_on_settings_reduced_flash_toggled)
		_settings_overlay.master_volume_changed.connect(_on_settings_master_volume_changed)
		_settings_overlay.muted_toggled.connect(_on_settings_muted_toggled)
		_settings_overlay.turbo_strike_toggled.connect(_on_settings_turbo_toggled)
	if _station_hub != null:
		_station_hub.launch_run_requested.connect(_on_station_launch_run_requested)
		_station_hub.settings_requested.connect(_on_settings_requested)
		_station_hub.strike_fire_requested.connect(_on_station_strike_fire_requested)
		_station_hub.turbo_toggled.connect(_on_station_turbo_toggled)
		_station_hub.strike_impact_applied.connect(_on_station_strike_impact_applied)
		_station_hub.strike_sequence_finished.connect(_on_station_strike_finished)
		_station_hub.upgrade_purchase_requested.connect(_on_station_upgrade_purchase_requested)
		_station_hub.extra_run_ad_requested.connect(_on_station_extra_run_ad_requested)
		_station_hub.blackout_requested.connect(_on_station_blackout_requested)
		_station_hub.perk_selected_requested.connect(_on_station_perk_selected_requested)
		_station_hub.continue_endless_requested.connect(_on_station_continue_endless_requested)
		_station_hub.new_cycle_requested.connect(_on_station_new_cycle_requested)
		_station_hub.steam_link_requested.connect(_on_station_steam_link_requested)
	if _services != null:
		if not _services.pause_changed.is_connected(_on_platform_pause_changed):
			_services.pause_changed.connect(_on_platform_pause_changed)
		if not _services.audio_enabled_changed.is_connected(_on_platform_audio_enabled_changed):
			_services.audio_enabled_changed.connect(_on_platform_audio_enabled_changed)
		if not _services.ad_state_changed.is_connected(_on_platform_ad_state_changed):
			_services.ad_state_changed.connect(_on_platform_ad_state_changed)


func _notify_game_ready_once() -> void:
	if _game_ready_notified:
		return
	_game_ready_notified = true
	if _services != null:
		_services.notify_game_ready()


func _notify_gameplay_start_if_needed() -> void:
	if _gameplay_session_notified:
		return
	_gameplay_session_notified = true
	if _services != null:
		_services.notify_gameplay_start()


func _notify_gameplay_stop_if_needed() -> void:
	if not _gameplay_session_notified:
		return
	_gameplay_session_notified = false
	if _services != null:
		_services.notify_gameplay_stop()


func _set_state(new_state: State) -> void:
	if _state == new_state:
		return
	_state = new_state
	state_changed.emit(_state)


func _on_arena_star_shards_changed(total: int) -> void:
	_hud.set_star_shards(total)


func _on_arena_time_remaining_changed(remaining: float, total: float) -> void:
	_hud.set_time_remaining(remaining, total)


func _on_arena_siphon_heat_changed(
	current: float,
	max_heat: float,
	is_overheated: bool,
	overheat_remaining: float,
	can_vent: bool
) -> void:
	_hud.set_siphon_heat(current, max_heat, is_overheated, overheat_remaining, can_vent)


func _on_arena_shield_changed(current: float, max_shield: float) -> void:
	_hud.set_shield(current, max_shield)


func _on_hud_boost_held_changed(held: bool) -> void:
	if _state != State.SIPHON_RUN or _is_gameplay_suspended():
		_arena.set_mobile_boost_held(false)
		return
	_arena.set_mobile_boost_held(held)


func _on_hud_heat_vent_requested() -> void:
	if _state != State.SIPHON_RUN or _is_gameplay_suspended():
		return
	_arena.request_heat_vent()


func _on_arena_run_finished(result: SiphonRunResult) -> void:
	_last_run_result = result
	var base_gained: int = maxi(0, int(round(float(result.star_shards_collected) * get_shard_to_aether_ratio())))
	var emergency_bonus: int = (
		_economy.get_emergency_warp_bonus(base_gained)
		if result.end_reason == SiphonRunResult.EndReason.SHIELD_DEPLETED
		else 0
	)
	var gained: int = base_gained + emergency_bonus
	_last_emergency_warp_bonus = emergency_bonus
	_last_aether_gained = gained
	_economy.aether_energy += gained
	_economy.runs_remaining = maxi(0, _economy.runs_remaining - 1)
	_arena.set_paused(true)
	_arena.visible = false
	_hud.show_station_mode()
	if _narrative_toast != null:
		_narrative_toast.set_layout_context(true)
	_set_state(State.STATION_HUB)
	if _station_hub != null:
		_station_hub.open_station(
			_economy.aether_energy,
			result,
			gained,
			_is_gameplay_suspended(),
			get_orbital_strike_cost(),
			_economy.strikes_fired_count,
			_economy.turbo_strike_unlocked,
			is_turbo_strike_enabled(),
			_economy.planet_restoration,
			_economy.nebula_depletion,
			can_afford_orbital_strike(),
			emergency_bonus
		)
		_sync_station_economy_ui()
	_notify_gameplay_stop_if_needed()
	_sync_toast_modal_visibility()
	save_progress()
	aether_energy_changed.emit(_economy.aether_energy)
	_emit_quota_changed()
	run_completed.emit(result)


func _commit_orbital_strike(
	energy_spent: int,
	credit_amount: int,
	target_restoration: float,
	target_depletion: float
) -> void:
	_economy.planet_restoration = clampf(target_restoration, 0.0, 1.0)
	_economy.nebula_depletion = clampf(target_depletion, 0.0, 1.0)
	_economy.record_peak_restoration()
	_economy.strikes_fired_count += 1
	if _economy.strikes_fired_count >= TURBO_UNLOCK_STRIKE_COUNT:
		var was_unlocked: bool = _economy.turbo_strike_unlocked
		_economy.turbo_strike_unlocked = true
		if not was_unlocked:
			_economy.turbo_strike_enabled = _economy.settings_turbo_strike
	var completions: Array[Dictionary] = _economy.apply_quota_credit(credit_amount)
	if not completions.is_empty():
		_economy.pending_perk_drafts += completions.size()
	var newly_completed_act1: bool = false
	if not _economy.endless_mode:
		for entry: Dictionary in completions:
			if int(entry["quota_index"]) == UpgradeCatalog.ACT1_QUOTA_COUNT:
				newly_completed_act1 = _economy.mark_act1_quota_completed()
				break
	if _arena != null:
		_arena.set_nebula_depletion(_economy.nebula_depletion)
	_sync_station_full_ui()
	planet_progress_changed.emit(_economy.planet_restoration, _economy.nebula_depletion)
	_emit_quota_changed()
	if not completions.is_empty():
		legacy_points_changed.emit(_economy.legacy_points)
		for entry: Dictionary in completions:
			quota_paid_completed.emit(int(entry["quota_index"]), int(entry["legacy_gained"]))
	if newly_completed_act1:
		act1_completed.emit()
	if _economy.strikes_fired_count == 1:
		_trigger_narrative_beat(NarrativeCatalog.BEAT_FIRST_STRIKE, true, false)
	orbital_strike_completed.emit(
		energy_spent,
		_economy.planet_restoration,
		_economy.nebula_depletion,
		_economy.strikes_fired_count
	)


func _on_station_strike_impact_applied(target_restoration: float, target_depletion: float) -> void:
	if _pending_strike.is_empty() or bool(_pending_strike.get("committed", false)):
		return
	_pending_strike["committed"] = true
	_commit_orbital_strike(
		int(_pending_strike["energy"]),
		int(_pending_strike["credit"]),
		target_restoration,
		target_depletion
	)
	save_progress()


func _on_station_strike_finished() -> void:
	if not _pending_strike.is_empty() and not bool(_pending_strike.get("committed", false)):
		_pending_strike["committed"] = true
		_commit_orbital_strike(
			int(_pending_strike["energy"]),
			int(_pending_strike["credit"]),
			float(_pending_strike["target_restoration"]),
			float(_pending_strike["target_depletion"])
		)
	_pending_strike.clear()
	if _route_post_strike_state():
		save_progress()
		return
	if _station_hub != null:
		_station_hub.set_strike_cost(get_orbital_strike_cost(), _get_projected_strike_credit())
		_station_hub.set_strike_affordable(can_afford_orbital_strike())
		_sync_station_economy_ui()
		_station_hub.focus_current_primary()
	save_progress()


func _route_post_strike_state() -> bool:
	if _economy.pending_act1_complete:
		_open_act1_complete()
		return true
	if _economy.pending_perk_drafts > 0:
		_open_next_perk_draft(true)
		return true
	if _state == State.ORBITAL_STRIKE:
		_set_state(State.STATION_HUB)
	_sync_toast_modal_visibility()
	return false


func _open_act1_complete() -> void:
	_set_state(State.ACT1_COMPLETE)
	if _narrative_toast != null:
		_narrative_toast.hide_toast()
	_trigger_narrative_beat(NarrativeCatalog.BEAT_ACT1_COMPLETE, false, false)
	_sync_station_economy_ui()
	if _station_hub != null:
		_station_hub.open_act1_complete(
			_economy.planet_restoration,
			_economy.nebula_depletion,
			_economy.legacy_points,
			_economy.discovered_biomes.size(),
			_economy.pending_act1_is_repeat,
			is_external_links_allowed()
		)


func _trigger_narrative_beat(beat_id: String, show_toast: bool = true, persist_now: bool = true) -> bool:
	if not _economy.mark_narrative_seen(beat_id):
		return false
	var line_text: String = NarrativeCatalog.get_line(beat_id)
	if persist_now:
		save_progress()
	narrative_beat_triggered.emit(beat_id, line_text)
	if not show_toast or _narrative_toast == null:
		return true
	if _is_toast_blocked_by_modal():
		_deferred_toast_beat_id = beat_id
		_narrative_toast.hide_toast()
		return true
	_narrative_toast.set_layout_context(_state != State.SIPHON_RUN)
	_narrative_toast.set_temporarily_hidden(_settings_open)
	_narrative_toast.show_beat(beat_id, line_text, _is_gameplay_suspended())
	return true


func _sync_toast_modal_visibility() -> void:
	if _narrative_toast == null:
		return
	if _is_toast_blocked_by_modal():
		_narrative_toast.hide_toast()
		return
	_narrative_toast.set_temporarily_hidden(_settings_open)
	if not _settings_open and (_state == State.STATION_HUB or _state == State.SIPHON_RUN):
		_flush_deferred_toast()


func _flush_deferred_toast() -> void:
	if _deferred_toast_beat_id.is_empty() or _narrative_toast == null or _is_toast_blocked_by_modal():
		return
	var beat_id: String = _deferred_toast_beat_id
	_deferred_toast_beat_id = ""
	var line_text: String = NarrativeCatalog.get_line(beat_id)
	if line_text.is_empty():
		return
	_narrative_toast.set_layout_context(_state != State.SIPHON_RUN)
	_narrative_toast.show_beat(beat_id, line_text, _is_gameplay_suspended())


func _open_next_perk_draft(emit_opened: bool) -> void:
	var options: Array[String] = _economy.prepare_perk_draft()
	if options.is_empty():
		_economy.pending_perk_drafts = 0
		_set_state(State.STATION_HUB)
		_sync_station_full_ui()
		_sync_toast_modal_visibility()
		if _station_hub != null:
			_station_hub.focus_current_primary()
		return
	_set_state(State.PERK_DRAFT)
	_sync_toast_modal_visibility()
	_sync_station_economy_ui()
	if _station_hub != null:
		_station_hub.open_perk_draft(options.duplicate(), _economy.pending_perk_drafts, _economy)
	if emit_opened:
		perk_draft_opened.emit(options.duplicate(), _economy.pending_perk_drafts)


func _emit_quota_changed() -> void:
	quota_changed.emit(
		_economy.quota_index,
		_economy.quota_paid,
		_economy.quota_target,
		_economy.runs_remaining
	)


func _get_projected_strike_credit() -> int:
	var cost: int = get_orbital_strike_cost()
	var eff: float = _economy.get_quota_efficiency_mult()
	return maxi(cost, roundi(float(cost) * maxf(1.0, eff)))


func _sync_station_full_ui() -> void:
	if _station_hub == null:
		return
	_station_hub.set_aether_energy(_economy.aether_energy)
	_station_hub.set_strike_cost(get_orbital_strike_cost(), _get_projected_strike_credit())
	_station_hub.set_strikes_state(
		_economy.strikes_fired_count,
		_economy.turbo_strike_unlocked,
		is_turbo_strike_enabled()
	)
	_station_hub.set_progress_readout(_economy.planet_restoration, _economy.nebula_depletion)
	_station_hub.set_strike_affordable(can_afford_orbital_strike())
	_sync_station_economy_ui()


func _sync_station_economy_ui() -> void:
	if _station_hub == null:
		return
	var strike_proj: Dictionary = _economy.project_orbital_strike(-1, orbital_strike_cost)
	var strike_affordable: bool = bool(strike_proj["valid"])
	var strike_credit: int = int(strike_proj["credit"]) if strike_affordable else 0
	_station_hub.set_strike_cost(get_orbital_strike_cost(), _get_projected_strike_credit())
	_station_hub.set_legacy_points(_economy.legacy_points)
	_station_hub.set_quota_state(
		_economy.quota_index,
		_economy.quota_paid,
		_economy.quota_target,
		_economy.runs_remaining
	)
	_station_hub.set_deadline_state(
		_economy.is_deadline_reached(),
		strike_affordable,
		can_offer_extra_run_ad(),
		strike_credit
	)
	_station_hub.refresh_upgrade_panel(_economy)


func _on_station_upgrade_purchase_requested(upgrade_id: String) -> void:
	purchase_upgrade(upgrade_id)


func _on_station_extra_run_ad_requested() -> void:
	request_extra_run_ad()


func _on_station_blackout_requested() -> void:
	trigger_blackout()


func _on_station_perk_selected_requested(perk_id: String) -> void:
	select_perk(perk_id)


func _on_station_continue_endless_requested() -> void:
	continue_endless()


func _on_station_new_cycle_requested() -> void:
	start_new_cycle()


func _on_station_steam_link_requested() -> void:
	open_steam_page()


func _on_station_strike_fire_requested() -> void:
	fire_orbital_strike()


func _on_station_turbo_toggled(enabled: bool) -> void:
	set_turbo_strike_enabled(enabled)


func _on_station_launch_run_requested() -> void:
	if not _is_station_interactable():
		return
	if _economy.runs_remaining <= 0:
		return
	start_siphon_run()


func _on_platform_pause_changed(paused: bool) -> void:
	if _platform_paused == paused:
		return
	var was_suspended: bool = _is_gameplay_suspended()
	_platform_paused = paused
	if paused and _state != State.TITLE:
		if save_progress():
			_settings_dirty = false
	_sync_suspension_state(was_suspended)


func _on_platform_audio_enabled_changed(_enabled: bool) -> void:
	_sync_audio_mute()


func _on_platform_ad_state_changed(ad_type: String, ad_state: String) -> void:
	if ad_type != "rewarded" and ad_type != "interstitial":
		return
	var was_suspended: bool = _is_gameplay_suspended()
	if ad_state == "opened" or ad_state == "rewarded":
		_ad_active = true
	elif ad_state in ["closed", "failed", "cancelled"]:
		_ad_active = false
	else:
		return
	_sync_suspension_state(was_suspended)


func _sync_audio_mute() -> void:
	if AudioServer.get_bus_count() > 0:
		AudioServer.set_bus_volume_db(0, linear_volume_to_db(_economy.settings_master_volume))
		AudioServer.set_bus_mute(0, is_audio_suppressed())


func _sync_settings_overlay_values() -> void:
	if _settings_overlay == null:
		return
	_settings_overlay.sync_values(
		_economy.settings_shake_scale,
		_economy.settings_reduced_flash,
		_economy.settings_master_volume,
		_economy.settings_muted,
		_economy.turbo_strike_unlocked,
		is_turbo_strike_enabled(),
		_economy.strikes_fired_count
	)


func _on_settings_requested() -> void:
	open_settings()


func _on_settings_close_requested() -> void:
	close_settings()


func _on_settings_shake_scale_changed(value: float, persist: bool) -> void:
	set_shake_scale(value, persist)


func _on_settings_reduced_flash_toggled(enabled: bool) -> void:
	set_reduced_flash(enabled, true)


func _on_settings_master_volume_changed(value: float, persist: bool) -> void:
	set_master_volume(value, persist)


func _on_settings_muted_toggled(muted: bool) -> void:
	set_muted(muted, true)


func _on_settings_turbo_toggled(enabled: bool) -> void:
	set_turbo_strike_from_settings(enabled)


func _sync_suspension_state(was_suspended: bool) -> void:
	var suspended: bool = _is_gameplay_suspended()
	var portal_suspended: bool = _is_platform_or_ad_suspended()
	_sync_audio_mute()
	_arena.set_paused(suspended or _state != State.SIPHON_RUN)
	if _station_hub != null:
		_station_hub.set_paused(suspended)
	if _narrative_toast != null:
		_narrative_toast.set_paused(suspended)
	_hud.set_paused_visible(portal_suspended)
	_hud.set_modal_blocked(suspended)
	if _settings_overlay != null:
		_settings_overlay.set_suspended(portal_suspended)
	if _state == State.SIPHON_RUN and suspended != was_suspended:
		if suspended:
			_notify_gameplay_stop_if_needed()
		else:
			_notify_gameplay_start_if_needed()
