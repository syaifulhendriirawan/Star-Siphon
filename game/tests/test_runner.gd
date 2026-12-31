# Headless SceneTree test runner for Star-Siphon (Working Title).
# Run:
#   godot --headless --path game --script res://tests/test_runner.gd
# Failure-detection self-check (must exit 1):
#   godot --headless --path game --script res://tests/test_runner.gd -- --self-test-fail
extends SceneTree

var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	await _run_all()
	await process_frame
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _run_all() -> void:
	await process_frame
	var user_args: PackedStringArray = OS.get_cmdline_user_args()
	if "--self-test-fail" in user_args:
		assert_eq(1, 2, "self_test_intentional_failure")
		return

	var tests: Array[String] = [
		"test_project_web_compatibility_config",
		"test_platform_bridge_fake_contract",
		"test_platform_bridge_local_save_roundtrip",
		"test_platform_services_autoload_seam",
		"test_session_instant_start_and_platform_signals",
		"test_session_manual_warp_ends_run_and_can_restart",
		"test_session_timer_expiry_ends_siphon_run",
		"test_session_platform_pause_suspends_timer_without_esc",
		"test_mining_rig_inertia_follow_and_arena_clamping",
		"test_mining_rig_touch_input_and_pause_respect",
		"test_autofire_shatters_crystal_collects_shards_and_updates_hud",
		"test_timer_expiry_preserves_harvested_star_shards",
		"test_responsive_hud_layout_16_9_and_1_1",
		"test_no_dead_connections_and_architecture_boundaries",
	]
	for test_name: String in tests:
		var finished: Variant = await call(test_name)
		if finished != true:
			failed += 1
			push_error("FAIL %s: did not finish cleanly (runtime error or returned false)" % test_name)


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
	return true


func test_platform_bridge_fake_contract() -> bool:
	var script_path := "res://scripts/platform/fake_platform_bridge.gd"
	assert_true(ResourceLoader.exists(script_path), "fake_platform_bridge_exists")
	if not ResourceLoader.exists(script_path):
		return true

	var fake_script := load(script_path) as Script
	assert_not_null(fake_script, "fake_platform_bridge_loads")
	var fake: Variant = fake_script.new()
	fake.init()
	fake.notify_game_ready()
	fake.notify_gameplay_start()
	fake.notify_gameplay_stop()

	assert_eq(fake.init_count, 1, "fake_init_count")
	assert_eq(fake.game_ready_count, 1, "fake_game_ready_count")
	assert_eq(fake.gameplay_start_count, 1, "fake_gameplay_start_count")
	assert_eq(fake.gameplay_stop_count, 1, "fake_gameplay_stop_count")

	assert_eq(fake.load_data(), "", "fake_initial_load_empty")
	var sample_payload := '{"aether_energy":42,"legacy_points":3}'
	assert_true(fake.save_data(sample_payload), "fake_save_returns_true")
	assert_eq(fake.load_data(), sample_payload, "fake_load_roundtrip")
	assert_eq(fake.saved_payloads.size(), 1, "fake_records_saved_payloads")

	assert_eq(fake.get_device_type(), "desktop", "fake_default_device_desktop")
	assert_eq(fake.get_language(), "en", "fake_default_language_en")
	assert_true(fake.is_audio_enabled(), "fake_default_audio_enabled")
	assert_true(fake.is_external_links_allowed(), "fake_default_external_links")
	assert_false(fake.is_rewarded_supported(), "fake_default_rewarded_unsupported")

	fake.rewarded_supported = true
	fake.rewarded_result = true
	fake.interstitial_result = true
	assert_true(fake.is_rewarded_supported(), "fake_rewarded_supported_configurable")
	assert_true(await fake.show_interstitial(), "fake_show_interstitial_configurable")
	assert_eq(fake.interstitial_calls, 1, "fake_interstitial_recorded")
	assert_true(await fake.show_rewarded("double_strike"), "fake_show_rewarded_configurable")
	assert_eq(fake.rewarded_calls, ["double_strike"], "fake_rewarded_recorded")

	var pause_events: Array[bool] = []
	var audio_events: Array[bool] = []
	fake.pause_changed.connect(func(p: bool) -> void: pause_events.append(p))
	fake.audio_enabled_changed.connect(func(a: bool) -> void: audio_events.append(a))
	fake.simulate_pause(true)
	fake.simulate_pause(false)
	fake.simulate_audio_enabled(false)
	assert_eq(pause_events, [true, false], "fake_pause_signal_emitted")
	assert_eq(audio_events, [false], "fake_audio_signal_emitted")
	assert_false(fake.is_audio_enabled(), "fake_audio_state_updated")
	return true


func test_platform_bridge_local_save_roundtrip() -> bool:
	var script_path := "res://scripts/platform/local_platform_bridge.gd"
	assert_true(ResourceLoader.exists(script_path), "local_platform_bridge_exists")
	if not ResourceLoader.exists(script_path):
		return true

	var local_script := load(script_path) as Script
	assert_not_null(local_script, "local_platform_bridge_loads")
	var local_bridge: Variant = local_script.new()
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
	assert_false(await local_bridge.show_interstitial(), "local_interstitial_noop")
	assert_false(await local_bridge.show_rewarded("extra_run"), "local_show_rewarded_noop")
	assert_eq(local_bridge.get_language(), "en", "local_language_en")
	assert_true(local_bridge.get_device_type() in ["desktop", "mobile"], "local_device_type_valid")
	assert_true(local_bridge.is_audio_enabled(), "local_audio_default_true")
	assert_true(local_bridge.is_external_links_allowed(), "local_external_links_true")

	if FileAccess.file_exists(temp_save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_save_path))
	return true


func test_platform_services_autoload_seam() -> bool:
	var services: Node = root.get_node_or_null("PlatformServices")
	assert_not_null(services, "platform_services_autoload_present")
	if services == null:
		return true

	assert_not_null(services.bridge, "platform_services_default_bridge_present")
	var fake_script := load("res://scripts/platform/fake_platform_bridge.gd") as Script
	assert_not_null(fake_script, "platform_services_fake_loads")
	if fake_script == null:
		return true

	var fake: Variant = fake_script.new()
	services.set_bridge(fake)
	assert_eq(services.bridge, fake, "platform_services_injects_fake_bridge")

	var forwarded_pauses: Array[bool] = []
	var cb := func(p: bool) -> void: forwarded_pauses.append(p)
	services.pause_changed.connect(cb)
	fake.simulate_pause(true)
	fake.simulate_pause(false)
	services.pause_changed.disconnect(cb)
	assert_eq(forwarded_pauses, [true, false], "platform_services_forwards_pause_changed")

	services.reset_to_default()
	assert_true(services.bridge != fake, "platform_services_resets_to_default")
	return true


func _mount_main_session() -> Dictionary:
	var services: Node = root.get_node_or_null("PlatformServices")
	var fake := FakePlatformBridge.new()
	if services != null:
		services.set_bridge(fake)
	var main_path := "res://scenes/main.tscn"
	if not ResourceLoader.exists(main_path):
		return {"session": null, "fake": fake}
	var packed := load(main_path) as PackedScene
	if packed == null:
		return {"session": null, "fake": fake}
	var session: Node = packed.instantiate()
	root.add_child(session)
	await process_frame
	await process_frame
	return {"session": session, "fake": fake}


func _unmount_main_session(session: Node) -> void:
	if is_instance_valid(session):
		session.queue_free()
	await process_frame
	var services: Node = root.get_node_or_null("PlatformServices")
	if services != null:
		services.reset_to_default()


func test_session_instant_start_and_platform_signals() -> bool:
	assert_eq(
		ProjectSettings.get_setting("application/run/main_scene", ""),
		"res://scenes/main.tscn",
		"main_scene_configured"
	)
	var ctx: Dictionary = await _mount_main_session()
	var session: Variant = ctx["session"]
	var fake: FakePlatformBridge = ctx["fake"]
	assert_not_null(session, "main_scene_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	assert_eq(session.get_state_name(), "SIPHON_RUN", "session_boots_directly_into_siphon_run")
	assert_eq(fake.game_ready_count, 1, "platform_game_ready_called_once")
	assert_eq(fake.gameplay_start_count, 1, "platform_gameplay_start_called_once")
	assert_eq(fake.gameplay_stop_count, 0, "platform_gameplay_stop_not_yet_called")

	var arena: Variant = session.get_arena()
	assert_not_null(arena, "session_exposes_arena")
	if arena != null:
		assert_ge(arena.run_duration, 30.0, "default_run_duration_at_least_30s")
		assert_le(arena.run_duration, 45.0, "default_run_duration_at_most_45s")

	await _unmount_main_session(session)
	return true


func test_session_manual_warp_ends_run_and_can_restart() -> bool:
	var ctx: Dictionary = await _mount_main_session()
	var session: Variant = ctx["session"]
	var fake: FakePlatformBridge = ctx["fake"]
	assert_not_null(session, "manual_warp_main_scene_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	var completed_results: Array = []
	session.run_completed.connect(func(result: Variant) -> void: completed_results.append(result))

	var hud: Variant = session.get_hud()
	assert_not_null(hud, "session_exposes_hud")
	if hud != null:
		var warp_btn: Button = hud.get_warp_button()
		assert_not_null(warp_btn, "hud_exposes_warp_button")
		if warp_btn != null:
			warp_btn.pressed.emit()
	await process_frame

	assert_eq(session.get_state_name(), "RUN_SUMMARY", "manual_warp_transitions_to_run_summary")
	assert_eq(fake.gameplay_stop_count, 1, "manual_warp_calls_gameplay_stop")
	assert_eq(completed_results.size(), 1, "manual_warp_emits_run_completed")
	if completed_results.size() == 1:
		assert_eq(completed_results[0].end_reason, "manual_warp", "manual_warp_end_reason")

	if hud != null:
		var restart_btn: Button = hud.get_restart_button()
		assert_not_null(restart_btn, "hud_exposes_restart_button")
		if restart_btn != null:
			restart_btn.pressed.emit()
	await process_frame

	assert_eq(session.get_state_name(), "SIPHON_RUN", "restart_returns_to_siphon_run")
	assert_eq(fake.gameplay_start_count, 2, "restart_calls_gameplay_start_again")
	assert_eq(fake.game_ready_count, 1, "game_ready_only_called_once")

	await _unmount_main_session(session)
	return true


func test_session_timer_expiry_ends_siphon_run() -> bool:
	var ctx: Dictionary = await _mount_main_session()
	var session: Variant = ctx["session"]
	var fake: FakePlatformBridge = ctx["fake"]
	assert_not_null(session, "timer_expiry_main_scene_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	session.start_siphon_run(0.25)
	var stop_count_before: int = fake.gameplay_stop_count
	var waited_frames: int = 0
	while session.get_state_name() == "SIPHON_RUN" and waited_frames < 120:
		await physics_frame
		waited_frames += 1

	assert_eq(session.get_state_name(), "RUN_SUMMARY", "timer_expiry_transitions_to_run_summary")
	assert_eq(fake.gameplay_stop_count, stop_count_before + 1, "timer_expiry_calls_gameplay_stop")
	var last_result: Variant = session.get_last_run_result()
	assert_not_null(last_result, "timer_expiry_records_last_result")
	if last_result != null:
		assert_eq(last_result.end_reason, "timer_expired", "timer_expiry_reason")
		assert_le(last_result.time_remaining, 0.001, "timer_expiry_remaining_zero")

	await _unmount_main_session(session)
	return true


func test_session_platform_pause_suspends_timer_without_esc() -> bool:
	var ctx: Dictionary = await _mount_main_session()
	var session: Variant = ctx["session"]
	var fake: FakePlatformBridge = ctx["fake"]
	assert_not_null(session, "pause_main_scene_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	session.start_siphon_run(1.5)
	await physics_frame
	fake.simulate_pause(true)
	await process_frame
	assert_true(session.is_platform_paused(), "platform_pause_sets_paused_flag")

	var arena: Variant = session.get_arena()
	var remaining_when_paused: float = arena.get_time_remaining()
	for _i: int in range(12):
		await physics_frame
	assert_eq(arena.get_time_remaining(), remaining_when_paused, "timer_frozen_while_platform_paused")

	fake.simulate_pause(false)
	await process_frame
	assert_false(session.is_platform_paused(), "platform_resume_clears_paused_flag")
	for _i: int in range(10):
		await physics_frame
	assert_lt(arena.get_time_remaining(), remaining_when_paused, "timer_resumes_after_platform_unpause")

	await _unmount_main_session(session)
	return true


func test_mining_rig_inertia_follow_and_arena_clamping() -> bool:
	var ctx: Dictionary = await _mount_main_session()
	var session: Variant = ctx["session"]
	assert_not_null(session, "rig_inertia_main_scene_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	var arena: Variant = session.get_arena()
	assert_true(arena.has_method("get_mining_rig"), "arena_exposes_get_mining_rig")
	if not arena.has_method("get_mining_rig"):
		await _unmount_main_session(session)
		return true

	var rig: Variant = arena.get_mining_rig()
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


func test_mining_rig_touch_input_and_pause_respect() -> bool:
	var ctx: Dictionary = await _mount_main_session()
	var session: Variant = ctx["session"]
	var fake: FakePlatformBridge = ctx["fake"]
	assert_not_null(session, "rig_touch_main_scene_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	var arena: Variant = session.get_arena()
	if not arena.has_method("get_mining_rig") or arena.get_mining_rig() == null:
		assert_true(false, "rig_touch_requires_mining_rig")
		await _unmount_main_session(session)
		return true

	var rig: Variant = arena.get_mining_rig()
	var start_pos: Vector2 = rig.global_position

	# Simulate single-finger touch + drag on screen space (right side of viewport).
	var touch_down := InputEventScreenTouch.new()
	touch_down.index = 0
	touch_down.pressed = true
	touch_down.position = Vector2(960.0, 420.0)
	root.push_input(touch_down)

	var touch_drag := InputEventScreenDrag.new()
	touch_drag.index = 0
	touch_drag.position = Vector2(980.0, 430.0)
	root.push_input(touch_drag)

	for _i: int in range(20):
		await physics_frame
	assert_gt(rig.global_position.x, start_pos.x + 20.0, "rig_follows_touch_drag_rightward")

	var touch_up := InputEventScreenTouch.new()
	touch_up.index = 0
	touch_up.pressed = false
	touch_up.position = Vector2(980.0, 430.0)
	root.push_input(touch_up)

	# Pause should freeze rig motion completely.
	fake.simulate_pause(true)
	await process_frame
	var paused_pos: Vector2 = rig.global_position
	rig.set_pointer_target(Vector2(-300.0, -150.0))
	for _i: int in range(15):
		await physics_frame
	assert_eq(rig.global_position, paused_pos, "rig_does_not_move_while_paused")

	fake.simulate_pause(false)
	await _unmount_main_session(session)
	return true


func test_autofire_shatters_crystal_collects_shards_and_updates_hud() -> bool:
	var ctx: Dictionary = await _mount_main_session()
	var session: Variant = ctx["session"]
	assert_not_null(session, "autofire_main_scene_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	var arena: Variant = session.get_arena()
	var hud: Variant = session.get_hud()
	var rig: Variant = arena.get_mining_rig()

	assert_true(arena.has_method("get_crystal_count"), "arena_exposes_get_crystal_count")
	assert_true(arena.has_method("get_first_crystal"), "arena_exposes_get_first_crystal")
	if not arena.has_method("get_crystal_count") or not arena.has_method("get_first_crystal"):
		await _unmount_main_session(session)
		return true

	assert_gt(float(arena.get_crystal_count()), 0.0, "arena_spawns_initial_star_crystals")
	var target_crystal: Node2D = arena.get_first_crystal()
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
	assert_eq(shards_text, "STAR SHARDS: %d" % harvested, "hud_displays_harvested_star_shards")
	assert_false(shards_text.contains("$"), "hud_avoids_dollar_symbol")
	assert_false(shards_text.to_lower().contains("credit"), "hud_avoids_credits_term")

	# Manual Warp preserves 100% of harvested Star Shards.
	hud.get_warp_button().pressed.emit()
	await process_frame
	var result: Variant = session.get_last_run_result()
	assert_not_null(result, "warp_produces_run_result")
	if result != null:
		assert_eq(result.end_reason, "manual_warp", "warp_result_reason")
		assert_eq(result.star_shards_collected, harvested, "warp_preserves_all_star_shards")
	assert_true(hud.get_summary_overlay().visible, "warp_shows_summary_overlay")

	await _unmount_main_session(session)
	return true


func test_timer_expiry_preserves_harvested_star_shards() -> bool:
	var ctx: Dictionary = await _mount_main_session()
	var session: Variant = ctx["session"]
	assert_not_null(session, "timer_shards_main_scene_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	session.start_siphon_run(2.2)
	await physics_frame
	var arena: Variant = session.get_arena()
	var rig: Variant = arena.get_mining_rig()
	if not arena.has_method("get_first_crystal") or arena.get_first_crystal() == null:
		assert_true(false, "timer_shards_requires_crystal")
		await _unmount_main_session(session)
		return true

	var target_crystal: Node2D = arena.get_first_crystal()
	rig.set_pointer_target(target_crystal.global_position)

	var frames: int = 0
	while session.get_state_name() == "SIPHON_RUN" and frames < 240:
		await physics_frame
		frames += 1

	assert_eq(session.get_state_name(), "RUN_SUMMARY", "timer_run_reaches_summary")
	var result: Variant = session.get_last_run_result()
	assert_not_null(result, "timer_run_produces_result")
	if result != null:
		assert_eq(result.end_reason, "timer_expired", "timer_run_end_reason")
		assert_gt(float(result.star_shards_collected), 0.0, "timer_run_collected_shards")
		assert_eq(result.star_shards_collected, arena.get_star_shards(), "timer_run_preserves_all_shards")

	await _unmount_main_session(session)
	return true


func test_responsive_hud_layout_16_9_and_1_1() -> bool:
	var sizes: Array[Vector2i] = [
		Vector2i(1280, 720),
		Vector2i(800, 450),
		Vector2i(720, 720),
	]
	var main_packed := load("res://scenes/main.tscn") as PackedScene
	assert_not_null(main_packed, "layout_main_scene_loads")
	if main_packed == null:
		return true

	var services: Node = root.get_node_or_null("PlatformServices")
	for vp_size: Vector2i in sizes:
		var tag := "%dx%d" % [vp_size.x, vp_size.y]
		var fake := FakePlatformBridge.new()
		if services != null:
			services.set_bridge(fake)

		var vp := SubViewport.new()
		vp.size = vp_size
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)

		var session: Node = main_packed.instantiate()
		vp.add_child(session)
		await process_frame
		await process_frame

		var hud: Variant = session.get_hud()
		var hud_root: Control = hud.get_hud_root()
		assert_eq(hud_root.mouse_filter, Control.MOUSE_FILTER_IGNORE, "hud_root_ignores_mouse_%s" % tag)

		var screen := Rect2(Vector2.ZERO, Vector2(vp_size)).grow(0.5)
		var visible_controls: Array[Node] = hud_root.find_children("*", "Control", true, false)
		var all_inside: bool = true
		for node: Node in visible_controls:
			var ctrl := node as Control
			if ctrl != null and ctrl.is_visible_in_tree():
				var rect: Rect2 = ctrl.get_global_rect()
				if not screen.encloses(rect):
					all_inside = false
					push_error("FAIL control_offscreen_%s: %s rect=%s screen=%s" % [
						tag,
						str(hud_root.get_path_to(ctrl)),
						str(rect),
						str(screen),
					])
		assert_true(all_inside, "active_hud_controls_within_viewport_%s" % tag)

		var shards_rect: Rect2 = hud.get_shards_label().get_global_rect()
		var timer_rect: Rect2 = hud.get_timer_label().get_global_rect()
		var warp_rect: Rect2 = hud.get_warp_button().get_global_rect()
		assert_false(shards_rect.intersects(timer_rect), "shards_timer_no_overlap_%s" % tag)
		assert_false(timer_rect.intersects(warp_rect), "timer_warp_no_overlap_%s" % tag)
		assert_false(shards_rect.intersects(warp_rect), "shards_warp_no_overlap_%s" % tag)

		# Verify Run Summary overlay fits cleanly and focuses RestartButton without Esc.
		hud.get_warp_button().pressed.emit()
		await process_frame
		await process_frame

		var summary_all_inside: bool = true
		for node: Node in hud_root.find_children("*", "Control", true, false):
			var ctrl := node as Control
			if ctrl != null and ctrl.is_visible_in_tree():
				var rect: Rect2 = ctrl.get_global_rect()
				if not screen.encloses(rect):
					summary_all_inside = false
					push_error("FAIL summary_offscreen_%s: %s rect=%s" % [
						tag,
						str(hud_root.get_path_to(ctrl)),
						str(rect),
					])
		assert_true(summary_all_inside, "summary_overlay_within_viewport_%s" % tag)
		assert_eq(vp.gui_get_focus_owner(), hud.get_restart_button(), "summary_focuses_restart_button_%s" % tag)

		vp.queue_free()
		await process_frame

	if services != null:
		services.reset_to_default()
	return true


func test_no_dead_connections_and_architecture_boundaries() -> bool:
	var ctx: Dictionary = await _mount_main_session()
	var session: Variant = ctx["session"]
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

	# Enforce ADR-0001 boundaries: gameplay/UI scripts must never touch user:// or Esc.
	var gameplay_dirs: Array[String] = [
		"res://scripts/session",
		"res://scripts/arena",
		"res://scripts/ui",
	]
	for dir_path: String in gameplay_dirs:
		for file_name: String in DirAccess.get_files_at(dir_path):
			if file_name.get_extension() != "gd":
				continue
			var full_path: String = dir_path.path_join(file_name)
			var src: String = FileAccess.get_file_as_string(full_path)
			assert_false(src.contains("user://"), "no_raw_user_path_in_%s" % file_name)
			assert_false(src.contains("KEY_ESCAPE"), "no_escape_key_in_%s" % file_name)
			assert_false(src.contains("ui_cancel"), "no_ui_cancel_in_%s" % file_name)
	return true
