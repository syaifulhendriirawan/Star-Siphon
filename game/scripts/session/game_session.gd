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
	BLACKOUT,
}

signal state_changed(new_state: State)
signal run_started()
signal run_completed(result: SiphonRunResult)
signal aether_energy_changed(total: int)
signal legacy_points_changed(total: int)
signal quota_changed(quota_index: int, quota_paid: int, quota_target: int, runs_remaining: int)
signal quota_paid_completed(quota_index: int, legacy_gained: int)
signal upgrade_purchased(upgrade_id: String, new_level: int)
signal blackout_triggered()
signal orbital_strike_completed(
	energy_spent: int,
	restoration: float,
	depletion: float,
	strikes_fired: int
)
signal planet_progress_changed(restoration: float, depletion: float)

const TURBO_UNLOCK_STRIKE_COUNT: int = UpgradeCatalog.TURBO_UNLOCK_STRIKE_COUNT

@export var orbital_strike_cost: int = UpgradeCatalog.DEFAULT_STRIKE_COST

@onready var _arena: SiphonRunArena = $SiphonRunArena
@onready var _station_hub: StationHub = $StationHub
@onready var _hud: SiphonRunHud = $SiphonRunHud

var _state: State = State.TITLE
var _economy := EconomyState.new()
var _last_run_result: SiphonRunResult = null
var _last_aether_gained: int = 0
var _pending_strike_energy: int = 0
var _pending_strike_credit: int = 0
var _pending_strike_committed: bool = false
var _game_ready_notified: bool = false
var _gameplay_session_notified: bool = false
var _platform_paused: bool = false
var _ad_active: bool = false
var _services: PlatformServicesNode = null


func _ready() -> void:
	_services = _resolve_platform_services()
	_connect_signals()
	_sync_device_type()
	_apply_economy_modifiers()
	call_deferred("_begin_initial_boot")


func _exit_tree() -> void:
	if _services != null:
		if _services.pause_changed.is_connected(_on_platform_pause_changed):
			_services.pause_changed.disconnect(_on_platform_pause_changed)
		if _services.ad_state_changed.is_connected(_on_platform_ad_state_changed):
			_services.ad_state_changed.disconnect(_on_platform_ad_state_changed)


func start_siphon_run(duration_override: float = -1.0) -> void:
	if _state == State.ORBITAL_STRIKE or _is_gameplay_suspended():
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
	_arena.visible = true
	_arena.set_nebula_depletion(_economy.nebula_depletion)
	_arena.start_run(duration_override)
	_arena.set_paused(_is_gameplay_suspended())
	_hud.set_paused_visible(_is_gameplay_suspended())
	if not _is_gameplay_suspended():
		_notify_gameplay_start_if_needed()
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


func is_extra_run_ad_used() -> bool:
	return _economy.extra_run_ad_used


func is_deadline_reached() -> bool:
	return _economy.is_deadline_reached()


func can_offer_extra_run_ad() -> bool:
	if not _economy.is_deadline_reached() or _economy.extra_run_ad_used:
		return false
	return _services != null and _services.is_rewarded_supported()


func request_extra_run_ad() -> bool:
	if _state != State.STATION_HUB or _is_gameplay_suspended():
		return false
	if not can_offer_extra_run_ad():
		return false
	var rewarded: bool = _services.show_rewarded("extra_run")
	if not rewarded:
		return false
	_economy.runs_remaining += 1
	_economy.extra_run_ad_used = true
	_sync_station_economy_ui()
	quota_changed.emit(
		_economy.quota_index,
		_economy.quota_paid,
		_economy.quota_target,
		_economy.runs_remaining
	)
	return true


func trigger_blackout() -> bool:
	if _state != State.STATION_HUB or _is_gameplay_suspended():
		return false
	if not _economy.is_deadline_reached():
		return false
	_set_state(State.BLACKOUT)
	blackout_triggered.emit()
	_economy.reset_cycle_for_blackout()
	_last_run_result = null
	_last_aether_gained = 0
	_apply_economy_modifiers()
	if _arena != null:
		_arena.set_nebula_depletion(0.0)
	if _station_hub != null:
		_station_hub.set_aether_energy(_economy.aether_energy)
		_station_hub.set_last_run_receipt(null, 0)
		_station_hub.set_strike_cost(get_orbital_strike_cost())
		_station_hub.set_strikes_state(0, false, false)
		_station_hub.set_progress_readout(0.0, 0.0)
		_station_hub.set_strike_affordable(can_afford_orbital_strike())
		_station_hub.close_upgrade_panel()
		_sync_station_economy_ui()
	aether_energy_changed.emit(_economy.aether_energy)
	legacy_points_changed.emit(_economy.legacy_points)
	planet_progress_changed.emit(0.0, 0.0)
	quota_changed.emit(
		_economy.quota_index,
		_economy.quota_paid,
		_economy.quota_target,
		_economy.runs_remaining
	)
	_set_state(State.STATION_HUB)
	return true


func export_save_snapshot() -> Dictionary:
	return _economy.to_save_dict()


func import_save_snapshot(data: Dictionary) -> void:
	_economy.from_save_dict(data)
	_apply_economy_modifiers()


func get_orbital_strike_cost() -> int:
	return _economy.get_effective_strike_cost(orbital_strike_cost)


func can_afford_orbital_strike(energy_amount: int = -1) -> bool:
	var projection: Dictionary = _economy.project_orbital_strike(energy_amount, orbital_strike_cost)
	return bool(projection["valid"])


func get_upgrade_level(upgrade_id: String) -> int:
	return _economy.get_upgrade_level(upgrade_id)


func can_purchase_upgrade(upgrade_id: String) -> bool:
	if _state != State.STATION_HUB or _is_gameplay_suspended():
		return false
	return _economy.can_purchase_upgrade(upgrade_id)


func purchase_upgrade(upgrade_id: String) -> bool:
	if _state != State.STATION_HUB or _is_gameplay_suspended():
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
	upgrade_purchased.emit(upgrade_id, new_level)
	return true


func fire_orbital_strike(energy_amount: int = -1) -> bool:
	if _state != State.STATION_HUB or _is_gameplay_suspended():
		return false
	var projection: Dictionary = _economy.project_orbital_strike(energy_amount, orbital_strike_cost)
	if not bool(projection["valid"]):
		return false
	var spend: int = int(projection["spend"])
	var credit: int = int(projection["credit"])
	var target_rest: float = float(projection["target_restoration"])
	var target_depl: float = float(projection["target_depletion"])
	_economy.aether_energy -= spend
	aether_energy_changed.emit(_economy.aether_energy)
	_pending_strike_energy = spend
	_pending_strike_credit = credit
	_pending_strike_committed = false
	if _station_hub != null:
		_station_hub.set_aether_energy(_economy.aether_energy)
		_set_state(State.ORBITAL_STRIKE)
		var started: bool = _station_hub.play_orbital_strike(
			_economy.planet_restoration,
			_economy.nebula_depletion,
			target_rest,
			target_depl,
			is_turbo_strike_enabled()
		)
		if not started:
			_commit_orbital_strike(spend, credit, target_rest, target_depl)
			_pending_strike_energy = 0
			_pending_strike_credit = 0
			_pending_strike_committed = false
			_set_state(State.STATION_HUB)
		return true
	_commit_orbital_strike(spend, credit, target_rest, target_depl)
	_pending_strike_energy = 0
	_pending_strike_credit = 0
	_pending_strike_committed = false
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
	if _state == State.ORBITAL_STRIKE or _is_gameplay_suspended():
		return
	if not _economy.turbo_strike_unlocked:
		_economy.turbo_strike_enabled = false
		return
	_economy.turbo_strike_enabled = enabled
	if _station_hub != null:
		_station_hub.set_strikes_state(
			_economy.strikes_fired_count,
			_economy.turbo_strike_unlocked,
			_economy.turbo_strike_enabled
		)


func get_shard_to_aether_ratio() -> float:
	return _economy.get_effective_shard_to_aether_ratio()


func get_last_aether_gained() -> int:
	return _last_aether_gained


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


func is_audio_suppressed() -> bool:
	return _ad_active or (_services != null and not _services.is_audio_enabled())


func _is_gameplay_suspended() -> bool:
	return _platform_paused or _ad_active


func get_last_run_result() -> SiphonRunResult:
	return _last_run_result


func get_arena() -> SiphonRunArena:
	return _arena


func get_hud() -> SiphonRunHud:
	return _hud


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
	if _state == State.TITLE:
		start_siphon_run()


func _sync_device_type() -> void:
	var device_type: String = _services.get_device_type() if _services != null else "desktop"
	if _hud != null:
		_hud.set_device_type(device_type)
	if _arena != null:
		_arena.set_device_type(device_type)


func _apply_economy_modifiers() -> void:
	if _arena == null:
		return
	_arena.run_duration = _economy.get_effective_run_duration()
	var rig: MiningRig = _arena.get_mining_rig()
	if rig != null:
		rig.base_laser_dps = _economy.get_effective_laser_dps()
		rig.bonus_laser_width = _economy.get_effective_laser_width_bonus()
		rig.max_siphon_heat = _economy.get_effective_max_heat()
		rig.heat_cool_rate = _economy.get_effective_heat_cool_rate()
		rig.max_shield = _economy.get_effective_max_shield()
		rig.base_magnet_radius = _economy.get_effective_magnet_radius()
		rig.boost_dps_multiplier = _economy.get_effective_boost_dps_mult()
		rig.boost_range_multiplier = _economy.get_effective_boost_range_mult()


func _connect_signals() -> void:
	_arena.star_shards_changed.connect(_on_arena_star_shards_changed)
	_arena.time_remaining_changed.connect(_on_arena_time_remaining_changed)
	_arena.siphon_heat_changed.connect(_on_arena_siphon_heat_changed)
	_arena.shield_changed.connect(_on_arena_shield_changed)
	_arena.run_finished.connect(_on_arena_run_finished)
	_hud.warp_requested.connect(request_manual_warp)
	_hud.boost_held_changed.connect(_on_hud_boost_held_changed)
	_hud.heat_vent_requested.connect(_on_hud_heat_vent_requested)
	if _station_hub != null:
		_station_hub.launch_run_requested.connect(_on_station_launch_run_requested)
		_station_hub.strike_fire_requested.connect(_on_station_strike_fire_requested)
		_station_hub.turbo_toggled.connect(_on_station_turbo_toggled)
		_station_hub.strike_impact_applied.connect(_on_station_strike_impact_applied)
		_station_hub.strike_sequence_finished.connect(_on_station_strike_finished)
		_station_hub.upgrade_purchase_requested.connect(_on_station_upgrade_purchase_requested)
		_station_hub.extra_run_ad_requested.connect(_on_station_extra_run_ad_requested)
		_station_hub.blackout_requested.connect(_on_station_blackout_requested)
	if _services != null:
		if not _services.pause_changed.is_connected(_on_platform_pause_changed):
			_services.pause_changed.connect(_on_platform_pause_changed)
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
	var gained: int = maxi(0, int(round(float(result.star_shards_collected) * get_shard_to_aether_ratio())))
	_last_aether_gained = gained
	_economy.aether_energy += gained
	_economy.runs_remaining = maxi(0, _economy.runs_remaining - 1)
	_arena.set_paused(true)
	_arena.visible = false
	_hud.show_station_mode()
	_set_state(State.STATION_HUB)
	if _station_hub != null:
		_sync_station_economy_ui()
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
			can_afford_orbital_strike()
		)
		_sync_station_economy_ui()
	_notify_gameplay_stop_if_needed()
	aether_energy_changed.emit(_economy.aether_energy)
	quota_changed.emit(
		_economy.quota_index,
		_economy.quota_paid,
		_economy.quota_target,
		_economy.runs_remaining
	)
	run_completed.emit(result)


func _commit_orbital_strike(
	energy_spent: int,
	credit_amount: int,
	target_restoration: float,
	target_depletion: float
) -> void:
	_economy.planet_restoration = clampf(target_restoration, 0.0, 1.0)
	_economy.nebula_depletion = clampf(target_depletion, 0.0, 1.0)
	_economy.strikes_fired_count += 1
	if _economy.strikes_fired_count >= TURBO_UNLOCK_STRIKE_COUNT:
		_economy.turbo_strike_unlocked = true
	var completions: Array[Dictionary] = _economy.apply_quota_credit(credit_amount)
	if _arena != null:
		_arena.set_nebula_depletion(_economy.nebula_depletion)
	if _station_hub != null:
		_station_hub.set_aether_energy(_economy.aether_energy)
		_station_hub.set_strike_cost(get_orbital_strike_cost())
		_station_hub.set_strikes_state(
			_economy.strikes_fired_count,
			_economy.turbo_strike_unlocked,
			is_turbo_strike_enabled()
		)
		_station_hub.set_progress_readout(_economy.planet_restoration, _economy.nebula_depletion)
		_station_hub.set_strike_affordable(can_afford_orbital_strike())
		_sync_station_economy_ui()
	planet_progress_changed.emit(_economy.planet_restoration, _economy.nebula_depletion)
	quota_changed.emit(
		_economy.quota_index,
		_economy.quota_paid,
		_economy.quota_target,
		_economy.runs_remaining
	)
	if not completions.is_empty():
		legacy_points_changed.emit(_economy.legacy_points)
		for entry: Dictionary in completions:
			quota_paid_completed.emit(int(entry["quota_index"]), int(entry["legacy_gained"]))
	orbital_strike_completed.emit(
		energy_spent,
		_economy.planet_restoration,
		_economy.nebula_depletion,
		_economy.strikes_fired_count
	)


func _on_station_strike_impact_applied(target_restoration: float, target_depletion: float) -> void:
	if _pending_strike_committed or _pending_strike_energy <= 0:
		return
	_pending_strike_committed = true
	_commit_orbital_strike(
		_pending_strike_energy,
		_pending_strike_credit,
		target_restoration,
		target_depletion
	)


func _on_station_strike_finished() -> void:
	if _pending_strike_energy > 0 and not _pending_strike_committed:
		var gains: Vector2 = Vector2(_economy.planet_restoration, _economy.nebula_depletion)
		var fallback_proj: Dictionary = _economy.project_orbital_strike(
			_pending_strike_energy,
			orbital_strike_cost
		)
		if bool(fallback_proj["valid"]):
			gains = Vector2(
				float(fallback_proj["target_restoration"]),
				float(fallback_proj["target_depletion"])
			)
		_pending_strike_committed = true
		_commit_orbital_strike(
			_pending_strike_energy,
			_pending_strike_credit,
			gains.x,
			gains.y
		)
	_pending_strike_energy = 0
	_pending_strike_credit = 0
	_pending_strike_committed = false
	if _state == State.ORBITAL_STRIKE:
		_set_state(State.STATION_HUB)
	if _station_hub != null:
		_station_hub.set_strike_cost(get_orbital_strike_cost())
		_station_hub.set_strike_affordable(can_afford_orbital_strike())
		_sync_station_economy_ui()


func _sync_station_economy_ui() -> void:
	if _station_hub == null:
		return
	_station_hub.set_legacy_points(_economy.legacy_points)
	_station_hub.set_quota_state(
		_economy.quota_index,
		_economy.quota_paid,
		_economy.quota_target,
		_economy.runs_remaining
	)
	_station_hub.set_deadline_state(
		_economy.is_deadline_reached(),
		can_afford_orbital_strike(),
		can_offer_extra_run_ad()
	)
	_station_hub.refresh_upgrade_panel(_economy)


func _on_station_upgrade_purchase_requested(upgrade_id: String) -> void:
	purchase_upgrade(upgrade_id)


func _on_station_extra_run_ad_requested() -> void:
	request_extra_run_ad()


func _on_station_blackout_requested() -> void:
	trigger_blackout()


func _on_station_strike_fire_requested() -> void:
	fire_orbital_strike()


func _on_station_turbo_toggled(enabled: bool) -> void:
	set_turbo_strike_enabled(enabled)


func _on_station_launch_run_requested() -> void:
	if _state != State.STATION_HUB or _is_gameplay_suspended():
		return
	if _economy.runs_remaining <= 0:
		return
	start_siphon_run()


func _on_platform_pause_changed(paused: bool) -> void:
	if _platform_paused == paused:
		return
	var was_suspended: bool = _is_gameplay_suspended()
	_platform_paused = paused
	_sync_suspension_state(was_suspended)


func _on_platform_ad_state_changed(ad_type: String, ad_state: String) -> void:
	if ad_type != "rewarded" and ad_type != "interstitial":
		return
	var was_suspended: bool = _is_gameplay_suspended()
	if ad_state == "opened":
		_ad_active = true
	elif ad_state in ["rewarded", "closed", "failed", "cancelled"]:
		_ad_active = false
	else:
		return
	_sync_suspension_state(was_suspended)


func _sync_suspension_state(was_suspended: bool) -> void:
	var suspended: bool = _is_gameplay_suspended()
	_arena.set_paused(suspended or _state != State.SIPHON_RUN)
	if _station_hub != null:
		_station_hub.set_paused(suspended)
	_hud.set_paused_visible(suspended)
	if _state == State.SIPHON_RUN and suspended != was_suspended:
		if suspended:
			_notify_gameplay_stop_if_needed()
		else:
			_notify_gameplay_start_if_needed()
