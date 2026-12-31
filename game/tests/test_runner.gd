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
		"test_responsive_hud_layout_16_9_and_1_1",
		"test_no_dead_connections_and_architecture_boundaries",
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


func test_responsive_hud_layout_16_9_and_1_1() -> bool:
	# Expanded virtual viewport sizes for 16:9, 1:1 square, ultrawide, and small 16:9 iframe.
	var sizes: Array[Vector2i] = [
		Vector2i(1280, 720),
		Vector2i(1280, 1280),
		Vector2i(1707, 720),
		Vector2i(800, 450),
	]
	var main_packed := load("res://scenes/main.tscn") as PackedScene
	assert_not_null(main_packed, "layout_main_scene_loads")
	if main_packed == null:
		return true

	var services: PlatformServicesNode = _get_platform_services()
	for vp_size: Vector2i in sizes:
		var tag := "%dx%d" % [vp_size.x, vp_size.y]
		var fake := FakePlatformBridge.new()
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
		assert_false(shards_rect.intersects(timer_rect), "shards_timer_no_overlap_%s" % tag)
		assert_false(timer_rect.intersects(warp_rect), "timer_warp_no_overlap_%s" % tag)
		assert_false(shards_rect.intersects(warp_rect), "shards_warp_no_overlap_%s" % tag)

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
			if file_name != "fake_platform_bridge.gd":
				assert_false(src.contains("FakePlatformBridge"), "no_fake_bridge_ref_in_%s" % file_name)
				assert_false(src.contains("res://tests/"), "no_tests_ref_in_%s" % file_name)
	return true
