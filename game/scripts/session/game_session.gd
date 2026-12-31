class_name GameSession
extends Node
## Top-level game coordinator for Star-Siphon (Working Title).
## Boots directly into a playable Siphon Run without long tutorial walls and
## bridges run lifecycle signals to PlatformServices.

enum State {
	TITLE,
	SIPHON_RUN,
	RUN_SUMMARY,
	STATION_HUB,
	ORBITAL_STRIKE,
	PERK_DRAFT,
	BLACKOUT,
	ACT1_COMPLETE,
}

signal state_changed(new_state: State)
signal run_started()
signal run_completed(result: SiphonRunResult)

@onready var _arena: SiphonRunArena = $SiphonRunArena
@onready var _hud: SiphonRunHud = $SiphonRunHud

var _state: State = State.TITLE
var _last_run_result: SiphonRunResult = null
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
	_notify_game_ready_once()
	_sync_device_type()
	_set_state(State.SIPHON_RUN)
	_hud.show_active_run()
	_arena.start_run(duration_override)
	_arena.set_paused(_platform_paused)
	_hud.set_paused_visible(_platform_paused)
	if not _platform_paused:
		_notify_gameplay_start_if_needed()
	run_started.emit()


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
	_hud.restart_requested.connect(_on_restart_requested)
	_hud.boost_held_changed.connect(_on_hud_boost_held_changed)
	_hud.heat_vent_requested.connect(_on_hud_heat_vent_requested)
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
	_set_state(State.RUN_SUMMARY)
	_hud.show_run_summary(result)
	_notify_gameplay_stop_if_needed()
	run_completed.emit(result)


func _on_restart_requested() -> void:
	if _state != State.RUN_SUMMARY or _platform_paused:
		return
	start_siphon_run()


func _on_platform_pause_changed(paused: bool) -> void:
	if _platform_paused == paused:
		return
	_platform_paused = paused
	_arena.set_paused(paused)
	_hud.set_paused_visible(paused)
	if _state == State.SIPHON_RUN:
		if paused:
			_notify_gameplay_stop_if_needed()
		else:
			_notify_gameplay_start_if_needed()
