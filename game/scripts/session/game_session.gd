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
var _platform_paused: bool = false


func _ready() -> void:
	_connect_signals()
	start_siphon_run()
	_notify_game_ready_once()


func _exit_tree() -> void:
	if PlatformServices != null and PlatformServices.pause_changed.is_connected(_on_platform_pause_changed):
		PlatformServices.pause_changed.disconnect(_on_platform_pause_changed)


func start_siphon_run(duration_override: float = -1.0) -> void:
	_set_state(State.SIPHON_RUN)
	_hud.show_active_run()
	_arena.start_run(duration_override)
	_arena.set_paused(_platform_paused)
	_hud.set_paused_visible(_platform_paused)
	if PlatformServices != null and PlatformServices.bridge != null:
		PlatformServices.bridge.notify_gameplay_start()
	run_started.emit()


func request_manual_warp() -> void:
	if _state != State.SIPHON_RUN or _platform_paused:
		return
	_arena.warp_out("manual_warp")


func get_state() -> State:
	return _state


func get_state_name() -> String:
	return str(State.keys()[_state])


func is_platform_paused() -> bool:
	return _platform_paused


func get_last_run_result() -> SiphonRunResult:
	return _last_run_result


func get_arena() -> SiphonRunArena:
	return _arena


func get_hud() -> SiphonRunHud:
	return _hud


func _connect_signals() -> void:
	_arena.star_shards_changed.connect(_on_arena_star_shards_changed)
	_arena.time_remaining_changed.connect(_on_arena_time_remaining_changed)
	_arena.run_finished.connect(_on_arena_run_finished)
	_hud.warp_requested.connect(request_manual_warp)
	_hud.restart_requested.connect(_on_restart_requested)
	if PlatformServices != null and not PlatformServices.pause_changed.is_connected(_on_platform_pause_changed):
		PlatformServices.pause_changed.connect(_on_platform_pause_changed)


func _notify_game_ready_once() -> void:
	if _game_ready_notified:
		return
	_game_ready_notified = true
	if PlatformServices != null and PlatformServices.bridge != null:
		PlatformServices.bridge.notify_game_ready()


func _set_state(new_state: State) -> void:
	if _state == new_state:
		return
	_state = new_state
	state_changed.emit(_state)


func _on_arena_star_shards_changed(total: int) -> void:
	_hud.set_star_shards(total)


func _on_arena_time_remaining_changed(remaining: float, total: float) -> void:
	_hud.set_time_remaining(remaining, total)


func _on_arena_run_finished(result: SiphonRunResult) -> void:
	_last_run_result = result
	_set_state(State.RUN_SUMMARY)
	_hud.show_run_summary(result)
	if PlatformServices != null and PlatformServices.bridge != null:
		PlatformServices.bridge.notify_gameplay_stop()
	run_completed.emit(result)


func _on_restart_requested() -> void:
	start_siphon_run()


func _on_platform_pause_changed(paused: bool) -> void:
	_platform_paused = paused
	_arena.set_paused(paused)
	_hud.set_paused_visible(paused)
