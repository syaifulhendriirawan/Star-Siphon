# Headless SceneTree test runner for Star-Siphon (Working Title).
# Run:
#   godot --headless --path game --script res://tests/test_runner.gd
#   pwsh -File game/tests/run_tests.ps1
# Options (passed after `--`):
#   --help            Print usage and exit 0 immediately.
#   --self-test-fail  Trigger one intentional failure and exit 1.
#   --filter=<text>   Run only test functions whose name contains <text>.
extends SceneTree

const WATCHDOG_TIMEOUT_SEC: float = 60.0

var passed: int = 0
var failed: int = 0
var _finished: bool = false


func _initialize() -> void:
	var user_args: PackedStringArray = OS.get_cmdline_user_args()
	if "--help" in user_args or "-h" in user_args:
		print("Usage: godot --headless --path game --script res://tests/test_runner.gd [-- --help | --self-test-fail | --filter=<name>]")
		_finished = true
		quit(0)
		return

	_arm_watchdog(WATCHDOG_TIMEOUT_SEC)
	await _run_all(user_args)
	if _finished:
		return
	await process_frame
	_finished = true
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _arm_watchdog(timeout_sec: float) -> void:
	var timer: SceneTreeTimer = create_timer(timeout_sec)
	timer.timeout.connect(_on_watchdog_timeout, CONNECT_ONE_SHOT)


func _on_watchdog_timeout() -> void:
	if _finished:
		return
	_finished = true
	failed += 1
	push_error("FAIL test_runner_watchdog_timeout: exceeded %.0fs limit" % WATCHDOG_TIMEOUT_SEC)
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1)


func _run_all(user_args: PackedStringArray) -> void:
	await process_frame
	if "--self-test-fail" in user_args:
		assert_eq(1, 2, "self_test_intentional_failure")
		return

	var filter_text: String = ""
	for arg: String in user_args:
		if arg.begins_with("--filter="):
			filter_text = arg.substr("--filter=".length()).strip_edges()

	var tests: Array[String] = [
		"test_project_web_compatibility_config",
		"test_platform_bridge_local_save_roundtrip",
		"test_local_platform_bridge_mobile_web_detection",
		"test_platform_services_autoload_seam",
		"test_session_instant_start_and_platform_signals",
		"test_session_manual_warp_ends_run_and_can_restart",
		"test_session_timer_expiry_ends_siphon_run",
		"test_session_platform_pause_suspends_timer_without_esc",
		"test_session_pause_blocks_restart_and_restores_focus",
		"test_mining_rig_inertia_follow_and_arena_clamping",
		"test_mining_rig_mouse_touch_and_pause_input",
		"test_touch_over_hud_buttons_does_not_steer_rig",
		"test_star_crystal_hp_bar_stays_upright_and_freezes_on_pause",
		"test_autofire_shatters_crystal_collects_shards_and_updates_hud",
		"test_timer_expiry_preserves_harvested_star_shards",
		"test_hud_timer_warning_uses_theme_without_idle_override",
		"test_hud_shield_and_heat_gauges_update_and_clear_idle_overrides",
		"test_responsive_hud_layout_16_9_and_1_1",
		"test_no_dead_connections_and_architecture_boundaries",
		"test_boost_overdrive_and_siphon_heat_cycle",
		"test_overheat_weakens_laser_for_2_5s_without_losing_shards",
		"test_heat_vent_shockwave_camera_shake_and_space_focus_safety",
		"test_pulsar_wave_telegraph_shield_and_cozy_tension_auto_warp",
		"test_adaptive_device_hud_and_mobile_multitouch_controls",
	]
	var executed_count: int = 0
	for test_name: String in tests:
		if not filter_text.is_empty() and not test_name.contains(filter_text):
			continue
		executed_count += 1
		if await call(test_name) != true:
			failed += 1
			push_error("FAIL %s: did not finish cleanly (runtime error or returned false)" % test_name)
	if executed_count == 0:
		failed += 1
		push_error("FAIL test_filter_matched_nothing: no test matched --filter=%s" % filter_text)


func assert_true(condition: bool, label: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected true, got false" % label)


func assert_false(condition: bool, label: String) -> void:
	if not condition:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected false, got true" % label)


func assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected %s, got %s" % [label, str(expected), str(actual)])


func assert_not_null(value: Variant, label: String) -> void:
	if value != null:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected non-null value" % label)


func assert_gt(actual: float, threshold: float, label: String) -> void:
	if actual > threshold:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected %s > %s" % [label, str(actual), str(threshold)])


func assert_lt(actual: float, threshold: float, label: String) -> void:
	if actual < threshold:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected %s < %s" % [label, str(actual), str(threshold)])


func assert_ge(actual: float, threshold: float, label: String) -> void:
	if actual >= threshold:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected %s >= %s" % [label, str(actual), str(threshold)])


func assert_le(actual: float, threshold: float, label: String) -> void:
	if actual <= threshold:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected %s <= %s" % [label, str(actual), str(threshold)])


func test_project_web_compatibility_config() -> bool:
	assert_eq(
		ProjectSettings.get_setting("rendering/renderer/rendering_method", ""),
		"gl_compatibility",
		"renderer_gl_compatibility"
	)
	assert_eq(
		ProjectSettings.get_setting("rendering/renderer/rendering_method.web", ""),
		"gl_compatibility",
		"renderer_web_gl_compatibility"
	)
	assert_eq(
		ProjectSettings.get_setting("audio/general/default_playback_type.web", -1),
		1,
		"audio_web_sample_mode"
	)
	assert_eq(
		ProjectSettings.get_setting("physics/common/physics_interpolation", false),
		true,
		"physics_interpolation_enabled"
	)
	assert_eq(
		ProjectSettings.get_setting("display/window/stretch/mode", ""),
		"canvas_items",
		"stretch_mode_canvas_items"
	)
	assert_eq(
		ProjectSettings.get_setting("display/window/stretch/aspect", ""),
		"expand",
		"stretch_aspect_expand"
	)
	var presets_path := "res://export_presets.cfg"
	assert_true(FileAccess.file_exists(presets_path), "export_presets_exists")
	if FileAccess.file_exists(presets_path):
		var presets_text: String = FileAccess.get_file_as_string(presets_path)
		assert_true(presets_text.contains('platform="Web"'), "export_preset_web_platform")
		assert_true(presets_text.contains("variant/thread_support=false"), "export_preset_single_threaded")
		assert_true(
			presets_text.contains('exclude_filter="tests/*,scripts/platform/fake_platform_bridge.gd*"'),
			"export_preset_excludes_tests_and_fake_bridge"
		)
	return true


func test_platform_bridge_local_save_roundtrip() -> bool:
	var local_bridge := LocalPlatformBridge.new()
	var temp_save_path := "user://test_star_siphon_local_bridge.json"
	if FileAccess.file_exists(temp_save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_save_path))

	local_bridge.save_path = temp_save_path
	local_bridge.init()
	assert_eq(local_bridge.load_data(), "", "local_load_missing_returns_empty")
	var payload := '{"star_shards":15}'
	assert_true(local_bridge.save_data(payload), "local_save_writes_file")
	assert_eq(local_bridge.load_data(), payload, "local_load_reads_saved_payload")

	assert_false(local_bridge.is_rewarded_supported(), "local_rewarded_noop")
	assert_false(local_bridge.show_interstitial(), "local_interstitial_noop")
	assert_false(local_bridge.show_rewarded("extra_run"), "local_show_rewarded_noop")
	assert_eq(local_bridge.get_language(), "en", "local_language_en")
	assert_true(local_bridge.get_device_type() in ["desktop", "mobile"], "local_device_type_valid")
	assert_true(local_bridge.is_audio_enabled(), "local_audio_default_true")
	assert_true(local_bridge.is_external_links_allowed(), "local_external_links_true")

	if FileAccess.file_exists(temp_save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_save_path))
	return true


func test_local_platform_bridge_mobile_web_detection() -> bool:
	assert_eq(
		LocalPlatformBridge.resolve_device_type(false, false, false, false),
		"desktop",
		"native_desktop_detected_as_desktop"
	)
	assert_eq(
		LocalPlatformBridge.resolve_device_type(false, false, false, true),
		"desktop",
		"touch_laptop_desktop_not_misclassified_as_mobile"
	)
	assert_eq(
		LocalPlatformBridge.resolve_device_type(true, false, false, true),
		"mobile",
		"native_mobile_detected_as_mobile"
	)
	assert_eq(
		LocalPlatformBridge.resolve_device_type(false, true, true, false),
		"mobile",
		"web_android_or_ios_detected_as_mobile"
	)
	assert_eq(
		LocalPlatformBridge.resolve_device_type(false, true, false, true),
		"mobile",
		"web_touchscreen_detected_as_mobile"
	)
	assert_eq(
		LocalPlatformBridge.resolve_device_type(false, true, false, false),
		"desktop",
		"desktop_web_detected_as_desktop"
	)
	return true


func test_platform_services_autoload_seam() -> bool:
	var services: PlatformServicesNode = _get_platform_services()
	assert_not_null(services, "platform_services_autoload_present")
	if services == null:
		return true

	assert_false("bridge" in services, "platform_services_keeps_bridge_private")
	assert_not_null(services.get_bridge(), "platform_services_default_bridge_present")

	var fake := FakePlatformBridge.new()
	fake.device_type = "mobile"
	fake.language = "id"
	fake.audio_enabled = false
	fake.external_links_allowed = false
	services.set_bridge(fake)
	assert_eq(services.get_bridge(), fake, "platform_services_injects_fake_bridge")
	assert_eq(fake.init_count, 1, "platform_services_initializes_injected_bridge")

	services.notify_game_ready()
	services.notify_gameplay_start()
	services.notify_gameplay_stop()
	assert_eq(
		fake.lifecycle_events,
		["game_ready", "gameplay_start", "gameplay_stop"],
		"platform_services_facade_forwards_lifecycle_in_order"
	)

	var sample_payload := '{"aether_energy":42,"legacy_points":3}'
	assert_true(services.save_data(sample_payload), "platform_services_facade_save_data")
	assert_eq(services.load_data(), sample_payload, "platform_services_facade_load_data")
	assert_eq(services.get_device_type(), "mobile", "platform_services_facade_device_type")
	assert_eq(services.get_language(), "id", "platform_services_facade_language")
	assert_false(services.is_audio_enabled(), "platform_services_facade_audio_enabled")
	assert_false(services.is_external_links_allowed(), "platform_services_facade_external_links")

	var forwarded_pauses: Array[bool] = []
	var forwarded_audio: Array[bool] = []
	var pause_cb := func(p: bool) -> void: forwarded_pauses.append(p)
	var audio_cb := func(a: bool) -> void: forwarded_audio.append(a)
	services.pause_changed.connect(pause_cb)
	services.audio_enabled_changed.connect(audio_cb)
	fake.simulate_pause(true)
	fake.simulate_pause(false)
	fake.simulate_audio_enabled(true)
	services.pause_changed.disconnect(pause_cb)
	services.audio_enabled_changed.disconnect(audio_cb)
	assert_eq(forwarded_pauses, [true, false], "platform_services_forwards_pause_changed")
	assert_eq(forwarded_audio, [true], "platform_services_forwards_audio_enabled_changed")
	assert_true(services.is_audio_enabled(), "platform_services_reflects_updated_audio_enabled")

	services.reset_to_default()
	assert_true(services.get_bridge() != fake, "platform_services_resets_to_default")
	assert_true(services.get_bridge() is LocalPlatformBridge, "platform_services_default_is_local_bridge")
	return true


func _get_platform_services() -> PlatformServicesNode:
	return root.get_node_or_null("PlatformServices") as PlatformServicesNode


func _mount_session(fake: FakePlatformBridge) -> GameSession:
	var services: PlatformServicesNode = _get_platform_services()
	if services != null:
		services.set_bridge(fake)
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		return null
	var session := packed.instantiate() as GameSession
	root.add_child(session)
	await process_frame
	await process_frame
	return session


func _unmount_main_session(session: GameSession) -> void:
	if is_instance_valid(session):
		session.queue_free()
	await process_frame
	var services: PlatformServicesNode = _get_platform_services()
	if services != null:
		services.reset_to_default()


func test_session_instant_start_and_platform_signals() -> bool:
	assert_eq(
		ProjectSettings.get_setting("application/run/main_scene", ""),
		"res://scenes/main.tscn",
		"main_scene_configured"
	)
	var services: PlatformServicesNode = _get_platform_services()
	var packed := load("res://scenes/main.tscn") as PackedScene
	assert_not_null(packed, "main_scene_loads")
	if packed == null:
		return true

	# Freeing immediately before deferred boot must not emit lifecycle events or error.
	var early_fake := FakePlatformBridge.new()
	services.set_bridge(early_fake)
	var early_session := packed.instantiate() as GameSession
	root.add_child(early_session)
	assert_eq(
		early_fake.lifecycle_events,
		[] as Array[String],
		"lifecycle_not_fired_synchronously_in_ready"
	)
	early_session.queue_free()
	await process_frame
	assert_eq(
		early_fake.lifecycle_events,
		[] as Array[String],
		"freed_before_first_frame_emits_no_lifecycle_events"
	)

	var fake := FakePlatformBridge.new()
	services.set_bridge(fake)
	var session := packed.instantiate() as GameSession
	root.add_child(session)
	assert_eq(
		fake.lifecycle_events,
		[] as Array[String],
		"game_ready_deferred_until_first_interactive_frame"
	)
	await process_frame
	await process_frame

	assert_eq(session.get_state(), GameSession.State.SIPHON_RUN, "session_boots_directly_into_siphon_run")
	assert_eq(
		fake.lifecycle_events,
		["game_ready", "gameplay_start"],
		"platform_boot_order_game_ready_before_gameplay_start"
	)
	assert_eq(fake.game_ready_count, 1, "platform_game_ready_called_once")
	assert_eq(fake.gameplay_start_count, 1, "platform_gameplay_start_called_once")
	assert_eq(fake.gameplay_stop_count, 0, "platform_gameplay_stop_not_yet_called")

	var arena: SiphonRunArena = session.get_arena()
	assert_not_null(arena, "session_exposes_arena")
	if arena != null:
		assert_ge(arena.run_duration, 30.0, "default_run_duration_at_least_30s")
		assert_le(arena.run_duration, 45.0, "default_run_duration_at_most_45s")

	await _unmount_main_session(session)
	return true


func test_session_manual_warp_ends_run_and_can_restart() -> bool:
	var fake := FakePlatformBridge.new()
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "manual_warp_main_scene_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	var completed_results: Array[SiphonRunResult] = []
	session.run_completed.connect(func(result: SiphonRunResult) -> void: completed_results.append(result))

	session.request_manual_warp()
	await process_frame

	assert_eq(session.get_state(), GameSession.State.RUN_SUMMARY, "manual_warp_transitions_to_run_summary")
	assert_eq(
		fake.lifecycle_events,
		["game_ready", "gameplay_start", "gameplay_stop"],
		"manual_warp_calls_gameplay_stop"
	)
	assert_eq(completed_results.size(), 1, "manual_warp_emits_run_completed")
	if completed_results.size() == 1:
		assert_eq(
			completed_results[0].end_reason,
			SiphonRunResult.EndReason.MANUAL_WARP,
			"manual_warp_end_reason"
		)

	var hud: SiphonRunHud = session.get_hud()
	assert_not_null(hud, "session_exposes_hud")
	if hud != null:
		hud.get_restart_button().pressed.emit()
	await process_frame

	assert_eq(session.get_state(), GameSession.State.SIPHON_RUN, "restart_returns_to_siphon_run")
	assert_eq(
		fake.lifecycle_events,
		["game_ready", "gameplay_start", "gameplay_stop", "gameplay_start"],
		"restart_calls_gameplay_start_again"
	)
	assert_eq(fake.game_ready_count, 1, "game_ready_only_called_once")

	await _unmount_main_session(session)
	return true


func test_session_timer_expiry_ends_siphon_run() -> bool:
	var fake := FakePlatformBridge.new()
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "timer_expiry_main_scene_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	session.start_siphon_run(0.25)
	var stop_count_before: int = fake.gameplay_stop_count
	var waited_frames: int = 0
	while session.get_state() == GameSession.State.SIPHON_RUN and waited_frames < 120:
		await physics_frame
		waited_frames += 1

	assert_eq(session.get_state(), GameSession.State.RUN_SUMMARY, "timer_expiry_transitions_to_run_summary")
	assert_eq(fake.gameplay_stop_count, stop_count_before + 1, "timer_expiry_calls_gameplay_stop")
	var last_result: SiphonRunResult = session.get_last_run_result()
	assert_not_null(last_result, "timer_expiry_records_last_result")
	if last_result != null:
		assert_eq(
			last_result.end_reason,
			SiphonRunResult.EndReason.TIMER_EXPIRED,
			"timer_expiry_reason"
		)
		assert_le(last_result.time_remaining, 0.001, "timer_expiry_remaining_zero")

	await _unmount_main_session(session)
	return true


func test_session_platform_pause_suspends_timer_without_esc() -> bool:
	var fake := FakePlatformBridge.new()
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "pause_main_scene_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	session.start_siphon_run(1.5)
	await physics_frame
	fake.lifecycle_events.clear()

	fake.simulate_pause(true)
	fake.simulate_pause(true)
	await process_frame
	assert_true(session.is_platform_paused(), "platform_pause_sets_paused_flag")
	assert_eq(
		fake.lifecycle_events,
		["gameplay_stop"],
		"platform_pause_emits_gameplay_stop_once_even_on_duplicate"
	)

	var arena: SiphonRunArena = session.get_arena()
	var remaining_when_paused: float = arena.get_time_remaining()
	for _i: int in range(12):
		await physics_frame
	assert_eq(arena.get_time_remaining(), remaining_when_paused, "timer_frozen_while_platform_paused")

	fake.simulate_pause(false)
	fake.simulate_pause(false)
	await process_frame
	assert_false(session.is_platform_paused(), "platform_resume_clears_paused_flag")
	assert_eq(
		fake.lifecycle_events,
		["gameplay_stop", "gameplay_start"],
		"platform_resume_emits_gameplay_start_once_even_on_duplicate"
	)
	for _i: int in range(10):
		await physics_frame
	assert_lt(arena.get_time_remaining(), remaining_when_paused, "timer_resumes_after_platform_unpause")

	await _unmount_main_session(session)
	return true


func test_session_pause_blocks_restart_and_restores_focus() -> bool:
	var fake := FakePlatformBridge.new()
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "pause_restart_main_scene_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	session.request_manual_warp()
	await process_frame
	await process_frame
	assert_eq(session.get_state(), GameSession.State.RUN_SUMMARY, "pause_restart_in_summary")

	var hud: SiphonRunHud = session.get_hud()
	var restart_btn: Button = hud.get_restart_button()
	assert_eq(root.gui_get_focus_owner(), restart_btn, "summary_grants_focus_to_restart_button")

	fake.lifecycle_events.clear()
	fake.simulate_pause(true)
	await process_frame

	assert_eq(
		fake.lifecycle_events,
		[] as Array[String],
		"pausing_in_run_summary_does_not_emit_gameplay_stop"
	)
	assert_true(restart_btn.disabled, "paused_summary_disables_restart_button")
	assert_true(root.gui_get_focus_owner() != restart_btn, "paused_summary_releases_restart_focus")

	var enter_event := InputEventKey.new()
	enter_event.keycode = KEY_ENTER
	enter_event.pressed = true
	root.push_input(enter_event)
	var space_event := InputEventKey.new()
	space_event.keycode = KEY_SPACE
	space_event.pressed = true
	root.push_input(space_event)
	await process_frame
	assert_eq(session.get_state(), GameSession.State.RUN_SUMMARY, "enter_or_space_cannot_restart_while_paused")

	# Direct signal emission while paused must also be rejected by GameSession guard.
	hud.restart_requested.emit()
	await process_frame
	assert_eq(session.get_state(), GameSession.State.RUN_SUMMARY, "restart_signal_ignored_while_paused")

	fake.simulate_pause(false)
	await process_frame
	assert_eq(
		fake.lifecycle_events,
		[] as Array[String],
		"resuming_in_run_summary_does_not_emit_gameplay_start"
	)
	assert_false(restart_btn.disabled, "unpaused_summary_re_enables_restart_button")
	assert_eq(root.gui_get_focus_owner(), restart_btn, "unpaused_summary_restores_restart_focus")

	restart_btn.pressed.emit()
	await process_frame
	assert_eq(session.get_state(), GameSession.State.SIPHON_RUN, "restart_works_after_unpause")

	await _unmount_main_session(session)
	return true


func test_mining_rig_inertia_follow_and_arena_clamping() -> bool:
	var fake := FakePlatformBridge.new()
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "rig_inertia_main_scene_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var rig: MiningRig = arena.get_mining_rig()
	assert_not_null(rig, "arena_has_mining_rig")
	if rig == null:
		await _unmount_main_session(session)
		return true

	var start_pos: Vector2 = rig.global_position
	var target := Vector2(240.0, 110.0)
	rig.set_pointer_target(target)
	# physics_frame emits at the start of a physics tick before node _physics_process;
	# waiting two ticks ensures one completed _physics_process step.
	await physics_frame
	await physics_frame

	var pos_after_one_tick: Vector2 = rig.global_position
	assert_gt(pos_after_one_tick.distance_to(start_pos), 0.5, "rig_starts_moving_toward_target")
	assert_gt(pos_after_one_tick.distance_to(target), 10.0, "rig_uses_inertia_not_instant_snap")

	for _i: int in range(50):
		await physics_frame
	assert_lt(rig.global_position.distance_to(target), 12.0, "rig_converges_near_pointer_target")

	rig.set_pointer_target(Vector2(5000.0, -5000.0))
	for _i: int in range(60):
		await physics_frame
	var bounds: Rect2 = arena.get_arena_bounds()
	assert_true(bounds.grow(1.0).has_point(rig.global_position), "rig_stays_clamped_inside_arena_bounds")

	await _unmount_main_session(session)
	return true


func test_mining_rig_mouse_touch_and_pause_input() -> bool:
	var fake := FakePlatformBridge.new()
	var services: PlatformServicesNode = _get_platform_services()
	if services != null:
		services.set_bridge(fake)

	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)

	var packed := load("res://scenes/main.tscn") as PackedScene
	var session := packed.instantiate() as GameSession
	vp.add_child(session)
	await process_frame
	await process_frame

	var arena: SiphonRunArena = session.get_arena()
	var rig: MiningRig = arena.get_mining_rig()
	assert_not_null(rig, "rig_input_requires_mining_rig")
	if rig == null:
		vp.queue_free()
		await process_frame
		if services != null:
			services.reset_to_default()
		return true

	# A3: Real InputEventMouseMotion through _unhandled_input() steers the rig smoothly.
	var initial_pos: Vector2 = rig.global_position
	var mouse_left := InputEventMouseMotion.new()
	mouse_left.position = Vector2(260.0, 360.0)
	vp.push_input(mouse_left)
	for _i: int in range(20):
		await physics_frame
	assert_lt(rig.global_position.x, initial_pos.x - 20.0, "rig_follows_mouse_motion_leftward")

	# Single-finger touch + drag steers rig rightward.
	var pos_before_touch: Vector2 = rig.global_position
	var touch_down := InputEventScreenTouch.new()
	touch_down.index = 0
	touch_down.pressed = true
	touch_down.position = Vector2(960.0, 420.0)
	vp.push_input(touch_down)

	var touch_drag := InputEventScreenDrag.new()
	touch_drag.index = 0
	touch_drag.position = Vector2(980.0, 430.0)
	vp.push_input(touch_drag)

	for _i: int in range(20):
		await physics_frame
	assert_gt(rig.global_position.x, pos_before_touch.x + 20.0, "rig_follows_touch_drag_rightward")

	# C3: Pause while finger 0 is still down, release finger while paused, then resume.
	# Mouse motion after resume must work (proving _active_touch_index was cleared on pause).
	fake.simulate_pause(true)
	await process_frame
	var paused_pos: Vector2 = rig.global_position

	var touch_up_while_paused := InputEventScreenTouch.new()
	touch_up_while_paused.index = 0
	touch_up_while_paused.pressed = false
	touch_up_while_paused.position = Vector2(980.0, 430.0)
	vp.push_input(touch_up_while_paused)

	rig.set_pointer_target(Vector2(-300.0, -150.0))
	for _i: int in range(15):
		await physics_frame
	assert_eq(rig.global_position, paused_pos, "rig_does_not_move_while_paused")

	fake.simulate_pause(false)
	await process_frame
	# Stabilize at current position before testing mouse steering recovery after unpause.
	rig.set_pointer_target(rig.global_position)
	for _i: int in range(25):
		await physics_frame
	var pos_after_resume: Vector2 = rig.global_position

	var mouse_recover := InputEventMouseMotion.new()
	mouse_recover.position = Vector2(220.0, 360.0)
	vp.push_input(mouse_recover)
	for _i: int in range(25):
		await physics_frame
	assert_lt(
		rig.global_position.x,
		pos_after_resume.x - 20.0,
		"mouse_steering_recovers_after_touch_released_during_pause"
	)

	vp.queue_free()
	await process_frame
	if services != null:
		services.reset_to_default()
	return true


func test_touch_over_hud_buttons_does_not_steer_rig() -> bool:
	var fake := FakePlatformBridge.new()
	var services: PlatformServicesNode = _get_platform_services()
	if services != null:
		services.set_bridge(fake)

	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)

	var packed := load("res://scenes/main.tscn") as PackedScene
	var session := packed.instantiate() as GameSession
	vp.add_child(session)
	await process_frame
	await process_frame

	var arena: SiphonRunArena = session.get_arena()
	var hud: SiphonRunHud = session.get_hud()
	var rig: MiningRig = arena.get_mining_rig()
	var warp_btn: Button = hud.get_warp_button()
	var start_pos: Vector2 = rig.global_position
	var warp_center: Vector2 = warp_btn.get_global_rect().get_center()

	# C4: Touching WarpButton (including emulated mouse motion from touch and slight
	# finger slide to cancel tap) must not leak through to MiningRig steering.
	var touch_on_warp := InputEventScreenTouch.new()
	touch_on_warp.index = 0
	touch_on_warp.pressed = true
	touch_on_warp.position = warp_center
	vp.push_input(touch_on_warp)

	var emulated_mouse_on_warp := InputEventMouseMotion.new()
	emulated_mouse_on_warp.position = warp_center
	vp.push_input(emulated_mouse_on_warp)

	var drag_off_warp := InputEventScreenDrag.new()
	drag_off_warp.index = 0
	drag_off_warp.position = warp_center + Vector2(0.0, 70.0)
	vp.push_input(drag_off_warp)

	for _i: int in range(20):
		await physics_frame
	assert_lt(
		rig.global_position.distance_to(start_pos),
		1.0,
		"touch_over_warp_button_does_not_steer_rig"
	)

	var release_off_warp := InputEventScreenTouch.new()
	release_off_warp.index = 0
	release_off_warp.pressed = false
	release_off_warp.position = warp_center + Vector2(0.0, 70.0)
	vp.push_input(release_off_warp)
	await process_frame
	assert_eq(session.get_state(), GameSession.State.SIPHON_RUN, "cancelled_warp_tap_keeps_run_active")

	# Touching open arena afterwards still steers the rig normally.
	var arena_touch := InputEventScreenTouch.new()
	arena_touch.index = 0
	arena_touch.pressed = true
	arena_touch.position = Vector2(300.0, 420.0)
	vp.push_input(arena_touch)
	for _i: int in range(20):
		await physics_frame
	assert_lt(rig.global_position.x, start_pos.x - 20.0, "arena_touch_still_steers_after_hud_touch")

	var arena_release := InputEventScreenTouch.new()
	arena_release.index = 0
	arena_release.pressed = false
	arena_release.position = Vector2(300.0, 420.0)
	vp.push_input(arena_release)
	await process_frame

	# Clean tap directly on WarpButton still triggers Manual Warp.
	var tap_down := InputEventScreenTouch.new()
	tap_down.index = 0
	tap_down.pressed = true
	tap_down.position = warp_center
	vp.push_input(tap_down)
	var tap_up := InputEventScreenTouch.new()
	tap_up.index = 0
	tap_up.pressed = false
	tap_up.position = warp_center
	vp.push_input(tap_up)
	await process_frame
	assert_eq(session.get_state(), GameSession.State.RUN_SUMMARY, "direct_touch_tap_on_warp_still_warps")

	vp.queue_free()
	await process_frame
	if services != null:
		services.reset_to_default()
	return true


func test_star_crystal_hp_bar_stays_upright_and_freezes_on_pause() -> bool:
	var fake := FakePlatformBridge.new()
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "crystal_pause_main_scene_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var rig: MiningRig = arena.get_mining_rig()
	# Steer rig away to the far-left corner so auto-fire does not shatter the test crystal.
	rig.set_pointer_target(Vector2(-450.0, 200.0))
	for _i: int in range(30):
		await physics_frame

	# Pick a live crystal comfortably outside laser range.
	var target_crystal: StarCrystal = null
	var crystals_layer: Node = arena.get_node_or_null("CrystalsLayer")
	if crystals_layer != null:
		for child: Node in crystals_layer.get_children():
			if child is StarCrystal:
				var candidate := child as StarCrystal
				if candidate.is_alive() and candidate.global_position.distance_to(rig.global_position) > rig.base_laser_range + 40.0:
					target_crystal = candidate
					break

	assert_not_null(target_crystal, "crystal_pause_found_distant_crystal")
	if target_crystal == null:
		await _unmount_main_session(session)
		return true

	var visual := target_crystal.get_node_or_null("CrystalVisual") as Node2D
	var hp_bar_bg := target_crystal.get_node_or_null("HpBarBg") as Node2D
	assert_not_null(visual, "crystal_has_visual_node")
	assert_not_null(hp_bar_bg, "crystal_hp_bar_is_direct_child_outside_visual")
	if visual == null or hp_bar_bg == null:
		await _unmount_main_session(session)
		return true

	target_crystal.apply_damage(10.0)
	var rot_before: float = visual.rotation
	for _i: int in range(8):
		await process_frame
	assert_gt(visual.rotation, rot_before, "crystal_visual_rotates_while_active")
	assert_lt(absf(hp_bar_bg.global_rotation), 0.001, "crystal_hp_bar_stays_upright_while_spinning")

	# Trigger hit-flash and immediately pause: both rotation and hit-flash scale must freeze.
	target_crystal.apply_damage(5.0)
	await process_frame
	fake.simulate_pause(true)
	await process_frame
	var rot_when_paused: float = visual.rotation
	var scale_when_paused: Vector2 = visual.scale
	for _i: int in range(12):
		await process_frame
	assert_eq(visual.rotation, rot_when_paused, "crystal_rotation_frozen_while_paused")
	assert_eq(visual.scale, scale_when_paused, "crystal_flash_frozen_while_paused")

	fake.simulate_pause(false)
	for _i: int in range(8):
		await process_frame
	assert_gt(visual.rotation, rot_when_paused, "crystal_rotation_resumes_after_unpause")

	await _unmount_main_session(session)
	return true


func test_autofire_shatters_crystal_collects_shards_and_updates_hud() -> bool:
	var fake := FakePlatformBridge.new()
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "autofire_main_scene_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var hud: SiphonRunHud = session.get_hud()
	var rig: MiningRig = arena.get_mining_rig()

	assert_gt(float(arena.get_crystal_count()), 0.0, "arena_spawns_initial_star_crystals")
	var target_crystal: StarCrystal = arena.get_first_crystal()
	assert_not_null(target_crystal, "arena_has_live_star_crystal")
	if target_crystal == null:
		await _unmount_main_session(session)
		return true

	# Steer rig near crystal with ZERO clicks (auto-fire must destroy it and pull shards).
	rig.set_pointer_target(target_crystal.global_position)
	var frames: int = 0
	while arena.get_star_shards() == 0 and frames < 180:
		await physics_frame
		frames += 1

	var harvested: int = arena.get_star_shards()
	assert_gt(float(harvested), 0.0, "autofire_harvested_star_shards")
	assert_ge(float(arena.get_crystals_shattered()), 1.0, "autofire_shattered_at_least_one_crystal")

	var shards_text: String = hud.get_shards_label().text
	assert_true(shards_text.contains(str(harvested)), "hud_displays_harvested_star_shards")
	assert_false(shards_text.contains("$"), "hud_avoids_dollar_symbol")
	assert_false(shards_text.to_lower().contains("credit"), "hud_avoids_credits_term")

	# Manual Warp preserves 100% of harvested Star Shards.
	session.request_manual_warp()
	await process_frame
	var result: SiphonRunResult = session.get_last_run_result()
	assert_not_null(result, "warp_produces_run_result")
	if result != null:
		assert_eq(result.end_reason, SiphonRunResult.EndReason.MANUAL_WARP, "warp_result_reason")
		assert_eq(result.star_shards_collected, harvested, "warp_preserves_all_star_shards")
	assert_true(hud.get_summary_overlay().visible, "warp_shows_summary_overlay")

	await _unmount_main_session(session)
	return true


func test_timer_expiry_preserves_harvested_star_shards() -> bool:
	var fake := FakePlatformBridge.new()
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "timer_shards_main_scene_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	session.start_siphon_run(2.2)
	await physics_frame
	var arena: SiphonRunArena = session.get_arena()
	var rig: MiningRig = arena.get_mining_rig()
	var target_crystal: StarCrystal = arena.get_first_crystal()
	assert_not_null(target_crystal, "timer_shards_requires_crystal")
	if target_crystal == null:
		await _unmount_main_session(session)
		return true

	rig.set_pointer_target(target_crystal.global_position)

	var frames: int = 0
	while session.get_state() == GameSession.State.SIPHON_RUN and frames < 240:
		await physics_frame
		frames += 1

	assert_eq(session.get_state(), GameSession.State.RUN_SUMMARY, "timer_run_reaches_summary")
	var result: SiphonRunResult = session.get_last_run_result()
	assert_not_null(result, "timer_run_produces_result")
	if result != null:
		assert_eq(result.end_reason, SiphonRunResult.EndReason.TIMER_EXPIRED, "timer_run_end_reason")
		assert_gt(float(result.star_shards_collected), 0.0, "timer_run_collected_shards")
		assert_eq(result.star_shards_collected, arena.get_star_shards(), "timer_run_preserves_all_shards")

	await _unmount_main_session(session)
	return true


func test_hud_timer_warning_uses_theme_without_idle_override() -> bool:
	var fake := FakePlatformBridge.new()
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "hud_theme_main_scene_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	var hud: SiphonRunHud = session.get_hud()
	var timer_label: Label = hud.get_timer_label()
	await physics_frame

	assert_false(
		timer_label.has_theme_color_override("font_color"),
		"timer_uses_central_theme_above_warning_threshold"
	)

	hud.set_time_remaining(7.5, 35.0)
	assert_true(
		timer_label.has_theme_color_override("font_color"),
		"timer_applies_warning_color_override_at_or_below_8s"
	)

	hud.set_time_remaining(35.0, 35.0)
	assert_false(
		timer_label.has_theme_color_override("font_color"),
		"timer_removes_color_override_when_returning_above_threshold"
	)

	await _unmount_main_session(session)
	return true


func test_hud_shield_and_heat_gauges_update_and_clear_idle_overrides() -> bool:
	var fake := FakePlatformBridge.new()
	fake.device_type = "desktop"
	var vp: SubViewport = await _mount_viewport_session(fake)
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "gauges_session_instantiates")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var hud: SiphonRunHud = session.get_hud()
	var rig: MiningRig = arena.get_mining_rig()
	var shield_label: Label = hud.get_shield_label()
	var shield_bar: ProgressBar = hud.get_shield_bar()
	var heat_label: Label = hud.get_heat_label()
	var heat_bar: ProgressBar = hud.get_heat_bar()

	# Idle state uses central Theme with zero overrides.
	assert_eq(shield_label.text, "SHIELD 100%", "hud_shield_starts_at_100")
	assert_eq(shield_bar.value, 100.0, "hud_shield_bar_starts_at_100")
	assert_false(shield_label.has_theme_color_override("font_color"), "shield_idle_uses_theme_color")
	assert_false(shield_bar.has_theme_stylebox_override("fill"), "shield_idle_uses_theme_fill")

	assert_eq(heat_label.text, "HEAT 0%", "hud_heat_starts_at_0")
	assert_eq(heat_bar.value, 0.0, "hud_heat_bar_starts_at_0")
	assert_false(heat_label.has_theme_color_override("font_color"), "heat_idle_uses_theme_color")
	assert_false(heat_bar.has_theme_stylebox_override("fill"), "heat_idle_uses_theme_fill")

	# Low shield triggers warning overrides; full shield restores central Theme.
	rig.take_shield_damage(70.0)
	await process_frame
	assert_eq(shield_label.text, "SHIELD 30%", "hud_shield_updates_from_rig_damage")
	assert_eq(shield_bar.value, 30.0, "hud_shield_bar_updates_from_rig_damage")
	assert_true(shield_label.has_theme_color_override("font_color"), "low_shield_applies_warning_color")
	assert_true(shield_bar.has_theme_stylebox_override("fill"), "low_shield_applies_warning_fill")

	# Build heat past Vent Ready threshold -> verify VENT READY label & overrides.
	var lmb_down := InputEventMouseButton.new()
	lmb_down.button_index = MOUSE_BUTTON_LEFT
	lmb_down.pressed = true
	lmb_down.position = Vector2(640.0, 360.0)
	vp.push_input(lmb_down)
	var ready_frames: int = 0
	while rig.get_siphon_heat() < 30.0 and ready_frames < 120:
		await physics_frame
		ready_frames += 1
	assert_eq(heat_label.text, "VENT READY", "hud_heat_displays_vent_ready_at_25_plus")
	assert_gt(heat_bar.value, 25.0, "hud_heat_bar_tracks_rising_heat")
	assert_true(heat_label.has_theme_color_override("font_color"), "vent_ready_applies_label_override")
	assert_true(heat_bar.has_theme_stylebox_override("fill"), "vent_ready_applies_fill_override")

	# Push to Overheat -> verify OVERHEAT countdown label & overrides.
	var oh_frames: int = 0
	while not rig.is_overheated() and oh_frames < 220:
		await physics_frame
		oh_frames += 1
	var lmb_up := InputEventMouseButton.new()
	lmb_up.button_index = MOUSE_BUTTON_LEFT
	lmb_up.pressed = false
	lmb_up.position = Vector2(640.0, 360.0)
	vp.push_input(lmb_up)
	await process_frame
	assert_true(heat_label.text.begins_with("OVERHEAT "), "hud_heat_displays_overheat_countdown")
	assert_true(heat_label.has_theme_color_override("font_color"), "overheat_applies_label_override")
	assert_true(heat_bar.has_theme_stylebox_override("fill"), "overheat_applies_fill_override")

	# Restarting run resets Shield & Heat to idle and removes all temporary overrides.
	session.start_siphon_run()
	await process_frame
	assert_eq(shield_label.text, "SHIELD 100%", "restart_resets_shield_label")
	assert_false(shield_label.has_theme_color_override("font_color"), "restart_clears_shield_label_override")
	assert_false(shield_bar.has_theme_stylebox_override("fill"), "restart_clears_shield_fill_override")
	assert_eq(heat_label.text, "HEAT 0%", "restart_resets_heat_label")
	assert_false(heat_label.has_theme_color_override("font_color"), "restart_clears_heat_label_override")
	assert_false(heat_bar.has_theme_stylebox_override("fill"), "restart_clears_heat_fill_override")

	await _unmount_viewport_session(vp)
	return true


func _check_visible_controls_in_rect(hud_root: Control, screen: Rect2, label_prefix: String) -> bool:
	var all_inside: bool = true
	for node: Node in hud_root.find_children("*", "Control", true, false):
		var ctrl := node as Control
		if ctrl != null and ctrl.is_visible_in_tree():
			var rect: Rect2 = ctrl.get_global_rect()
			if not screen.encloses(rect):
				all_inside = false
				push_error("FAIL %s: %s rect=%s screen=%s" % [
					label_prefix,
					str(hud_root.get_path_to(ctrl)),
					str(rect),
					str(screen),
				])
	return all_inside


func _text_has_emoji(text: String) -> bool:
	for i: int in range(text.length()):
		var cp: int = text.unicode_at(i)
		if cp >= 0x1F300 or (cp >= 0x2600 and cp <= 0x27BF):
			return true
	return false


func test_responsive_hud_layout_16_9_and_1_1() -> bool:
	# Expanded virtual viewport sizes for 16:9, 1:1 square, ultrawide, and small 16:9 iframe,
	# tested across BOTH desktop and mobile PlatformServices device modes.
	var sizes: Array[Vector2i] = [
		Vector2i(1280, 720),
		Vector2i(1280, 1280),
		Vector2i(1707, 720),
		Vector2i(800, 450),
	]
	var device_modes: Array[String] = ["desktop", "mobile"]
	var main_packed := load("res://scenes/main.tscn") as PackedScene
	assert_not_null(main_packed, "layout_main_scene_loads")
	if main_packed == null:
		return true

	var services: PlatformServicesNode = _get_platform_services()
	for device_mode: String in device_modes:
		for vp_size: Vector2i in sizes:
			var tag := "%s_%dx%d" % [device_mode, vp_size.x, vp_size.y]
			var fake := FakePlatformBridge.new()
			fake.device_type = device_mode
			if services != null:
				services.set_bridge(fake)

			var vp := SubViewport.new()
			vp.size = vp_size
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			root.add_child(vp)

			var session := main_packed.instantiate() as GameSession
			vp.add_child(session)
			await process_frame
			await process_frame

			var hud: SiphonRunHud = session.get_hud()
			var hud_root: Control = hud.get_hud_root()
			assert_eq(hud_root.mouse_filter, Control.MOUSE_FILTER_IGNORE, "hud_root_ignores_mouse_%s" % tag)
			assert_not_null(hud_root.theme, "hud_root_has_central_theme_%s" % tag)
			if hud_root.theme != null:
				assert_ge(float(hud_root.theme.default_font_size), 20.0, "hud_base_font_readable_%s" % tag)

			var screen := Rect2(Vector2.ZERO, Vector2(vp_size)).grow(0.5)
			assert_true(
				_check_visible_controls_in_rect(hud_root, screen, "active_offscreen_%s" % tag),
				"active_hud_controls_within_viewport_%s" % tag
			)

			var shards_rect: Rect2 = hud.get_shards_label().get_global_rect()
			var timer_rect: Rect2 = hud.get_timer_label().get_global_rect()
			var warp_rect: Rect2 = hud.get_warp_button().get_global_rect()
			var status_rect: Rect2 = hud.get_status_panel().get_global_rect()
			assert_false(shards_rect.intersects(timer_rect), "shards_timer_no_overlap_%s" % tag)
			assert_false(timer_rect.intersects(warp_rect), "timer_warp_no_overlap_%s" % tag)
			assert_false(shards_rect.intersects(warp_rect), "shards_warp_no_overlap_%s" % tag)
			assert_false(status_rect.intersects(shards_rect), "status_top_no_overlap_%s" % tag)

			if device_mode == "desktop":
				assert_true(hud.get_desktop_hint_panel().is_visible_in_tree(), "desktop_hint_visible_%s" % tag)
				assert_false(hud.get_mobile_controls_box().is_visible_in_tree(), "mobile_box_hidden_%s" % tag)
				var hint_rect: Rect2 = hud.get_desktop_hint_panel().get_global_rect()
				assert_false(status_rect.intersects(hint_rect), "status_hint_no_overlap_%s" % tag)
				assert_false(hint_rect.intersects(warp_rect), "hint_warp_no_overlap_%s" % tag)
			else:
				assert_false(hud.get_desktop_hint_panel().is_visible_in_tree(), "desktop_hint_hidden_%s" % tag)
				assert_true(hud.get_mobile_controls_box().is_visible_in_tree(), "mobile_box_visible_%s" % tag)
				var vent_rect: Rect2 = hud.get_vent_button().get_global_rect()
				var boost_rect: Rect2 = hud.get_boost_button().get_global_rect()
				assert_false(status_rect.intersects(vent_rect), "status_vent_no_overlap_%s" % tag)
				assert_false(status_rect.intersects(boost_rect), "status_boost_no_overlap_%s" % tag)
				assert_false(vent_rect.intersects(boost_rect), "vent_boost_no_overlap_%s" % tag)
				assert_false(boost_rect.intersects(warp_rect), "boost_warp_no_overlap_%s" % tag)

			# Zero emoji and zero Esc prompt across all visible HUD labels/buttons.
			var bad_text_count: int = 0
			for node: Node in hud_root.find_children("*", "Control", true, false):
				var ctrl := node as Control
				if ctrl == null or not ctrl.is_visible_in_tree():
					continue
				var txt: String = ""
				if ctrl is Label:
					txt = (ctrl as Label).text
				elif ctrl is Button:
					txt = (ctrl as Button).text
				if not txt.is_empty():
					if _text_has_emoji(txt) or txt.to_lower().contains("esc"):
						bad_text_count += 1
			assert_eq(bad_text_count, 0, "hud_has_zero_emoji_or_esc_%s" % tag)

			# Verify PauseOverlay fits cleanly during an active Siphon Run.
			fake.simulate_pause(true)
			await process_frame
			await process_frame
			assert_true(
				_check_visible_controls_in_rect(hud_root, screen, "pause_active_offscreen_%s" % tag),
				"pause_overlay_within_viewport_%s" % tag
			)
			fake.simulate_pause(false)
			await process_frame

			# Verify Run Summary overlay fits cleanly and focuses RestartButton without Esc.
			session.request_manual_warp()
			await process_frame
			await process_frame

			assert_true(
				_check_visible_controls_in_rect(hud_root, screen, "summary_offscreen_%s" % tag),
				"summary_overlay_within_viewport_%s" % tag
			)
			assert_eq(vp.gui_get_focus_owner(), hud.get_restart_button(), "summary_focuses_restart_button_%s" % tag)

			# Verify PauseOverlay over SummaryOverlay fits, drops focus, and restores focus on resume.
			fake.simulate_pause(true)
			await process_frame
			await process_frame
			assert_true(
				_check_visible_controls_in_rect(hud_root, screen, "pause_summary_offscreen_%s" % tag),
				"pause_over_summary_within_viewport_%s" % tag
			)
			assert_true(
				vp.gui_get_focus_owner() != hud.get_restart_button(),
				"pause_over_summary_releases_restart_focus_%s" % tag
			)
			fake.simulate_pause(false)
			await process_frame
			assert_eq(
				vp.gui_get_focus_owner(),
				hud.get_restart_button(),
				"resume_summary_restores_restart_focus_%s" % tag
			)

			vp.queue_free()
			await process_frame

	if services != null:
		services.reset_to_default()
	return true


func test_no_dead_connections_and_architecture_boundaries() -> bool:
	var fake := FakePlatformBridge.new()
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "boundary_main_scene_instantiates")
	if session != null:
		var boundary_arena: SiphonRunArena = session.get_arena()
		if boundary_arena != null:
			boundary_arena.spawn_pulsar_wave(PulsarWave.Direction.LEFT_TO_RIGHT, 0.0, 2.0, 680.0, 35.0)
			await process_frame
		var nodes: Array[Node] = [session]
		nodes.append_array(session.find_children("*", "", true, false))
		var dead_connections: int = 0
		for n: Node in nodes:
			for conn: Dictionary in n.get_incoming_connections():
				var cb: Callable = conn["callable"]
				if not cb.is_valid():
					dead_connections += 1
		assert_eq(dead_connections, 0, "main_scene_has_zero_dead_signal_connections")
	await _unmount_main_session(session)

	# Enforce ADR-0001 & export boundaries: gameplay/UI scripts must never touch user://, Esc,
	# or test-only scripts (so Web export exclude_filter stays safe).
	var runtime_dirs: Array[String] = [
		"res://scripts/session",
		"res://scripts/arena",
		"res://scripts/ui",
		"res://scripts/platform",
	]
	for dir_path: String in runtime_dirs:
		for file_name: String in DirAccess.get_files_at(dir_path):
			if file_name.get_extension() != "gd":
				continue
			var full_path: String = dir_path.path_join(file_name)
			var src: String = FileAccess.get_file_as_string(full_path)
			if dir_path != "res://scripts/platform":
				assert_false(src.contains("user://"), "no_raw_user_path_in_%s" % file_name)
				assert_false(src.contains("KEY_ESCAPE"), "no_escape_key_in_%s" % file_name)
				assert_false(src.contains("ui_cancel"), "no_ui_cancel_in_%s" % file_name)
			if dir_path == "res://scripts/arena" or dir_path == "res://scripts/ui":
				assert_false(src.contains("PlatformServices"), "no_direct_platform_services_in_%s" % file_name)
			if file_name != "fake_platform_bridge.gd":
				assert_false(src.contains("FakePlatformBridge"), "no_fake_bridge_ref_in_%s" % file_name)
				assert_false(src.contains("res://tests/"), "no_tests_ref_in_%s" % file_name)
	return true


func _mount_viewport_session(fake: FakePlatformBridge, vp_size: Vector2i = Vector2i(1280, 720)) -> SubViewport:
	var services: PlatformServicesNode = _get_platform_services()
	if services != null:
		services.set_bridge(fake)
	var vp := SubViewport.new()
	vp.size = vp_size
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed != null:
		var session := packed.instantiate() as GameSession
		vp.add_child(session)
	await process_frame
	await process_frame
	return vp


func _unmount_viewport_session(vp: SubViewport) -> void:
	if is_instance_valid(vp):
		vp.queue_free()
	await process_frame
	var services: PlatformServicesNode = _get_platform_services()
	if services != null:
		services.reset_to_default()


func test_boost_overdrive_and_siphon_heat_cycle() -> bool:
	assert_true(InputMap.has_action("boost_overdrive"), "input_map_has_boost_overdrive")
	assert_true(InputMap.has_action("heat_vent"), "input_map_has_heat_vent")

	var fake := FakePlatformBridge.new()
	fake.device_type = "desktop"
	var vp: SubViewport = await _mount_viewport_session(fake)
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "boost_session_instantiates")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var hud: SiphonRunHud = session.get_hud()
	var rig: MiningRig = arena.get_mining_rig()
	var starter_crystal: StarCrystal = arena.get_first_crystal()
	assert_not_null(starter_crystal, "boost_requires_starter_crystal")
	if starter_crystal == null:
		await _unmount_viewport_session(vp)
		return true

	assert_false(rig.is_boosting(), "boost_starts_inactive")
	assert_eq(rig.get_siphon_heat(), 0.0, "siphon_heat_starts_at_zero")
	assert_eq(rig.get_effective_laser_dps(), rig.base_laser_dps, "idle_effective_dps_matches_base")
	assert_eq(rig.get_effective_laser_range(), rig.base_laser_range, "idle_effective_range_matches_base")
	assert_eq(rig.get_effective_magnet_radius(), rig.base_magnet_radius, "idle_effective_magnet_matches_base")

	# Measure unboosted laser damage over 6 physics frames on the nearby starter crystal.
	var hp_before_idle: float = starter_crystal.get_hp_ratio()
	for _i: int in range(6):
		await physics_frame
	var idle_hp_delta: float = hp_before_idle - starter_crystal.get_hp_ratio()
	assert_gt(idle_hp_delta, 0.0, "idle_autofire_damages_starter_crystal")

	# Hold LMB over open arena to activate Boost/Overdrive.
	var lmb_down := InputEventMouseButton.new()
	lmb_down.button_index = MOUSE_BUTTON_LEFT
	lmb_down.pressed = true
	lmb_down.position = Vector2(640.0, 360.0)
	vp.push_input(lmb_down)
	await process_frame

	assert_true(rig.is_boosting(), "lmb_hold_activates_boost_on_desktop")
	assert_gt(rig.get_effective_laser_dps(), rig.base_laser_dps * 1.5, "boost_increases_laser_dps")
	assert_gt(rig.get_effective_laser_range(), rig.base_laser_range * 1.2, "boost_increases_laser_range")
	assert_gt(rig.get_effective_magnet_radius(), rig.base_magnet_radius * 1.4, "boost_increases_magnet_radius")

	var hp_before_boost: float = starter_crystal.get_hp_ratio()
	for _i: int in range(6):
		await physics_frame
	var boost_hp_delta: float = hp_before_boost - starter_crystal.get_hp_ratio()
	assert_gt(boost_hp_delta, idle_hp_delta * 1.4, "boost_deals_significantly_more_crystal_damage")

	var laser_glow := rig.get_node_or_null("LaserGlow") as Line2D
	assert_not_null(laser_glow, "rig_has_laser_glow")
	if laser_glow != null and laser_glow.visible:
		assert_gt(laser_glow.width, 12.0, "boosted_laser_beam_is_visibly_wider")

	# Hold Boost a bit longer to build clear Siphon Heat.
	for _i: int in range(18):
		await physics_frame
	var heat_peak: float = rig.get_siphon_heat()
	assert_gt(heat_peak, 5.0, "boost_raises_siphon_heat")
	assert_true(rig.is_boosting(), "boost_still_active_before_hud_release")

	# Release LMB while cursor is over WarpButton (without pausing first):
	# Boost must release cleanly via _input and never stick ON.
	var warp_center: Vector2 = hud.get_warp_button().get_global_rect().get_center()
	var lmb_up_over_hud := InputEventMouseButton.new()
	lmb_up_over_hud.button_index = MOUSE_BUTTON_LEFT
	lmb_up_over_hud.pressed = false
	lmb_up_over_hud.position = warp_center
	vp.push_input(lmb_up_over_hud)
	await process_frame

	assert_false(rig.is_boosting(), "releasing_lmb_over_hud_stops_boost_cleanly")
	assert_eq(session.get_state(), GameSession.State.SIPHON_RUN, "releasing_lmb_over_warp_after_arena_hold_does_not_warp")

	# Re-press LMB and pause mid-boost to prove pause suspends boost & freezes heat.
	vp.push_input(lmb_down)
	await process_frame
	assert_true(rig.is_boosting(), "boost_re_engages_after_release")
	fake.simulate_pause(true)
	await process_frame
	var heat_paused_boost: float = rig.get_siphon_heat()
	for _i: int in range(12):
		await physics_frame
	assert_eq(rig.get_siphon_heat(), heat_paused_boost, "pause_freezes_siphon_heat_while_boosting")
	assert_false(rig.is_boosting(), "pause_suspends_boost_state")
	fake.simulate_pause(false)
	await process_frame
	vp.push_input(lmb_up_over_hud)
	await process_frame

	var heat_before_cool: float = rig.get_siphon_heat()
	for _i: int in range(12):
		await physics_frame
	var heat_after_cool: float = rig.get_siphon_heat()
	assert_lt(heat_after_cool, heat_before_cool, "siphon_heat_cools_passively_after_release")

	# Pause during passive cooling freezes heat.
	fake.simulate_pause(true)
	await process_frame
	var heat_paused_cool: float = rig.get_siphon_heat()
	for _i: int in range(12):
		await physics_frame
	assert_eq(rig.get_siphon_heat(), heat_paused_cool, "pause_freezes_passive_heat_cooling")
	fake.simulate_pause(false)
	await process_frame

	# Pressing LMB directly on WarpButton must NOT activate Boost.
	var lmb_press_warp := InputEventMouseButton.new()
	lmb_press_warp.button_index = MOUSE_BUTTON_LEFT
	lmb_press_warp.pressed = true
	lmb_press_warp.position = warp_center
	vp.push_input(lmb_press_warp)
	await process_frame
	assert_false(rig.is_boosting(), "lmb_press_on_warp_button_does_not_activate_boost")

	var mouse_move_off_warp := InputEventMouseMotion.new()
	mouse_move_off_warp.position = Vector2(640.0, 360.0)
	vp.push_input(mouse_move_off_warp)
	var lmb_release_outside := InputEventMouseButton.new()
	lmb_release_outside.button_index = MOUSE_BUTTON_LEFT
	lmb_release_outside.pressed = false
	lmb_release_outside.position = Vector2(640.0, 360.0)
	vp.push_input(lmb_release_outside)
	await process_frame
	assert_eq(session.get_state(), GameSession.State.SIPHON_RUN, "drag_off_warp_button_cancels_warp")

	# Behavioral range & magnet proof: a crystal at 245px (between 210 base and 283.5 boosted)
	# and a shard at 200px (between 150 base and 247.5 boosted) only react while Boosting.
	var crystals_layer: Node = arena.get_node_or_null("CrystalsLayer")
	var shards_layer: Node = arena.get_node_or_null("ShardsLayer")
	if crystals_layer != null and shards_layer != null:
		arena.min_crystal_count = 0
		arena.max_crystal_count = 1
		for child: Node in crystals_layer.get_children():
			child.queue_free()
		for child: Node in shards_layer.get_children():
			child.queue_free()
		await process_frame

		rig.global_position = Vector2(-150.0, 0.0)
		rig.set_pointer_target(rig.global_position)
		var crystal_scene := load("res://scenes/arena/star_crystal.tscn") as PackedScene
		var far_crystal := crystal_scene.instantiate() as StarCrystal
		far_crystal.max_hp = 60.0
		far_crystal.position = crystals_layer.to_local(rig.global_position + Vector2(245.0, 0.0))
		crystals_layer.add_child(far_crystal)

		var shard_scene := load("res://scenes/arena/star_shard_pickup.tscn") as PackedScene
		var far_shard := shard_scene.instantiate() as StarShardPickup
		far_shard.position = shards_layer.to_local(rig.global_position + Vector2(200.0, 0.0))
		shards_layer.add_child(far_shard)

		for _i: int in range(10):
			await physics_frame
		assert_eq(far_crystal.get_hp_ratio(), 1.0, "unboosted_laser_cannot_reach_crystal_at_245px")
		assert_ge(
			far_shard.global_position.distance_to(rig.global_position),
			198.0,
			"unboosted_magnet_does_not_pull_shard_at_200px"
		)

		vp.push_input(lmb_down)
		for _i: int in range(12):
			await physics_frame
		vp.push_input(lmb_release_outside)
		await process_frame
		assert_lt(far_crystal.get_hp_ratio(), 1.0, "boosted_laser_reaches_and_damages_crystal_at_245px")
		assert_lt(
			far_shard.global_position.distance_to(rig.global_position),
			185.0,
			"boosted_magnet_pulls_shard_from_200px"
		)

	await _unmount_viewport_session(vp)
	return true


func test_overheat_weakens_laser_for_2_5s_without_losing_shards() -> bool:
	var fake := FakePlatformBridge.new()
	fake.device_type = "desktop"
	var vp: SubViewport = await _mount_viewport_session(fake)
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "overheat_session_instantiates")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var rig: MiningRig = arena.get_mining_rig()
	assert_eq(rig.overheat_duration, 2.5, "overheat_duration_is_2_5_seconds")
	assert_false(rig.is_overheated(), "rig_starts_not_overheated")

	# Steer onto starter crystal to harvest Star Shards before overheating.
	var starter: StarCrystal = arena.get_first_crystal()
	if starter != null:
		rig.set_pointer_target(starter.global_position)

	# Hold LMB Boost continuously until Siphon Heat hits 100 and triggers Overheat.
	var lmb_down := InputEventMouseButton.new()
	lmb_down.button_index = MOUSE_BUTTON_LEFT
	lmb_down.pressed = true
	lmb_down.position = Vector2(640.0, 360.0)
	vp.push_input(lmb_down)

	var overheat_events: Array[float] = []
	var overheat_ended_events: Array[bool] = []
	rig.overheat_started.connect(func(dur: float) -> void: overheat_events.append(dur))
	rig.overheat_ended.connect(func() -> void: overheat_ended_events.append(true))

	var frames: int = 0
	while not rig.is_overheated() and frames < 240:
		await physics_frame
		frames += 1

	assert_true(rig.is_overheated(), "continuous_boost_triggers_overheat_at_max_heat")
	assert_eq(overheat_events.size(), 1, "overheat_started_emitted_once")
	if overheat_events.size() == 1:
		assert_eq(overheat_events[0], 2.5, "overheat_started_reports_2_5s")
	assert_gt(rig.get_overheat_remaining(), 2.3, "overheat_remaining_starts_near_2_5s")
	assert_le(rig.get_overheat_remaining(), 2.5, "overheat_remaining_capped_at_2_5s")
	assert_false(rig.is_boosting(), "overheat_disables_boost_even_while_lmb_held")
	assert_lt(rig.get_effective_laser_dps(), rig.base_laser_dps * 0.5, "overheat_weakens_effective_laser_dps")

	# Cozy Tension: Overheat must NOT end Siphon Run or wipe harvested Star Shards.
	var shards_at_overheat: int = arena.get_star_shards()
	assert_gt(float(shards_at_overheat), 0.0, "player_harvested_shards_prior_to_overheat")
	assert_eq(session.get_state(), GameSession.State.SIPHON_RUN, "overheat_does_not_end_siphon_run")

	# Release LMB while overheated and steer near a live crystal to compare weakened damage vs normal DPS.
	var lmb_up := InputEventMouseButton.new()
	lmb_up.button_index = MOUSE_BUTTON_LEFT
	lmb_up.pressed = false
	lmb_up.position = Vector2(640.0, 360.0)
	vp.push_input(lmb_up)
	await process_frame

	var live_crystal: StarCrystal = arena.get_first_crystal()
	if live_crystal != null:
		rig.set_pointer_target(live_crystal.global_position)
		for _i: int in range(30):
			await physics_frame
		if live_crystal.is_alive():
			var hp_overheat_start: float = live_crystal.get_hp_ratio()
			for _i: int in range(10):
				await physics_frame
			var overheat_damage_ratio: float = hp_overheat_start - live_crystal.get_hp_ratio()
			var expected_normal_ratio: float = (rig.base_laser_dps * (10.0 / 60.0)) / live_crystal.max_hp
			assert_gt(overheat_damage_ratio, 0.0, "overheated_laser_still_fires_weakly")
			assert_lt(overheat_damage_ratio, expected_normal_ratio * 0.6, "overheated_laser_deals_weakened_damage")

	# Platform pause must freeze overheat countdown and cooling heat.
	fake.simulate_pause(true)
	await process_frame
	var remaining_paused: float = rig.get_overheat_remaining()
	var heat_paused: float = rig.get_siphon_heat()
	for _i: int in range(15):
		await physics_frame
	assert_eq(rig.get_overheat_remaining(), remaining_paused, "pause_freezes_overheat_timer")
	assert_eq(rig.get_siphon_heat(), heat_paused, "pause_freezes_overheat_cooling")
	fake.simulate_pause(false)
	await process_frame

	# Wait until 2.5s Overheat finishes naturally.
	var cool_frames: int = 0
	while rig.is_overheated() and cool_frames < 210:
		await physics_frame
		cool_frames += 1

	assert_false(rig.is_overheated(), "overheat_ends_after_2_5s")
	assert_eq(overheat_ended_events.size(), 1, "overheat_ended_emitted_once")
	assert_eq(rig.get_overheat_remaining(), 0.0, "overheat_remaining_reaches_zero")
	assert_eq(rig.get_siphon_heat(), 0.0, "siphon_heat_cools_to_zero_after_overheat")
	assert_eq(rig.get_effective_laser_dps(), rig.base_laser_dps, "normal_laser_dps_restored_after_overheat")
	assert_eq(session.get_state(), GameSession.State.SIPHON_RUN, "run_remains_active_after_overheat_recovery")
	assert_ge(float(arena.get_star_shards()), float(shards_at_overheat), "overheat_preserves_100_percent_star_shards")

	await _unmount_viewport_session(vp)
	return true


func test_heat_vent_shockwave_camera_shake_and_space_focus_safety() -> bool:
	var fake := FakePlatformBridge.new()
	fake.device_type = "desktop"
	var vp: SubViewport = await _mount_viewport_session(fake)
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "vent_session_instantiates")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var hud: SiphonRunHud = session.get_hud()
	var rig: MiningRig = arena.get_mining_rig()
	var camera := arena.get_node_or_null("ArenaCamera") as ArenaCamera
	assert_not_null(camera, "arena_camera_uses_arena_camera_script")
	assert_eq(hud.get_warp_button().focus_mode, Control.FOCUS_NONE, "warp_button_has_focus_none")

	# Below min heat (25.0), Heat Vent must do nothing.
	assert_false(rig.can_heat_vent(), "cannot_heat_vent_at_zero_heat")
	var vent_events: Array[Dictionary] = []
	rig.heat_vented.connect(func(origin: Vector2, vented: float, radius: float, damage: float) -> void:
		vent_events.append({"origin": origin, "vented": vented, "radius": radius, "damage": damage})
	)

	var rmb_down := InputEventMouseButton.new()
	rmb_down.button_index = MOUSE_BUTTON_RIGHT
	rmb_down.pressed = true
	rmb_down.position = Vector2(640.0, 360.0)
	vp.push_input(rmb_down)
	await process_frame
	assert_eq(vent_events.size(), 0, "rmb_vent_ignored_below_min_heat")

	# Position rig close to starter crystal, build high heat (>= 65) via LMB Boost,
	# then trigger Heat Vent with RMB.
	var starter: StarCrystal = arena.get_first_crystal()
	if starter != null:
		rig.set_pointer_target(starter.global_position + Vector2(-95.0, 0.0))

	var lmb_down := InputEventMouseButton.new()
	lmb_down.button_index = MOUSE_BUTTON_LEFT
	lmb_down.pressed = true
	lmb_down.position = Vector2(640.0, 360.0)
	vp.push_input(lmb_down)

	var heat_frames: int = 0
	while rig.get_siphon_heat() < 65.0 and heat_frames < 180:
		await physics_frame
		heat_frames += 1

	var lmb_up := InputEventMouseButton.new()
	lmb_up.button_index = MOUSE_BUTTON_LEFT
	lmb_up.pressed = false
	lmb_up.position = Vector2(640.0, 360.0)
	vp.push_input(lmb_up)
	await process_frame

	assert_true(rig.can_heat_vent(), "can_heat_vent_above_min_heat")
	var heat_before_rmb_vent: float = rig.get_siphon_heat()
	assert_ge(heat_before_rmb_vent, 60.0, "built_high_heat_before_vent")

	# Ensure at least one live crystal sits within the Heat Vent blast radius.
	var blast_target: StarCrystal = arena.get_first_crystal()
	if blast_target != null:
		rig.global_position = blast_target.global_position + Vector2(-90.0, 0.0)
		rig.set_pointer_target(rig.global_position)
	var shattered_before: int = arena.get_crystals_shattered()
	var target_hp_before: float = blast_target.get_hp_ratio() if blast_target != null else 0.0

	vp.push_input(rmb_down)
	await process_frame

	assert_eq(vent_events.size(), 1, "rmb_triggers_heat_vent_once")
	assert_eq(rig.get_siphon_heat(), 0.0, "heat_vent_dumps_siphon_heat_to_zero")
	if vent_events.size() == 1:
		var ev: Dictionary = vent_events[0]
		var ev_radius: float = ev["radius"]
		var ev_damage: float = ev["damage"]
		assert_gt(ev_radius, 180.0, "high_heat_vent_has_large_radius")
		assert_gt(ev_damage, 60.0, "high_heat_vent_deals_high_damage")

	var damaged_or_shattered: bool = (
		arena.get_crystals_shattered() > shattered_before
		or (blast_target != null and (not blast_target.is_alive() or blast_target.get_hp_ratio() < target_hp_before))
	)
	assert_true(damaged_or_shattered, "heat_vent_shockwave_damages_or_shatters_nearby_crystal")

	var effects_layer: Node = arena.get_node_or_null("EffectsLayer")
	assert_not_null(effects_layer, "arena_has_effects_layer")
	if effects_layer != null:
		assert_gt(float(effects_layer.get_child_count()), 0.0, "heat_vent_spawns_shockwave_ring_effect")

	# Verify ArenaCamera trauma shake, pause freeze, and exact rest recovery.
	if camera != null:
		assert_gt(camera.get_trauma(), 0.2, "heat_vent_adds_camera_trauma")
		fake.simulate_pause(true)
		await process_frame
		var trauma_when_paused: float = camera.get_trauma()
		var pause_start_ms: int = Time.get_ticks_msec()
		while Time.get_ticks_msec() - pause_start_ms < 80:
			await process_frame
		assert_eq(camera.get_trauma(), trauma_when_paused, "pause_freezes_camera_trauma_decay")
		fake.simulate_pause(false)
		await process_frame

		var decay_start_ms: int = Time.get_ticks_msec()
		while camera.get_trauma() > 0.0 and Time.get_ticks_msec() - decay_start_ms < 1500:
			await process_frame
		assert_eq(camera.get_trauma(), 0.0, "camera_trauma_decays_to_zero")
		assert_eq(camera.offset, Vector2.ZERO, "camera_offset_restores_exact_rest")
		assert_eq(camera.rotation, 0.0, "camera_rotation_restores_exact_rest")

	# Critical focus safety: finish run -> restart from SummaryOverlay (where RestartButton had focus)
	# -> build heat -> press Space -> must trigger Heat Vent and NEVER trigger MANUAL_WARP!
	session.request_manual_warp()
	await process_frame
	assert_eq(session.get_state(), GameSession.State.RUN_SUMMARY, "vent_test_entered_summary")
	hud.get_restart_button().pressed.emit()
	await process_frame
	await process_frame
	assert_eq(session.get_state(), GameSession.State.SIPHON_RUN, "vent_test_restarted_run")

	vp.push_input(lmb_down)
	var low_heat_frames: int = 0
	while rig.get_siphon_heat() < 32.0 and low_heat_frames < 120:
		await physics_frame
		low_heat_frames += 1
	vp.push_input(lmb_up)
	await process_frame

	var space_down := InputEventKey.new()
	space_down.keycode = KEY_SPACE
	space_down.physical_keycode = KEY_SPACE
	space_down.pressed = true
	vp.push_input(space_down)
	await process_frame

	assert_eq(session.get_state(), GameSession.State.SIPHON_RUN, "space_for_heat_vent_never_triggers_manual_warp")
	assert_eq(vent_events.size(), 2, "space_triggers_heat_vent")
	assert_eq(rig.get_siphon_heat(), 0.0, "space_heat_vent_dumps_heat_to_zero")
	if vent_events.size() == 2:
		var high_dmg: float = vent_events[0]["damage"]
		var low_dmg: float = vent_events[1]["damage"]
		assert_gt(high_dmg, low_dmg, "higher_heat_vent_scales_stronger_than_low_heat_vent")

	# Heat Vent must be blocked while Overheated.
	vp.push_input(lmb_down)
	var oh_frames: int = 0
	while not rig.is_overheated() and oh_frames < 240:
		await physics_frame
		oh_frames += 1
	vp.push_input(lmb_up)
	await process_frame
	assert_true(rig.is_overheated(), "entered_overheat_for_vent_block_check")
	assert_false(rig.can_heat_vent(), "cannot_heat_vent_while_overheated")
	vp.push_input(space_down)
	await process_frame
	assert_eq(vent_events.size(), 2, "space_vent_ignored_while_overheated")

	await _unmount_viewport_session(vp)
	return true


func test_pulsar_wave_telegraph_shield_and_cozy_tension_auto_warp() -> bool:
	var fake := FakePlatformBridge.new()
	fake.device_type = "desktop"
	var vp: SubViewport = await _mount_viewport_session(fake)
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "pulsar_session_instantiates")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var hud: SiphonRunHud = session.get_hud()
	var rig: MiningRig = arena.get_mining_rig()
	var camera := arena.get_node_or_null("ArenaCamera") as ArenaCamera

	assert_eq(rig.get_shield(), rig.max_shield, "rig_starts_at_full_shield")
	assert_eq(rig.max_shield, 100.0, "rig_max_shield_is_100")

	# Harvest Star Shards before testing Shield depletion so we prove 100% shard safety.
	var starter: StarCrystal = arena.get_first_crystal()
	if starter != null:
		rig.set_pointer_target(starter.global_position)
	var harvest_frames: int = 0
	while arena.get_star_shards() == 0 and harvest_frames < 180:
		await physics_frame
		harvest_frames += 1
	assert_gt(float(arena.get_star_shards()), 0.0, "pulsar_test_harvested_star_shards")

	# Park rig cleanly near center and prevent automatic waves during deterministic wave checks.
	arena.pulsar_first_delay = 99.0
	rig.global_position = Vector2(0.0, 25.0)
	rig.set_pointer_target(rig.global_position)
	await physics_frame

	# Wave 1: Aimed directly at rig Y. Must telegraph first with zero damage.
	var wave1: PulsarWave = arena.spawn_pulsar_wave(
		PulsarWave.Direction.LEFT_TO_RIGHT,
		rig.global_position.y,
		0.30,
		1800.0,
		35.0
	)
	assert_not_null(wave1, "spawn_pulsar_wave_returns_wave")
	if wave1 == null:
		await _unmount_viewport_session(vp)
		return true

	assert_eq(wave1.collision_layer, 8, "pulsar_wave_uses_hazards_collision_layer_4")
	assert_eq(wave1.get_phase(), PulsarWave.Phase.TELEGRAPH, "pulsar_wave_starts_in_telegraph_phase")
	assert_eq(arena.get_active_pulsar_waves().size(), 1, "active_pulsar_waves_tracks_spawned_wave")

	var telegraph_band := wave1.get_node_or_null("TelegraphBand") as CanvasItem
	var wave_glow := wave1.get_node_or_null("WaveGlow") as CanvasItem
	assert_not_null(telegraph_band, "pulsar_wave_has_telegraph_visual")
	assert_not_null(wave_glow, "pulsar_wave_has_sweep_visual")
	if telegraph_band != null:
		assert_true(telegraph_band.visible, "telegraph_visual_visible_before_sweep")
	if wave_glow != null:
		assert_false(wave_glow.visible, "sweep_visual_hidden_during_telegraph")

	# Wait 6 ticks during telegraph: rig stands inside lane and takes ZERO damage.
	for _i: int in range(6):
		await physics_frame
	assert_eq(wave1.get_phase(), PulsarWave.Phase.TELEGRAPH, "wave_still_telegraphing_before_duration")
	assert_eq(rig.get_shield(), 100.0, "telegraph_phase_deals_zero_shield_damage")

	# Pause freezes telegraph countdown cleanly.
	fake.simulate_pause(true)
	await process_frame
	var telegraph_paused: float = wave1.get_telegraph_remaining()
	for _i: int in range(12):
		await physics_frame
	assert_eq(wave1.get_telegraph_remaining(), telegraph_paused, "pause_freezes_pulsar_wave_telegraph")
	fake.simulate_pause(false)
	await process_frame

	# Wait for wave1 to sweep across rig and finish.
	var saw_sweeping: bool = false
	var saw_hit_trauma: bool = false
	var sweep_frames: int = 0
	while is_instance_valid(wave1) and sweep_frames < 120:
		await physics_frame
		sweep_frames += 1
		if is_instance_valid(wave1) and wave1.get_phase() == PulsarWave.Phase.SWEEPING:
			saw_sweeping = true
		if camera != null and camera.get_trauma() > 0.2:
			saw_hit_trauma = true

	assert_true(saw_sweeping, "pulsar_wave_transitions_to_sweeping_phase")
	assert_true(saw_hit_trauma, "pulsar_wave_hit_shakes_camera")
	assert_eq(rig.get_shield(), 65.0, "pulsar_wave_damages_rig_shield_exactly_once")
	assert_eq(session.get_state(), GameSession.State.SIPHON_RUN, "single_wave_hit_keeps_run_active")

	# Wait out post-hit invulnerability (0.75s = 45 ticks), then verify dodging a wave in another lane deals 0 damage.
	for _i: int in range(52):
		await physics_frame

	rig.global_position = Vector2(0.0, -170.0)
	rig.set_pointer_target(rig.global_position)
	var dodge_wave: PulsarWave = arena.spawn_pulsar_wave(
		PulsarWave.Direction.RIGHT_TO_LEFT,
		180.0,
		0.15,
		2200.0,
		35.0
	)
	var dodge_frames: int = 0
	while is_instance_valid(dodge_wave) and dodge_frames < 120:
		await physics_frame
		dodge_frames += 1
	assert_eq(rig.get_shield(), 65.0, "dodging_out_of_pulsar_lane_avoids_shield_damage")

	# Wave 3 reduces Shield 65 -> 30; Wave 4 reduces Shield 30 -> 0 and auto-warps with 100% Star Shards safe!
	var wave3: PulsarWave = arena.spawn_pulsar_wave(
		PulsarWave.Direction.TOP_TO_BOTTOM,
		rig.global_position.x,
		0.12,
		2200.0,
		35.0
	)
	var w3_frames: int = 0
	while is_instance_valid(wave3) and w3_frames < 120:
		await physics_frame
		w3_frames += 1
	assert_eq(rig.get_shield(), 30.0, "second_hit_reduces_shield_to_30")
	assert_eq(session.get_state(), GameSession.State.SIPHON_RUN, "shield_above_zero_keeps_run_active")

	for _i: int in range(52):
		await physics_frame

	var shards_before_depletion: int = arena.get_star_shards()
	var stop_count_before: int = fake.gameplay_stop_count
	var _wave4: PulsarWave = arena.spawn_pulsar_wave(
		PulsarWave.Direction.BOTTOM_TO_TOP,
		rig.global_position.x,
		0.12,
		2200.0,
		35.0
	)
	var w4_frames: int = 0
	while session.get_state() == GameSession.State.SIPHON_RUN and w4_frames < 120:
		await physics_frame
		w4_frames += 1

	assert_eq(rig.get_shield(), 0.0, "third_hit_depletes_shield_to_zero")
	assert_eq(session.get_state(), GameSession.State.RUN_SUMMARY, "shield_depletion_auto_warps_to_summary")
	assert_eq(fake.gameplay_stop_count, stop_count_before + 1, "shield_depletion_notifies_gameplay_stop")
	var result: SiphonRunResult = session.get_last_run_result()
	assert_not_null(result, "shield_depletion_produces_run_result")
	if result != null:
		assert_eq(
			result.end_reason,
			SiphonRunResult.EndReason.SHIELD_DEPLETED,
			"shield_depletion_records_shield_depleted_reason"
		)
		assert_eq(
			result.star_shards_collected,
			shards_before_depletion,
			"cozy_tension_preserves_100_percent_star_shards_on_shield_zero"
		)
	var reason_label := hud.get_node_or_null("%SummaryReasonLabel") as Label
	if reason_label != null:
		assert_eq(
			reason_label.text,
			"Emergency Warp (100% Star Shards Safe)",
			"summary_shows_cozy_tension_emergency_warp_text"
		)

	# Restart resets Shield to 100 and auto-spawns periodic Pulsar Waves during active runs.
	arena.pulsar_first_delay = 0.25
	arena.pulsar_wave_interval = 0.40
	hud.get_restart_button().pressed.emit()
	await process_frame
	await process_frame
	assert_eq(session.get_state(), GameSession.State.SIPHON_RUN, "can_restart_after_shield_depletion")
	assert_eq(rig.get_shield(), 100.0, "restart_restores_full_shield")

	var auto_frames: int = 0
	while arena.get_active_pulsar_waves().is_empty() and auto_frames < 60:
		await physics_frame
		auto_frames += 1
	assert_gt(
		float(arena.get_active_pulsar_waves().size()),
		0.0,
		"arena_auto_spawns_periodic_pulsar_waves"
	)

	await _unmount_viewport_session(vp)
	return true


func test_adaptive_device_hud_and_mobile_multitouch_controls() -> bool:
	# 1. Desktop device_type on small viewport still shows desktop hints and hides touch buttons.
	var desktop_fake := FakePlatformBridge.new()
	desktop_fake.device_type = "desktop"
	var desktop_vp: SubViewport = await _mount_viewport_session(desktop_fake, Vector2i(800, 450))
	var desktop_session := desktop_vp.get_child(0) as GameSession
	assert_not_null(desktop_session, "desktop_adaptive_session_instantiates")
	if desktop_session != null:
		var desktop_hud: SiphonRunHud = desktop_session.get_hud()
		assert_true(
			desktop_hud.get_desktop_hint_panel().is_visible_in_tree(),
			"desktop_device_shows_desktop_hint_panel_even_at_800x450"
		)
		assert_false(
			desktop_hud.get_mobile_controls_box().is_visible_in_tree(),
			"desktop_device_hides_mobile_controls_box"
		)
		assert_false(desktop_hud.get_boost_button().is_visible_in_tree(), "desktop_hides_boost_button")
		assert_false(desktop_hud.get_vent_button().is_visible_in_tree(), "desktop_hides_vent_button")
		var hint_text: String = desktop_hud.get_desktop_hint_label().text
		assert_true(hint_text.contains("LMB"), "desktop_hint_mentions_lmb")
		assert_true(hint_text.contains("Space"), "desktop_hint_mentions_space")
		assert_false(hint_text.to_lower().contains("esc"), "desktop_hint_has_no_esc")
	await _unmount_viewport_session(desktop_vp)

	# 2. Mobile device_type on desktop-sized viewport hides desktop hints and shows touch controls.
	var mobile_fake := FakePlatformBridge.new()
	mobile_fake.device_type = "mobile"
	var mobile_vp: SubViewport = await _mount_viewport_session(mobile_fake, Vector2i(1280, 720))
	var session := mobile_vp.get_child(0) as GameSession
	assert_not_null(session, "mobile_adaptive_session_instantiates")
	if session == null:
		await _unmount_viewport_session(mobile_vp)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var hud: SiphonRunHud = session.get_hud()
	var rig: MiningRig = arena.get_mining_rig()
	var boost_btn: Button = hud.get_boost_button()
	var vent_btn: Button = hud.get_vent_button()

	assert_false(
		hud.get_desktop_hint_panel().is_visible_in_tree(),
		"mobile_device_hides_desktop_hint_panel_even_at_1280x720"
	)
	assert_true(hud.get_mobile_controls_box().is_visible_in_tree(), "mobile_device_shows_mobile_controls_box")
	assert_true(boost_btn.is_visible_in_tree(), "mobile_shows_boost_button")
	assert_true(vent_btn.is_visible_in_tree(), "mobile_shows_vent_button")
	assert_eq(boost_btn.focus_mode, Control.FOCUS_NONE, "boost_button_has_focus_none")
	assert_eq(vent_btn.focus_mode, Control.FOCUS_NONE, "vent_button_has_focus_none")

	# 3. Single-finger touch over VentButton (even at 0 heat!) must NOT steer the rig.
	var start_pos: Vector2 = rig.global_position
	var vent_center: Vector2 = vent_btn.get_global_rect().get_center()
	var boost_center: Vector2 = boost_btn.get_global_rect().get_center()

	var touch_vent_idle := InputEventScreenTouch.new()
	touch_vent_idle.index = 0
	touch_vent_idle.pressed = true
	touch_vent_idle.position = vent_center
	mobile_vp.push_input(touch_vent_idle)
	var emu_motion_vent := InputEventMouseMotion.new()
	emu_motion_vent.device = InputEvent.DEVICE_ID_EMULATION
	emu_motion_vent.position = vent_center
	mobile_vp.push_input(emu_motion_vent)
	for _i: int in range(15):
		await physics_frame
	assert_lt(rig.global_position.distance_to(start_pos), 1.0, "touch_over_vent_button_does_not_steer_rig")

	var release_vent_idle := InputEventScreenTouch.new()
	release_vent_idle.index = 0
	release_vent_idle.pressed = false
	release_vent_idle.position = vent_center
	mobile_vp.push_input(release_vent_idle)
	await process_frame

	# 4. Touching open arena + Godot's emulated LMB mouse press on mobile MUST steer and NOT activate Boost!
	var steer_down := InputEventScreenTouch.new()
	steer_down.index = 0
	steer_down.pressed = true
	steer_down.position = Vector2(260.0, 360.0)
	mobile_vp.push_input(steer_down)

	var emu_lmb := InputEventMouseButton.new()
	emu_lmb.device = InputEvent.DEVICE_ID_EMULATION
	emu_lmb.button_index = MOUSE_BUTTON_LEFT
	emu_lmb.pressed = true
	emu_lmb.position = Vector2(260.0, 360.0)
	mobile_vp.push_input(emu_lmb)

	for _i: int in range(18):
		await physics_frame
	assert_lt(rig.global_position.x, start_pos.x - 20.0, "mobile_finger_0_steers_rig_leftward")
	assert_false(rig.is_boosting(), "mobile_arena_touch_and_emulated_lmb_never_trigger_boost")

	# 5. Simultaneous multi-touch: while Finger 0 is held on arena, Finger 1 holds BoostButton!
	var finger1_boost_down := InputEventScreenTouch.new()
	finger1_boost_down.index = 1
	finger1_boost_down.pressed = true
	finger1_boost_down.position = boost_center
	mobile_vp.push_input(finger1_boost_down)
	await process_frame
	assert_true(rig.is_boosting(), "multitouch_finger_1_on_boost_button_activates_boost")

	# Drag Finger 0 further left/up while Finger 1 holds BoostButton: rig follows Finger 0, NOT bottom-right!
	var steer_drag := InputEventScreenDrag.new()
	steer_drag.index = 0
	steer_drag.position = Vector2(220.0, 260.0)
	mobile_vp.push_input(steer_drag)

	var boost_frames: int = 0
	while rig.get_siphon_heat() < 35.0 and boost_frames < 120:
		await physics_frame
		boost_frames += 1
	assert_ge(rig.get_siphon_heat(), 35.0, "multitouch_boost_builds_siphon_heat")
	assert_lt(rig.global_position.x, 0.0, "multitouch_boost_does_not_hijack_finger_0_steering")

	# Releasing Finger 1 even dragged off BoostButton stops Boost cleanly.
	var finger1_boost_up := InputEventScreenTouch.new()
	finger1_boost_up.index = 1
	finger1_boost_up.pressed = false
	finger1_boost_up.position = boost_center + Vector2(-90.0, -90.0)
	mobile_vp.push_input(finger1_boost_up)
	await process_frame
	assert_false(rig.is_boosting(), "multitouch_finger_1_release_stops_boost")

	# 6. Simultaneous multi-touch Vent: while Finger 0 still steers, Finger 1 taps VentButton!
	var vent_events: Array[float] = []
	rig.heat_vented.connect(func(_origin: Vector2, vented: float, _r: float, _d: float) -> void:
		vent_events.append(vented)
	)
	var finger1_vent_down := InputEventScreenTouch.new()
	finger1_vent_down.index = 1
	finger1_vent_down.pressed = true
	finger1_vent_down.position = vent_center
	mobile_vp.push_input(finger1_vent_down)
	var finger1_vent_up := InputEventScreenTouch.new()
	finger1_vent_up.index = 1
	finger1_vent_up.pressed = false
	finger1_vent_up.position = vent_center
	mobile_vp.push_input(finger1_vent_up)
	await process_frame

	assert_eq(vent_events.size(), 1, "multitouch_finger_1_tap_on_vent_triggers_heat_vent_once")
	assert_eq(rig.get_siphon_heat(), 0.0, "multitouch_vent_dumps_siphon_heat")
	assert_lt(rig.global_position.x, 0.0, "multitouch_vent_does_not_pull_rig_to_bottom_right")

	# Release Finger 0 (and matching emulated LMB) and verify pause clears active mobile boost.
	var steer_up := InputEventScreenTouch.new()
	steer_up.index = 0
	steer_up.pressed = false
	steer_up.position = Vector2(220.0, 260.0)
	mobile_vp.push_input(steer_up)
	var emu_lmb_up := InputEventMouseButton.new()
	emu_lmb_up.device = InputEvent.DEVICE_ID_EMULATION
	emu_lmb_up.button_index = MOUSE_BUTTON_LEFT
	emu_lmb_up.pressed = false
	emu_lmb_up.position = Vector2(220.0, 260.0)
	mobile_vp.push_input(emu_lmb_up)

	mobile_vp.push_input(finger1_boost_down)
	await process_frame
	assert_true(rig.is_boosting(), "mobile_boost_active_before_pause")
	mobile_fake.simulate_pause(true)
	await process_frame
	assert_false(rig.is_boosting(), "pause_clears_mobile_boost")
	mobile_fake.simulate_pause(false)
	await process_frame
	assert_false(rig.is_boosting(), "mobile_boost_stays_off_after_pause_until_pressed_again")

	# 7. Single-finger touch on BoostButton (dragged off & released) must boost without steering rig,
	#    and single-finger tap on VentButton must fire heat_vented at most ONCE (no double-emit).
	rig.global_position = Vector2(-120.0, 0.0)
	rig.set_pointer_target(rig.global_position)
	await physics_frame
	var pos_before_single_boost: Vector2 = rig.global_position
	var f0_boost_down := InputEventScreenTouch.new()
	f0_boost_down.index = 0
	f0_boost_down.pressed = true
	f0_boost_down.position = boost_center
	mobile_vp.push_input(f0_boost_down)
	var f0_boost_frames: int = 0
	while rig.get_siphon_heat() < 30.0 and f0_boost_frames < 120:
		await physics_frame
		f0_boost_frames += 1
	assert_true(rig.is_boosting(), "single_finger_boost_button_activates_boost")
	assert_lt(
		rig.global_position.distance_to(pos_before_single_boost),
		1.0,
		"single_finger_boost_button_does_not_steer_rig"
	)
	var f0_boost_up := InputEventScreenTouch.new()
	f0_boost_up.index = 0
	f0_boost_up.pressed = false
	f0_boost_up.position = boost_center + Vector2(-80.0, -80.0)
	mobile_vp.push_input(f0_boost_up)
	await process_frame
	assert_false(rig.is_boosting(), "single_finger_boost_release_off_button_stops_boost")

	var vents_before_single_tap: int = vent_events.size()
	var f0_vent_down := InputEventScreenTouch.new()
	f0_vent_down.index = 0
	f0_vent_down.pressed = true
	f0_vent_down.position = vent_center
	mobile_vp.push_input(f0_vent_down)
	var f0_vent_up := InputEventScreenTouch.new()
	f0_vent_up.index = 0
	f0_vent_up.pressed = false
	f0_vent_up.position = vent_center
	mobile_vp.push_input(f0_vent_up)
	await process_frame
	assert_eq(
		vent_events.size(),
		vents_before_single_tap + 1,
		"single_finger_vent_tap_emits_exactly_once_without_double_fire"
	)

	await _unmount_viewport_session(mobile_vp)
	return true
