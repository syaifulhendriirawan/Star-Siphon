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
}

signal state_changed(new_state: State)
signal run_started()
signal run_completed(result: SiphonRunResult)
signal aether_energy_changed(total: int)
signal orbital_strike_completed(
	energy_spent: int,
	restoration: float,
	depletion: float,
	strikes_fired: int
)
signal planet_progress_changed(restoration: float, depletion: float)

const TURBO_UNLOCK_STRIKE_COUNT: int = 3

@export var orbital_strike_cost: int = 15
@export var restoration_per_aether: float = 0.003
@export var depletion_per_aether: float = 0.0035

@onready var _arena: SiphonRunArena = $SiphonRunArena
@onready var _station_hub: StationHub = $StationHub
@onready var _hud: SiphonRunHud = $SiphonRunHud

var _state: State = State.TITLE
var _last_run_result: SiphonRunResult = null
var _last_aether_gained: int = 0
var _aether_energy: int = 0
var _shard_to_aether_ratio: float = 1.0
var _planet_restoration: float = 0.0
var _nebula_depletion: float = 0.0
var _strikes_fired_count: int = 0
var _turbo_strike_unlocked: bool = false
var _turbo_strike_enabled: bool = false
var _pending_strike_energy: int = 0
var _pending_strike_committed: bool = false
var _game_ready_notified: bool = false
var _gameplay_session_notified: bool = false
var _platform_paused: bool = false
var _services: PlatformServicesNode = null


func _ready() -> void:
	_services = _resolve_platform_services()
	_connect_signals()
	_sync_device_type()
	call_deferred("_begin_initial_boot")


func _exit_tree() -> void:
	if _services != null and _services.pause_changed.is_connected(_on_platform_pause_changed):
		_services.pause_changed.disconnect(_on_platform_pause_changed)


func start_siphon_run(duration_override: float = -1.0) -> void:
	if _state == State.ORBITAL_STRIKE or _platform_paused:
		return
	_notify_game_ready_once()
	_sync_device_type()
	_set_state(State.SIPHON_RUN)
	if _station_hub != null:
		_station_hub.hide_station()
	_hud.show_active_run()
	_arena.visible = true
	_arena.set_nebula_depletion(_nebula_depletion)
	_arena.start_run(duration_override)
	_arena.set_paused(_platform_paused)
	_hud.set_paused_visible(_platform_paused)
	if not _platform_paused:
		_notify_gameplay_start_if_needed()
	run_started.emit()


func get_aether_energy() -> int:
	return _aether_energy


func get_orbital_strike_cost() -> int:
	return maxi(1, orbital_strike_cost)


func can_afford_orbital_strike(energy_amount: int = -1) -> bool:
	var spend: int = get_orbital_strike_cost() if energy_amount < 0 else energy_amount
	return spend > 0 and _aether_energy >= spend


func fire_orbital_strike(energy_amount: int = -1) -> bool:
	if _state != State.STATION_HUB or _platform_paused:
		return false
	var spend: int = get_orbital_strike_cost() if energy_amount < 0 else energy_amount
	if spend <= 0 or _aether_energy < spend:
		return false
	_aether_energy -= spend
	aether_energy_changed.emit(_aether_energy)
	var projected: Vector2 = _compute_projected_world_state(spend)
	_pending_strike_energy = spend
	_pending_strike_committed = false
	if _station_hub != null:
		_station_hub.set_aether_energy(_aether_energy)
		_set_state(State.ORBITAL_STRIKE)
		var started: bool = _station_hub.play_orbital_strike(
			_planet_restoration,
			_nebula_depletion,
			projected.x,
			projected.y,
			is_turbo_strike_enabled()
		)
		if not started:
			_commit_orbital_strike(spend, projected.x, projected.y)
			_pending_strike_energy = 0
			_pending_strike_committed = false
			_set_state(State.STATION_HUB)
		return true
	_commit_orbital_strike(spend, projected.x, projected.y)
	_pending_strike_energy = 0
	_pending_strike_committed = false
	return true


func get_planet_restoration() -> float:
	return _planet_restoration


func get_nebula_depletion() -> float:
	return _nebula_depletion


func get_strikes_fired_count() -> int:
	return _strikes_fired_count


func is_turbo_strike_unlocked() -> bool:
	return _turbo_strike_unlocked


func is_turbo_strike_enabled() -> bool:
	return _turbo_strike_unlocked and _turbo_strike_enabled


func set_turbo_strike_enabled(enabled: bool) -> void:
	if _state == State.ORBITAL_STRIKE or _platform_paused:
		return
	if not _turbo_strike_unlocked:
		_turbo_strike_enabled = false
		return
	_turbo_strike_enabled = enabled
	if _station_hub != null:
		_station_hub.set_strikes_state(_strikes_fired_count, _turbo_strike_unlocked, _turbo_strike_enabled)


func get_shard_to_aether_ratio() -> float:
	return _shard_to_aether_ratio


func get_last_aether_gained() -> int:
	return _last_aether_gained


func get_station_hub() -> StationHub:
	return _station_hub


func request_manual_warp() -> void:
	if _state != State.SIPHON_RUN or _platform_paused:
		return
	_arena.warp_out(SiphonRunResult.EndReason.MANUAL_WARP)


func get_state() -> State:
	return _state


func is_platform_paused() -> bool:
	return _platform_paused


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
	if _services != null and not _services.pause_changed.is_connected(_on_platform_pause_changed):
		_services.pause_changed.connect(_on_platform_pause_changed)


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
	if _state != State.SIPHON_RUN or _platform_paused:
		_arena.set_mobile_boost_held(false)
		return
	_arena.set_mobile_boost_held(held)


func _on_hud_heat_vent_requested() -> void:
	if _state != State.SIPHON_RUN or _platform_paused:
		return
	_arena.request_heat_vent()


func _on_arena_run_finished(result: SiphonRunResult) -> void:
	_last_run_result = result
	var gained: int = maxi(0, int(round(float(result.star_shards_collected) * _shard_to_aether_ratio)))
	_last_aether_gained = gained
	_aether_energy += gained
	_arena.set_paused(true)
	_arena.visible = false
	_hud.show_station_mode()
	_set_state(State.STATION_HUB)
	if _station_hub != null:
		_station_hub.open_station(
			_aether_energy,
			result,
			gained,
			_platform_paused,
			get_orbital_strike_cost(),
			_strikes_fired_count,
			_turbo_strike_unlocked,
			is_turbo_strike_enabled(),
			_planet_restoration,
			_nebula_depletion,
			can_afford_orbital_strike()
		)
	_notify_gameplay_stop_if_needed()
	aether_energy_changed.emit(_aether_energy)
	run_completed.emit(result)


func _compute_projected_world_state(energy_spent: int) -> Vector2:
	return Vector2(
		clampf(_planet_restoration + float(energy_spent) * restoration_per_aether, 0.0, 1.0),
		clampf(_nebula_depletion + float(energy_spent) * depletion_per_aether, 0.0, 1.0)
	)


func _commit_orbital_strike(
	energy_spent: int,
	target_restoration: float,
	target_depletion: float
) -> void:
	_planet_restoration = clampf(target_restoration, 0.0, 1.0)
	_nebula_depletion = clampf(target_depletion, 0.0, 1.0)
	_strikes_fired_count += 1
	if _strikes_fired_count >= TURBO_UNLOCK_STRIKE_COUNT:
		_turbo_strike_unlocked = true
	if _arena != null:
		_arena.set_nebula_depletion(_nebula_depletion)
	if _station_hub != null:
		_station_hub.set_aether_energy(_aether_energy)
		_station_hub.set_strikes_state(_strikes_fired_count, _turbo_strike_unlocked, is_turbo_strike_enabled())
		_station_hub.set_progress_readout(_planet_restoration, _nebula_depletion)
		_station_hub.set_strike_affordable(can_afford_orbital_strike())
	planet_progress_changed.emit(_planet_restoration, _nebula_depletion)
	orbital_strike_completed.emit(
		energy_spent,
		_planet_restoration,
		_nebula_depletion,
		_strikes_fired_count
	)


func _on_station_strike_impact_applied(target_restoration: float, target_depletion: float) -> void:
	if _pending_strike_committed or _pending_strike_energy <= 0:
		return
	_pending_strike_committed = true
	_commit_orbital_strike(_pending_strike_energy, target_restoration, target_depletion)


func _on_station_strike_finished() -> void:
	if _pending_strike_energy > 0 and not _pending_strike_committed:
		var projected: Vector2 = _compute_projected_world_state(_pending_strike_energy)
		_pending_strike_committed = true
		_commit_orbital_strike(_pending_strike_energy, projected.x, projected.y)
	_pending_strike_energy = 0
	_pending_strike_committed = false
	if _state == State.ORBITAL_STRIKE:
		_set_state(State.STATION_HUB)
	if _station_hub != null:
		_station_hub.set_strike_affordable(can_afford_orbital_strike())


func _on_station_strike_fire_requested() -> void:
	fire_orbital_strike()


func _on_station_turbo_toggled(enabled: bool) -> void:
	set_turbo_strike_enabled(enabled)


func _on_station_launch_run_requested() -> void:
	if _state != State.STATION_HUB or _platform_paused:
		return
	start_siphon_run()


func _on_platform_pause_changed(paused: bool) -> void:
	if _platform_paused == paused:
		return
	_platform_paused = paused
	_arena.set_paused(paused or _state != State.SIPHON_RUN)
	if _station_hub != null:
		_station_hub.set_paused(paused)
	_hud.set_paused_visible(paused)
	if _state == State.SIPHON_RUN:
		if paused:
			_notify_gameplay_stop_if_needed()
		else:
			_notify_gameplay_start_if_needed()
