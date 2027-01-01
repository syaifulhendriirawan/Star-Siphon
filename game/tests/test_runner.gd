# Headless SceneTree test runner for Star-Siphon (Working Title).
# Run:
#   godot --headless --path game --script res://tests/test_runner.gd
#   pwsh -File game/tests/run_tests.ps1
# Options (passed after `--`):
#   --help            Print usage and exit 0 immediately.
#   --self-test-fail  Trigger one intentional failure and exit 1.
#   --filter=<text>   Run only test functions whose name contains <text>.
extends SceneTree

const WATCHDOG_TIMEOUT_SEC: float = 90.0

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
		"test_local_platform_bridge_atomic_and_backup_recovery",
		"test_local_platform_bridge_mobile_web_detection",
		"test_platform_services_autoload_seam",
		"test_session_instant_start_and_platform_signals",
		"test_session_manual_warp_enters_station_and_launches_run",
		"test_session_timer_expiry_ends_siphon_run",
		"test_session_platform_pause_suspends_timer_without_esc",
		"test_session_pause_blocks_launch_and_restores_focus",
		"test_mining_rig_inertia_follow_and_arena_clamping",
		"test_mining_rig_mouse_touch_and_pause_input",
		"test_touch_over_hud_buttons_does_not_steer_rig",
		"test_star_crystal_hp_bar_stays_upright_and_freezes_on_pause",
		"test_autofire_shatters_crystal_collects_shards_and_updates_hud",
		"test_timer_expiry_preserves_harvested_star_shards",
		"test_hud_timer_warning_uses_theme_without_idle_override",
		"test_hud_shield_and_heat_gauges_update_and_clear_idle_overrides",
		"test_hud_compact_labels_use_shared_theme_variation",
		"test_responsive_hud_layout_16_9_and_1_1",
		"test_no_dead_connections_and_architecture_boundaries",
		"test_siphon_run_converts_shards_to_aether_energy",
		"test_first_run_pacing_and_orbital_strike_economy",
		"test_run1_active_pulsar_wave_pacing_earns_first_strike",
		"test_shaders_load_and_uniforms_with_arena_depletion_sync",
		"test_orbital_strike_presenter_4beat_sequence_and_safety",
		"test_orbital_strike_hitstop_realtime_recovery_and_no_audio_bus_effects",
		"test_hold_to_fire_charge_and_turbo_unlock_after_3_strikes",
		"test_session_mid_strike_and_pause_guards",
		"test_orbital_strike_fallback_commits_precomputed_targets",
		"test_boost_overdrive_multipliers_and_siphon_heat_cycle",
		"test_boost_extends_laser_range_and_shard_magnet_behaviorally",
		"test_overheat_weakens_laser_for_2_5s_without_losing_shards",
		"test_heat_vent_remapped_scaling_and_can_vent_threshold",
		"test_heat_vent_shockwave_damages_crystals_and_shakes_camera",
		"test_heat_vent_space_focus_safety_and_overheat_block",
		"test_arena_camera_realtime_decay_at_zero_time_scale_and_exit_reset",
		"test_pulsar_wave_telegraph_pause_and_single_hit_shield_damage",
		"test_pulsar_wave_dodge_and_shield_depletion_auto_warp",
		"test_pulsar_wave_stays_frozen_behind_station_after_pause_resume",
		"test_concurrent_pulsar_waves_isolate_hitbox_shape_and_phase_gating",
		"test_pulsar_wave_final_tick_high_speed_sweep_hits_rig",
		"test_adaptive_device_hud_visibility_desktop_vs_mobile",
		"test_mobile_multitouch_steer_boost_and_vent_controls",
		"test_mobile_single_finger_boost_and_vent_button_safety",
		"test_emulated_mouse_motion_does_not_steer_rig",
		"test_hud_clears_consumed_touch_indices_across_transitions",
		"test_upgrade_catalog_and_economy_state_foundation",
		"test_defensive_save_schema_and_import_snapshot_sync",
		"test_economy_settings_schema_validation_and_turbo_sync",
		"test_session_boot_load_resume_and_safe_autosave",
		"test_accessibility_settings_live_effects_and_audio_bus",
		"test_settings_overlay_ui_zero_esc_pause_and_turbo_sync",
		"test_ad_state_pause_and_audio_isolation",
		"test_earth_quota_3_run_cycle_partial_strikes_and_legacy_payout",
		"test_all_9_base_and_legacy_upgrades_modify_real_gameplay_and_reject_unaffordable",
		"test_blackout_resets_cycle_preserves_legacy_and_biomes_and_extra_run_ad_once",
		"test_extra_run_ad_resets_on_quota_advance",
		"test_upgrade_blackout_mutual_exclusion_and_focus_safety",
		"test_station_typography_theme_and_copy_clarity",
		"test_upgrade_panel_and_blackout_overlay_end_to_end_interactions",
		"test_perk_catalog_and_economy_draft_state",
		"test_perk_draft_state_post_beat4_multi_quota_and_guards",
		"test_perk_draft_overlay_ui_focus_pause_and_mutex",
		"test_crystal_forest_and_ion_aurora_gameplay_and_shader",
		"test_shockwave_vent_and_overcharge_chain_effects",
		"test_magnetic_surge_and_emergency_warp_boost_effects",
		"test_mutation_perk_end_to_end_cycle_and_blackout_persistence",
		"test_perk_save_validation_and_json_roundtrip",
		"test_perk_draft_fallback_strike_and_import_from_title_or_run",
		"test_arena_antitunneling_warp_cap_pause_ring_and_shader_uniforms",
		"test_ion_aurora_cooling_combo_expiry_cap_and_chain_combo",
		"test_narrative_catalog_and_external_url_contract",
		"test_economy_act1_climax_and_narrative_state",
		"test_act1_eerie_contrast_state_machine_endless_and_new_cycle",
		"test_narrative_toast_layer_input_passthrough_pause_and_once_only_beats",
		"test_act1_complete_overlay_ui_mutex_steam_flag_and_end_to_end",
	]
	var executed_count: int = 0
	for test_name: String in tests:
		if not filter_text.is_empty() and not test_name.contains(filter_text):
			continue
		executed_count += 1
		var finished_ok: bool = (await call(test_name)) == true
		if not is_equal_approx(Engine.time_scale, 1.0):
			Engine.time_scale = 1.0
			failed += 1
			push_error("FAIL %s: leaked non-1.0 Engine.time_scale" % test_name)
		if not finished_ok:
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
	var payload := '{"schema_version":1,"cycle":{"star_shards":15},"permanent":{}}'
	assert_true(local_bridge.save_data(payload), "local_save_writes_file")
	assert_eq(local_bridge.load_data(), payload, "local_load_reads_saved_payload")

	assert_false(local_bridge.is_rewarded_supported(), "local_rewarded_noop")
	assert_false(local_bridge.show_interstitial(), "local_interstitial_noop")
	assert_false(local_bridge.show_rewarded("extra_run"), "local_show_rewarded_noop")
	assert_eq(local_bridge.get_language(), "en", "local_language_en")
	assert_true(local_bridge.get_device_type() in ["desktop", "mobile"], "local_device_type_valid")
	assert_true(local_bridge.is_audio_enabled(), "local_audio_default_true")
	assert_true(local_bridge.is_external_links_allowed(), "local_external_links_true")
	assert_false(local_bridge.open_external_url("https://store.steampowered.com/"), "local_open_url_false_in_headless")
	assert_false(local_bridge.open_external_url("http://example.com"), "local_open_url_rejects_non_https")
	assert_false(local_bridge.open_external_url(""), "local_open_url_rejects_empty")

	if FileAccess.file_exists(temp_save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_save_path))
	return true


func test_local_platform_bridge_atomic_and_backup_recovery() -> bool:
	var local_bridge := LocalPlatformBridge.new()
	var base_path := "user://test_star_siphon_atomic.json"
	var bak_path := base_path + ".bak"
	var tmp_path := base_path + ".tmp"
	_remove_user_file_if_exists(base_path)
	_remove_user_file_if_exists(bak_path)
	_remove_user_file_if_exists(tmp_path)

	local_bridge.save_path = base_path
	local_bridge.init()

	var payload_a := '{"schema_version":1,"cycle":{"v":1},"permanent":{}}'
	var payload_b := '{"schema_version":1,"cycle":{"v":2},"permanent":{}}'
	var payload_c := '{"schema_version":1,"cycle":{"v":3},"permanent":{}}'
	var payload_d := '{"schema_version":1,"cycle":{"v":4},"permanent":{}}'

	assert_true(local_bridge.save_data(payload_a), "atomic_save_a_ok")
	assert_eq(local_bridge.load_data(), payload_a, "atomic_load_a_ok")
	assert_false(local_bridge.did_recover_from_backup(), "atomic_load_a_no_recovery")
	assert_false(FileAccess.file_exists(tmp_path), "atomic_save_a_cleans_tmp")

	# Saving B rotates valid A into .bak.
	assert_true(local_bridge.save_data(payload_b), "atomic_save_b_ok")
	assert_eq(local_bridge.load_data(), payload_b, "atomic_load_b_ok")
	assert_true(FileAccess.file_exists(bak_path), "atomic_save_b_creates_bak")
	assert_eq(FileAccess.get_file_as_string(bak_path), payload_a, "atomic_bak_holds_payload_a")
	assert_false(FileAccess.file_exists(tmp_path), "atomic_save_b_cleans_tmp")

	# Saving valid C rotates valid B into .bak (valid A -> B -> C overwrite).
	assert_true(local_bridge.save_data(payload_c), "atomic_save_c_ok")
	assert_eq(local_bridge.load_data(), payload_c, "atomic_load_c_ok")
	assert_eq(FileAccess.get_file_as_string(bak_path), payload_b, "atomic_bak_overwritten_with_payload_b")
	assert_false(FileAccess.file_exists(tmp_path), "atomic_save_c_cleans_tmp")

	# Corrupt primary (truncated JSON) falls back cleanly to .bak and flags recovery.
	var corrupt_file := FileAccess.open(base_path, FileAccess.WRITE)
	assert_not_null(corrupt_file, "atomic_corrupt_writer_opens")
	if corrupt_file != null:
		corrupt_file.store_string('{"schema_version":1,"br')
		corrupt_file.close()
	assert_eq(local_bridge.load_data(), payload_b, "atomic_corrupt_primary_falls_back_to_bak")
	assert_true(local_bridge.did_recover_from_backup(), "atomic_corrupt_primary_sets_recovery_flag")

	# Garbage dict `{}` missing required envelope keys also falls back to .bak and never rotates over valid .bak.
	var empty_dict_file := FileAccess.open(base_path, FileAccess.WRITE)
	assert_not_null(empty_dict_file, "atomic_empty_dict_writer_opens")
	if empty_dict_file != null:
		empty_dict_file.store_string('{}')
		empty_dict_file.close()
	assert_eq(local_bridge.load_data(), payload_b, "atomic_empty_dict_falls_back_to_bak")
	assert_true(local_bridge.did_recover_from_backup(), "atomic_empty_dict_sets_recovery_flag")

	# Saving D while primary is invalid envelope `{}` MUST NOT overwrite good .bak.
	assert_true(local_bridge.save_data(payload_d), "atomic_save_d_after_corrupt_ok")
	assert_eq(local_bridge.load_data(), payload_d, "atomic_load_d_ok")
	assert_false(local_bridge.did_recover_from_backup(), "atomic_load_d_clears_recovery_flag")
	assert_eq(FileAccess.get_file_as_string(bak_path), payload_b, "atomic_corrupt_primary_preserves_good_bak")

	# Reject non-dict / invalid JSON / incomplete envelope payloads without clobbering primary or .bak.
	assert_false(local_bridge.save_data('{"broken":'), "atomic_rejects_invalid_json_payload")
	assert_false(local_bridge.save_data('[1,2,3]'), "atomic_rejects_array_json_payload")
	assert_false(local_bridge.save_data('{}'), "atomic_rejects_empty_dict_envelope")
	assert_false(local_bridge.save_data('{"schema_version":1.5,"cycle":{},"permanent":{}}'), "atomic_rejects_fractional_schema")
	assert_eq(local_bridge.load_data(), payload_d, "atomic_rejected_save_keeps_primary")
	assert_eq(FileAccess.get_file_as_string(bak_path), payload_b, "atomic_rejected_save_keeps_bak")

	# Corrupt both primary and .bak -> returns empty string safely without recovery flag.
	for p: String in [base_path, bak_path]:
		var bad := FileAccess.open(p, FileAccess.WRITE)
		assert_not_null(bad, "atomic_both_corrupt_writer_opens_%s" % p.get_file())
		if bad != null:
			bad.store_string("not-json")
			bad.close()
	assert_eq(local_bridge.load_data(), "", "atomic_both_corrupt_returns_empty")
	assert_false(local_bridge.did_recover_from_backup(), "atomic_both_corrupt_clears_recovery_flag")

	_remove_user_file_if_exists(base_path)
	_remove_user_file_if_exists(bak_path)
	_remove_user_file_if_exists(tmp_path)
	return true


func _remove_user_file_if_exists(user_path: String) -> void:
	if FileAccess.file_exists(user_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(user_path))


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
	assert_false(services.open_external_url("https://store.steampowered.com/"), "platform_services_blocks_url_when_disallowed")
	assert_eq(fake.opened_urls.size(), 0, "fake_records_no_url_when_disallowed")
	fake.external_links_allowed = true
	fake.open_url_result = true
	assert_false(services.open_external_url(""), "platform_services_rejects_empty_url")
	assert_false(services.open_external_url("   "), "platform_services_rejects_whitespace_url")
	assert_false(services.open_external_url("http://store.steampowered.com/"), "platform_services_rejects_non_https_url")
	assert_eq(fake.opened_urls.size(), 0, "fake_records_no_invalid_url")
	assert_true(services.open_external_url("  https://store.steampowered.com/  "), "platform_services_forwards_url_when_allowed")
	assert_eq(fake.opened_urls, ["https://store.steampowered.com/"] as Array[String], "fake_records_trimmed_opened_url")
	fake.open_url_result = false
	assert_false(services.open_external_url("https://store.steampowered.com/app/1"), "platform_services_respects_bridge_false")
	assert_eq(fake.opened_urls.size(), 1, "fake_does_not_record_failed_open_url")
	fake.open_url_result = true
	fake.external_links_allowed = false
	assert_false(services.is_rewarded_supported(), "platform_services_facade_rewarded_unsupported_default")

	var forwarded_pauses: Array[bool] = []
	var forwarded_audio: Array[bool] = []
	var forwarded_ads: Array[String] = []
	var pause_cb := func(p: bool) -> void: forwarded_pauses.append(p)
	var audio_cb := func(a: bool) -> void: forwarded_audio.append(a)
	var ad_cb := func(t: String, s: String) -> void: forwarded_ads.append("%s:%s" % [t, s])
	services.pause_changed.connect(pause_cb)
	services.audio_enabled_changed.connect(audio_cb)
	services.ad_state_changed.connect(ad_cb)
	fake.simulate_pause(true)
	fake.simulate_pause(false)
	fake.simulate_audio_enabled(true)
	fake.rewarded_supported = true
	fake.rewarded_result = true
	fake.interstitial_result = true
	assert_true(services.is_rewarded_supported(), "platform_services_facade_rewarded_supported")
	assert_true(services.show_rewarded("extra_run"), "platform_services_facade_show_rewarded")
	assert_true(services.show_interstitial(), "platform_services_facade_show_interstitial")
	services.pause_changed.disconnect(pause_cb)
	services.audio_enabled_changed.disconnect(audio_cb)
	services.ad_state_changed.disconnect(ad_cb)
	assert_eq(forwarded_pauses, [true, false], "platform_services_forwards_pause_changed")
	assert_eq(forwarded_audio, [true], "platform_services_forwards_audio_enabled_changed")
	assert_eq(
		forwarded_ads,
		[
			"rewarded:opened",
			"rewarded:rewarded",
			"rewarded:closed",
			"interstitial:opened",
			"interstitial:closed",
		] as Array[String],
		"platform_services_forwards_ad_state_changed"
	)
	assert_eq(fake.rewarded_calls, ["extra_run"] as Array[String], "platform_services_records_rewarded_placement")
	assert_eq(fake.interstitial_calls, 1, "platform_services_records_interstitial_call")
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


func _finish_active_strike(session: GameSession) -> void:
	var station: StationHub = session.get_station_hub()
	if station == null or station.get_presenter() == null:
		return
	var presenter: OrbitalStrikePresenter = station.get_presenter()
	var steps: int = 0
	while presenter.is_striking() and steps < 120:
		if presenter.is_hitstop_active():
			var hs_start_ms: int = Time.get_ticks_msec()
			while presenter.is_hitstop_active() and Time.get_ticks_msec() - hs_start_ms < 250:
				await process_frame
		presenter.step_sequence(0.05)
		steps += 1
	var recover_start_ms: int = Time.get_ticks_msec()
	while Engine.time_scale < 0.99 and Time.get_ticks_msec() - recover_start_ms < 250:
		await process_frame


func _pick_first_perk_if_pending(session: GameSession, prefer_non_biome: bool = false) -> void:
	var guard: int = 0
	while session.get_state() == GameSession.State.PERK_DRAFT and guard < 8:
		var opts: Array[String] = session.get_current_draft_options()
		if opts.is_empty():
			break
		var chosen: String = opts[0]
		if prefer_non_biome:
			for candidate: String in opts:
				var def: PerkCatalog.PerkDef = PerkCatalog.get_perk_def(candidate)
				if def != null and def.biome_id.is_empty():
					chosen = candidate
					break
		assert_true(session.select_perk(chosen), "helper_pick_perk_%s" % chosen)
		guard += 1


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


func test_session_manual_warp_enters_station_and_launches_run() -> bool:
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

	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "manual_warp_transitions_to_station_hub")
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

	var station: StationHub = session.get_station_hub()
	assert_not_null(station, "session_exposes_station_hub")
	if station != null:
		assert_true(station.visible, "manual_warp_shows_station_hub")
		assert_false(session.get_arena().visible, "manual_warp_hides_arena")
		station.get_launch_run_button().pressed.emit()
	await process_frame

	assert_eq(session.get_state(), GameSession.State.SIPHON_RUN, "launch_returns_to_siphon_run")
	if station != null:
		assert_false(station.visible, "launch_hides_station_hub")
		assert_true(session.get_arena().visible, "launch_shows_arena")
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

	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "timer_expiry_transitions_to_station_hub")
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
	var station: StationHub = session.get_station_hub()
	assert_not_null(station, "timer_expiry_exposes_station_hub")
	if station != null:
		assert_true(station.get_receipt_text().to_lower().contains("timer"), "station_receipt_shows_timer_complete")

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
	for _i: int in range(6):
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
	for _i: int in range(6):
		await physics_frame
	assert_lt(arena.get_time_remaining(), remaining_when_paused, "timer_resumes_after_platform_unpause")

	await _unmount_main_session(session)
	return true


func test_session_pause_blocks_launch_and_restores_focus() -> bool:
	var fake := FakePlatformBridge.new()
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "pause_restart_main_scene_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	session.request_manual_warp()
	await process_frame
	await process_frame
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "pause_restart_in_station_hub")

	var station: StationHub = session.get_station_hub()
	var launch_btn: Button = station.get_launch_run_button()
	var fire_btn: Button = station.get_fire_beam_button()
	assert_eq(root.gui_get_focus_owner(), launch_btn, "station_hub_grants_focus_to_launch_when_cannot_afford_strike")

	fake.lifecycle_events.clear()
	fake.simulate_pause(true)
	await process_frame

	assert_eq(
		fake.lifecycle_events,
		[] as Array[String],
		"pausing_in_station_hub_does_not_emit_gameplay_stop"
	)
	assert_true(launch_btn.disabled, "paused_station_disables_launch_button")
	assert_true(fire_btn.disabled, "paused_station_disables_fire_button")
	assert_true(root.gui_get_focus_owner() != launch_btn, "paused_station_releases_launch_focus")

	root.push_input(_make_key(KEY_ENTER, true))
	root.push_input(_make_key(KEY_SPACE, true))
	await process_frame
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "enter_or_space_cannot_launch_while_paused")

	# Direct signal emission while paused must also be rejected by GameSession guard.
	station.launch_run_requested.emit()
	await process_frame
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "launch_signal_ignored_while_paused")

	fake.simulate_pause(false)
	await process_frame
	assert_eq(
		fake.lifecycle_events,
		[] as Array[String],
		"resuming_in_station_hub_does_not_emit_gameplay_start"
	)
	assert_false(launch_btn.disabled, "unpaused_station_re_enables_launch_button")
	assert_eq(root.gui_get_focus_owner(), launch_btn, "unpaused_station_restores_launch_focus")

	launch_btn.pressed.emit()
	await process_frame
	assert_eq(session.get_state(), GameSession.State.SIPHON_RUN, "launch_works_after_unpause")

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

	var converge_frames: int = 0
	while rig.global_position.distance_to(target) >= 12.0 and converge_frames < 50:
		await physics_frame
		converge_frames += 1
	assert_lt(rig.global_position.distance_to(target), 12.0, "rig_converges_near_pointer_target")

	rig.set_pointer_target(Vector2(5000.0, -5000.0))
	for _i: int in range(30):
		await physics_frame
	var bounds: Rect2 = arena.get_arena_bounds()
	assert_true(bounds.grow(1.0).has_point(rig.global_position), "rig_stays_clamped_inside_arena_bounds")

	await _unmount_main_session(session)
	return true


func test_mining_rig_mouse_touch_and_pause_input() -> bool:
	var fake := FakePlatformBridge.new()
	var vp: SubViewport = await _mount_viewport_session(fake)
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "rig_input_session_instantiates")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var rig: MiningRig = arena.get_mining_rig()
	assert_not_null(rig, "rig_input_requires_mining_rig")
	if rig == null:
		await _unmount_viewport_session(vp)
		return true

	# A3: Real InputEventMouseMotion through _unhandled_input() steers the rig smoothly.
	var initial_pos: Vector2 = rig.global_position
	vp.push_input(_make_mouse_motion(Vector2(260.0, 360.0)))
	var left_frames: int = 0
	while rig.global_position.x >= initial_pos.x - 20.0 and left_frames < 20:
		await physics_frame
		left_frames += 1
	assert_lt(rig.global_position.x, initial_pos.x - 20.0, "rig_follows_mouse_motion_leftward")

	# Single-finger touch + drag steers rig rightward.
	var pos_before_touch: Vector2 = rig.global_position
	vp.push_input(_make_touch(0, true, Vector2(960.0, 420.0)))
	vp.push_input(_make_drag(0, Vector2(980.0, 430.0)))
	var right_frames: int = 0
	while rig.global_position.x <= pos_before_touch.x + 20.0 and right_frames < 20:
		await physics_frame
		right_frames += 1
	assert_gt(rig.global_position.x, pos_before_touch.x + 20.0, "rig_follows_touch_drag_rightward")

	# C3: Pause while finger 0 is still down, release finger while paused, then resume.
	# Mouse motion after resume must work (proving _active_touch_index was cleared on pause).
	fake.simulate_pause(true)
	await process_frame
	var paused_pos: Vector2 = rig.global_position

	vp.push_input(_make_touch(0, false, Vector2(980.0, 430.0)))
	rig.set_pointer_target(Vector2(-300.0, -150.0))
	for _i: int in range(6):
		await physics_frame
	assert_eq(rig.global_position, paused_pos, "rig_does_not_move_while_paused")

	fake.simulate_pause(false)
	await process_frame
	# Stabilize at current position before testing mouse steering recovery after unpause.
	rig.set_pointer_target(rig.global_position)
	for _i: int in range(10):
		await physics_frame
	var pos_after_resume: Vector2 = rig.global_position

	vp.push_input(_make_mouse_motion(Vector2(220.0, 360.0)))
	var recover_frames: int = 0
	while rig.global_position.x >= pos_after_resume.x - 20.0 and recover_frames < 25:
		await physics_frame
		recover_frames += 1
	assert_lt(
		rig.global_position.x,
		pos_after_resume.x - 20.0,
		"mouse_steering_recovers_after_touch_released_during_pause"
	)

	await _unmount_viewport_session(vp)
	return true


func test_touch_over_hud_buttons_does_not_steer_rig() -> bool:
	var fake := FakePlatformBridge.new()
	var vp: SubViewport = await _mount_viewport_session(fake)
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "hud_touch_session_instantiates")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var hud: SiphonRunHud = session.get_hud()
	var rig: MiningRig = arena.get_mining_rig()
	var warp_btn: Button = hud.get_warp_button()
	var start_pos: Vector2 = rig.global_position
	var warp_center: Vector2 = warp_btn.get_global_rect().get_center()

	# Touching WarpButton (including emulated mouse motion from touch and slight
	# finger slide to cancel tap) must not leak through to MiningRig steering.
	vp.push_input(_make_touch(0, true, warp_center))
	vp.push_input(_make_mouse_motion(warp_center, InputEvent.DEVICE_ID_EMULATION))
	vp.push_input(_make_drag(0, warp_center + Vector2(0.0, 70.0)))
	for _i: int in range(10):
		await physics_frame
	assert_lt(
		rig.global_position.distance_to(start_pos),
		1.0,
		"touch_over_warp_button_does_not_steer_rig"
	)

	vp.push_input(_make_touch(0, false, warp_center + Vector2(0.0, 70.0)))
	await process_frame
	assert_eq(session.get_state(), GameSession.State.SIPHON_RUN, "cancelled_warp_tap_keeps_run_active")

	# Touching open arena afterwards still steers the rig normally.
	vp.push_input(_make_touch(0, true, Vector2(300.0, 420.0)))
	var steer_frames: int = 0
	while rig.global_position.x >= start_pos.x - 20.0 and steer_frames < 20:
		await physics_frame
		steer_frames += 1
	assert_lt(rig.global_position.x, start_pos.x - 20.0, "arena_touch_still_steers_after_hud_touch")

	vp.push_input(_make_touch(0, false, Vector2(300.0, 420.0)))
	await process_frame

	# Clean tap directly on WarpButton still triggers Manual Warp.
	vp.push_input(_make_touch(0, true, warp_center))
	vp.push_input(_make_touch(0, false, warp_center))
	await process_frame
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "direct_touch_tap_on_warp_still_warps")

	await _unmount_viewport_session(vp)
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
	# Position rig in the far-left corner so auto-fire does not shatter the test crystal.
	rig.global_position = Vector2(-450.0, 200.0)
	rig.set_pointer_target(rig.global_position)
	await physics_frame

	# Pick a live crystal comfortably outside laser range.
	var target_crystal: StarCrystal = null
	for candidate: StarCrystal in arena.get_live_crystals():
		if candidate.global_position.distance_to(rig.global_position) > rig.base_laser_range + 40.0:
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
	for _i: int in range(5):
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
	for _i: int in range(6):
		await process_frame
	assert_eq(visual.rotation, rot_when_paused, "crystal_rotation_frozen_while_paused")
	assert_eq(visual.scale, scale_when_paused, "crystal_flash_frozen_while_paused")

	fake.simulate_pause(false)
	for _i: int in range(5):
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
	assert_true(session.get_station_hub().visible, "warp_shows_station_hub")
	assert_eq(session.get_aether_energy(), harvested, "warp_converts_all_shards_to_aether_energy")

	await _unmount_main_session(session)
	return true


func test_timer_expiry_preserves_harvested_star_shards() -> bool:
	var fake := FakePlatformBridge.new()
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "timer_shards_main_scene_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	session.start_siphon_run(1.0)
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

	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "timer_run_reaches_station_hub")
	var result: SiphonRunResult = session.get_last_run_result()
	assert_not_null(result, "timer_run_produces_result")
	if result != null:
		assert_eq(result.end_reason, SiphonRunResult.EndReason.TIMER_EXPIRED, "timer_run_end_reason")
		assert_gt(float(result.star_shards_collected), 0.0, "timer_run_collected_shards")
		assert_eq(result.star_shards_collected, arena.get_star_shards(), "timer_run_preserves_all_shards")
		assert_eq(session.get_aether_energy(), result.star_shards_collected, "timer_run_converts_shards_to_aether_energy")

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
	arena.set_auto_pulsar_enabled(false)
	rig.heat_rise_rate = 200.0

	# Idle state uses central Theme with zero overrides.
	assert_eq(hud.get_shield_text(), "SHIELD 100%", "hud_shield_starts_at_100")
	assert_eq(hud.get_shield_bar_value(), 100.0, "hud_shield_bar_starts_at_100")
	assert_false(hud.has_any_shield_override(), "shield_idle_uses_theme_without_overrides")

	assert_eq(hud.get_heat_text(), "HEAT 0%", "hud_heat_starts_at_0")
	assert_eq(hud.get_heat_bar_value(), 0.0, "hud_heat_bar_starts_at_0")
	assert_false(hud.has_any_heat_override(), "heat_idle_uses_theme_without_overrides")

	# Low shield triggers warning overrides; full shield restores central Theme.
	rig.take_shield_damage(70.0)
	await process_frame
	assert_eq(hud.get_shield_text(), "SHIELD 30%", "hud_shield_updates_from_rig_damage")
	assert_eq(hud.get_shield_bar_value(), 30.0, "hud_shield_bar_updates_from_rig_damage")
	assert_true(hud.is_shield_warning_styled(), "low_shield_applies_warning_overrides")

	# Build heat past Vent Ready threshold -> verify compact numeric VENT XX% label & overrides.
	vp.push_input(_make_mouse_button(MOUSE_BUTTON_LEFT, true, Vector2(640.0, 360.0)))
	var ready_frames: int = 0
	while rig.get_siphon_heat() < 30.0 and ready_frames < 120:
		await physics_frame
		ready_frames += 1
	var vent_text: String = hud.get_heat_text()
	assert_true(vent_text.begins_with("VENT ") and vent_text.ends_with("%"), "hud_heat_displays_compact_vent_percent")
	assert_gt(hud.get_heat_bar_value(), 25.0, "hud_heat_bar_tracks_rising_heat")
	assert_true(hud.is_heat_alert_styled(), "vent_ready_applies_alert_overrides")

	# Push to Overheat -> verify OVERHEAT countdown label & overrides.
	var oh_frames: int = 0
	while not rig.is_overheated() and oh_frames < 220:
		await physics_frame
		oh_frames += 1
	vp.push_input(_make_mouse_button(MOUSE_BUTTON_LEFT, false, Vector2(640.0, 360.0)))
	await process_frame
	assert_true(hud.get_heat_text().begins_with("OVERHEAT "), "hud_heat_displays_overheat_countdown")
	assert_true(hud.is_heat_alert_styled(), "overheat_applies_alert_overrides")

	# Restarting run resets Shield & Heat to idle and removes all temporary overrides.
	session.start_siphon_run()
	await process_frame
	assert_eq(hud.get_shield_text(), "SHIELD 100%", "restart_resets_shield_label")
	assert_false(hud.has_any_shield_override(), "restart_clears_shield_overrides")
	assert_eq(hud.get_heat_text(), "HEAT 0%", "restart_resets_heat_label")
	assert_false(hud.has_any_heat_override(), "restart_clears_heat_overrides")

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


func _rect_in_ancestor(ctrl: Control, ancestor: Control) -> Rect2:
	var offset: Vector2 = Vector2.ZERO
	var cur: Node = ctrl
	while cur != null and cur != ancestor:
		if cur is Control:
			offset += (cur as Control).position
		cur = cur.get_parent()
	return Rect2(offset, ctrl.size)


func _text_has_esc_word(text: String) -> bool:
	var rx := RegEx.new()
	rx.compile("\\besc\\b")
	return rx.search(text.to_lower()) != null


func _text_has_emoji(text: String) -> bool:
	for i: int in range(text.length()):
		var cp: int = text.unicode_at(i)
		if cp >= 0x1F300 or (cp >= 0x2600 and cp <= 0x27BF):
			return true
	return false


func _import_session_overrides(
	session: GameSession,
	cycle_patch: Dictionary = {},
	perm_patch: Dictionary = {}
) -> void:
	var snap: Dictionary = session.export_save_snapshot()
	for k: Variant in cycle_patch.keys():
		snap["cycle"][k] = cycle_patch[k]
	for k: Variant in perm_patch.keys():
		snap["permanent"][k] = perm_patch[k]
	assert_true(session.import_save_snapshot(snap), "helper_import_save_snapshot_valid")


func _has_clean_visible_copy(root_ctrl: Control) -> int:
	var bad_count: int = 0
	for node: Node in root_ctrl.find_children("*", "Control", true, false):
		var ctrl := node as Control
		if ctrl == null or not ctrl.is_visible_in_tree():
			continue
		var txt: String = ""
		if ctrl is Label:
			txt = (ctrl as Label).text
		elif ctrl is Button:
			txt = (ctrl as Button).text
		if not txt.is_empty():
			var lower: String = txt.to_lower()
			if _text_has_emoji(txt) or _text_has_esc_word(txt) or lower.contains("credit") or txt.contains("$"):
				bad_count += 1
	return bad_count


func _check_visible_font_sizes_ge(root_ctrl: Control, min_size: float, label_prefix: String) -> bool:
	var all_ok: bool = true
	for node: Node in root_ctrl.find_children("*", "Control", true, false):
		var ctrl := node as Control
		if ctrl == null or not ctrl.is_visible_in_tree():
			continue
		if ctrl is Label or ctrl is Button:
			var fsz: int = ctrl.get_theme_font_size("font_size")
			if float(fsz) < min_size:
				all_ok = false
				push_error("FAIL %s: %s font_size=%d < %.0f" % [label_prefix, str(root_ctrl.get_path_to(ctrl)), fsz, min_size])
	return all_ok


func test_responsive_hud_layout_16_9_and_1_1() -> bool:
	# Expanded virtual viewport sizes for 16:9, 1:1 square, ultrawide, small 16:9, and small 1:1 iframe,
	# tested across BOTH desktop and mobile PlatformServices device modes (1 SubViewport reused per mode).
	var sizes: Array[Vector2i] = [
		Vector2i(1280, 720),
		Vector2i(1280, 1280),
		Vector2i(1707, 720),
		Vector2i(800, 450),
		Vector2i(720, 720),
	]
	var device_modes: Array[String] = ["desktop", "mobile"]
	var main_packed := load("res://scenes/main.tscn") as PackedScene
	assert_not_null(main_packed, "layout_main_scene_loads")
	if main_packed == null:
		return true

	for device_mode: String in device_modes:
		var fake := FakePlatformBridge.new()
		fake.device_type = device_mode
		var vp: SubViewport = await _mount_viewport_session(fake, sizes[0])
		var session := vp.get_child(0) as GameSession
		assert_not_null(session, "layout_session_instantiates_%s" % device_mode)
		if session == null:
			await _unmount_viewport_session(vp)
			continue
		var hud: SiphonRunHud = session.get_hud()
		var hud_root: Control = hud.get_hud_root()
		var station: StationHub = session.get_station_hub()
		assert_not_null(station, "layout_station_hub_present_%s" % device_mode)
		if station == null:
			await _unmount_viewport_session(vp)
			continue
		var station_root: Control = station.get_station_root()

		for vp_size: Vector2i in sizes:
			var tag := "%s_%dx%d" % [device_mode, vp_size.x, vp_size.y]
			vp.size = vp_size
			_import_session_overrides(session, {
				"aether_energy": 0,
				"quota_index": 1,
				"quota_paid": 0,
				"runs_remaining": 3,
				"strikes_fired_count": 0,
				"turbo_strike_unlocked": false,
				"turbo_strike_enabled": false,
				"planet_restoration": 0.0,
				"nebula_depletion": 0.0,
			}, {"legacy_points": 0})
			session.start_siphon_run()
			await process_frame
			await process_frame

			assert_eq(hud_root.mouse_filter, Control.MOUSE_FILTER_IGNORE, "hud_root_ignores_mouse_%s" % tag)
			assert_not_null(hud_root.theme, "hud_root_has_central_theme_%s" % tag)
			if hud_root.theme != null:
				assert_ge(float(hud_root.theme.default_font_size), 20.0, "hud_base_font_readable_%s" % tag)

			# Exercise longest compact heat labels (VENT 99% & OVERHEAT 2.5s) to prove zero overflow/overlap.
			var screen := Rect2(Vector2.ZERO, Vector2(vp_size)).grow(0.5)
			hud.set_siphon_heat(99.0, 100.0, false, 0.0, true)
			await process_frame
			assert_true(
				_check_visible_controls_in_rect(hud_root, screen, "vent_ready_offscreen_%s" % tag),
				"vent_ready_hud_controls_within_viewport_%s" % tag
			)
			hud.set_siphon_heat(100.0, 100.0, true, 2.5, false)
			await process_frame
			assert_true(
				_check_visible_controls_in_rect(hud_root, screen, "overheat_offscreen_%s" % tag),
				"overheat_hud_controls_within_viewport_%s" % tag
			)
			hud.set_siphon_heat(0.0, 100.0, false, 0.0, false)
			await process_frame

			assert_true(
				_check_visible_controls_in_rect(hud_root, screen, "active_offscreen_%s" % tag),
				"active_hud_controls_within_viewport_%s" % tag
			)

			var shards_rect: Rect2 = hud.get_shards_label().get_global_rect()
			var timer_rect: Rect2 = hud.get_timer_label().get_global_rect()
			var warp_rect: Rect2 = hud.get_warp_button().get_global_rect()
			var hud_set_rect: Rect2 = hud.get_settings_button().get_global_rect()
			var status_rect: Rect2 = hud.get_status_panel().get_global_rect()
			assert_false(shards_rect.intersects(timer_rect), "shards_timer_no_overlap_%s" % tag)
			assert_false(timer_rect.intersects(warp_rect), "timer_warp_no_overlap_%s" % tag)
			assert_false(shards_rect.intersects(warp_rect), "shards_warp_no_overlap_%s" % tag)
			assert_false(warp_rect.intersects(hud_set_rect), "warp_set_no_overlap_%s" % tag)
			assert_false(timer_rect.intersects(hud_set_rect), "timer_set_no_overlap_%s" % tag)
			assert_false(shards_rect.intersects(hud_set_rect), "shards_set_no_overlap_%s" % tag)
			assert_false(status_rect.intersects(shards_rect), "status_top_no_overlap_%s" % tag)
			assert_false(status_rect.intersects(hud_set_rect), "status_set_no_overlap_%s" % tag)

			if device_mode == "desktop":
				assert_true(hud.is_desktop_hint_visible(), "desktop_hint_visible_%s" % tag)
				assert_false(hud.is_mobile_controls_visible(), "mobile_box_hidden_%s" % tag)
				var hint_rect: Rect2 = hud.get_desktop_hint_panel().get_global_rect()
				assert_false(status_rect.intersects(hint_rect), "status_hint_no_overlap_%s" % tag)
				assert_false(hint_rect.intersects(warp_rect), "hint_warp_no_overlap_%s" % tag)
				assert_false(hint_rect.intersects(hud_set_rect), "hint_set_no_overlap_%s" % tag)
			else:
				assert_false(hud.is_desktop_hint_visible(), "desktop_hint_hidden_%s" % tag)
				assert_true(hud.is_mobile_controls_visible(), "mobile_box_visible_%s" % tag)
				var vent_rect: Rect2 = hud.get_vent_button().get_global_rect()
				var boost_rect: Rect2 = hud.get_boost_button().get_global_rect()
				assert_false(status_rect.intersects(vent_rect), "status_vent_no_overlap_%s" % tag)
				assert_false(status_rect.intersects(boost_rect), "status_boost_no_overlap_%s" % tag)
				assert_false(vent_rect.intersects(boost_rect), "vent_boost_no_overlap_%s" % tag)
				assert_false(boost_rect.intersects(warp_rect), "boost_warp_no_overlap_%s" % tag)
				assert_false(boost_rect.intersects(hud_set_rect), "boost_set_no_overlap_%s" % tag)

			assert_eq(_has_clean_visible_copy(hud_root), 0, "hud_has_zero_emoji_or_esc_%s" % tag)

			# Verify NarrativeToast fits cleanly in SIPHON_RUN (top-right, clear of TopMargin/BottomMargin/WarpButton).
			var layout_toast: NarrativeToast = session.get_narrative_toast()
			assert_not_null(layout_toast, "layout_toast_present_%s" % tag)
			if layout_toast != null:
				layout_toast.set_layout_context(false)
				layout_toast.show_beat(
					NarrativeCatalog.BEAT_FIRST_BIOME,
					NarrativeCatalog.get_line(NarrativeCatalog.BEAT_FIRST_BIOME),
					false
				)
				await process_frame
				var t_root: Control = layout_toast.get_toast_root()
				var t_rect: Rect2 = layout_toast.get_panel_global_rect()
				var hud_top_margin := hud_root.get_node_or_null("TopMargin") as Control
				var hud_bot_margin := hud_root.get_node_or_null("BottomMargin") as Control
				assert_true(layout_toast.is_toast_visible(), "layout_toast_run_visible_%s" % tag)
				assert_true(
					_check_visible_controls_in_rect(t_root, screen, "toast_run_offscreen_%s" % tag),
					"layout_toast_run_within_viewport_%s" % tag
				)
				if hud_top_margin != null:
					assert_ge(t_rect.position.y, hud_top_margin.get_global_rect().end.y - 0.5, "layout_toast_below_hud_top_%s" % tag)
				if hud_bot_margin != null:
					assert_le(t_rect.end.y, hud_bot_margin.get_global_rect().position.y + 0.5, "layout_toast_above_hud_bottom_%s" % tag)
				assert_false(t_rect.intersects(warp_rect), "layout_toast_no_overlap_warp_%s" % tag)
				assert_false(t_rect.intersects(hud_set_rect), "layout_toast_no_overlap_set_%s" % tag)
				assert_true(
					_check_visible_font_sizes_ge(t_root, 18.0, "toast_run_fonts_%s" % tag),
					"layout_toast_fonts_ge_18_%s" % tag
				)
				assert_eq(_has_clean_visible_copy(t_root), 0, "layout_toast_clean_copy_%s" % tag)
				layout_toast.hide_toast()
				await process_frame

			# Verify PauseOverlay fits cleanly during an active Siphon Run.
			fake.simulate_pause(true)
			await process_frame
			assert_true(
				_check_visible_controls_in_rect(hud_root, screen, "pause_active_offscreen_%s" % tag),
				"pause_overlay_within_viewport_%s" % tag
			)
			fake.simulate_pause(false)
			await process_frame

			# Verify SettingsOverlay over SIPHON_RUN (desktop & mobile): hidden PauseOverlay, disabled HUD buttons,
			# bounds/fonts/copy, and same-row non-overlap checks.
			var run_settings_overlay: SettingsOverlay = session.get_settings_overlay()
			assert_not_null(run_settings_overlay, "layout_run_settings_overlay_present_%s" % tag)
			if run_settings_overlay != null:
				assert_true(session.open_settings(), "layout_run_settings_opens_%s" % tag)
				await process_frame
				var run_pause_overlay := hud_root.get_node_or_null("%PauseOverlay") as Control
				assert_false(run_pause_overlay != null and run_pause_overlay.visible, "layout_run_settings_hides_pause_banner_%s" % tag)
				assert_true(hud.get_warp_button().disabled, "layout_run_settings_disables_warp_%s" % tag)
				assert_true(hud.get_settings_button().disabled, "layout_run_settings_disables_set_%s" % tag)
				if device_mode == "mobile":
					assert_true(hud.get_boost_button().disabled, "layout_run_settings_disables_boost_%s" % tag)
					assert_true(hud.get_vent_button().disabled, "layout_run_settings_disables_vent_%s" % tag)
				_assert_settings_overlay_layout(run_settings_overlay, screen, "run_%s" % tag)
				assert_true(session.close_settings(), "layout_run_settings_closes_%s" % tag)
				await process_frame

			# Enter StationHub.
			session.request_manual_warp()
			await process_frame
			await process_frame

			var backdrop_base := station.get_node_or_null("BackdropBase") as ColorRect
			assert_not_null(backdrop_base, "station_has_backdrop_base_%s" % tag)
			if backdrop_base != null:
				assert_eq(backdrop_base.mouse_filter, Control.MOUSE_FILTER_IGNORE, "backdrop_base_ignores_mouse_%s" % tag)
			assert_eq(station_root.mouse_filter, Control.MOUSE_FILTER_IGNORE, "station_root_ignores_mouse_%s" % tag)

			var nebula_rect := station.get_node_or_null("%NebulaDepletionRect") as ColorRect
			assert_true(station.is_nebula_backdrop_full_bleed(), "station_nebula_full_bleed_no_black_bars_%s" % tag)
			var planet_rect := station.get_node_or_null("%PlanetRect") as ColorRect
			var planet_stage := station.get_node_or_null("WorldPivot/PlanetStage") as Control
			var cannon_anchor := station.get_node_or_null("WorldPivot/CannonAnchor") as Control
			var world_pivot := station.get_node_or_null("%WorldPivot") as Control
			var beam_visual := station.get_node_or_null("%BeamVisual") as Control
			var top_margin := station.get_node_or_null("StationRoot/TopMargin") as Control
			var bottom_margin := station.get_node_or_null("StationRoot/BottomMargin") as Control
			var emitter_core := station.get_node_or_null("WorldPivot/CannonAnchor/EmitterCore") as Control
			if nebula_rect != null and nebula_rect.material != null:
				assert_true(nebula_rect.material.resource_local_to_scene, "nebula_material_local_to_scene_%s" % tag)
			if planet_rect != null and planet_rect.material != null:
				assert_true(planet_rect.material.resource_local_to_scene, "planet_material_local_to_scene_%s" % tag)

			assert_true(
				_check_visible_controls_in_rect(station_root, screen, "station_offscreen_%s" % tag),
				"station_hub_controls_within_viewport_%s" % tag
			)
			assert_true(
				_check_visible_font_sizes_ge(station_root, 18.0, "station_fonts_%s" % tag),
				"station_visible_fonts_ge_18_%s" % tag
			)
			assert_eq(vp.gui_get_focus_owner(), station.get_launch_run_button(), "station_focuses_launch_button_%s" % tag)

			# Worst-case long strings across all sizes.
			var long_res := SiphonRunResult.new(99, 35.0, 20.0, 15.0, SiphonRunResult.EndReason.SHIELD_DEPLETED, 28)
			_import_session_overrides(session, {
				"aether_energy": 999,
				"quota_index": 5,
				"quota_paid": 320,
				"runs_remaining": 3,
				"strikes_fired_count": 12,
				"turbo_strike_unlocked": true,
				"turbo_strike_enabled": true,
				"planet_restoration": 1.0,
				"nebula_depletion": 1.0,
			}, {"legacy_points": 99})
			station.set_last_run_receipt(long_res, 124, 25)
			await process_frame
			await process_frame
			assert_eq(
				station.get_receipt_text(),
				"EMERGENCY WARP | +99 -> +124 Aether (+25 warp)",
				"station_long_emergency_receipt_text_%s" % tag
			)
			assert_true(
				_check_visible_controls_in_rect(station_root, screen, "station_long_offscreen_%s" % tag),
				"station_long_strings_within_viewport_%s" % tag
			)
			assert_true(station.get_receipt_text().contains("Aether"), "station_receipt_uses_aether_word_%s" % tag)
			assert_false(station.get_receipt_text().contains(" AE"), "station_receipt_avoids_ae_shorthand_%s" % tag)
			var ae_rect: Rect2 = station.get_aether_label().get_global_rect()
			var lg_rect: Rect2 = station.get_legacy_label().get_global_rect()
			var qt_rect: Rect2 = station.get_quota_label().get_global_rect()
			var rc_rect: Rect2 = station.get_receipt_label().get_global_rect()
			var pr_rect: Rect2 = station.get_progress_label().get_global_rect()
			var st_rect: Rect2 = station.get_strikes_label().get_global_rect()
			var up_rect: Rect2 = station.get_upgrades_button().get_global_rect()
			var tb_rect: Rect2 = station.get_turbo_toggle_button().get_global_rect()
			var fb_rect: Rect2 = station.get_fire_beam_button().get_global_rect()
			var lr_rect: Rect2 = station.get_launch_run_button().get_global_rect()
			var st_set_rect: Rect2 = station.get_settings_button().get_global_rect()
			assert_false(ae_rect.intersects(lg_rect), "station_aether_legacy_no_overlap_%s" % tag)
			assert_false(lg_rect.intersects(st_rect), "station_legacy_strikes_no_overlap_%s" % tag)
			assert_false(st_rect.intersects(pr_rect), "station_strikes_progress_no_overlap_%s" % tag)
			assert_false(qt_rect.intersects(rc_rect), "station_quota_receipt_no_overlap_%s" % tag)
			assert_false(ae_rect.intersects(rc_rect), "station_aether_receipt_no_overlap_%s" % tag)
			assert_false(rc_rect.intersects(pr_rect), "station_receipt_progress_no_overlap_%s" % tag)
			assert_false(up_rect.intersects(tb_rect), "station_upgrades_turbo_no_overlap_%s" % tag)
			assert_false(tb_rect.intersects(fb_rect), "station_turbo_fire_no_overlap_%s" % tag)
			assert_false(fb_rect.intersects(lr_rect), "station_fire_launch_no_overlap_%s" % tag)
			assert_false(lr_rect.intersects(st_set_rect), "station_launch_set_no_overlap_%s" % tag)
			assert_false(up_rect.intersects(ae_rect), "station_bottom_top_no_overlap_%s" % tag)
			assert_false(st_set_rect.intersects(pr_rect), "station_set_top_no_overlap_%s" % tag)

			# Verify NarrativeToast clears StationHub TopMargin (incl. vertical SubTopBar at 720x720) & BottomMargin.
			var st_toast: NarrativeToast = session.get_narrative_toast()
			var st_top_m := station.get_node_or_null("StationRoot/TopMargin") as Control
			var st_bot_m := station.get_node_or_null("StationRoot/BottomMargin") as Control
			if st_toast != null and st_top_m != null and st_bot_m != null:
				st_toast.set_layout_context(true)
				st_toast.show_beat(
					NarrativeCatalog.BEAT_FIRST_STRIKE,
					NarrativeCatalog.get_line(NarrativeCatalog.BEAT_FIRST_STRIKE),
					false
				)
				await process_frame
				var st_t_rect: Rect2 = st_toast.get_panel_global_rect()
				assert_true(
					_check_visible_controls_in_rect(st_toast.get_toast_root(), screen, "toast_station_offscreen_%s" % tag),
					"layout_toast_station_within_viewport_%s" % tag
				)
				assert_ge(st_t_rect.position.y, st_top_m.get_global_rect().end.y - 0.5, "layout_toast_below_station_top_%s" % tag)
				assert_le(st_t_rect.end.y, st_bot_m.get_global_rect().position.y + 0.5, "layout_toast_above_station_bottom_%s" % tag)
				st_toast.hide_toast()
				await process_frame

			# Verify UpgradePanel fits cleanly inside the middle band across ALL 4 tabs with clean copy & >=18px fonts!
			var upgrade_panel: UpgradePanel = station.get_upgrade_panel()
			var blackout_overlay: BlackoutOverlay = station.get_blackout_overlay()
			assert_not_null(upgrade_panel, "layout_upgrade_panel_present_%s" % tag)
			assert_not_null(blackout_overlay, "layout_blackout_overlay_present_%s" % tag)
			if upgrade_panel != null and top_margin != null and bottom_margin != null:
				station.open_upgrade_panel()
				for tab_id: String in ["RIG", "RELAY", "BIO", "LEGACY"]:
					upgrade_panel.select_tab(tab_id)
					await process_frame
					var up_panel_rect: Rect2 = upgrade_panel.get_global_rect()
					assert_true(
						_check_visible_controls_in_rect(upgrade_panel, screen, "upgrade_panel_%s_%s" % [tab_id, tag]),
						"upgrade_panel_%s_within_viewport_%s" % [tab_id, tag]
					)
					assert_ge(
						up_panel_rect.position.y,
						top_margin.get_global_rect().end.y - 0.5,
						"upgrade_panel_%s_below_top_%s" % [tab_id, tag]
					)
					assert_le(
						up_panel_rect.end.y,
						bottom_margin.get_global_rect().position.y + 0.5,
						"upgrade_panel_%s_above_bottom_%s" % [tab_id, tag]
					)
					assert_eq(_has_clean_visible_copy(upgrade_panel), 0, "upgrade_panel_%s_clean_copy_%s" % [tab_id, tag])
					assert_true(
						_check_visible_font_sizes_ge(upgrade_panel, 18.0, "upgrade_panel_fonts_%s_%s" % [tab_id, tag]),
						"upgrade_panel_%s_fonts_ge_18_%s" % [tab_id, tag]
					)
					if vp_size == Vector2i(1280, 720) and planet_rect != null:
						assert_le(
							up_panel_rect.end.x,
							planet_rect.get_global_rect().position.x + 0.5,
							"upgrade_panel_%s_leaves_earth_clear_1280x720_%s" % [tab_id, tag]
						)
				station.close_upgrade_panel(false)
				await process_frame

			# Verify BlackoutOverlay fits cleanly & toggling UpgradePanel during BLACKOUT has ZERO overlap!
			if blackout_overlay != null and top_margin != null and bottom_margin != null:
				assert_eq(blackout_overlay.mouse_filter, Control.MOUSE_FILTER_IGNORE, "layout_blackout_ignores_mouse_%s" % tag)
				var top_end_y: float = top_margin.get_global_rect().end.y
				var bot_start_y: float = bottom_margin.get_global_rect().position.y
				var overlay_modes: Array[Array] = [
					["normal", false, false, 0],
					["with_ad", false, true, 0],
					["last_strike", true, true, 15],
					["final_call", true, true, 45],
				]
				for mode_info: Array in overlay_modes:
					var mode_name: String = str(mode_info[0])
					blackout_overlay.configure_state(true, 10, 45, bool(mode_info[1]), bool(mode_info[2]), false, false, int(mode_info[3]))
					await process_frame
					var card_rect: Rect2 = blackout_overlay.get_card_panel().get_global_rect()
					assert_true(
						_check_visible_controls_in_rect(blackout_overlay.get_card_panel(), screen, "blackout_%s_%s" % [mode_name, tag]),
						"blackout_%s_within_viewport_%s" % [mode_name, tag]
					)
					assert_ge(card_rect.position.y, top_end_y - 0.5, "blackout_%s_below_top_%s" % [mode_name, tag])
					assert_le(card_rect.end.y, bot_start_y + 0.5, "blackout_%s_above_bottom_%s" % [mode_name, tag])
					assert_eq(_has_clean_visible_copy(blackout_overlay), 0, "blackout_%s_clean_copy_%s" % [mode_name, tag])
					assert_true(
						_check_visible_font_sizes_ge(blackout_overlay, 18.0, "blackout_fonts_%s_%s" % [mode_name, tag]),
						"blackout_%s_fonts_ge_18_%s" % [mode_name, tag]
					)

				# Real deadline toggle at 800x450 and 720x720: mutual exclusion guarantees zero overlap!
				if vp_size == Vector2i(800, 450) or vp_size == Vector2i(720, 720):
					_import_session_overrides(session, {"runs_remaining": 0, "quota_index": 1, "quota_paid": 0, "aether_energy": 15})
					await process_frame
					assert_true(blackout_overlay.visible, "blackout_deadline_visible_%s" % tag)
					station.open_upgrade_panel()
					await process_frame
					assert_true(upgrade_panel.visible, "blackout_toggle_opens_upgrades_%s" % tag)
					assert_false(blackout_overlay.visible, "blackout_hidden_when_upgrades_open_%s" % tag)
					assert_le(
						upgrade_panel.get_global_rect().end.y,
						bot_start_y + 0.5,
						"blackout_toggle_upgrade_clamped_above_bottom_%s" % tag
					)
					station.close_upgrade_panel(true)
					await process_frame
					assert_false(upgrade_panel.visible, "blackout_toggle_closes_upgrades_%s" % tag)
					assert_true(blackout_overlay.visible, "blackout_restored_after_upgrades_close_%s" % tag)
					_import_session_overrides(session, {"runs_remaining": 3, "aether_energy": 999})
				blackout_overlay.configure_state(false, 0, 45, false, false, false, false)
				await process_frame

			# Verify PerkDraftOverlay fits cleanly across ALL 5 viewports x 2 device modes with worst-case long titles!
			var perk_overlay: PerkDraftOverlay = station.get_perk_draft_overlay()
			assert_not_null(perk_overlay, "layout_perk_overlay_present_%s" % tag)
			if perk_overlay != null and top_margin != null and bottom_margin != null:
				_import_session_overrides(session, {
					"active_perks": ["emergency_warp_boost"] as Array[String],
					"pending_perk_drafts": 2,
					"current_draft_options": ["emergency_warp_boost", "ion_aurora", "shockwave_vent"] as Array[String],
				})
				await process_frame
				await process_frame
				var p_top_y: float = top_margin.get_global_rect().end.y
				var p_bot_y: float = bottom_margin.get_global_rect().position.y
				var p_rect: Rect2 = perk_overlay.get_global_rect()
				assert_true(perk_overlay.visible, "layout_perk_overlay_visible_%s" % tag)
				assert_ge(p_rect.position.y, p_top_y - 0.5, "layout_perk_below_top_%s" % tag)
				assert_le(p_rect.end.y, p_bot_y + 0.5, "layout_perk_above_bottom_%s" % tag)
				assert_true(
					_check_visible_controls_in_rect(perk_overlay, screen, "perk_overlay_%s" % tag),
					"layout_perk_controls_within_viewport_%s" % tag
				)
				assert_true(
					_check_visible_font_sizes_ge(perk_overlay, 18.0, "perk_overlay_fonts_%s" % tag),
					"layout_perk_fonts_ge_18_%s" % tag
				)
				assert_eq(_has_clean_visible_copy(perk_overlay), 0, "layout_perk_clean_copy_%s" % tag)
				if vp_size.x < 760:
					assert_true(perk_overlay.is_stacked_vertical(), "layout_perk_stacked_vertical_%s" % tag)
				else:
					assert_false(perk_overlay.is_stacked_vertical(), "layout_perk_side_by_side_%s" % tag)
				var b0: Rect2 = perk_overlay.get_select_button(0).get_global_rect()
				var b1: Rect2 = perk_overlay.get_select_button(1).get_global_rect()
				var b2: Rect2 = perk_overlay.get_select_button(2).get_global_rect()
				assert_false(b0.intersects(b1), "layout_perk_b0_b1_no_overlap_%s" % tag)
				assert_false(b1.intersects(b2), "layout_perk_b1_b2_no_overlap_%s" % tag)
				assert_false(b0.intersects(b2), "layout_perk_b0_b2_no_overlap_%s" % tag)
				_import_session_overrides(session, {
					"active_perks": [] as Array[String],
					"pending_perk_drafts": 0,
					"current_draft_options": [] as Array[String],
				})
				await process_frame

			# Verify Act1CompleteOverlay fits cleanly for BOTH external_links_allowed = true and false across ALL 5 viewports x 2 device modes!
			var act1_overlay: Act1CompleteOverlay = station.get_act1_complete_overlay()
			assert_not_null(act1_overlay, "layout_act1_overlay_present_%s" % tag)
			if act1_overlay != null and top_margin != null and bottom_margin != null:
				var a_top_y: float = top_margin.get_global_rect().end.y
				var a_bot_y: float = bottom_margin.get_global_rect().position.y
				for allow_links: bool in [true, false]:
					var link_tag: String = "links_on" if allow_links else "links_off"
					act1_overlay.configure_overlay(0.375, 0.450, 12, 2, false, allow_links, false)
					await process_frame
					await process_frame
					var a_card_rect: Rect2 = act1_overlay.get_card_panel().get_global_rect()
					assert_true(
						_check_visible_controls_in_rect(act1_overlay.get_card_panel(), screen, "act1_%s_%s" % [link_tag, tag]),
						"layout_act1_%s_within_viewport_%s" % [link_tag, tag]
					)
					assert_ge(a_card_rect.position.y, a_top_y - 0.5, "layout_act1_%s_below_top_%s" % [link_tag, tag])
					assert_le(a_card_rect.end.y, a_bot_y + 0.5, "layout_act1_%s_above_bottom_%s" % [link_tag, tag])
					assert_true(
						_check_visible_font_sizes_ge(act1_overlay, 18.0, "act1_fonts_%s_%s" % [link_tag, tag]),
						"layout_act1_%s_fonts_ge_18_%s" % [link_tag, tag]
					)
					assert_eq(_has_clean_visible_copy(act1_overlay), 0, "layout_act1_%s_clean_copy_%s" % [link_tag, tag])
					assert_eq(act1_overlay.get_steam_button().visible, allow_links, "layout_act1_%s_steam_vis_%s" % [link_tag, tag])
					var btn_ce: Rect2 = act1_overlay.get_continue_endless_button().get_global_rect()
					var btn_nc: Rect2 = act1_overlay.get_new_cycle_button().get_global_rect()
					assert_false(btn_ce.intersects(btn_nc), "layout_act1_%s_ce_nc_no_overlap_%s" % [link_tag, tag])
					if allow_links:
						var btn_st: Rect2 = act1_overlay.get_steam_button().get_global_rect()
						assert_false(btn_nc.intersects(btn_st), "layout_act1_%s_nc_st_no_overlap_%s" % [link_tag, tag])
						assert_false(btn_ce.intersects(btn_st), "layout_act1_%s_ce_st_no_overlap_%s" % [link_tag, tag])
				act1_overlay.hide_overlay()
				await process_frame

			# C4 / H3: Verify PlanetStage, CannonAnchor, TopMargin, BottomMargin & PlanetRect alignment.
			if (
				top_margin != null
				and bottom_margin != null
				and planet_stage != null
				and cannon_anchor != null
				and planet_rect != null
				and world_pivot != null
				and beam_visual != null
				and emitter_core != null
			):
				var top_r: Rect2 = top_margin.get_global_rect()
				var bot_r: Rect2 = bottom_margin.get_global_rect()
				var stage_r: Rect2 = _rect_in_ancestor(planet_stage, world_pivot)
				var cannon_r: Rect2 = _rect_in_ancestor(cannon_anchor, world_pivot)
				var planet_r: Rect2 = _rect_in_ancestor(planet_rect, world_pivot)
				assert_ge(stage_r.position.y, top_r.end.y - 0.5, "planet_stage_below_top_margin_%s" % tag)
				assert_le(stage_r.end.y, bot_r.position.y + 0.5, "planet_stage_above_bottom_margin_%s" % tag)
				assert_ge(cannon_r.position.y, top_r.end.y - 0.5, "cannon_below_top_margin_%s" % tag)
				assert_le(cannon_r.end.y, planet_r.position.y + 0.5, "cannon_above_planet_rect_%s" % tag)

				# Enter ORBITAL_STRIKE Beat 3 and verify BeamVisual connects nozzle -> strike_origin_uv.
				if device_mode == "desktop" or vp_size == Vector2i(800, 450) or vp_size == Vector2i(720, 720):
					var presenter: OrbitalStrikePresenter = station.get_presenter()
					presenter.set_auto_step_enabled(false)
					assert_true(station.play_orbital_strike(0.0, 0.0, 0.045, 0.0525, false), "layout_starts_orbital_strike_%s" % tag)
					presenter.step_sequence(0.62)
					presenter.step_sequence(0.40)
					await process_frame
					assert_true(beam_visual.visible, "beam_visible_in_beat3_%s" % tag)
					var planet_mat := planet_rect.material as ShaderMaterial
					var origin_uv: Vector2 = Vector2(0.5, 0.36)
					if planet_mat != null:
						var uv_val: Variant = planet_mat.get_shader_parameter("strike_origin_uv")
						if uv_val is Vector2:
							origin_uv = uv_val as Vector2
					var beam_r: Rect2 = _rect_in_ancestor(beam_visual, world_pivot)
					var emitter_r: Rect2 = _rect_in_ancestor(emitter_core, world_pivot)
					var nozzle_pos := Vector2(emitter_r.get_center().x, emitter_r.end.y)
					var target_pos: Vector2 = planet_r.position + planet_r.size * origin_uv
					assert_le(absf(beam_r.position.y - nozzle_pos.y), 1.5, "beam_starts_at_cannon_nozzle_%s" % tag)
					assert_le(absf(beam_r.end.y - target_pos.y), 1.5, "beam_ends_at_strike_origin_y_%s" % tag)
					assert_le(absf(beam_r.get_center().x - target_pos.x), 1.5, "beam_centered_on_strike_origin_x_%s" % tag)
					assert_true(
						_check_visible_controls_in_rect(station_root, screen, "station_strike_offscreen_%s" % tag),
						"station_hud_within_viewport_during_strike_%s" % tag
					)
					await _finish_active_strike(session)
					presenter.set_auto_step_enabled(true)

			assert_eq(_has_clean_visible_copy(station_root), 0, "station_has_clean_copy_%s" % tag)

			# Charging label fits cleanly & resets on pause.
			station.set_fire_button_held(true)
			station.step_charge(0.15)
			await process_frame
			assert_true(
				_check_visible_controls_in_rect(station_root, screen, "station_charging_offscreen_%s" % tag),
				"station_charging_within_viewport_%s" % tag
			)
			station.set_fire_button_held(false)

			# Reset back to actual unaffordable state before PauseOverlay focus check.
			_import_session_overrides(session, {"aether_energy": 0, "runs_remaining": 3})
			await process_frame

			# Verify PauseOverlay over StationHub fits, drops focus, and restores focus on resume.
			fake.simulate_pause(true)
			await process_frame
			assert_true(
				_check_visible_controls_in_rect(hud_root, screen, "pause_station_offscreen_%s" % tag),
				"pause_over_station_within_viewport_%s" % tag
			)
			assert_true(
				vp.gui_get_focus_owner() != station.get_launch_run_button(),
				"pause_over_station_releases_launch_focus_%s" % tag
			)
			fake.simulate_pause(false)
			await process_frame
			assert_eq(
				vp.gui_get_focus_owner(),
				station.get_launch_run_button(),
				"resume_station_restores_launch_focus_%s" % tag
			)

			# Verify SettingsOverlay bounds, fonts, copy, same-row non-overlap, and PauseOverlay precedence at every size & device mode.
			var settings_overlay: SettingsOverlay = session.get_settings_overlay()
			assert_not_null(settings_overlay, "layout_settings_overlay_present_%s" % tag)
			if settings_overlay != null:
				assert_true(session.open_settings(), "layout_settings_opens_%s" % tag)
				await process_frame
				_assert_settings_overlay_layout(settings_overlay, screen, tag)
				fake.simulate_pause(true)
				await process_frame
				assert_false(settings_overlay.is_overlay_visible(), "layout_settings_yields_to_pause_%s" % tag)
				assert_true(
					_check_visible_controls_in_rect(hud_root, screen, "pause_over_settings_%s" % tag),
					"layout_pause_over_settings_within_viewport_%s" % tag
				)
				fake.simulate_pause(false)
				await process_frame
				assert_true(settings_overlay.is_overlay_visible(), "layout_settings_restores_after_pause_%s" % tag)
				assert_true(session.close_settings(), "layout_settings_closes_%s" % tag)
				await process_frame

		await _unmount_viewport_session(vp)

	return true


func _assert_settings_overlay_layout(settings_overlay: SettingsOverlay, screen: Rect2, tag: String) -> void:
	var s_root: Control = settings_overlay.get_overlay_root()
	var s_card: PanelContainer = settings_overlay.get_card_panel()
	assert_true(settings_overlay.is_overlay_visible(), "layout_settings_visible_%s" % tag)
	assert_true(
		_check_visible_controls_in_rect(s_card, screen, "settings_card_%s" % tag),
		"layout_settings_card_within_viewport_%s" % tag
	)
	assert_true(
		_check_visible_font_sizes_ge(s_root, 18.0, "settings_fonts_%s" % tag),
		"layout_settings_fonts_ge_18_%s" % tag
	)
	assert_eq(_has_clean_visible_copy(s_root), 0, "layout_settings_clean_copy_%s" % tag)
	var s_title_r: Rect2 = settings_overlay.get_title_label().get_global_rect()
	var s_close_r: Rect2 = settings_overlay.get_close_button().get_global_rect()
	var s_shake_lbl_r: Rect2 = settings_overlay.get_shake_label().get_global_rect()
	var s_shake_r: Rect2 = settings_overlay.get_shake_slider().get_global_rect()
	var s_shake_val_r: Rect2 = settings_overlay.get_shake_value_label().get_global_rect()
	var s_vol_lbl_r: Rect2 = settings_overlay.get_volume_label().get_global_rect()
	var s_vol_r: Rect2 = settings_overlay.get_volume_slider().get_global_rect()
	var s_vol_val_r: Rect2 = settings_overlay.get_volume_value_label().get_global_rect()
	assert_false(s_title_r.intersects(s_close_r), "layout_settings_title_close_no_overlap_%s" % tag)
	assert_false(s_shake_lbl_r.intersects(s_shake_r), "layout_settings_shake_lbl_slider_no_overlap_%s" % tag)
	assert_false(s_shake_r.intersects(s_shake_val_r), "layout_settings_shake_slider_val_no_overlap_%s" % tag)
	assert_false(s_shake_lbl_r.intersects(s_shake_val_r), "layout_settings_shake_lbl_val_no_overlap_%s" % tag)
	assert_false(s_vol_lbl_r.intersects(s_vol_r), "layout_settings_vol_lbl_slider_no_overlap_%s" % tag)
	assert_false(s_vol_r.intersects(s_vol_val_r), "layout_settings_vol_slider_val_no_overlap_%s" % tag)
	assert_false(s_vol_lbl_r.intersects(s_vol_val_r), "layout_settings_vol_lbl_val_no_overlap_%s" % tag)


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
		"res://scripts/station",
		"res://scripts/ui",
		"res://scripts/platform",
	]
	for dir_path: String in runtime_dirs:
		if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(dir_path)):
			continue
		for file_name: String in DirAccess.get_files_at(dir_path):
			if file_name.get_extension() != "gd":
				continue
			var full_path: String = dir_path.path_join(file_name)
			var src: String = FileAccess.get_file_as_string(full_path)
			if dir_path != "res://scripts/platform":
				assert_false(src.contains("user://"), "no_raw_user_path_in_%s" % file_name)
				assert_false(src.contains("KEY_ESCAPE"), "no_escape_key_in_%s" % file_name)
				assert_false(src.contains("ui_cancel"), "no_ui_cancel_in_%s" % file_name)
			assert_false(src.contains("localStorage"), "no_local_storage_in_%s" % file_name)
			assert_false(src.contains("sessionStorage"), "no_session_storage_in_%s" % file_name)
			assert_false(src.contains("IndexedDB"), "no_indexed_db_in_%s" % file_name)
			assert_false(src.contains("JSON.parse_string"), "no_json_parse_string_in_%s" % file_name)
			if dir_path in ["res://scripts/arena", "res://scripts/station", "res://scripts/ui"]:
				assert_false(src.contains("PlatformServices"), "no_direct_platform_services_in_%s" % file_name)
			if file_name != "fake_platform_bridge.gd":
				assert_false(src.contains("FakePlatformBridge"), "no_fake_bridge_ref_in_%s" % file_name)
				assert_false(src.contains("res://tests/"), "no_tests_ref_in_%s" % file_name)
	return true


func test_siphon_run_converts_shards_to_aether_energy() -> bool:
	var fake := FakePlatformBridge.new()
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "aether_conversion_session_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	var aether_events: Array[int] = []
	session.aether_energy_changed.connect(func(total: int) -> void: aether_events.append(total))
	assert_eq(session.get_aether_energy(), 0, "aether_starts_at_zero")
	assert_eq(session.get_shard_to_aether_ratio(), 1.0, "default_shard_to_aether_ratio_is_1")

	# Run 1: Manual Warp with 9 Star Shards -> +9 Aether Energy.
	var arena: SiphonRunArena = session.get_arena()
	arena.add_star_shards(9)
	session.request_manual_warp()
	await process_frame
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "slice1_manual_warp_enters_station")
	assert_eq(session.get_aether_energy(), 9, "slice1_manual_warp_converts_9_shards_to_9_aether")
	assert_eq(aether_events, [9], "slice1_emits_aether_changed_once")

	var station: StationHub = session.get_station_hub()
	assert_not_null(station, "slice1_station_hub_present")
	if station != null:
		var aether_text: String = station.get_aether_text()
		var receipt_text: String = station.get_receipt_text()
		assert_true(aether_text.contains("9"), "slice1_station_displays_aether_9")
		assert_false(aether_text.contains("$"), "slice1_station_aether_no_dollar")
		assert_false(aether_text.to_lower().contains("credit"), "slice1_station_aether_no_credits")
		assert_true(receipt_text.contains("+9"), "slice1_receipt_shows_gained_aether")
		assert_true(receipt_text.to_lower().contains("warp"), "slice1_receipt_shows_warp_reason")
		station.get_launch_run_button().pressed.emit()
	await process_frame

	# Run 2: Timer expiry with 7 Star Shards -> cumulative 16 Aether Energy.
	arena.add_star_shards(7)
	arena.warp_out(SiphonRunResult.EndReason.TIMER_EXPIRED)
	await process_frame
	assert_eq(session.get_aether_energy(), 16, "slice1_timer_expiry_accumulates_aether_to_16")

	# Run 3: Shield depletion with 4 Star Shards -> cumulative 20 Aether Energy + Emergency Warp receipt.
	session.get_station_hub().get_launch_run_button().pressed.emit()
	await process_frame
	arena.add_star_shards(4)
	arena.warp_out(SiphonRunResult.EndReason.SHIELD_DEPLETED)
	await process_frame
	assert_eq(session.get_aether_energy(), 20, "slice1_shield_depleted_accumulates_aether_to_20")
	assert_true(
		session.get_station_hub().get_receipt_text().to_lower().contains("emergency"),
		"slice1_shield_depleted_receipt_mentions_emergency_warp"
	)

	await _unmount_main_session(session)
	return true


func test_first_run_pacing_and_orbital_strike_economy() -> bool:
	var fake := FakePlatformBridge.new()
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "slice2_session_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var rig: MiningRig = arena.get_mining_rig()
	arena.set_auto_pulsar_enabled(false)

	# Run 1 realistic pacing: steer toward nearest live crystal (zero clicks, pure auto-fire).
	var frames: int = 0
	var max_frames: int = 1200
	while arena.get_star_shards() < 15 and session.get_state() == GameSession.State.SIPHON_RUN and frames < max_frames:
		var target: StarCrystal = arena.get_first_crystal()
		if target != null:
			rig.set_pointer_target(target.global_position)
		await physics_frame
		frames += 1

	var run_elapsed: float = arena.run_duration - arena.get_time_remaining()
	assert_ge(float(arena.get_star_shards()), 15.0, "run1_earns_at_least_15_shards_for_first_strike")
	assert_le(run_elapsed, 35.0, "run1_reaches_first_strike_within_single_siphon_run")

	var harvested: int = arena.get_star_shards()
	session.request_manual_warp()
	await process_frame
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "slice2_warped_to_station_hub")
	assert_eq(session.get_orbital_strike_cost(), 15, "slice2_default_strike_cost_is_15")
	assert_true(session.can_afford_orbital_strike(), "slice2_run1_affords_first_orbital_strike")

	var completed_events: Array[Dictionary] = []
	session.orbital_strike_completed.connect(
		func(spent: int, rest: float, depl: float, count: int) -> void:
			completed_events.append({
				"spent": spent,
				"rest": rest,
				"depl": depl,
				"count": count,
			})
	)

	# Requesting more Aether than available or <= 0 fails safely without mutating state.
	assert_false(session.fire_orbital_strike(harvested + 10), "slice2_rejects_over_balance_strike")
	assert_false(session.fire_orbital_strike(0), "slice2_rejects_zero_energy_strike")
	assert_eq(session.get_aether_energy(), harvested, "slice2_failed_strikes_keep_balance")
	assert_eq(session.get_planet_restoration(), 0.0, "slice2_failed_strikes_keep_restoration_zero")
	assert_eq(session.get_nebula_depletion(), 0.0, "slice2_failed_strikes_keep_depletion_zero")
	assert_eq(session.get_strikes_fired_count(), 0, "slice2_failed_strikes_keep_count_zero")

	# Valid strike deducts exact 15 Aether immediately, enters ORBITAL_STRIKE, and commits at Beat 3.
	assert_true(session.fire_orbital_strike(), "slice2_fires_first_orbital_strike")
	assert_eq(session.get_state(), GameSession.State.ORBITAL_STRIKE, "slice2_enters_orbital_strike_state")
	assert_eq(session.get_aether_energy(), harvested - 15, "slice2_deducts_exact_15_aether")
	await _finish_active_strike(session)
	await process_frame
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "slice2_returns_to_station_hub_after_strike")
	assert_true(is_equal_approx(session.get_planet_restoration(), 0.025), "slice2_restoration_increases_by_2_5_pct")
	assert_true(is_equal_approx(session.get_nebula_depletion(), 0.030), "slice2_depletion_increases_by_3_0_pct")
	assert_eq(session.get_strikes_fired_count(), 1, "slice2_strikes_fired_count_is_1")
	assert_eq(completed_events.size(), 1, "slice2_emits_orbital_strike_completed_once")
	if completed_events.size() == 1:
		assert_eq(int(completed_events[0]["spent"]), 15, "slice2_completed_event_spent_15")
		assert_true(is_equal_approx(float(completed_events[0]["rest"]), 0.025), "slice2_completed_event_restoration")
		assert_true(is_equal_approx(float(completed_events[0]["depl"]), 0.030), "slice2_completed_event_depletion")
		assert_eq(int(completed_events[0]["count"]), 1, "slice2_completed_event_count_1")

	var station: StationHub = session.get_station_hub()
	assert_not_null(station, "slice2_station_hub_present")
	if station != null:
		assert_true(station.get_progress_text().contains("2.5%"), "slice2_station_progress_shows_earth_2_5_pct")
		assert_true(station.get_progress_text().contains("NEB 3."), "slice2_station_progress_shows_nebula_3_pct")

	# Paused strike must be rejected.
	session.get_station_hub().get_launch_run_button().pressed.emit()
	await process_frame
	arena.add_star_shards(20)
	session.request_manual_warp()
	await process_frame
	fake.simulate_pause(true)
	await process_frame
	assert_false(session.fire_orbital_strike(), "slice2_rejects_strike_while_paused")
	fake.simulate_pause(false)
	await process_frame

	# Strike outside STATION_HUB must be rejected.
	session.get_station_hub().get_launch_run_button().pressed.emit()
	await process_frame
	assert_false(session.fire_orbital_strike(), "slice2_rejects_strike_during_siphon_run")

	await _unmount_main_session(session)
	return true


func test_run1_active_pulsar_wave_pacing_earns_first_strike() -> bool:
	var fake := FakePlatformBridge.new()
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "a2_pulsar_pacing_session_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var rig: MiningRig = arena.get_mining_rig()
	# Ensure real PulsarWaves actively trigger during the short Run 1 harvest window.
	arena.pulsar_first_delay = 1.2
	arena.pulsar_wave_interval = 2.0
	arena.set_auto_pulsar_enabled(true)

	var saw_pulsar_wave: bool = false
	var frames: int = 0
	var max_frames: int = 900
	while (
		session.get_state() == GameSession.State.SIPHON_RUN
		and (arena.get_star_shards() < 15 or not saw_pulsar_wave)
		and frames < max_frames
	):
		if not arena.get_active_pulsar_waves().is_empty():
			saw_pulsar_wave = true
		var target: StarCrystal = arena.get_first_crystal()
		if target != null:
			rig.set_pointer_target(target.global_position)
		await physics_frame
		frames += 1

	assert_true(saw_pulsar_wave, "a2_pulsar_wave_actively_spawned_during_run1")
	if session.get_state() == GameSession.State.SIPHON_RUN:
		session.request_manual_warp()
		await process_frame
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "a2_run1_reaches_station_hub")
	assert_ge(float(session.get_aether_energy()), 15.0, "a2_run1_with_pulsar_earns_at_least_15_aether")
	assert_true(session.fire_orbital_strike(), "a2_run1_fires_first_orbital_strike")
	await _finish_active_strike(session)
	await process_frame
	assert_eq(session.get_strikes_fired_count(), 1, "a2_run1_completes_first_orbital_strike")

	await _unmount_main_session(session)
	return true


func _strip_shader_comments(src: String) -> String:
	var no_block := RegEx.new()
	no_block.compile("/\\*[\\s\\S]*?\\*/")
	var stripped: String = no_block.sub(src, "", true)
	var no_line := RegEx.new()
	no_line.compile("//[^\\n]*")
	return no_line.sub(stripped, "", true)


func _strip_gdscript_comments(src: String) -> String:
	var no_line := RegEx.new()
	no_line.compile("#[^\\n]*")
	return no_line.sub(src, "", true)


func test_shaders_load_and_uniforms_with_arena_depletion_sync() -> bool:
	var planet_path := "res://shaders/planet_sphere.gdshader"
	var nebula_path := "res://shaders/nebula_depletion.gdshader"
	assert_true(ResourceLoader.exists(planet_path), "planet_shader_file_exists")
	assert_true(ResourceLoader.exists(nebula_path), "nebula_shader_file_exists")
	if not ResourceLoader.exists(planet_path) or not ResourceLoader.exists(nebula_path):
		return true

	var planet_shader := load(planet_path) as Shader
	var nebula_shader := load(nebula_path) as Shader
	assert_not_null(planet_shader, "planet_shader_loads")
	assert_not_null(nebula_shader, "nebula_shader_loads")
	if planet_shader == null or nebula_shader == null:
		return true

	var planet_uniforms: Array[String] = []
	for u: Dictionary in planet_shader.get_shader_uniform_list():
		planet_uniforms.append(str(u["name"]))
	for required: String in [
		"spin_phase",
		"restoration",
		"strike_wave_progress",
		"strike_origin_uv",
		"strike_flash",
		"crystal_forest_active",
		"ion_aurora_active",
	]:
		assert_true(planet_uniforms.has(required), "planet_shader_has_uniform_%s" % required)
	assert_false(planet_uniforms.has("biome_blend"), "planet_shader_removes_unused_biome_blend")

	var nebula_uniforms: Array[String] = []
	for u: Dictionary in nebula_shader.get_shader_uniform_list():
		nebula_uniforms.append(str(u["name"]))
	for required: String in ["depletion", "drift_phase"]:
		assert_true(nebula_uniforms.has(required), "nebula_shader_has_uniform_%s" % required)

	var planet_code: String = _strip_shader_comments(FileAccess.get_file_as_string(planet_path))
	var nebula_code: String = _strip_shader_comments(FileAccess.get_file_as_string(nebula_path))
	var discard_rx := RegEx.new()
	discard_rx.compile("\\bdiscard\\b")
	var time_rx := RegEx.new()
	time_rx.compile("\\bTIME\\b")
	assert_true(discard_rx.search(planet_code) == null, "planet_shader_zero_discard")
	assert_true(discard_rx.search(nebula_code) == null, "nebula_shader_zero_discard")
	assert_true(time_rx.search(planet_code) == null, "planet_shader_zero_time_rollover")
	assert_true(time_rx.search(nebula_code) == null, "nebula_shader_zero_time_rollover")
	assert_true(planet_code.contains("source_color"), "planet_shader_uses_source_color")
	assert_true(nebula_code.contains("source_color"), "nebula_shader_uses_source_color")
	var pow_rx := RegEx.new()
	pow_rx.compile("pow\\s*\\(\\s*max\\s*\\(")
	var pow_calls_rx := RegEx.new()
	pow_calls_rx.compile("\\bpow\\s*\\(")
	assert_eq(
		pow_rx.search_all(planet_code).size(),
		pow_calls_rx.search_all(planet_code).size(),
		"planet_shader_guards_every_pow_base_with_max"
	)
	assert_gt(float(pow_calls_rx.search_all(planet_code).size()), 0.0, "planet_shader_has_clamped_pow_calls")
	var skip_rx := RegEx.new()
	skip_rx.compile("r\\s*>\\s*1\\.02")
	assert_true(skip_rx.search(planet_code) != null, "planet_shader_skips_fbm_outside_disk")
	assert_true(
		nebula_code.contains("FRAGCOORD") and nebula_code.contains("fract(") and nebula_code.contains("dot("),
		"nebula_shader_uses_structural_ign_dithering"
	)

	# Verify Nebula Depletion mirrors into SiphonRunArena when launching next Siphon Run.
	var fake := FakePlatformBridge.new()
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "slice3_session_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	var arena: SiphonRunArena = session.get_arena()
	assert_eq(arena.get_nebula_depletion(), 0.0, "slice3_arena_starts_zero_depletion")
	arena.add_star_shards(20)
	session.request_manual_warp()
	await process_frame
	assert_true(session.fire_orbital_strike(), "slice3_fires_strike_to_deplete_nebula")
	await _finish_active_strike(session)
	await process_frame
	assert_true(
		is_equal_approx(arena.get_nebula_depletion(), 0.030),
		"slice3_arena_receives_depletion_from_strike"
	)

	session.get_station_hub().get_launch_run_button().pressed.emit()
	await process_frame
	assert_true(
		is_equal_approx(arena.get_nebula_depletion(), 0.030),
		"slice3_next_siphon_run_retains_nebula_depletion"
	)

	await _unmount_main_session(session)
	return true


func test_orbital_strike_presenter_4beat_sequence_and_safety() -> bool:
	var presenter := OrbitalStrikePresenter.new()
	var pivot := Control.new()
	var flash := ColorRect.new()
	var beam := Control.new()
	var particles := CPUParticles2D.new()
	var planet_rect := ColorRect.new()
	var nebula_rect := ColorRect.new()

	var planet_mat := ShaderMaterial.new()
	planet_mat.shader = load("res://shaders/planet_sphere.gdshader") as Shader
	planet_rect.material = planet_mat
	var nebula_mat := ShaderMaterial.new()
	nebula_mat.shader = load("res://shaders/nebula_depletion.gdshader") as Shader
	nebula_rect.material = nebula_mat

	root.add_child(pivot)
	root.add_child(flash)
	root.add_child(beam)
	root.add_child(particles)
	root.add_child(planet_rect)
	root.add_child(nebula_rect)
	root.add_child(presenter)
	presenter.setup(pivot, flash, beam, particles, planet_mat, nebula_mat)
	await process_frame

	var beats: Array[OrbitalStrikePresenter.Beat] = []
	var vacuum_events: Array[bool] = []
	var impacts: Array[Dictionary] = []
	var finished_count: Array[int] = [0]
	presenter.beat_changed.connect(func(b: OrbitalStrikePresenter.Beat) -> void: beats.append(b))
	presenter.vacuum_silence_changed.connect(func(active: bool) -> void: vacuum_events.append(active))
	presenter.impact_applied.connect(func(r: float, d: float) -> void: impacts.append({"r": r, "d": d}))
	presenter.strike_finished.connect(func() -> void: finished_count[0] += 1)

	assert_eq(presenter.get_total_duration(false), 3.0, "normal_4beat_total_duration_is_3_0s")
	assert_true(
		is_equal_approx(presenter.get_total_duration(true), 1.05),
		"turbo_4beat_total_duration_is_1_05s"
	)

	presenter.set_auto_step_enabled(false)
	assert_true(presenter.start_strike(0.0, 0.0, 0.045, 0.0525, false), "presenter_starts_normal_strike")
	assert_eq(presenter.get_current_beat(), OrbitalStrikePresenter.Beat.WARP_SNAP_BACK, "starts_in_beat1_warp")
	assert_eq(presenter.get_audio_duck_gain(), 1.0, "beat1_keeps_full_audio_gain")

	# Step through Beat 1 (0.60s) -> enter Beat 2 (VACUUM_SILENCE).
	presenter.step_sequence(0.62)
	assert_eq(presenter.get_current_beat(), OrbitalStrikePresenter.Beat.VACUUM_SILENCE, "enters_beat2_vacuum")
	assert_eq(vacuum_events, [true], "beat2_emits_vacuum_silence_true")
	assert_lt(presenter.get_audio_duck_gain(), 0.2, "beat2_ducks_audio_gain")
	assert_true(particles.emitting, "beat2_emits_inward_charge_particles")

	# Pause mid-Beat-2 must freeze progress cleanly and un-duck behind PauseOverlay.
	var beat2_elapsed_before_pause: float = presenter.get_beat_elapsed()
	presenter.set_paused(true)
	assert_false(presenter.is_vacuum_silence_active(), "pause_mid_beat2_releases_vacuum_silence")
	presenter.step_sequence(0.50)
	assert_eq(presenter.get_beat_elapsed(), beat2_elapsed_before_pause, "pause_freezes_beat2_elapsed")
	assert_eq(presenter.get_current_beat(), OrbitalStrikePresenter.Beat.VACUUM_SILENCE, "pause_holds_beat2")
	presenter.set_paused(false)
	assert_true(presenter.is_vacuum_silence_active(), "resume_mid_beat2_restores_vacuum_silence")

	# Finish Beat 2 (0.40s) -> enter Beat 3 (ORBITAL_STRIKE) and wait out real-time hitstop.
	presenter.step_sequence(0.40)
	assert_eq(presenter.get_current_beat(), OrbitalStrikePresenter.Beat.ORBITAL_STRIKE, "enters_beat3_strike")
	assert_eq(vacuum_events, [true, false, true, false], "beat3_emits_vacuum_silence_false_after_pause_resume")
	assert_eq(presenter.get_audio_duck_gain(), 1.0, "beat3_restores_audio_duck_gain")
	assert_true(beam.visible, "beat3_shows_plasma_beam")
	assert_gt(flash.modulate.a, 0.2, "beat3_triggers_impact_flash")
	assert_eq(impacts.size(), 1, "beat3_applies_impact_once")
	assert_true(
		is_equal_approx(float(planet_mat.get_shader_parameter("restoration")), 0.045),
		"beat3_updates_planet_restoration_uniform"
	)
	assert_true(
		is_equal_approx(float(nebula_mat.get_shader_parameter("depletion")), 0.0525),
		"beat3_updates_nebula_depletion_uniform"
	)
	var hs_wait_ms: int = Time.get_ticks_msec()
	while presenter.is_hitstop_active() and Time.get_ticks_msec() - hs_wait_ms < 250:
		await process_frame
	presenter.step_sequence(0.35)
	assert_gt(float(planet_mat.get_shader_parameter("strike_wave_progress")), 0.1, "beat3_expands_mutation_wave")

	# Finish Beat 3 -> enter Beat 4 (SETTLE).
	presenter.step_sequence(1.10)
	assert_eq(presenter.get_current_beat(), OrbitalStrikePresenter.Beat.SETTLE, "enters_beat4_settle")
	assert_eq(flash.modulate.a, 0.0, "beat4_flash_cleared")

	# Finish Beat 4 -> IDLE + exact rest transform.
	presenter.step_sequence(0.65)
	assert_eq(presenter.get_current_beat(), OrbitalStrikePresenter.Beat.IDLE, "returns_to_idle_after_beat4")
	assert_eq(finished_count[0], 1, "emits_strike_finished_once")
	assert_false(beam.visible, "beam_hidden_after_settle")
	assert_eq(pivot.scale, Vector2.ONE, "pivot_scale_restored_exact_one")
	assert_eq(pivot.position, Vector2.ZERO, "pivot_position_restored_exact_zero")
	assert_eq(pivot.rotation, 0.0, "pivot_rotation_restored_exact_zero")
	assert_eq(
		beats,
		[
			OrbitalStrikePresenter.Beat.WARP_SNAP_BACK,
			OrbitalStrikePresenter.Beat.VACUUM_SILENCE,
			OrbitalStrikePresenter.Beat.ORBITAL_STRIKE,
			OrbitalStrikePresenter.Beat.SETTLE,
			OrbitalStrikePresenter.Beat.IDLE,
		],
		"exact_4beat_order_emitted"
	)

	# Cancel mid-strike restores idle state and clears flash immediately.
	assert_true(presenter.start_strike(0.045, 0.0525, 0.09, 0.105, true), "starts_cancel_test_strike")
	presenter.step_sequence(0.22)
	presenter.step_sequence(0.15)
	assert_eq(presenter.get_current_beat(), OrbitalStrikePresenter.Beat.ORBITAL_STRIKE, "cancel_test_enters_beat3")
	presenter.cancel_strike()
	assert_eq(presenter.get_current_beat(), OrbitalStrikePresenter.Beat.IDLE, "cancel_returns_to_idle")
	assert_eq(pivot.scale, Vector2.ONE, "cancel_restores_pivot_scale")
	assert_eq(flash.modulate.a, 0.0, "cancel_clears_flash")

	presenter.queue_free()
	pivot.queue_free()
	flash.queue_free()
	beam.queue_free()
	particles.queue_free()
	planet_rect.queue_free()
	nebula_rect.queue_free()
	await process_frame
	return true


func test_orbital_strike_hitstop_realtime_recovery_and_no_audio_bus_effects() -> bool:
	# Confirm zero AudioEffectLowPassFilter exists on ANY audio bus or non-comment runtime script.
	for bus_idx: int in range(AudioServer.get_bus_count()):
		var bus_name: String = AudioServer.get_bus_name(bus_idx)
		var fx_count: int = AudioServer.get_bus_effect_count(bus_idx)
		if bus_name == "Master":
			assert_eq(fx_count, 0, "master_bus_has_zero_effects")
		for fx_idx: int in range(fx_count):
			var fx: AudioEffect = AudioServer.get_bus_effect(bus_idx, fx_idx)
			assert_false(
				fx is AudioEffectLowPassFilter,
				"bus_%s_fx_%d_not_low_pass_filter" % [bus_name, fx_idx]
			)
	for dir_path: String in [
		"res://scripts/session",
		"res://scripts/station",
		"res://scripts/arena",
		"res://scripts/ui",
		"res://scripts/platform",
	]:
		for file_name: String in DirAccess.get_files_at(dir_path):
			if file_name.get_extension() != "gd":
				continue
			var code: String = _strip_gdscript_comments(FileAccess.get_file_as_string(dir_path.path_join(file_name)))
			assert_false(
				code.contains("AudioEffectLowPassFilter"),
				"zero_low_pass_filter_in_%s" % file_name
			)

	var presenter := OrbitalStrikePresenter.new()
	var pivot := Control.new()
	var flash := ColorRect.new()
	var beam := Control.new()
	var particles := CPUParticles2D.new()
	root.add_child(pivot)
	root.add_child(flash)
	root.add_child(beam)
	root.add_child(particles)
	root.add_child(presenter)
	presenter.setup(pivot, flash, beam, particles, null, null)
	await process_frame

	# Paused trigger_hitstop must be ignored cleanly.
	presenter.set_paused(true)
	presenter.trigger_hitstop(0.08, 0.05)
	assert_eq(Engine.time_scale, 1.0, "paused_trigger_hitstop_leaves_time_scale_1_0")
	presenter.set_paused(false)

	# C1: Beat 3 hitstop must freeze visual beat clock and keep impact flash visible until expiry.
	presenter.set_auto_step_enabled(false)
	assert_true(presenter.start_strike(0.0, 0.0, 0.045, 0.0525, false), "hitstop_freeze_starts_strike")
	presenter.step_sequence(0.62)
	presenter.step_sequence(0.40)
	assert_eq(presenter.get_current_beat(), OrbitalStrikePresenter.Beat.ORBITAL_STRIKE, "hitstop_freeze_in_beat3")
	var flash_peak: float = flash.modulate.a
	assert_gt(flash_peak, 0.2, "hitstop_freeze_flash_visible_at_beat3_start")
	assert_lt(Engine.time_scale, 0.2, "hitstop_freeze_slows_engine_time_scale")

	# Attempt to advance animation during active hitstop -> must remain visually frozen.
	var frozen_elapsed: float = presenter.get_beat_elapsed()
	presenter.step_sequence(0.05)
	assert_eq(presenter.get_beat_elapsed(), frozen_elapsed, "hitstop_freezes_beat_elapsed")
	assert_eq(flash.modulate.a, flash_peak, "hitstop_freezes_impact_flash")

	# Once real-time hitstop expires, time_scale returns to 1.0 and animation + flash resume/clear.
	var freeze_end_ms: int = Time.get_ticks_msec()
	while Engine.time_scale < 0.99 and Time.get_ticks_msec() - freeze_end_ms < 500:
		await process_frame
	assert_eq(Engine.time_scale, 1.0, "beat3_hitstop_restores_time_scale_1_0")
	presenter.step_sequence(0.05)
	assert_gt(presenter.get_beat_elapsed(), frozen_elapsed, "post_hitstop_resumes_beat_elapsed")
	assert_eq(flash.modulate.a, 0.0, "post_hitstop_clears_impact_flash")
	presenter.cancel_strike()

	# Overlapping real-time hitstop: trigger 0.06s then 0.10s 20ms later; time_scale must restore to 1.0.
	presenter.trigger_hitstop(0.06, 0.05)
	assert_lt(Engine.time_scale, 0.2, "hitstop_slows_engine_time_scale")
	var wait_start_ms: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - wait_start_ms < 25:
		await process_frame
	presenter.trigger_hitstop(0.10, 0.05)
	assert_lt(Engine.time_scale, 0.2, "overlapping_hitstop_stays_slowed")

	var recover_start_ms: int = Time.get_ticks_msec()
	while Engine.time_scale < 0.99 and Time.get_ticks_msec() - recover_start_ms < 500:
		await process_frame
	assert_eq(Engine.time_scale, 1.0, "overlapping_hitstop_restores_exact_1_0_realtime")

	# Removing presenter mid-Beat-2 + mid-hitstop must restore time_scale and emit vacuum_silence(false).
	var vacuum_events: Array[bool] = []
	presenter.vacuum_silence_changed.connect(func(active: bool) -> void: vacuum_events.append(active))
	presenter.start_strike(0.0, 0.0, 0.045, 0.0525, false)
	presenter.step_sequence(0.62)
	assert_eq(vacuum_events, [true], "mid_exit_entered_vacuum_silence")
	presenter.trigger_hitstop(0.25, 0.05)
	assert_lt(Engine.time_scale, 0.2, "mid_exit_hitstop_active")
	root.remove_child(presenter)
	assert_eq(Engine.time_scale, 1.0, "exit_tree_restores_engine_time_scale")
	assert_eq(vacuum_events, [true, false], "exit_tree_emits_vacuum_silence_false")
	assert_eq(presenter.get_audio_duck_gain(), 1.0, "exit_tree_restores_audio_duck_gain")

	presenter.free()
	pivot.queue_free()
	flash.queue_free()
	beam.queue_free()
	particles.queue_free()
	await process_frame
	return true


func test_hold_to_fire_charge_and_turbo_unlock_after_3_strikes() -> bool:
	var fake := FakePlatformBridge.new()
	fake.device_type = "mobile"
	var vp: SubViewport = await _mount_viewport_session(fake, Vector2i(1280, 720))
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "slice5_session_instantiates")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	# Give enough Aether for 4 strikes (60 AE) plus remainder (10 AE) = 70 AE.
	var arena: SiphonRunArena = session.get_arena()
	var station: StationHub = session.get_station_hub()
	arena.add_star_shards(70)
	session.request_manual_warp()
	await process_frame
	await process_frame
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "slice5_entered_station_hub")
	assert_eq(session.get_aether_energy(), 70, "slice5_has_70_aether")

	var fire_btn: Button = station.get_fire_beam_button()
	var turbo_btn: Button = station.get_turbo_toggle_button()
	assert_false(fire_btn.disabled, "slice5_fire_button_enabled_with_70_ae")
	assert_true(turbo_btn.disabled, "slice5_turbo_locked_before_3_strikes")
	assert_false(session.is_turbo_strike_unlocked(), "slice5_turbo_flag_false_at_0")
	assert_true(turbo_btn.text.contains("0/3"), "slice5_turbo_shows_0_of_3")

	# Early release cancels hold without spending Aether.
	fire_btn.button_down.emit()
	station.step_charge(0.20)
	assert_gt(station.get_charge_progress(), 0.3, "slice5_hold_builds_charge_progress")
	assert_true(fire_btn.text.contains("CHARGING"), "slice5_charging_label_updates")
	fire_btn.button_up.emit()
	assert_eq(station.get_charge_progress(), 0.0, "slice5_early_release_resets_charge")
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "slice5_early_release_stays_in_station")
	assert_eq(session.get_aether_energy(), 70, "slice5_early_release_spends_zero_aether")

	# Pause while holding cancels charge safely.
	fire_btn.button_down.emit()
	station.step_charge(0.20)
	fake.simulate_pause(true)
	await process_frame
	station.step_charge(0.60)
	assert_eq(station.get_charge_progress(), 0.0, "slice5_pause_resets_charge")
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "slice5_pause_prevents_strike_fire")
	fake.simulate_pause(false)
	await process_frame

	# C3: Mobile touch drag-off cancels hold-to-fire charging safely.
	var fire_center: Vector2 = fire_btn.get_global_rect().get_center()
	vp.push_input(_make_touch(0, true, fire_center))
	station.step_charge(0.20)
	assert_gt(station.get_charge_progress(), 0.3, "slice5_mobile_drag_off_started_charging")
	vp.push_input(_make_drag(0, fire_center + Vector2(0.0, -120.0)))
	assert_eq(station.get_charge_progress(), 0.0, "slice5_mobile_drag_off_cancels_charge")
	station.step_charge(0.60)
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "slice5_mobile_drag_off_does_not_fire")
	assert_eq(session.get_aether_energy(), 70, "slice5_mobile_drag_off_spends_zero_aether")
	vp.push_input(_make_touch(0, false, fire_center + Vector2(0.0, -120.0)))
	await process_frame

	# A2: Mobile touch hold on FireBeamButton charges via real _process frames and triggers Strike #1.
	vp.push_input(_make_touch(0, true, fire_center))
	var charge_start_ms: int = Time.get_ticks_msec()
	while session.get_state() == GameSession.State.STATION_HUB and Time.get_ticks_msec() - charge_start_ms < 1200:
		await process_frame
	vp.push_input(_make_touch(0, false, fire_center))
	await process_frame
	await process_frame
	assert_eq(session.get_state(), GameSession.State.ORBITAL_STRIKE, "slice5_mobile_touch_hold_fires_strike_1")
	assert_eq(session.get_aether_energy(), 55, "slice5_strike_1_deducts_15_ae")
	await _finish_active_strike(session)
	await process_frame
	assert_eq(session.get_strikes_fired_count(), 1, "slice5_strike_1_counted")
	assert_true(turbo_btn.disabled, "slice5_turbo_still_locked_after_strike_1")
	assert_true(turbo_btn.text.contains("1/3"), "slice5_turbo_shows_1_of_3")

	# Strike #2 keeps Turbo locked even if toggled via API.
	session.set_turbo_strike_enabled(true)
	assert_false(session.is_turbo_strike_enabled(), "slice5_cannot_enable_turbo_before_unlock")
	assert_true(session.fire_orbital_strike(), "slice5_fires_strike_2")
	await _finish_active_strike(session)
	await process_frame
	assert_eq(session.get_strikes_fired_count(), 2, "slice5_strike_2_counted")
	assert_true(turbo_btn.disabled, "slice5_turbo_still_locked_after_strike_2")
	assert_true(turbo_btn.text.contains("2/3"), "slice5_turbo_shows_2_of_3")

	# Strike #3 unlocks Turbo Strike automatically! (And completing Q1 opens PERK_DRAFT after Beat 4.)
	assert_true(session.fire_orbital_strike(), "slice5_fires_strike_3")
	await _finish_active_strike(session)
	await process_frame
	assert_eq(session.get_state(), GameSession.State.PERK_DRAFT, "slice5_q1_complete_opens_perk_draft")
	_pick_first_perk_if_pending(session)
	await process_frame
	assert_eq(session.get_strikes_fired_count(), 3, "slice5_strike_3_counted")
	assert_true(session.is_turbo_strike_unlocked(), "slice5_turbo_unlocked_after_strike_3")
	assert_false(turbo_btn.disabled, "slice5_turbo_button_enabled_after_strike_3")
	assert_true(turbo_btn.text.contains("OFF"), "slice5_turbo_defaults_off_after_unlock")

	# C2: Toggling TurboToggleButton via keyboard/gamepad must RETAIN focus on TurboToggleButton.
	turbo_btn.grab_focus()
	await process_frame
	assert_eq(vp.gui_get_focus_owner(), turbo_btn, "slice5_turbo_button_has_focus_before_toggle")
	vp.push_input(_make_key(KEY_ENTER, true))
	vp.push_input(_make_key(KEY_ENTER, false))
	await process_frame
	assert_true(session.is_turbo_strike_enabled(), "slice5_turbo_enabled_via_ui_accept")
	assert_eq(vp.gui_get_focus_owner(), turbo_btn, "slice5_turbo_retains_focus_after_toggle_on")
	assert_true(turbo_btn.text.contains("ON"), "slice5_turbo_shows_on")
	vp.push_input(_make_key(KEY_ENTER, true))
	vp.push_input(_make_key(KEY_ENTER, false))
	await process_frame
	assert_false(session.is_turbo_strike_enabled(), "slice5_turbo_disabled_via_second_ui_accept")
	assert_eq(vp.gui_get_focus_owner(), turbo_btn, "slice5_turbo_retains_focus_after_toggle_off")

	# Re-enable Turbo Strike via clean signal trigger -> Strike #4 compresses duration while keeping all 4 beats.
	turbo_btn.set_pressed_no_signal(true)
	turbo_btn.toggled.emit(true)
	await process_frame
	assert_true(session.is_turbo_strike_enabled(), "slice5_turbo_enabled_via_button")
	assert_true(turbo_btn.text.contains("ON"), "slice5_turbo_shows_on_again")

	var presenter: OrbitalStrikePresenter = station.get_presenter()
	var beats: Array[OrbitalStrikePresenter.Beat] = []
	var vacuum_events: Array[bool] = []
	var impacts: Array[int] = [0]
	var beat_cb := func(b: OrbitalStrikePresenter.Beat) -> void: beats.append(b)
	var vac_cb := func(a: bool) -> void: vacuum_events.append(a)
	var imp_cb := func(_r: float, _d: float) -> void: impacts[0] += 1
	presenter.beat_changed.connect(beat_cb)
	presenter.vacuum_silence_changed.connect(vac_cb)
	presenter.impact_applied.connect(imp_cb)
	presenter.set_auto_step_enabled(false)

	assert_true(session.fire_orbital_strike(), "slice5_fires_turbo_strike_4")
	var turbo_elapsed: float = 0.0
	while presenter.is_striking() and turbo_elapsed < 3.0:
		if presenter.is_hitstop_active():
			var hs_start_ms: int = Time.get_ticks_msec()
			while presenter.is_hitstop_active() and Time.get_ticks_msec() - hs_start_ms < 250:
				await process_frame
		presenter.step_sequence(0.05)
		turbo_elapsed += 0.05
	var recover_start_ms: int = Time.get_ticks_msec()
	while Engine.time_scale < 0.99 and Time.get_ticks_msec() - recover_start_ms < 250:
		await process_frame
	presenter.beat_changed.disconnect(beat_cb)
	presenter.vacuum_silence_changed.disconnect(vac_cb)
	presenter.impact_applied.disconnect(imp_cb)

	assert_le(turbo_elapsed, 1.16, "slice5_turbo_strike_completes_near_1_05s")
	assert_eq(impacts[0], 1, "slice5_turbo_strike_still_applies_impact")
	assert_eq(vacuum_events, [true, false], "slice5_turbo_strike_keeps_vacuum_silence_beat")
	assert_eq(
		beats,
		[
			OrbitalStrikePresenter.Beat.WARP_SNAP_BACK,
			OrbitalStrikePresenter.Beat.VACUUM_SILENCE,
			OrbitalStrikePresenter.Beat.ORBITAL_STRIKE,
			OrbitalStrikePresenter.Beat.SETTLE,
			OrbitalStrikePresenter.Beat.IDLE,
		],
		"slice5_turbo_strike_traverses_all_4_beats"
	)
	assert_eq(session.get_aether_energy(), 10, "slice5_remainder_10_aether_preserved")

	await _unmount_viewport_session(vp)
	return true


func test_orbital_strike_fallback_commits_precomputed_targets() -> bool:
	var fake := FakePlatformBridge.new()
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "fallback_strike_session_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	session.get_arena().add_star_shards(15)
	session.request_manual_warp()
	await process_frame

	var station: StationHub = session.get_station_hub()
	station.get_presenter().set_auto_step_enabled(false)
	assert_true(session.fire_orbital_strike(15), "fallback_strike_fires_exact_15")
	assert_eq(session.get_aether_energy(), 0, "fallback_strike_deducts_aether_immediately")

	# Simulate presenter finishing without firing impact_applied (fallback path).
	station.get_presenter().cancel_strike()
	station.strike_sequence_finished.emit()
	await process_frame

	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "fallback_strike_returns_station_hub")
	assert_eq(session.get_strikes_fired_count(), 1, "fallback_strike_commits_strike_count")
	assert_eq(session.get_quota_paid(), 15, "fallback_strike_commits_quota_paid")
	assert_true(is_equal_approx(session.get_planet_restoration(), 0.025), "fallback_strike_commits_precomputed_restoration")
	assert_true(is_equal_approx(session.get_nebula_depletion(), 0.030), "fallback_strike_commits_precomputed_depletion")

	await _unmount_main_session(session)
	return true


func test_session_mid_strike_and_pause_guards() -> bool:
	var fake := FakePlatformBridge.new()
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "c5_guards_session_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	# Give enough Aether for 4 strikes (60 AE) and unlock Turbo Strike after 3 strikes.
	var arena: SiphonRunArena = session.get_arena()
	arena.add_star_shards(60)
	session.request_manual_warp()
	await process_frame
	for _i: int in range(3):
		assert_true(session.fire_orbital_strike(), "c5_guards_setup_strike")
		await _finish_active_strike(session)
		await process_frame
		_pick_first_perk_if_pending(session)
	assert_true(session.is_turbo_strike_unlocked(), "c5_guards_turbo_unlocked")
	assert_false(session.is_turbo_strike_enabled(), "c5_guards_turbo_starts_off")

	# Pause guard: start_siphon_run() and set_turbo_strike_enabled() ignored while paused.
	fake.simulate_pause(true)
	await process_frame
	session.start_siphon_run()
	session.set_turbo_strike_enabled(true)
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "c5_start_run_blocked_while_paused")
	assert_false(session.is_turbo_strike_enabled(), "c5_turbo_toggle_blocked_while_paused")
	fake.simulate_pause(false)
	await process_frame

	# Mid-strike guard: start_siphon_run() and set_turbo_strike_enabled() ignored during ORBITAL_STRIKE.
	var station: StationHub = session.get_station_hub()
	station.get_presenter().set_auto_step_enabled(false)
	assert_true(session.fire_orbital_strike(), "c5_guards_fires_strike_4")
	assert_eq(session.get_state(), GameSession.State.ORBITAL_STRIKE, "c5_guards_in_orbital_strike")
	assert_eq(session.get_aether_energy(), 0, "c5_guards_deducted_strike_4_aether")

	session.start_siphon_run()
	session.set_turbo_strike_enabled(true)
	assert_eq(session.get_state(), GameSession.State.ORBITAL_STRIKE, "c5_start_run_blocked_mid_strike")
	assert_false(session.is_turbo_strike_enabled(), "c5_turbo_toggle_blocked_mid_strike")

	await _finish_active_strike(session)
	await process_frame
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "c5_guards_strike_4_finishes_cleanly")
	assert_eq(session.get_strikes_fired_count(), 4, "c5_guards_strike_4_committed_not_dropped")

	await _unmount_main_session(session)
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


func _make_mouse_button(
	button_index: MouseButton,
	pressed: bool,
	pos: Vector2,
	device: int = 0
) -> InputEventMouseButton:
	var ev := InputEventMouseButton.new()
	ev.button_index = button_index
	ev.pressed = pressed
	ev.position = pos
	ev.device = device
	return ev


func _make_mouse_motion(pos: Vector2, device: int = 0) -> InputEventMouseMotion:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.device = device
	return ev


func _make_touch(index: int, pressed: bool, pos: Vector2) -> InputEventScreenTouch:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.pressed = pressed
	ev.position = pos
	return ev


func _make_drag(index: int, pos: Vector2) -> InputEventScreenDrag:
	var ev := InputEventScreenDrag.new()
	ev.index = index
	ev.position = pos
	return ev


func _make_key(keycode: Key, pressed: bool = true) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.physical_keycode = keycode
	ev.pressed = pressed
	return ev


func test_boost_overdrive_multipliers_and_siphon_heat_cycle() -> bool:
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
	arena.set_auto_pulsar_enabled(false)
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
	var arena_pos := Vector2(640.0, 360.0)
	vp.push_input(_make_mouse_button(MOUSE_BUTTON_LEFT, true, arena_pos))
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
	assert_true(rig.is_laser_firing(), "boosted_laser_is_firing_on_starter_crystal")
	assert_gt(rig.get_laser_beam_width(), 12.0, "boosted_laser_beam_is_visibly_wider")

	# Hold Boost longer to build clear Siphon Heat, then release over WarpButton.
	for _i: int in range(12):
		await physics_frame
	assert_gt(rig.get_siphon_heat(), 5.0, "boost_raises_siphon_heat")
	assert_true(rig.is_boosting(), "boost_still_active_before_hud_release")

	var warp_center: Vector2 = hud.get_warp_button().get_global_rect().get_center()
	vp.push_input(_make_mouse_button(MOUSE_BUTTON_LEFT, false, warp_center))
	await process_frame
	assert_false(rig.is_boosting(), "releasing_lmb_over_hud_stops_boost_cleanly")
	assert_eq(session.get_state(), GameSession.State.SIPHON_RUN, "releasing_lmb_over_warp_after_arena_hold_does_not_warp")

	# Pause mid-boost suspends boost and freezes rising heat.
	vp.push_input(_make_mouse_button(MOUSE_BUTTON_LEFT, true, arena_pos))
	await process_frame
	assert_true(rig.is_boosting(), "boost_re_engages_after_release")
	fake.simulate_pause(true)
	await process_frame
	var heat_paused_boost: float = rig.get_siphon_heat()
	for _i: int in range(6):
		await physics_frame
	assert_eq(rig.get_siphon_heat(), heat_paused_boost, "pause_freezes_siphon_heat_while_boosting")
	assert_false(rig.is_boosting(), "pause_suspends_boost_state")
	fake.simulate_pause(false)
	await process_frame
	vp.push_input(_make_mouse_button(MOUSE_BUTTON_LEFT, false, warp_center))
	await process_frame

	# Passive cooling lowers heat and freezes cleanly while paused.
	var heat_before_cool: float = rig.get_siphon_heat()
	for _i: int in range(6):
		await physics_frame
	assert_lt(rig.get_siphon_heat(), heat_before_cool, "siphon_heat_cools_passively_after_release")

	fake.simulate_pause(true)
	await process_frame
	var heat_paused_cool: float = rig.get_siphon_heat()
	for _i: int in range(6):
		await physics_frame
	assert_eq(rig.get_siphon_heat(), heat_paused_cool, "pause_freezes_passive_heat_cooling")
	fake.simulate_pause(false)
	await process_frame

	# Pressing LMB directly on WarpButton must NOT activate Boost, and dragging off cancels warp.
	vp.push_input(_make_mouse_button(MOUSE_BUTTON_LEFT, true, warp_center))
	await process_frame
	assert_false(rig.is_boosting(), "lmb_press_on_warp_button_does_not_activate_boost")
	vp.push_input(_make_mouse_motion(arena_pos))
	vp.push_input(_make_mouse_button(MOUSE_BUTTON_LEFT, false, arena_pos))
	await process_frame
	assert_eq(session.get_state(), GameSession.State.SIPHON_RUN, "drag_off_warp_button_cancels_warp")

	await _unmount_viewport_session(vp)
	return true


func test_boost_extends_laser_range_and_shard_magnet_behaviorally() -> bool:
	var fake := FakePlatformBridge.new()
	fake.device_type = "desktop"
	var vp: SubViewport = await _mount_viewport_session(fake)
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "boost_range_session_instantiates")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var rig: MiningRig = arena.get_mining_rig()
	arena.set_auto_pulsar_enabled(false)
	arena.min_crystal_count = 0
	arena.max_crystal_count = 1
	arena.clear_harvestables()
	await process_frame

	# Place crystal at 245px (between 210 base and 283.5 boosted) and shard at 200px (between 150 and 247.5).
	rig.global_position = Vector2(-150.0, 0.0)
	rig.set_pointer_target(rig.global_position)
	var far_crystal: StarCrystal = arena.spawn_crystal_at(rig.global_position + Vector2(245.0, 0.0), 60.0, 3)
	var far_shard: StarShardPickup = arena.spawn_shard_at(rig.global_position + Vector2(200.0, 0.0))
	assert_not_null(far_crystal, "boost_range_spawns_far_crystal")
	assert_not_null(far_shard, "boost_range_spawns_far_shard")
	if far_crystal == null or far_shard == null:
		await _unmount_viewport_session(vp)
		return true

	for _i: int in range(10):
		await physics_frame
	assert_eq(far_crystal.get_hp_ratio(), 1.0, "unboosted_laser_cannot_reach_crystal_at_245px")
	assert_ge(
		far_shard.global_position.distance_to(rig.global_position),
		198.0,
		"unboosted_magnet_does_not_pull_shard_at_200px"
	)

	var arena_pos := Vector2(640.0, 360.0)
	vp.push_input(_make_mouse_button(MOUSE_BUTTON_LEFT, true, arena_pos))
	for _i: int in range(12):
		await physics_frame
	vp.push_input(_make_mouse_button(MOUSE_BUTTON_LEFT, false, arena_pos))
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
	arena.set_auto_pulsar_enabled(false)
	assert_eq(rig.overheat_duration, 2.5, "overheat_duration_is_2_5_seconds")
	rig.heat_rise_rate = 200.0
	assert_false(rig.is_overheated(), "rig_starts_not_overheated")

	# Steer onto starter crystal to harvest Star Shards before overheating.
	var starter: StarCrystal = arena.get_first_crystal()
	assert_not_null(starter, "overheat_requires_starter_crystal")
	if starter == null:
		await _unmount_viewport_session(vp)
		return true
	rig.set_pointer_target(starter.global_position)

	var arena_pos := Vector2(640.0, 360.0)
	vp.push_input(_make_mouse_button(MOUSE_BUTTON_LEFT, true, arena_pos))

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
	if overheat_events.size() != 1:
		await _unmount_viewport_session(vp)
		return true
	assert_eq(overheat_events[0], 2.5, "overheat_started_reports_2_5s")
	assert_gt(rig.get_overheat_remaining(), 2.3, "overheat_remaining_starts_near_2_5s")
	assert_le(rig.get_overheat_remaining(), 2.5, "overheat_remaining_capped_at_2_5s")
	assert_false(rig.is_boosting(), "overheat_disables_boost_even_while_lmb_held")
	assert_lt(rig.get_effective_laser_dps(), rig.base_laser_dps * 0.5, "overheat_weakens_effective_laser_dps")

	# Cozy Tension: Overheat must NOT end Siphon Run or wipe harvested Star Shards.
	var shards_at_overheat: int = arena.get_star_shards()
	assert_gt(float(shards_at_overheat), 0.0, "player_harvested_shards_prior_to_overheat")
	assert_eq(session.get_state(), GameSession.State.SIPHON_RUN, "overheat_does_not_end_siphon_run")

	# Release LMB and spawn a fresh high-HP crystal right next to the rig so weakened DPS is always asserted.
	vp.push_input(_make_mouse_button(MOUSE_BUTTON_LEFT, false, arena_pos))
	await process_frame
	arena.min_crystal_count = 0
	arena.max_crystal_count = 1
	arena.clear_harvestables()
	await process_frame
	rig.set_pointer_target(rig.global_position)
	var test_crystal: StarCrystal = arena.spawn_crystal_at(rig.global_position + Vector2(90.0, 0.0), 120.0, 3)
	assert_not_null(test_crystal, "overheat_spawns_dps_check_crystal")
	if test_crystal == null:
		await _unmount_viewport_session(vp)
		return true

	assert_true(test_crystal.is_alive(), "overheat_dps_check_crystal_alive")
	var hp_overheat_start: float = test_crystal.get_hp_ratio()
	for _i: int in range(10):
		await physics_frame
	var overheat_damage_ratio: float = hp_overheat_start - test_crystal.get_hp_ratio()
	var expected_normal_ratio: float = (rig.base_laser_dps * (10.0 / 60.0)) / test_crystal.max_hp
	assert_gt(overheat_damage_ratio, 0.0, "overheated_laser_still_fires_weakly")
	assert_lt(overheat_damage_ratio, expected_normal_ratio * 0.6, "overheated_laser_deals_weakened_damage")

	# Platform pause must freeze overheat countdown and cooling heat.
	fake.simulate_pause(true)
	await process_frame
	var remaining_paused: float = rig.get_overheat_remaining()
	var heat_paused: float = rig.get_siphon_heat()
	for _i: int in range(6):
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


func test_heat_vent_remapped_scaling_and_can_vent_threshold() -> bool:
	var fake := FakePlatformBridge.new()
	fake.device_type = "desktop"
	var vp: SubViewport = await _mount_viewport_session(fake)
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "c5_session_instantiates")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var hud: SiphonRunHud = session.get_hud()
	var rig: MiningRig = arena.get_mining_rig()
	arena.set_auto_pulsar_enabled(false)

	# Customize threshold away from 25% to prove HUD reads can_vent from MiningRig, not a hardcoded ratio.
	rig.heat_vent_min_heat = 40.0
	rig.heat_rise_rate = 90.0

	var vent_events: Array[Dictionary] = []
	rig.heat_vented.connect(func(_origin: Vector2, vented: float, heat_ratio: float, radius: float, damage: float) -> void:
		vent_events.append({"vented": vented, "heat_ratio": heat_ratio, "radius": radius, "damage": damage})
	)

	var arena_pos := Vector2(640.0, 360.0)
	vp.push_input(_make_mouse_button(MOUSE_BUTTON_LEFT, true, arena_pos))
	var frames_30: int = 0
	while rig.get_siphon_heat() < 30.0 and frames_30 < 120:
		await physics_frame
		frames_30 += 1
	assert_false(rig.can_heat_vent(), "c5_below_custom_40_min_heat_cannot_vent")
	assert_true(hud.get_heat_text().begins_with("HEAT "), "c5_hud_stays_idle_below_custom_can_vent_threshold")
	assert_false(hud.has_any_heat_override(), "c5_hud_no_alert_override_below_custom_threshold")

	# Continue boosting until can_heat_vent() FIRST becomes true (>= 40%).
	var frames_40: int = 0
	while not rig.can_heat_vent() and frames_40 < 120:
		await physics_frame
		frames_40 += 1

	assert_true(rig.can_heat_vent(), "c5_can_vent_at_custom_40_threshold")
	var expected_pct: int = roundi((rig.get_siphon_heat() / rig.max_siphon_heat) * 100.0)
	assert_eq(hud.get_heat_text(), "VENT %d%%" % expected_pct, "c5_vent_ready_label_shows_compact_numeric_percent")
	assert_true(hud.is_heat_alert_styled(), "c5_vent_ready_sets_alert_overrides")

	# Trigger Heat Vent right at threshold (~40.5): remapped heat_ratio ~ 0.0 -> min radius & min damage.
	vp.push_input(_make_mouse_button(MOUSE_BUTTON_RIGHT, true, arena_pos))
	vp.push_input(_make_mouse_button(MOUSE_BUTTON_LEFT, false, arena_pos))
	await process_frame
	assert_eq(vent_events.size(), 1, "c5_min_threshold_vent_fires")
	if vent_events.size() != 1:
		await _unmount_viewport_session(vp)
		return true
	var ev_min: Dictionary = vent_events[0]
	var min_ratio: float = ev_min["heat_ratio"]
	var min_r: float = ev_min["radius"]
	var min_d: float = ev_min["damage"]
	assert_lt(min_ratio, 0.05, "c5_min_threshold_vent_remaps_heat_ratio_near_zero")
	assert_lt(min_r, rig.heat_vent_min_radius + 4.0, "c5_min_threshold_vent_uses_remapped_min_radius")
	assert_lt(min_d, rig.heat_vent_min_damage + 3.0, "c5_min_threshold_vent_uses_remapped_min_damage")

	# Build high heat (>= 80%) and trigger Heat Vent: remapped ratio, radius, and damage scale strongly.
	vp.push_input(_make_mouse_button(MOUSE_BUTTON_LEFT, true, arena_pos))
	var frames_80: int = 0
	while rig.get_siphon_heat() < 80.0 and frames_80 < 200:
		await physics_frame
		frames_80 += 1
	vp.push_input(_make_mouse_button(MOUSE_BUTTON_RIGHT, true, arena_pos))
	vp.push_input(_make_mouse_button(MOUSE_BUTTON_LEFT, false, arena_pos))
	await process_frame
	assert_eq(vent_events.size(), 2, "c5_high_heat_vent_fires")
	if vent_events.size() != 2:
		await _unmount_viewport_session(vp)
		return true
	var ev_high: Dictionary = vent_events[1]
	var high_ratio: float = ev_high["heat_ratio"]
	var high_r: float = ev_high["radius"]
	var high_d: float = ev_high["damage"]
	assert_gt(high_ratio, 0.65, "c5_high_heat_vent_remaps_heat_ratio_above_0_65")
	assert_gt(high_r, 200.0, "c5_high_heat_vent_scales_radius_up")
	assert_gt(high_d, 65.0, "c5_high_heat_vent_scales_damage_up")

	await _unmount_viewport_session(vp)
	return true


func test_heat_vent_shockwave_damages_crystals_and_shakes_camera() -> bool:
	var fake := FakePlatformBridge.new()
	fake.device_type = "desktop"
	var vp: SubViewport = await _mount_viewport_session(fake)
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "vent_blast_session_instantiates")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var rig: MiningRig = arena.get_mining_rig()
	arena.set_auto_pulsar_enabled(false)

	var vent_events: Array[float] = []
	rig.heat_vented.connect(func(_o: Vector2, vented: float, _ratio: float, _r: float, _d: float) -> void:
		vent_events.append(vented)
	)
	rig.heat_rise_rate = 200.0

	# Below min heat (25.0), RMB Heat Vent must do nothing.
	var arena_pos := Vector2(640.0, 360.0)
	assert_false(rig.can_heat_vent(), "cannot_heat_vent_at_zero_heat")
	vp.push_input(_make_mouse_button(MOUSE_BUTTON_RIGHT, true, arena_pos))
	await process_frame
	assert_eq(vent_events.size(), 0, "rmb_vent_ignored_below_min_heat")

	# Build high heat (>= 75) via LMB Boost, then place a dedicated crystal inside blast radius.
	vp.push_input(_make_mouse_button(MOUSE_BUTTON_LEFT, true, arena_pos))
	var heat_frames: int = 0
	while rig.get_siphon_heat() < 75.0 and heat_frames < 180:
		await physics_frame
		heat_frames += 1
	vp.push_input(_make_mouse_button(MOUSE_BUTTON_LEFT, false, arena_pos))
	await process_frame

	assert_true(rig.can_heat_vent(), "can_heat_vent_above_min_heat")
	rig.set_pointer_target(rig.global_position)
	var blast_target: StarCrystal = arena.spawn_crystal_at(rig.global_position + Vector2(95.0, 0.0), 120.0, 3)
	assert_not_null(blast_target, "vent_blast_spawns_target_crystal")
	if blast_target == null:
		await _unmount_viewport_session(vp)
		return true
	var hp_before: float = blast_target.get_hp_ratio()

	vp.push_input(_make_mouse_button(MOUSE_BUTTON_RIGHT, true, arena_pos))
	await process_frame

	assert_eq(vent_events.size(), 1, "rmb_triggers_heat_vent_once")
	assert_eq(rig.get_siphon_heat(), 0.0, "heat_vent_dumps_siphon_heat_to_zero")
	assert_lt(blast_target.get_hp_ratio(), hp_before, "heat_vent_shockwave_damages_nearby_crystal")
	assert_gt(float(arena.get_active_vent_effect_count()), 0.0, "heat_vent_spawns_shockwave_ring_effect")

	# Verify camera trauma shake, pause freeze, and exact rest recovery via public Arena queries.
	assert_gt(arena.get_camera_trauma(), 0.2, "heat_vent_adds_camera_trauma")
	fake.simulate_pause(true)
	await process_frame
	var trauma_when_paused: float = arena.get_camera_trauma()
	var pause_start_ms: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - pause_start_ms < 80:
		await process_frame
	assert_eq(arena.get_camera_trauma(), trauma_when_paused, "pause_freezes_camera_trauma_decay")
	fake.simulate_pause(false)
	await process_frame

	var decay_start_ms: int = Time.get_ticks_msec()
	while arena.get_camera_trauma() > 0.0 and Time.get_ticks_msec() - decay_start_ms < 1500:
		await process_frame
	assert_eq(arena.get_camera_trauma(), 0.0, "camera_trauma_decays_to_zero")
	assert_eq(arena.get_camera_offset(), Vector2.ZERO, "camera_offset_restores_exact_rest")
	assert_eq(arena.get_camera_rotation(), 0.0, "camera_rotation_restores_exact_rest")

	await _unmount_viewport_session(vp)
	return true


func test_heat_vent_space_focus_safety_and_overheat_block() -> bool:
	var fake := FakePlatformBridge.new()
	fake.device_type = "desktop"
	var vp: SubViewport = await _mount_viewport_session(fake)
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "vent_space_session_instantiates")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var hud: SiphonRunHud = session.get_hud()
	var rig: MiningRig = arena.get_mining_rig()
	arena.set_auto_pulsar_enabled(false)
	assert_eq(hud.get_warp_button().focus_mode, Control.FOCUS_NONE, "warp_button_has_focus_none")

	var vent_damages: Array[float] = []
	rig.heat_vented.connect(func(_o: Vector2, _v: float, _ratio: float, _r: float, damage: float) -> void:
		vent_damages.append(damage)
	)
	rig.heat_rise_rate = 200.0

	# Finish run -> launch from StationHub (where LaunchRunButton had focus) -> press Space for Vent!
	session.request_manual_warp()
	await process_frame
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "vent_space_entered_station_hub")
	session.get_station_hub().get_launch_run_button().pressed.emit()
	await process_frame
	await process_frame
	assert_eq(session.get_state(), GameSession.State.SIPHON_RUN, "vent_space_restarted_run")

	var arena_pos := Vector2(640.0, 360.0)
	vp.push_input(_make_mouse_button(MOUSE_BUTTON_LEFT, true, arena_pos))
	var frames: int = 0
	while rig.get_siphon_heat() < 34.0 and frames < 120:
		await physics_frame
		frames += 1
	vp.push_input(_make_mouse_button(MOUSE_BUTTON_LEFT, false, arena_pos))
	await process_frame

	vp.push_input(_make_key(KEY_SPACE, true))
	await process_frame
	assert_eq(session.get_state(), GameSession.State.SIPHON_RUN, "space_for_heat_vent_never_triggers_manual_warp")
	assert_eq(vent_damages.size(), 1, "space_triggers_heat_vent")
	assert_eq(rig.get_siphon_heat(), 0.0, "space_heat_vent_dumps_heat_to_zero")

	# Heat Vent must be blocked while Overheated.
	vp.push_input(_make_mouse_button(MOUSE_BUTTON_LEFT, true, arena_pos))
	var oh_frames: int = 0
	while not rig.is_overheated() and oh_frames < 240:
		await physics_frame
		oh_frames += 1
	vp.push_input(_make_mouse_button(MOUSE_BUTTON_LEFT, false, arena_pos))
	await process_frame
	assert_true(rig.is_overheated(), "entered_overheat_for_vent_block_check")
	assert_false(rig.can_heat_vent(), "cannot_heat_vent_while_overheated")
	vp.push_input(_make_key(KEY_SPACE, true))
	await process_frame
	assert_eq(vent_damages.size(), 1, "space_vent_ignored_while_overheated")

	await _unmount_viewport_session(vp)
	return true


func test_arena_camera_realtime_decay_at_zero_time_scale_and_exit_reset() -> bool:
	var holder := Node2D.new()
	root.add_child(holder)

	var camera := ArenaCamera.new()
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	var rest_offset := Vector2(3.5, -2.5)
	var rest_rotation: float = 0.125
	camera.offset = rest_offset
	camera.rotation = rest_rotation
	camera.ignore_rotation = false
	camera.decay = 5.0
	holder.add_child(camera)
	await process_frame

	# 1. Trauma must decay to 0.0 in real time even while Engine.time_scale == 0.0.
	Engine.time_scale = 0.0
	camera.add_trauma(0.6)
	var decay_start_ms: int = Time.get_ticks_msec()
	while camera.get_trauma() > 0.0 and Time.get_ticks_msec() - decay_start_ms < 1000:
		await process_frame
	# Restore Engine.time_scale immediately before assertions so no failure can leak it.
	Engine.time_scale = 1.0

	assert_eq(Engine.time_scale, 1.0, "j3_time_scale_restored_to_1")
	assert_eq(camera.get_trauma(), 0.0, "j3_camera_trauma_decays_to_zero_at_zero_time_scale")
	assert_eq(camera.offset, rest_offset, "j3_camera_restores_exact_rest_offset_after_decay")
	assert_eq(camera.rotation, rest_rotation, "j3_camera_restores_exact_rest_rotation_after_decay")

	# 2. Mid-shake tree exit must immediately clear trauma and restore exact rest offset & rotation.
	camera.decay = 1.0
	camera.add_trauma(0.95)
	var shake_start_ms: int = Time.get_ticks_msec()
	while (
		camera.offset == rest_offset
		and is_equal_approx(camera.rotation, rest_rotation)
		and Time.get_ticks_msec() - shake_start_ms < 300
	):
		await process_frame

	assert_gt(camera.get_trauma(), 0.1, "j3_camera_mid_shake_has_active_trauma")
	var displaced: bool = (
		camera.offset != rest_offset
		or not is_equal_approx(camera.rotation, rest_rotation)
	)
	assert_true(displaced, "j3_camera_mid_shake_displaces_offset_or_rotation")

	holder.remove_child(camera)
	assert_eq(camera.get_trauma(), 0.0, "j3_exit_tree_mid_shake_clears_trauma")
	assert_eq(camera.offset, rest_offset, "j3_exit_tree_mid_shake_restores_rest_offset")
	assert_eq(camera.rotation, rest_rotation, "j3_exit_tree_mid_shake_restores_rest_rotation")

	camera.free()
	holder.queue_free()
	await process_frame
	return true


func test_hud_compact_labels_use_shared_theme_variation() -> bool:
	var fake := FakePlatformBridge.new()
	fake.device_type = "desktop"
	var vp: SubViewport = await _mount_viewport_session(fake)
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "j2_session_instantiates")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	var hud: SiphonRunHud = session.get_hud()
	var hud_root: Control = hud.get_hud_root()
	assert_not_null(hud_root.theme, "j2_hud_has_theme")
	if hud_root.theme == null:
		await _unmount_viewport_session(vp)
		return true
	assert_eq(
		hud_root.theme.get_font_size("font_size", "HudCompactLabel"),
		20,
		"j2_theme_defines_hud_compact_label_font_size_20"
	)

	var compact_count: int = 0
	var compact_override_count: int = 0
	for node: Node in hud_root.find_children("*", "Label", true, false):
		var lbl := node as Label
		if lbl.theme_type_variation == &"HudCompactLabel":
			compact_count += 1
			if lbl.has_theme_font_size_override("font_size"):
				compact_override_count += 1
	assert_eq(compact_count, 3, "j2_three_compact_hud_labels_use_theme_variation")
	assert_eq(compact_override_count, 0, "j2_compact_hud_labels_have_no_per_node_font_size_override")

	await _unmount_viewport_session(vp)
	return true


func test_pulsar_wave_telegraph_pause_and_single_hit_shield_damage() -> bool:
	var fake := FakePlatformBridge.new()
	fake.device_type = "desktop"
	var vp: SubViewport = await _mount_viewport_session(fake)
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "pulsar_telegraph_session_instantiates")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var rig: MiningRig = arena.get_mining_rig()
	arena.set_auto_pulsar_enabled(false)

	assert_eq(rig.get_shield(), rig.max_shield, "rig_starts_at_full_shield")
	assert_eq(rig.max_shield, 100.0, "rig_max_shield_is_100")

	rig.global_position = Vector2(0.0, 25.0)
	rig.set_pointer_target(rig.global_position)
	await physics_frame

	var wave: PulsarWave = arena.spawn_pulsar_wave(
		PulsarWave.Direction.LEFT_TO_RIGHT,
		rig.global_position.y,
		0.30,
		1800.0,
		35.0
	)
	assert_not_null(wave, "spawn_pulsar_wave_returns_wave")
	if wave == null:
		await _unmount_viewport_session(vp)
		return true

	assert_eq(wave.collision_layer, 8, "pulsar_wave_uses_hazards_collision_layer_4")
	assert_true(wave.is_telegraphing(), "pulsar_wave_starts_in_telegraph_phase")
	assert_eq(arena.get_active_pulsar_waves().size(), 1, "active_pulsar_waves_tracks_spawned_wave")
	assert_true(wave.is_telegraph_visual_visible(), "telegraph_visual_visible_before_sweep")
	assert_false(wave.is_sweep_visual_visible(), "sweep_visual_hidden_during_telegraph")

	# Telegraph phase deals zero shield damage.
	for _i: int in range(4):
		await physics_frame
	assert_true(wave.is_telegraphing(), "wave_still_telegraphing_before_duration")
	assert_eq(rig.get_shield(), 100.0, "telegraph_phase_deals_zero_shield_damage")

	# Pause freezes telegraph countdown cleanly.
	fake.simulate_pause(true)
	await process_frame
	var telegraph_paused: float = wave.get_telegraph_remaining()
	for _i: int in range(6):
		await physics_frame
	assert_eq(wave.get_telegraph_remaining(), telegraph_paused, "pause_freezes_pulsar_wave_telegraph")
	fake.simulate_pause(false)
	await process_frame

	# Sweep phase hits rig once and shakes camera.
	var saw_sweeping: bool = false
	var saw_sweep_visual: bool = false
	var saw_hit_trauma: bool = false
	var sweep_frames: int = 0
	while is_instance_valid(wave) and sweep_frames < 120:
		await physics_frame
		sweep_frames += 1
		if is_instance_valid(wave) and wave.is_sweeping():
			saw_sweeping = true
			if wave.is_sweep_visual_visible():
				saw_sweep_visual = true
		if arena.get_camera_trauma() > 0.2:
			saw_hit_trauma = true

	assert_true(saw_sweeping, "pulsar_wave_transitions_to_sweeping_phase")
	assert_true(saw_sweep_visual, "pulsar_wave_shows_sweep_visual_while_sweeping")
	assert_true(saw_hit_trauma, "pulsar_wave_hit_shakes_camera")
	assert_eq(rig.get_shield(), 65.0, "pulsar_wave_damages_rig_shield_exactly_once")
	assert_eq(session.get_state(), GameSession.State.SIPHON_RUN, "single_wave_hit_keeps_run_active")

	await _unmount_viewport_session(vp)
	return true


func test_pulsar_wave_dodge_and_shield_depletion_auto_warp() -> bool:
	var fake := FakePlatformBridge.new()
	fake.device_type = "desktop"
	var vp: SubViewport = await _mount_viewport_session(fake)
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "pulsar_depletion_session_instantiates")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var hud: SiphonRunHud = session.get_hud()
	var rig: MiningRig = arena.get_mining_rig()
	arena.set_auto_pulsar_enabled(false)

	# Harvest Star Shards before testing Shield depletion so we prove 100% shard safety.
	var starter: StarCrystal = arena.get_first_crystal()
	assert_not_null(starter, "pulsar_depletion_requires_starter_crystal")
	if starter == null:
		await _unmount_viewport_session(vp)
		return true
	rig.set_pointer_target(starter.global_position)
	var harvest_frames: int = 0
	while arena.get_star_shards() == 0 and harvest_frames < 180:
		await physics_frame
		harvest_frames += 1
	assert_gt(float(arena.get_star_shards()), 0.0, "pulsar_test_harvested_star_shards")

	# Dodging out of a PulsarWave lane avoids shield damage completely.
	rig.global_position = Vector2(0.0, -170.0)
	rig.set_pointer_target(rig.global_position)
	var dodge_wave: PulsarWave = arena.spawn_pulsar_wave(
		PulsarWave.Direction.RIGHT_TO_LEFT,
		180.0,
		0.12,
		2200.0,
		35.0
	)
	assert_not_null(dodge_wave, "dodge_wave_spawns")
	var dodge_frames: int = 0
	while is_instance_valid(dodge_wave) and dodge_frames < 120:
		await physics_frame
		dodge_frames += 1
	assert_eq(rig.get_shield(), 100.0, "dodging_out_of_pulsar_lane_avoids_shield_damage")

	# Three direct hits (35 each) deplete Shield 100 -> 65 -> 30 -> 0 and auto-warp with 100% shards safe.
	rig.hit_invulnerability_duration = 0.05
	var wave_a: PulsarWave = arena.spawn_pulsar_wave(PulsarWave.Direction.TOP_TO_BOTTOM, rig.global_position.x, 0.08, 2400.0, 35.0)
	var wa_frames: int = 0
	while is_instance_valid(wave_a) and wa_frames < 120:
		await physics_frame
		wa_frames += 1
	assert_eq(rig.get_shield(), 65.0, "first_direct_hit_reduces_shield_to_65")
	for _i: int in range(6):
		await physics_frame

	var wave_b: PulsarWave = arena.spawn_pulsar_wave(PulsarWave.Direction.TOP_TO_BOTTOM, rig.global_position.x, 0.08, 2400.0, 35.0)
	var wb_frames: int = 0
	while is_instance_valid(wave_b) and wb_frames < 120:
		await physics_frame
		wb_frames += 1
	assert_eq(rig.get_shield(), 30.0, "second_direct_hit_reduces_shield_to_30")
	assert_eq(session.get_state(), GameSession.State.SIPHON_RUN, "shield_above_zero_keeps_run_active")
	for _i: int in range(6):
		await physics_frame

	var shards_before_depletion: int = arena.get_star_shards()
	var stop_count_before: int = fake.gameplay_stop_count
	var _wave_c: PulsarWave = arena.spawn_pulsar_wave(PulsarWave.Direction.BOTTOM_TO_TOP, rig.global_position.x, 0.08, 2400.0, 35.0)
	var wc_frames: int = 0
	while session.get_state() == GameSession.State.SIPHON_RUN and wc_frames < 120:
		await physics_frame
		wc_frames += 1

	assert_eq(rig.get_shield(), 0.0, "third_hit_depletes_shield_to_zero")
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "shield_depletion_auto_warps_to_station_hub")
	assert_eq(fake.gameplay_stop_count, stop_count_before + 1, "shield_depletion_notifies_gameplay_stop")
	var result: SiphonRunResult = session.get_last_run_result()
	assert_not_null(result, "shield_depletion_produces_run_result")
	if result == null:
		await _unmount_viewport_session(vp)
		return true
	assert_eq(result.end_reason, SiphonRunResult.EndReason.SHIELD_DEPLETED, "shield_depletion_records_shield_depleted_reason")
	assert_eq(result.star_shards_collected, shards_before_depletion, "cozy_tension_preserves_100_percent_star_shards_on_shield_zero")
	assert_eq(session.get_aether_energy(), shards_before_depletion, "shield_depletion_converts_all_shards_to_aether")
	assert_true(
		session.get_station_hub().get_receipt_text().to_lower().contains("emergency warp"),
		"station_receipt_shows_cozy_tension_emergency_warp_text"
	)

	# Launching next run resets Shield to 100 and auto-spawns periodic Pulsar Waves when enabled.
	arena.pulsar_first_delay = 0.25
	arena.pulsar_wave_interval = 0.40
	arena.set_auto_pulsar_enabled(true)
	session.get_station_hub().get_launch_run_button().pressed.emit()
	await process_frame
	await process_frame
	assert_eq(session.get_state(), GameSession.State.SIPHON_RUN, "can_launch_after_shield_depletion")
	assert_eq(rig.get_shield(), 100.0, "restart_restores_full_shield")

	var auto_frames: int = 0
	while arena.get_active_pulsar_waves().is_empty() and auto_frames < 60:
		await physics_frame
		auto_frames += 1
	assert_gt(float(arena.get_active_pulsar_waves().size()), 0.0, "arena_auto_spawns_periodic_pulsar_waves")

	await _unmount_viewport_session(vp)
	return true


func test_pulsar_wave_stays_frozen_behind_station_after_pause_resume() -> bool:
	var fake := FakePlatformBridge.new()
	fake.device_type = "desktop"
	var vp: SubViewport = await _mount_viewport_session(fake)
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "c1_session_instantiates")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	var arena: SiphonRunArena = session.get_arena()
	arena.set_auto_pulsar_enabled(false)
	var wave: PulsarWave = arena.spawn_pulsar_wave(
		PulsarWave.Direction.LEFT_TO_RIGHT,
		0.0,
		0.50,
		900.0,
		35.0
	)
	assert_not_null(wave, "c1_wave_spawns")
	if wave == null:
		await _unmount_viewport_session(vp)
		return true

	await physics_frame
	session.request_manual_warp()
	await process_frame
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "c1_entered_station_hub")

	var frozen_remaining: float = wave.get_telegraph_remaining()
	for _i: int in range(4):
		await physics_frame
	assert_eq(wave.get_telegraph_remaining(), frozen_remaining, "c1_wave_frozen_initially_in_station_hub")

	# Platform pause + resume while in STATION_HUB must NOT unfreeze the wave behind StationHub.
	fake.simulate_pause(true)
	await process_frame
	fake.simulate_pause(false)
	await process_frame

	for _i: int in range(6):
		await physics_frame

	assert_true(is_instance_valid(wave), "c1_wave_still_valid_behind_station_hub")
	if not is_instance_valid(wave):
		await _unmount_viewport_session(vp)
		return true
	assert_true(wave.is_paused(), "c1_wave_stays_paused_after_station_pause_resume")
	assert_eq(
		wave.get_telegraph_remaining(),
		frozen_remaining,
		"c1_wave_telegraph_remains_frozen_after_station_pause_resume"
	)
	assert_true(wave.is_telegraphing(), "c1_wave_phase_remains_telegraph_after_station_pause_resume")

	await _unmount_viewport_session(vp)
	return true


func test_concurrent_pulsar_waves_isolate_hitbox_shape_and_phase_gating() -> bool:
	var fake := FakePlatformBridge.new()
	fake.device_type = "desktop"
	var vp: SubViewport = await _mount_viewport_session(fake)
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "c2_session_instantiates")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var rig: MiningRig = arena.get_mining_rig()
	arena.set_auto_pulsar_enabled(false)

	# Park rig at top-left so wave_h hits it while wave_v (far right) sweeps past unhit.
	rig.global_position = Vector2(-280.0, -100.0)
	rig.set_pointer_target(rig.global_position)
	await physics_frame

	var wave_h: PulsarWave = arena.spawn_pulsar_wave(
		PulsarWave.Direction.LEFT_TO_RIGHT,
		rig.global_position.y,
		0.12,
		900.0,
		35.0
	)
	var wave_v: PulsarWave = arena.spawn_pulsar_wave(
		PulsarWave.Direction.TOP_TO_BOTTOM,
		260.0,
		0.12,
		600.0,
		35.0
	)
	assert_not_null(wave_h, "c2_horizontal_wave_spawns")
	assert_not_null(wave_v, "c2_vertical_wave_spawns")
	if wave_h == null or wave_v == null:
		await _unmount_viewport_session(vp)
		return true

	var expected_h_size := Vector2(wave_h.wave_thickness, wave_h.horizontal_lane_half_width * 2.0)
	var expected_v_size := Vector2(wave_v.vertical_lane_half_width * 2.0, wave_v.wave_thickness)
	assert_eq(wave_h.get_hitbox_size(), expected_h_size, "c2_horizontal_wave_keeps_own_shape_size")
	assert_eq(wave_v.get_hitbox_size(), expected_v_size, "c2_vertical_wave_keeps_own_shape_size")
	assert_false(wave_h.is_hitbox_active(), "h1_horizontal_hitbox_disabled_during_telegraph")
	assert_false(wave_v.is_hitbox_active(), "h1_vertical_hitbox_disabled_during_telegraph")

	# Advance until both waves enter SWEEPING.
	var frames: int = 0
	while (wave_h.is_telegraphing() or wave_v.is_telegraphing()) and frames < 60:
		await physics_frame
		frames += 1

	assert_true(wave_h.is_sweeping(), "h1_horizontal_entered_sweeping")
	assert_true(wave_v.is_sweeping(), "h1_vertical_entered_sweeping")
	assert_true(wave_v.is_hitbox_active(), "h1_unhit_sweeping_wave_enables_hitbox")
	assert_eq(wave_h.get_hitbox_size(), expected_h_size, "c2_horizontal_shape_isolated_during_sweep")
	assert_eq(wave_v.get_hitbox_size(), expected_v_size, "c2_vertical_shape_isolated_during_sweep")

	# Advance until wave_h hits rig; its hitbox must immediately disable while still sweeping.
	var hit_frames: int = 0
	while rig.get_shield() == 100.0 and is_instance_valid(wave_h) and hit_frames < 60:
		await physics_frame
		hit_frames += 1

	assert_eq(rig.get_shield(), 65.0, "h1_horizontal_wave_hits_rig")
	assert_true(is_instance_valid(wave_h), "h1_horizontal_wave_still_sweeping_after_early_hit")
	if not is_instance_valid(wave_h):
		await _unmount_viewport_session(vp)
		return true
	assert_false(wave_h.is_hitbox_active(), "h1_hitbox_disabled_after_hitting_rig")
	assert_true(is_instance_valid(wave_v) and wave_v.is_hitbox_active(), "h1_other_wave_hitbox_remains_active")

	await _unmount_viewport_session(vp)
	return true


func test_pulsar_wave_final_tick_high_speed_sweep_hits_rig() -> bool:
	var fake := FakePlatformBridge.new()
	fake.device_type = "desktop"
	var vp: SubViewport = await _mount_viewport_session(fake)
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "c4_session_instantiates")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var rig: MiningRig = arena.get_mining_rig()
	arena.set_auto_pulsar_enabled(false)

	# Park rig near far-right boundary; spawn a wave fast enough to cross and exit on a single tick.
	rig.hit_invulnerability_duration = 0.05
	var bounds: Rect2 = arena.get_arena_bounds()
	rig.global_position = Vector2(bounds.end.x - 10.0, 0.0)
	rig.set_pointer_target(rig.global_position)
	await physics_frame

	var hyper_wave: PulsarWave = arena.spawn_pulsar_wave(
		PulsarWave.Direction.LEFT_TO_RIGHT,
		rig.global_position.y,
		0.05,
		80000.0,
		35.0
	)
	assert_not_null(hyper_wave, "c4_hyper_wave_spawns")
	var frames: int = 0
	while is_instance_valid(hyper_wave) and frames < 60:
		await physics_frame
		frames += 1
	assert_eq(rig.get_shield(), 65.0, "c4_single_tick_full_arena_sweep_hits_rig_before_freeing")

	# Wait out invulnerability, then check a normal-speed wave hitting rig on its final tick.
	for _i: int in range(6):
		await physics_frame

	rig.global_position = Vector2(bounds.end.x - 4.0, 0.0)
	rig.set_pointer_target(rig.global_position)
	var edge_wave: PulsarWave = arena.spawn_pulsar_wave(
		PulsarWave.Direction.LEFT_TO_RIGHT,
		rig.global_position.y,
		0.05,
		2600.0,
		35.0
	)
	assert_not_null(edge_wave, "c4_edge_wave_spawns")
	var edge_frames: int = 0
	while is_instance_valid(edge_wave) and edge_frames < 90:
		await physics_frame
		edge_frames += 1
	assert_eq(rig.get_shield(), 30.0, "c4_edge_rig_hit_on_final_sweep_tick")

	await _unmount_viewport_session(vp)
	return true


func test_adaptive_device_hud_visibility_desktop_vs_mobile() -> bool:
	# 1. Desktop device_type on small viewport still shows desktop hints and hides touch buttons.
	var desktop_fake := FakePlatformBridge.new()
	desktop_fake.device_type = "desktop"
	var desktop_vp: SubViewport = await _mount_viewport_session(desktop_fake, Vector2i(800, 450))
	var desktop_session := desktop_vp.get_child(0) as GameSession
	assert_not_null(desktop_session, "desktop_adaptive_session_instantiates")
	if desktop_session == null:
		await _unmount_viewport_session(desktop_vp)
		return true

	var desktop_hud: SiphonRunHud = desktop_session.get_hud()
	assert_true(desktop_hud.is_desktop_hint_visible(), "desktop_device_shows_desktop_hint_panel_even_at_800x450")
	assert_false(desktop_hud.is_mobile_controls_visible(), "desktop_device_hides_mobile_controls_box")
	assert_false(desktop_hud.get_boost_button().is_visible_in_tree(), "desktop_hides_boost_button")
	assert_false(desktop_hud.get_vent_button().is_visible_in_tree(), "desktop_hides_vent_button")
	var hint_text: String = desktop_hud.get_desktop_hint_text()
	assert_true(hint_text.contains("LMB"), "desktop_hint_mentions_lmb")
	assert_true(hint_text.contains("Space"), "desktop_hint_mentions_space")
	assert_false(hint_text.to_lower().contains("esc"), "desktop_hint_has_no_esc")
	await _unmount_viewport_session(desktop_vp)

	# 2. Mobile device_type on desktop-sized viewport hides desktop hints and shows touch controls.
	var mobile_fake := FakePlatformBridge.new()
	mobile_fake.device_type = "mobile"
	var mobile_vp: SubViewport = await _mount_viewport_session(mobile_fake, Vector2i(1280, 720))
	var mobile_session := mobile_vp.get_child(0) as GameSession
	assert_not_null(mobile_session, "mobile_adaptive_session_instantiates")
	if mobile_session == null:
		await _unmount_viewport_session(mobile_vp)
		return true

	var mobile_hud: SiphonRunHud = mobile_session.get_hud()
	var boost_btn: Button = mobile_hud.get_boost_button()
	var vent_btn: Button = mobile_hud.get_vent_button()
	assert_false(mobile_hud.is_desktop_hint_visible(), "mobile_device_hides_desktop_hint_panel_even_at_1280x720")
	assert_true(mobile_hud.is_mobile_controls_visible(), "mobile_device_shows_mobile_controls_box")
	assert_true(boost_btn.is_visible_in_tree(), "mobile_shows_boost_button")
	assert_true(vent_btn.is_visible_in_tree(), "mobile_shows_vent_button")
	assert_eq(boost_btn.focus_mode, Control.FOCUS_NONE, "boost_button_has_focus_none")
	assert_eq(vent_btn.focus_mode, Control.FOCUS_NONE, "vent_button_has_focus_none")
	await _unmount_viewport_session(mobile_vp)
	return true


func test_mobile_multitouch_steer_boost_and_vent_controls() -> bool:
	var mobile_fake := FakePlatformBridge.new()
	mobile_fake.device_type = "mobile"
	var vp: SubViewport = await _mount_viewport_session(mobile_fake, Vector2i(1280, 720))
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "multitouch_session_instantiates")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var hud: SiphonRunHud = session.get_hud()
	var rig: MiningRig = arena.get_mining_rig()
	arena.set_auto_pulsar_enabled(false)
	rig.heat_rise_rate = 200.0
	var boost_center: Vector2 = hud.get_boost_button().get_global_rect().get_center()
	var vent_center: Vector2 = hud.get_vent_button().get_global_rect().get_center()
	var start_pos: Vector2 = rig.global_position

	# Touching open arena + emulated LMB on mobile steers rig and NEVER activates Boost.
	vp.push_input(_make_touch(0, true, Vector2(260.0, 360.0)))
	vp.push_input(_make_mouse_button(MOUSE_BUTTON_LEFT, true, Vector2(260.0, 360.0), InputEvent.DEVICE_ID_EMULATION))
	var left_frames: int = 0
	while rig.global_position.x >= start_pos.x - 20.0 and left_frames < 18:
		await physics_frame
		left_frames += 1
	assert_lt(rig.global_position.x, start_pos.x - 20.0, "mobile_finger_0_steers_rig_leftward")
	assert_false(rig.is_boosting(), "mobile_arena_touch_and_emulated_lmb_never_trigger_boost")

	# Simultaneous multi-touch: Finger 1 holds BoostButton while Finger 0 drags left/up.
	vp.push_input(_make_touch(1, true, boost_center))
	await process_frame
	assert_true(rig.is_boosting(), "multitouch_finger_1_on_boost_button_activates_boost")
	vp.push_input(_make_drag(0, Vector2(220.0, 260.0)))

	var boost_frames: int = 0
	while rig.get_siphon_heat() < 35.0 and boost_frames < 120:
		await physics_frame
		boost_frames += 1
	assert_ge(rig.get_siphon_heat(), 35.0, "multitouch_boost_builds_siphon_heat")
	assert_lt(rig.global_position.x, 0.0, "multitouch_boost_does_not_hijack_finger_0_steering")

	# Releasing Finger 1 even dragged off BoostButton stops Boost cleanly.
	vp.push_input(_make_touch(1, false, boost_center + Vector2(-90.0, -90.0)))
	await process_frame
	assert_false(rig.is_boosting(), "multitouch_finger_1_release_stops_boost")

	# Simultaneous multi-touch Vent: Finger 1 taps VentButton while Finger 0 still steers.
	var vent_events: Array[float] = []
	rig.heat_vented.connect(func(_o: Vector2, vented: float, _ratio: float, _r: float, _d: float) -> void:
		vent_events.append(vented)
	)
	vp.push_input(_make_touch(1, true, vent_center))
	vp.push_input(_make_touch(1, false, vent_center))
	await process_frame
	assert_eq(vent_events.size(), 1, "multitouch_finger_1_tap_on_vent_triggers_heat_vent_once")
	assert_eq(rig.get_siphon_heat(), 0.0, "multitouch_vent_dumps_siphon_heat")
	assert_lt(rig.global_position.x, 0.0, "multitouch_vent_does_not_pull_rig_to_bottom_right")

	# Release Finger 0 and verify platform pause clears active mobile boost.
	vp.push_input(_make_touch(0, false, Vector2(220.0, 260.0)))
	vp.push_input(_make_mouse_button(MOUSE_BUTTON_LEFT, false, Vector2(220.0, 260.0), InputEvent.DEVICE_ID_EMULATION))
	vp.push_input(_make_touch(1, true, boost_center))
	await process_frame
	assert_true(rig.is_boosting(), "mobile_boost_active_before_pause")
	mobile_fake.simulate_pause(true)
	await process_frame
	assert_false(rig.is_boosting(), "pause_clears_mobile_boost")
	mobile_fake.simulate_pause(false)
	await process_frame
	assert_false(rig.is_boosting(), "mobile_boost_stays_off_after_pause_until_pressed_again")

	await _unmount_viewport_session(vp)
	return true


func test_mobile_single_finger_boost_and_vent_button_safety() -> bool:
	var mobile_fake := FakePlatformBridge.new()
	mobile_fake.device_type = "mobile"
	var vp: SubViewport = await _mount_viewport_session(mobile_fake, Vector2i(1280, 720))
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "single_finger_mobile_session_instantiates")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var hud: SiphonRunHud = session.get_hud()
	var rig: MiningRig = arena.get_mining_rig()
	arena.set_auto_pulsar_enabled(false)
	rig.heat_rise_rate = 200.0
	var boost_center: Vector2 = hud.get_boost_button().get_global_rect().get_center()
	var vent_center: Vector2 = hud.get_vent_button().get_global_rect().get_center()

	# Single-finger touch over VentButton at 0 heat must NOT steer the rig.
	var start_pos: Vector2 = rig.global_position
	vp.push_input(_make_touch(0, true, vent_center))
	vp.push_input(_make_mouse_motion(vent_center, InputEvent.DEVICE_ID_EMULATION))
	for _i: int in range(8):
		await physics_frame
	assert_lt(rig.global_position.distance_to(start_pos), 1.0, "touch_over_vent_button_does_not_steer_rig")
	vp.push_input(_make_touch(0, false, vent_center))
	await process_frame

	# Single-finger touch on BoostButton (dragged off & released) boosts without steering rig.
	rig.global_position = Vector2(-120.0, 0.0)
	rig.set_pointer_target(rig.global_position)
	await physics_frame
	var pos_before_boost: Vector2 = rig.global_position
	vp.push_input(_make_touch(0, true, boost_center))
	var boost_frames: int = 0
	while rig.get_siphon_heat() < 30.0 and boost_frames < 120:
		await physics_frame
		boost_frames += 1
	assert_true(rig.is_boosting(), "single_finger_boost_button_activates_boost")
	assert_lt(
		rig.global_position.distance_to(pos_before_boost),
		1.0,
		"single_finger_boost_button_does_not_steer_rig"
	)
	vp.push_input(_make_touch(0, false, boost_center + Vector2(-80.0, -80.0)))
	await process_frame
	assert_false(rig.is_boosting(), "single_finger_boost_release_off_button_stops_boost")

	# Single-finger tap on VentButton must fire heat_vented exactly ONCE (no double-emit).
	var vent_events: Array[float] = []
	rig.heat_vented.connect(func(_o: Vector2, vented: float, _ratio: float, _r: float, _d: float) -> void:
		vent_events.append(vented)
	)
	vp.push_input(_make_touch(0, true, vent_center))
	vp.push_input(_make_touch(0, false, vent_center))
	await process_frame
	assert_eq(vent_events.size(), 1, "single_finger_vent_tap_emits_exactly_once_without_double_fire")

	await _unmount_viewport_session(vp)
	return true


func test_emulated_mouse_motion_does_not_steer_rig() -> bool:
	var fake := FakePlatformBridge.new()
	fake.device_type = "mobile"
	var vp: SubViewport = await _mount_viewport_session(fake)
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "c3_emulated_session_instantiates")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var rig: MiningRig = arena.get_mining_rig()
	arena.set_auto_pulsar_enabled(false)

	var start_pos: Vector2 = rig.global_position
	vp.push_input(_make_mouse_motion(Vector2(200.0, 220.0), InputEvent.DEVICE_ID_EMULATION))
	for _i: int in range(8):
		await physics_frame
	assert_lt(
		rig.global_position.distance_to(start_pos),
		1.0,
		"c3_emulated_mouse_motion_never_steers_rig"
	)

	# Genuine mouse motion (device 0) still steers normally.
	vp.push_input(_make_mouse_motion(Vector2(200.0, 220.0), 0))
	var real_frames: int = 0
	while rig.global_position.x >= start_pos.x - 20.0 and real_frames < 20:
		await physics_frame
		real_frames += 1
	assert_lt(rig.global_position.x, start_pos.x - 20.0, "c3_real_mouse_motion_still_steers_rig")

	await _unmount_viewport_session(vp)
	return true


func test_hud_clears_consumed_touch_indices_across_transitions() -> bool:
	# (a) Touch held on WarpButton when run transitions through summary -> restart
	#     must not leave stale _consumed_touch_indices blocking mouse motion.
	var fake := FakePlatformBridge.new()
	fake.device_type = "desktop"
	var vp: SubViewport = await _mount_viewport_session(fake)
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "c3_transitions_session_instantiates")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var hud: SiphonRunHud = session.get_hud()
	var rig: MiningRig = arena.get_mining_rig()
	arena.set_auto_pulsar_enabled(false)

	var warp_center: Vector2 = hud.get_warp_button().get_global_rect().get_center()
	vp.push_input(_make_touch(0, true, warp_center))
	await process_frame

	# End run and restart without ever receiving a touch-up event for finger 0.
	session.request_manual_warp()
	await process_frame
	session.start_siphon_run()
	await process_frame

	var pos_after_restart: Vector2 = rig.global_position
	vp.push_input(_make_mouse_motion(Vector2(220.0, 360.0), 0))
	var restart_frames: int = 0
	while rig.global_position.x >= pos_after_restart.x - 20.0 and restart_frames < 20:
		await physics_frame
		restart_frames += 1
	assert_lt(
		rig.global_position.x,
		pos_after_restart.x - 20.0,
		"c3_restart_clears_stale_consumed_touch_indices"
	)

	# (b) Touch held on mobile BoostButton when device switches to desktop
	#     must also clear _consumed_touch_indices so mouse steering works immediately.
	hud.set_device_type("mobile")
	arena.set_device_type("mobile")
	await process_frame
	var boost_center: Vector2 = hud.get_boost_button().get_global_rect().get_center()
	vp.push_input(_make_touch(1, true, boost_center))
	await process_frame

	hud.set_device_type("desktop")
	arena.set_device_type("desktop")
	await process_frame
	assert_false(rig.is_boosting(), "c3_device_switch_stops_mobile_boost")

	var pos_after_switch: Vector2 = rig.global_position
	vp.push_input(_make_mouse_motion(Vector2(1020.0, 360.0), 0))
	var switch_frames: int = 0
	while rig.global_position.x <= pos_after_switch.x + 20.0 and switch_frames < 25:
		await physics_frame
		switch_frames += 1
	assert_gt(
		rig.global_position.x,
		pos_after_switch.x + 20.0,
		"c3_device_switch_clears_stale_consumed_touch_indices"
	)

	await _unmount_viewport_session(vp)
	return true


func test_upgrade_catalog_and_economy_state_foundation() -> bool:
	# Verify Quota targets [45, 90, 150, 225, 320] + Endless formula (Q6..Q8).
	assert_eq(UpgradeCatalog.QUOTA_TARGETS, [45, 90, 150, 225, 320] as Array[int], "catalog_quota_targets")
	assert_eq(UpgradeCatalog.get_quota_target(1), 45, "catalog_q1")
	assert_eq(UpgradeCatalog.get_quota_target(5), 320, "catalog_q5")
	assert_eq(UpgradeCatalog.get_quota_target(6), 433, "catalog_q6_endless")
	assert_eq(UpgradeCatalog.get_quota_target(7), 582, "catalog_q7_endless")
	assert_eq(UpgradeCatalog.get_quota_target(8), 767, "catalog_q8_endless")
	assert_eq(UpgradeCatalog.RUNS_PER_QUOTA, 3, "catalog_runs_per_quota")

	# Verify Option A catalog: 8 Aether cycle upgrades + 1 shared Legacy (#9) + 2 extra Legacy.
	assert_eq(UpgradeCatalog.BASE_AETHER_IDS.size(), 8, "catalog_8_aether_cycle_upgrades")
	assert_eq(UpgradeCatalog.LEGACY_IDS.size(), 3, "catalog_3_legacy_permanent_upgrades")
	for tab_id: String in ["RIG", "RELAY", "BIO", "LEGACY"]:
		var tab_defs: Array[UpgradeCatalog.UpgradeDef] = UpgradeCatalog.get_upgrades_for_tab(tab_id)
		assert_eq(tab_defs.size(), 3, "catalog_tab_%s_has_3_rows" % tab_id)
	var bio_defs: Array[UpgradeCatalog.UpgradeDef] = UpgradeCatalog.get_upgrades_for_tab("BIO")
	var legacy_defs: Array[UpgradeCatalog.UpgradeDef] = UpgradeCatalog.get_upgrades_for_tab("LEGACY")
	assert_eq(bio_defs[2].id, "legacy_resonance_gain", "catalog_bio_slot3_is_legacy_resonance")
	assert_eq(legacy_defs[0].id, "legacy_resonance_gain", "catalog_legacy_slot1_shares_id")
	assert_true(bio_defs[2].is_permanent, "catalog_legacy_resonance_is_permanent")
	assert_eq(bio_defs[2].currency, "legacy", "catalog_legacy_resonance_uses_legacy_currency")

	# Verify Legacy payout totals 12 across Act 1 (Q1..Q5) and scales with resonance level.
	assert_eq(UpgradeCatalog.get_legacy_reward(1, 0), 1, "catalog_legacy_q1_lv0")
	assert_eq(UpgradeCatalog.get_legacy_reward(2, 0), 2, "catalog_legacy_q2_lv0")
	assert_eq(UpgradeCatalog.get_legacy_reward(3, 0), 2, "catalog_legacy_q3_lv0")
	assert_eq(UpgradeCatalog.get_legacy_reward(4, 0), 3, "catalog_legacy_q4_lv0")
	assert_eq(UpgradeCatalog.get_legacy_reward(5, 0), 4, "catalog_legacy_q5_lv0")
	assert_eq(UpgradeCatalog.get_legacy_reward(1, 2), 3, "catalog_legacy_q1_lv2")

	# Verify strike spend cap prevents overpaying remaining quota.
	var capped: Dictionary = UpgradeCatalog.compute_strike_spend_and_credit(15, 20, 5, 1.0)
	assert_true(bool(capped["valid"]), "catalog_capped_strike_valid")
	assert_eq(int(capped["spend"]), 5, "catalog_capped_strike_spend_5")
	assert_eq(int(capped["credit"]), 5, "catalog_capped_strike_credit_5")
	var eff_capped: Dictionary = UpgradeCatalog.compute_strike_spend_and_credit(15, 20, 10, 1.2)
	assert_eq(int(eff_capped["spend"]), 9, "catalog_eff_capped_spend_9")
	assert_eq(int(eff_capped["credit"]), 11, "catalog_eff_capped_credit_11")

	# Verify EconomyState cycle vs permanent split, save schema round-trip, and Blackout reset.
	var econ := EconomyState.new()
	econ.aether_energy = 120
	econ.legacy_points = 5
	econ.discovered_biomes.append("crystal_forest")
	econ.active_perks.append("overcharge_burst")
	econ.act1_completed = true
	econ.seen_narrative_beats.append(NarrativeCatalog.BEAT_FIRST_BIOME)
	econ.endless_mode = true
	econ.planet_restoration = 0.25
	econ.nebula_depletion = 0.30
	econ.quota_index = 2
	econ.quota_target = 90
	econ.quota_paid = 30
	econ.runs_remaining = 0
	econ.extra_run_ad_used = true
	econ.strikes_fired_count = 4
	econ.turbo_strike_unlocked = true
	econ.turbo_strike_enabled = true
	assert_true(econ.purchase_upgrade("rig_laser_power"), "econ_buy_rig_laser_power")
	assert_true(econ.purchase_upgrade("legacy_resonance_gain"), "econ_buy_legacy_resonance")
	assert_true(econ.purchase_upgrade("legacy_starting_aether"), "econ_buy_legacy_starting_aether")
	assert_true(econ.purchase_upgrade("legacy_shard_yield"), "econ_buy_legacy_shard_yield")

	var snapshot: Dictionary = econ.to_save_dict()
	assert_eq(int(snapshot["schema_version"]), 1, "econ_save_schema_version_1")
	assert_true(snapshot.has("cycle") and snapshot.has("permanent"), "econ_save_splits_cycle_and_permanent")

	var restored := EconomyState.new()
	restored.from_save_dict(snapshot)
	assert_eq(restored.quota_index, 2, "econ_roundtrip_quota_index")
	assert_eq(restored.quota_paid, 30, "econ_roundtrip_quota_paid")
	assert_eq(restored.aether_energy, 108, "econ_roundtrip_aether_energy")
	assert_eq(restored.legacy_points, 2, "econ_roundtrip_legacy_points")
	assert_eq(restored.get_upgrade_level("rig_laser_power"), 1, "econ_roundtrip_cycle_upgrade")
	assert_eq(restored.get_upgrade_level("legacy_resonance_gain"), 1, "econ_roundtrip_legacy_upgrade")
	assert_eq(restored.discovered_biomes, ["crystal_forest"] as Array[String], "econ_roundtrip_biomes")
	assert_eq(restored.active_perks, ["overcharge_burst"] as Array[String], "econ_roundtrip_perks")
	assert_true(restored.act1_completed, "econ_roundtrip_act1_completed")
	assert_true(restored.endless_mode, "econ_roundtrip_endless_mode")

	# Blackout wipes Cycle State, records best_restoration_pct, grants Relay Reserve Aether, keeps Permanent State.
	restored.reset_cycle_for_blackout()
	assert_eq(restored.quota_index, 1, "blackout_resets_quota_index")
	assert_eq(restored.quota_target, 45, "blackout_resets_quota_target")
	assert_eq(restored.quota_paid, 0, "blackout_resets_quota_paid")
	assert_eq(restored.runs_remaining, 3, "blackout_resets_runs_remaining")
	assert_false(restored.extra_run_ad_used, "blackout_resets_extra_run_ad_used")
	assert_eq(restored.aether_energy, 8, "blackout_grants_relay_reserve_8_aether")
	assert_eq(restored.get_upgrade_level("rig_laser_power"), 0, "blackout_resets_cycle_upgrades")
	assert_eq(restored.active_perks, [] as Array[String], "blackout_resets_active_perks")
	assert_eq(restored.strikes_fired_count, 0, "blackout_resets_strikes_fired")
	assert_false(restored.turbo_strike_unlocked, "blackout_relocks_turbo")
	assert_false(restored.turbo_strike_enabled, "blackout_disables_turbo")
	assert_eq(restored.planet_restoration, 0.0, "blackout_resets_restoration")
	assert_eq(restored.nebula_depletion, 0.0, "blackout_resets_depletion")
	assert_false(restored.endless_mode, "blackout_resets_endless_mode")
	assert_eq(restored.legacy_points, 2, "blackout_keeps_legacy_points")
	assert_eq(restored.get_upgrade_level("legacy_resonance_gain"), 1, "blackout_keeps_legacy_resonance")
	assert_eq(restored.get_upgrade_level("legacy_starting_aether"), 1, "blackout_keeps_legacy_starting_aether")
	assert_eq(restored.get_upgrade_level("legacy_shard_yield"), 1, "blackout_keeps_legacy_shard_yield")
	assert_eq(restored.discovered_biomes, ["crystal_forest"] as Array[String], "blackout_keeps_discovered_biomes")
	assert_true(is_equal_approx(restored.best_restoration_pct, 0.25), "blackout_records_best_restoration_pct")
	assert_true(restored.act1_completed, "blackout_keeps_act1_completed")
	assert_eq(restored.seen_narrative_beats, [NarrativeCatalog.BEAT_FIRST_BIOME] as Array[String], "blackout_keeps_narrative_beats")
	return true


func test_economy_settings_schema_validation_and_turbo_sync() -> bool:
	var econ := EconomyState.new()
	assert_eq(econ.settings_shake_scale, 1.0, "settings_default_shake_scale_1")
	assert_false(econ.settings_reduced_flash, "settings_default_reduced_flash_false")
	assert_eq(econ.settings_master_volume, 1.0, "settings_default_master_volume_1")
	assert_false(econ.settings_muted, "settings_default_muted_false")
	assert_false(econ.settings_turbo_strike, "settings_default_turbo_false")

	# Populate every Cycle + Permanent field including settings and JSON round-trip.
	econ.quota_index = 4
	econ.quota_target = UpgradeCatalog.get_quota_target(4)
	econ.quota_paid = 75
	econ.runs_remaining = 1
	econ.extra_run_ad_used = true
	econ.aether_energy = 142
	econ.base_upgrade_levels[UpgradeCatalog.ID_RIG_LASER_POWER] = 2
	econ.base_upgrade_levels[UpgradeCatalog.ID_RELAY_OVERDRIVE] = 1
	econ.active_perks = [PerkCatalog.ID_CRYSTAL_FOREST, PerkCatalog.ID_SHOCKWAVE_VENT] as Array[String]
	econ.pending_perk_drafts = 1
	econ.current_draft_options = [PerkCatalog.ID_ION_AURORA, PerkCatalog.ID_OVERCHARGE_CHAIN, PerkCatalog.ID_MAGNETIC_SURGE] as Array[String]
	econ.strikes_fired_count = 5
	econ.turbo_strike_unlocked = true
	econ.turbo_strike_enabled = true
	econ.planet_restoration = 0.24
	econ.nebula_depletion = 0.31
	econ.endless_mode = false
	econ.pending_act1_complete = true
	econ.pending_act1_is_repeat = true
	econ.legacy_points = 11
	econ.legacy_upgrade_levels[UpgradeCatalog.ID_LEGACY_RESONANCE_GAIN] = 1
	econ.discovered_biomes = [PerkCatalog.BIOME_CRYSTAL_FOREST] as Array[String]
	econ.best_restoration_pct = 0.39
	econ.act1_completed = true
	econ.seen_narrative_beats = [NarrativeCatalog.BEAT_RUN_START, NarrativeCatalog.BEAT_FIRST_STRIKE] as Array[String]
	econ.settings_shake_scale = 0.35
	econ.settings_reduced_flash = true
	econ.settings_master_volume = 0.6
	econ.settings_muted = true
	econ.settings_turbo_strike = true

	var raw_json: String = JSON.stringify(econ.to_save_dict())
	var parser := JSON.new()
	assert_eq(parser.parse(raw_json), OK, "settings_json_parses")
	var parsed: Dictionary = parser.data as Dictionary
	assert_eq(int(parsed["schema_version"]), 1, "settings_schema_version_stays_1")
	assert_true(parsed["permanent"].has("settings"), "settings_stored_under_permanent")

	var loaded := EconomyState.new()
	assert_true(loaded.from_save_dict(parsed), "settings_full_roundtrip_loads")
	assert_eq(loaded.quota_index, 4, "rt_quota_index")
	assert_eq(loaded.quota_paid, 75, "rt_quota_paid")
	assert_eq(loaded.runs_remaining, 1, "rt_runs_remaining")
	assert_true(loaded.extra_run_ad_used, "rt_extra_run_ad_used")
	assert_eq(loaded.aether_energy, 142, "rt_aether_energy")
	assert_eq(loaded.get_upgrade_level(UpgradeCatalog.ID_RIG_LASER_POWER), 2, "rt_base_rig_lvl")
	assert_eq(loaded.get_upgrade_level(UpgradeCatalog.ID_RELAY_OVERDRIVE), 1, "rt_base_relay_lvl")
	assert_eq(loaded.active_perks, [PerkCatalog.ID_CRYSTAL_FOREST, PerkCatalog.ID_SHOCKWAVE_VENT] as Array[String], "rt_active_perks")
	assert_eq(loaded.pending_perk_drafts, 1, "rt_pending_drafts")
	assert_eq(loaded.current_draft_options, [PerkCatalog.ID_ION_AURORA, PerkCatalog.ID_OVERCHARGE_CHAIN, PerkCatalog.ID_MAGNETIC_SURGE] as Array[String], "rt_draft_options")
	assert_eq(loaded.legacy_points, 11, "rt_legacy_points")
	assert_eq(loaded.get_upgrade_level(UpgradeCatalog.ID_LEGACY_RESONANCE_GAIN), 1, "rt_legacy_upgrade")
	assert_eq(loaded.discovered_biomes, [PerkCatalog.BIOME_CRYSTAL_FOREST] as Array[String], "rt_discovered_biomes")
	assert_true(is_equal_approx(loaded.best_restoration_pct, 0.39), "rt_best_restoration")
	assert_true(loaded.act1_completed, "rt_act1_completed")
	assert_false(loaded.endless_mode, "rt_endless_mode")
	assert_true(loaded.pending_act1_complete, "rt_pending_act1_complete")
	assert_true(loaded.pending_act1_is_repeat, "rt_pending_act1_is_repeat")
	assert_eq(loaded.seen_narrative_beats, [NarrativeCatalog.BEAT_RUN_START, NarrativeCatalog.BEAT_FIRST_STRIKE] as Array[String], "rt_seen_narrative_beats")
	assert_true(is_equal_approx(loaded.settings_shake_scale, 0.35), "rt_settings_shake_scale")
	assert_true(loaded.settings_reduced_flash, "rt_settings_reduced_flash")
	assert_true(is_equal_approx(loaded.settings_master_volume, 0.6), "rt_settings_master_volume")
	assert_true(loaded.settings_muted, "rt_settings_muted")
	assert_true(loaded.settings_turbo_strike, "rt_settings_turbo_strike")

	# Blackout preserves ALL permanent settings including turbo_strike preference.
	loaded.reset_cycle_for_blackout()
	assert_false(loaded.turbo_strike_unlocked, "blackout_relocks_turbo_cycle")
	assert_false(loaded.turbo_strike_enabled, "blackout_disables_turbo_cycle")
	assert_true(is_equal_approx(loaded.settings_shake_scale, 0.35), "blackout_keeps_shake_scale")
	assert_true(loaded.settings_reduced_flash, "blackout_keeps_reduced_flash")
	assert_true(is_equal_approx(loaded.settings_master_volume, 0.6), "blackout_keeps_master_volume")
	assert_true(loaded.settings_muted, "blackout_keeps_muted")
	assert_true(loaded.settings_turbo_strike, "blackout_keeps_turbo_pref")

	# Legacy save missing permanent.settings resets settings to defaults & falls back turbo_strike from cycle.
	var no_settings: Dictionary = parsed.duplicate(true)
	no_settings["permanent"].erase("settings")
	no_settings["cycle"]["turbo_strike_unlocked"] = true
	no_settings["cycle"]["turbo_strike_enabled"] = true
	var legacy_econ := EconomyState.new()
	legacy_econ.settings_shake_scale = 0.1
	legacy_econ.settings_reduced_flash = true
	assert_true(legacy_econ.from_save_dict(no_settings), "missing_settings_still_loads")
	assert_eq(legacy_econ.settings_shake_scale, 1.0, "missing_settings_defaults_shake_1")
	assert_false(legacy_econ.settings_reduced_flash, "missing_settings_defaults_flash_false")
	assert_eq(legacy_econ.settings_master_volume, 1.0, "missing_settings_defaults_volume_1")
	assert_false(legacy_econ.settings_muted, "missing_settings_defaults_muted_false")
	assert_true(legacy_econ.settings_turbo_strike, "missing_settings_falls_back_turbo_from_cycle")
	assert_true(legacy_econ.turbo_strike_enabled, "missing_settings_keeps_cycle_turbo_enabled")

	# Corrupt / out-of-range settings clamp/default cleanly.
	var bad_settings: Dictionary = parsed.duplicate(true)
	bad_settings["permanent"]["settings"] = {
		"shake_scale": -2.5,
		"reduced_flash": "yes",
		"master_volume": 9.0,
		"muted": 1,
		"turbo_strike": null,
	}
	var clamped_econ := EconomyState.new()
	assert_true(clamped_econ.from_save_dict(bad_settings), "bad_settings_values_load_safely")
	assert_eq(clamped_econ.settings_shake_scale, 0.0, "bad_shake_clamped_to_0")
	assert_false(clamped_econ.settings_reduced_flash, "bad_flash_defaults_false")
	assert_eq(clamped_econ.settings_master_volume, 1.0, "bad_volume_clamped_to_1")
	assert_false(clamped_econ.settings_muted, "bad_muted_defaults_false")
	assert_false(clamped_econ.settings_turbo_strike, "bad_turbo_defaults_false")

	# Explicit cycle.turbo_strike_enabled=false wins over permanent.settings.turbo_strike=true on load,
	# while missing cycle.turbo_strike_enabled auto-applies permanent.settings.turbo_strike.
	var auto_turbo: Dictionary = parsed.duplicate(true)
	auto_turbo["cycle"]["turbo_strike_unlocked"] = true
	auto_turbo["cycle"].erase("turbo_strike_enabled")
	auto_turbo["permanent"]["settings"]["turbo_strike"] = true
	var auto_econ := EconomyState.new()
	assert_true(auto_econ.from_save_dict(auto_turbo), "auto_turbo_save_loads")
	assert_true(auto_econ.turbo_strike_enabled, "missing_cycle_turbo_applies_setting")
	auto_turbo["cycle"]["turbo_strike_enabled"] = false
	var override_econ := EconomyState.new()
	assert_true(override_econ.from_save_dict(auto_turbo), "override_turbo_save_loads")
	assert_false(override_econ.turbo_strike_enabled, "explicit_cycle_turbo_false_preserved")
	assert_true(override_econ.settings_turbo_strike, "setting_turbo_pref_preserved")

	# Non-dict settings resets all 5 fields to defaults; newer schema_version=99 refused cleanly.
	var non_dict: Dictionary = parsed.duplicate(true)
	non_dict["permanent"]["settings"] = "corrupt"
	var non_dict_econ := EconomyState.new()
	non_dict_econ.settings_muted = true
	assert_true(non_dict_econ.from_save_dict(non_dict), "non_dict_settings_loads")
	assert_false(non_dict_econ.settings_muted, "non_dict_settings_resets_defaults")

	var nan_dict: Dictionary = parsed.duplicate(true)
	nan_dict["permanent"]["settings"] = {"shake_scale": NAN, "master_volume": INF}
	var nan_econ := EconomyState.new()
	assert_true(nan_econ.from_save_dict(nan_dict), "nan_settings_loads")
	assert_eq(nan_econ.settings_shake_scale, 1.0, "nan_shake_defaults_1")
	assert_eq(nan_econ.settings_master_volume, 1.0, "inf_volume_defaults_1")

	var newer: Dictionary = parsed.duplicate(true)
	newer["schema_version"] = 99
	assert_false(loaded.from_save_dict(newer), "newer_schema_version_refused")
	assert_eq(loaded.legacy_points, 11, "refused_newer_schema_preserves_state")

	for bad_ver_val: Variant in [NAN, INF, -INF, 1.5, 0, -1]:
		var bad_ver_dict: Dictionary = parsed.duplicate(true)
		bad_ver_dict["schema_version"] = bad_ver_val
		assert_false(loaded.from_save_dict(bad_ver_dict), "non_finite_or_fractional_schema_refused_%s" % str(bad_ver_val))
		assert_eq(loaded.legacy_points, 11, "refused_bad_schema_preserves_state_%s" % str(bad_ver_val))

	var float_one_dict: Dictionary = parsed.duplicate(true)
	float_one_dict["schema_version"] = 1.0
	assert_true(loaded.from_save_dict(float_one_dict), "float_integer_schema_1_0_accepted")
	return true


func test_session_boot_load_resume_and_safe_autosave() -> bool:
	var default_user_save := "user://save.json"
	var existed_before: bool = FileAccess.file_exists(default_user_save)
	var bytes_before: PackedByteArray = FileAccess.get_file_as_bytes(default_user_save) if existed_before else PackedByteArray()

	# 1. Empty save -> instant Run 1; corrupt JSON / newer schema -> instant Run 1 without errors.
	# Newer-version payloads (valid JSON or truncated envelope) MUST NOT be overwritten on boot or run finish!
	for bad_payload: String in ["", '{"broken":', '{"schema_version":99,"cycle":{},"permanent":{}}', '{"schema_version":99,"cy']:
		var bad_fake := FakePlatformBridge.new()
		bad_fake.stored_data = bad_payload
		var bad_session: GameSession = await _mount_session(bad_fake)
		assert_not_null(bad_session, "boot_bad_session_mounts")
		if bad_session != null:
			assert_eq(bad_session.get_state(), GameSession.State.SIPHON_RUN, "boot_empty_or_bad_starts_run_1")
			if bad_payload.contains('"schema_version":99'):
				assert_eq(bad_fake.stored_data, bad_payload, "newer_schema_boot_does_not_overwrite_save")
				assert_eq(bad_fake.saved_payloads.size(), 0, "newer_schema_boot_issues_zero_saves")
				assert_false(bad_session.save_progress(), "newer_schema_save_progress_returns_false")
				bad_session.get_arena().add_star_shards(20)
				bad_session.request_manual_warp()
				await process_frame
				assert_eq(bad_fake.stored_data, bad_payload, "newer_schema_run_complete_preserves_save_bytes")
				assert_eq(bad_fake.saved_payloads.size(), 0, "newer_schema_run_complete_issues_zero_saves")
		await _unmount_main_session(bad_session)

	# 2. Settings-only save still boots directly into instant Run 1 (no station strand).
	var settings_only_econ := EconomyState.new()
	settings_only_econ.settings_shake_scale = 0.4
	settings_only_econ.settings_reduced_flash = true
	var settings_fake := FakePlatformBridge.new()
	settings_fake.stored_data = JSON.stringify(settings_only_econ.to_save_dict())
	var settings_session: GameSession = await _mount_session(settings_fake)
	assert_not_null(settings_session, "boot_settings_only_mounts")
	if settings_session != null:
		assert_eq(settings_session.get_state(), GameSession.State.SIPHON_RUN, "boot_settings_only_starts_run_1")
		assert_true(is_equal_approx(settings_session.get_economy_state().settings_shake_scale, 0.4), "boot_settings_only_restores_shake")
		assert_true(settings_session.get_economy_state().settings_reduced_flash, "boot_settings_only_restores_flash")
	await _unmount_main_session(settings_session)

	# 3. End-to-end save -> unmount -> remount via FakePlatformBridge ONLY (zero user:// writes).
	var fake := FakePlatformBridge.new()
	fake.rewarded_supported = true
	fake.rewarded_result = true
	var session_a: GameSession = await _mount_session(fake)
	assert_not_null(session_a, "autosave_session_a_mounts")
	if session_a == null:
		await _unmount_main_session(null)
		return true
	var station_a: StationHub = session_a.get_station_hub()
	station_a.get_presenter().set_auto_step_enabled(false)

	# Run conversion autosaves.
	var saves_before_warp: int = fake.saved_payloads.size()
	session_a.get_arena().add_star_shards(120)
	session_a.request_manual_warp()
	await process_frame
	assert_eq(session_a.get_state(), GameSession.State.STATION_HUB, "autosave_warped_to_station")
	assert_gt(float(fake.saved_payloads.size()), float(saves_before_warp), "run_conversion_autosaves")
	assert_eq(session_a.get_aether_energy(), 120, "autosave_aether_120")

	# Upgrade purchase autosaves.
	var saves_before_upg: int = fake.saved_payloads.size()
	assert_true(session_a.purchase_upgrade(UpgradeCatalog.ID_RIG_LASER_POWER), "autosave_buys_upgrade")
	assert_gt(float(fake.saved_payloads.size()), float(saves_before_upg), "upgrade_purchase_autosaves")

	# Mid-uncommitted strike MUST NOT save torn Aether deduction (even on platform pause!).
	var aether_pre_strike: int = session_a.get_aether_energy()
	var saves_before_strike: int = fake.saved_payloads.size()
	assert_true(session_a.fire_orbital_strike(15), "autosave_strike_starts")
	assert_eq(session_a.get_state(), GameSession.State.ORBITAL_STRIKE, "autosave_in_strike")
	assert_eq(session_a.get_aether_energy(), aether_pre_strike - 15, "autosave_strike_deducted_memory")
	assert_false(session_a.save_progress(), "save_progress_refuses_uncommitted_strike")
	fake.simulate_pause(true)
	await process_frame
	assert_eq(fake.saved_payloads.size(), saves_before_strike, "pause_mid_strike_does_not_save_torn_state")
	fake.simulate_pause(false)
	await process_frame

	# Beat 3 commit + Beat 4 finish DO save safely.
	await _finish_active_strike(session_a)
	await process_frame
	assert_gt(float(fake.saved_payloads.size()), float(saves_before_strike), "strike_commit_autosaves")

	# Fire strikes #2 and #3 to finish Q1 -> enters PERK_DRAFT and autosaves.
	assert_true(session_a.fire_orbital_strike(15), "autosave_strike_2_fires")
	await _finish_active_strike(session_a)
	assert_true(session_a.fire_orbital_strike(15), "autosave_strike_3_fires")
	await _finish_active_strike(session_a)
	await process_frame
	assert_eq(session_a.get_state(), GameSession.State.PERK_DRAFT, "autosave_in_perk_draft")
	var saved_draft_opts: Array[String] = session_a.get_current_draft_options()
	assert_eq(saved_draft_opts.size(), 3, "autosave_draft_has_3_options")
	var saved_aether_before_remount: int = session_a.get_aether_energy()
	var saved_legacy_before_remount: int = session_a.get_legacy_points()
	var saved_rest_before_remount: float = session_a.get_planet_restoration()
	var saved_depl_before_remount: float = session_a.get_nebula_depletion()
	await _unmount_main_session(session_a)

	# Remount fresh GameSession with same FakePlatformBridge -> resumes straight into PERK_DRAFT!
	var session_b: GameSession = await _mount_session(fake)
	assert_not_null(session_b, "autosave_session_b_mounts")
	if session_b == null:
		await _unmount_main_session(null)
		return true
	assert_eq(session_b.get_state(), GameSession.State.PERK_DRAFT, "remount_resumes_perk_draft")
	assert_eq(session_b.get_current_draft_options(), saved_draft_opts, "remount_restores_exact_draft_options")
	assert_eq(session_b.get_aether_energy(), saved_aether_before_remount, "remount_restores_aether")
	assert_eq(session_b.get_legacy_points(), saved_legacy_before_remount, "remount_restores_legacy")
	assert_eq(session_b.get_upgrade_level(UpgradeCatalog.ID_RIG_LASER_POWER), 1, "remount_restores_upgrade_level")
	assert_true(is_equal_approx(session_b.get_planet_restoration(), saved_rest_before_remount), "remount_restores_planet_restoration")
	assert_true(is_equal_approx(session_b.get_nebula_depletion(), saved_depl_before_remount), "remount_restores_nebula_depletion")
	assert_true(session_b.is_turbo_strike_unlocked(), "remount_restores_turbo_unlocked")

	# Pick perk -> enable Turbo Strike -> autosaves BOTH permanent.settings.turbo_strike & cycle.
	assert_true(session_b.select_perk(saved_draft_opts[0]), "remount_selects_saved_perk")
	assert_eq(session_b.get_state(), GameSession.State.STATION_HUB, "remount_enters_station_after_perk")
	session_b.set_turbo_strike_enabled(true)
	assert_true(session_b.is_turbo_strike_enabled(), "remount_enables_turbo")
	assert_true(session_b.get_economy_state().settings_turbo_strike, "remount_syncs_settings_turbo_pref")

	# Trigger deadline -> verify remount routes to STATION_HUB with BlackoutOverlay visible!
	_import_session_overrides(session_b, {"runs_remaining": 0, "quota_paid": 0, "aether_energy": 0})
	assert_true(session_b.save_progress(), "save_deadline_state")
	await _unmount_main_session(session_b)

	var session_c: GameSession = await _mount_session(fake)
	assert_not_null(session_c, "autosave_session_c_mounts")
	if session_c == null:
		await _unmount_main_session(null)
		return true
	assert_eq(session_c.get_state(), GameSession.State.STATION_HUB, "remount_deadline_routes_to_station_hub")
	assert_true(session_c.is_deadline_reached(), "remount_deadline_reached")
	assert_true(session_c.get_station_hub().get_blackout_overlay().visible, "remount_deadline_shows_blackout_overlay")

	# Extra run ad autosaves; Blackout preserves settings_turbo_strike & Strike #3 auto-enables Turbo!
	var saves_before_ad: int = fake.saved_payloads.size()
	assert_true(session_c.request_extra_run_ad(), "autosave_extra_run_ad_ok")
	assert_gt(float(fake.saved_payloads.size()), float(saves_before_ad), "extra_run_ad_autosaves")
	_import_session_overrides(session_c, {"runs_remaining": 0, "quota_paid": 0, "aether_energy": 0})
	var saves_before_bo: int = fake.saved_payloads.size()
	assert_true(session_c.trigger_blackout(), "autosave_blackout_ok")
	assert_gt(float(fake.saved_payloads.size()), float(saves_before_bo), "blackout_autosaves")
	assert_false(session_c.is_turbo_strike_unlocked(), "blackout_relocks_turbo")
	assert_true(session_c.get_economy_state().settings_turbo_strike, "blackout_keeps_turbo_setting")

	session_c.get_station_hub().get_presenter().set_auto_step_enabled(false)
	_import_session_overrides(session_c, {"aether_energy": 45, "quota_index": 1, "quota_paid": 0})
	for _s: int in range(3):
		assert_true(session_c.fire_orbital_strike(15), "reunlock_strike_fires")
		await _finish_active_strike(session_c)
	await _pick_first_perk_if_pending(session_c, false)
	assert_true(session_c.is_turbo_strike_unlocked(), "reunlock_strike_3_unlocks_turbo")
	assert_true(session_c.is_turbo_strike_enabled(), "reunlock_strike_3_auto_applies_saved_turbo_pref")

	# Act 1 Complete save -> remount resumes straight into ACT1_COMPLETE; Endless & New Cycle autosave!
	_import_session_overrides(session_c, {
		"quota_index": 5,
		"quota_paid": 0,
		"aether_energy": 320,
		"endless_mode": false,
		"pending_act1_complete": false,
	})
	assert_true(session_c.fire_orbital_strike(320), "autosave_q5_fires")
	await _finish_active_strike(session_c)
	assert_eq(session_c.get_state(), GameSession.State.ACT1_COMPLETE, "autosave_enters_act1_complete")
	await _unmount_main_session(session_c)

	var session_d: GameSession = await _mount_session(fake)
	assert_not_null(session_d, "autosave_session_d_mounts")
	if session_d != null:
		assert_eq(session_d.get_state(), GameSession.State.ACT1_COMPLETE, "remount_resumes_act1_complete")
		var saves_before_endless: int = fake.saved_payloads.size()
		assert_true(session_d.continue_endless(), "autosave_continue_endless_ok")
		assert_gt(float(fake.saved_payloads.size()), float(saves_before_endless), "endless_autosaves")
		await _pick_first_perk_if_pending(session_d, false)
		_import_session_overrides(session_d, {"pending_act1_complete": true, "endless_mode": false})
		var saves_before_nc: int = fake.saved_payloads.size()
		assert_true(session_d.start_new_cycle(), "autosave_new_cycle_ok")
		assert_gt(float(fake.saved_payloads.size()), float(saves_before_nc), "new_cycle_autosaves")
		# Verify full pause flush triggers save.
		var saves_before_pause: int = fake.saved_payloads.size()
		fake.simulate_pause(true)
		await process_frame
		assert_gt(float(fake.saved_payloads.size()), float(saves_before_pause), "platform_pause_flushes_save")
		fake.simulate_pause(false)
		await process_frame
	await _unmount_main_session(session_d)

	# Portal/fake mode MUST NOT create or modify user://save.json.
	var existed_after: bool = FileAccess.file_exists(default_user_save)
	var bytes_after: PackedByteArray = FileAccess.get_file_as_bytes(default_user_save) if existed_after else PackedByteArray()
	assert_eq(existed_after, existed_before, "fake_bridge_never_writes_user_save_exists")
	assert_eq(bytes_after, bytes_before, "fake_bridge_never_writes_user_save")
	return true


func test_accessibility_settings_live_effects_and_audio_bus() -> bool:
	var fake := FakePlatformBridge.new()
	fake.audio_enabled = true
	var vp: SubViewport = await _mount_viewport_session(fake, Vector2i(1280, 720))
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "access_session_mounts")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var camera: ArenaCamera = arena.get_node_or_null("ArenaCamera") as ArenaCamera
	var rig: MiningRig = arena.get_mining_rig()
	var station: StationHub = session.get_station_hub()
	var presenter: OrbitalStrikePresenter = station.get_presenter()
	var flash := station.get_node_or_null("%ImpactFlash") as ColorRect
	var world_pivot := station.get_node_or_null("%WorldPivot") as Control

	# 1. shake_scale = 0.0 zeroes ArenaCamera shake & OrbitalStrikePresenter shake; 1.0 keeps full shake.
	assert_not_null(camera, "access_arena_camera_present")
	session.set_shake_scale(0.0, false)
	camera.add_trauma(0.95)
	await process_frame
	assert_eq(camera.get_trauma(), 0.0, "shake_scale_0_clears_camera_trauma")
	assert_eq(camera.offset, Vector2.ZERO, "shake_scale_0_zero_camera_offset")
	assert_eq(camera.rotation, 0.0, "shake_scale_0_zero_camera_rot")

	session.set_shake_scale(1.0, false)
	camera.add_trauma(0.95)
	var shake_deadline: int = Time.get_ticks_msec() + 250
	while camera.offset == Vector2.ZERO and Time.get_ticks_msec() < shake_deadline:
		await process_frame
	assert_gt(camera.get_trauma(), 0.1, "shake_scale_1_allows_trauma")
	assert_true(camera.offset != Vector2.ZERO or not is_equal_approx(camera.rotation, 0.0), "shake_scale_1_displaces_camera")

	# 2. OrbitalStrikePresenter shake_scale & reduced_flash (default false keeps peak > 0.2).
	session.set_shake_scale(0.0, false)
	session.set_reduced_flash(true, false)
	presenter.set_auto_step_enabled(false)
	assert_true(presenter.start_strike(0.0, 0.0, 0.05, 0.05, false), "access_strike_reduced_starts")
	presenter.step_sequence(0.62)
	presenter.step_sequence(0.40)
	var reduced_flash_peak: float = flash.modulate.a
	assert_lt(reduced_flash_peak, 0.2, "reduced_flash_lowers_impact_flash_below_0_2")
	assert_gt(reduced_flash_peak, 0.0, "reduced_flash_stays_visibly_subtle")
	var hs_wait: int = Time.get_ticks_msec() + 250
	while presenter.is_hitstop_active() and Time.get_ticks_msec() < hs_wait:
		await process_frame
	presenter.step_sequence(0.10)
	assert_eq(world_pivot.position, Vector2.ZERO, "shake_scale_0_zero_strike_pivot_offset")
	assert_eq(world_pivot.rotation, 0.0, "shake_scale_0_zero_strike_pivot_rot")
	presenter.cancel_strike()

	# Restoring default reduced_flash=false & shake_scale=1.0 restores full flash (> 0.2) & shake.
	session.set_shake_scale(1.0, false)
	session.set_reduced_flash(false, false)
	assert_true(presenter.start_strike(0.0, 0.0, 0.05, 0.05, false), "access_strike_full_starts")
	presenter.step_sequence(0.62)
	presenter.step_sequence(0.40)
	assert_gt(flash.modulate.a, 0.2, "default_flash_peak_above_0_2")
	presenter.cancel_strike()

	# 3. MiningRig & StarCrystal (live + newly spawned) respect reduced_flash.
	session.set_reduced_flash(true, false)
	assert_true(rig.reduced_flash, "rig_receives_reduced_flash")
	var existing_crystal: StarCrystal = arena.get_first_crystal()
	assert_not_null(existing_crystal, "access_existing_crystal_present")
	assert_true(existing_crystal != null and existing_crystal.reduced_flash, "live_crystal_receives_reduced_flash")
	var spawned_crystal: StarCrystal = arena.spawn_crystal_at(Vector2(180.0, 0.0), 40.0, 3)
	assert_true(spawned_crystal.reduced_flash, "new_crystal_inherits_reduced_flash")

	# Measure crystal hit flash peak color delta under reduced_flash=true vs false.
	var outer_body := spawned_crystal.get_node_or_null("CrystalVisual/OuterBody") as Polygon2D
	var crystal_base_color: Color = outer_body.color if outer_body != null else Color.WHITE
	spawned_crystal.apply_damage(1.0)
	await process_frame
	var reduced_delta: float = absf(outer_body.color.r - crystal_base_color.r) + absf(outer_body.color.g - crystal_base_color.g) + absf(outer_body.color.b - crystal_base_color.b)
	session.set_reduced_flash(false, false)
	assert_false(spawned_crystal.reduced_flash, "crystal_updates_when_reduced_flash_cleared")
	spawned_crystal.apply_damage(1.0)
	await process_frame
	var normal_delta: float = absf(outer_body.color.r - crystal_base_color.r) + absf(outer_body.color.g - crystal_base_color.g) + absf(outer_body.color.b - crystal_base_color.b)
	assert_lt(reduced_delta, normal_delta, "crystal_reduced_flash_softer_than_normal")

	# 4. master_volume & muted drive AudioServer bus 0 cleanly (-80.0 floor, zero effects, exit restores).
	if AudioServer.get_bus_count() > 0:
		assert_eq(AudioServer.get_bus_effect_count(0), 0, "audio_bus_has_zero_effects_web_sample_safe")
		session.set_master_volume(0.0, false)
		var db_zero: float = AudioServer.get_bus_volume_db(0)
		assert_true(is_finite(db_zero), "volume_zero_db_is_finite")
		assert_eq(db_zero, -80.0, "volume_zero_db_floor_minus_80")
		assert_true(session.is_audio_suppressed(), "volume_zero_suppresses_audio")
		assert_true(AudioServer.is_bus_mute(0), "volume_zero_mutes_bus_0")

		session.set_master_volume(0.5, false)
		assert_false(session.is_audio_suppressed(), "volume_half_unmutes_when_not_muted")
		assert_false(AudioServer.is_bus_mute(0), "bus_0_unmuted_at_half_volume")
		assert_true(is_equal_approx(AudioServer.get_bus_volume_db(0), linear_to_db(0.5)), "bus_0_db_matches_linear_half")

		session.set_muted(true, false)
		assert_true(session.is_audio_suppressed(), "muted_true_suppresses_audio")
		assert_true(AudioServer.is_bus_mute(0), "muted_true_mutes_bus_0")

		# Portal mute / ad active cooperate without losing player mute setting.
		session.set_muted(false, false)
		fake.simulate_audio_enabled(false)
		assert_true(session.is_audio_suppressed(), "portal_mute_suppresses_audio")
		fake.simulate_audio_enabled(true)
		assert_false(session.is_audio_suppressed(), "portal_unmute_restores_audio")
		fake.simulate_ad_state("opened", "rewarded")
		assert_true(session.is_audio_suppressed(), "ad_active_suppresses_audio")
		fake.simulate_ad_state("closed", "rewarded")
		assert_false(session.is_audio_suppressed(), "ad_close_restores_audio")
		fake.simulate_pause(true)
		assert_true(session.is_audio_suppressed(), "platform_pause_suppresses_audio")
		assert_true(AudioServer.is_bus_mute(0), "platform_pause_mutes_bus_0")
		fake.simulate_pause(false)
		assert_false(session.is_audio_suppressed(), "platform_resume_restores_audio")

		# Persist=true triggers save_progress().
		var saves_before: int = fake.saved_payloads.size()
		session.set_master_volume(0.7, true)
		session.set_muted(true, true)
		assert_gt(float(fake.saved_payloads.size()), float(saves_before), "settings_persist_saves")

	presenter.set_auto_step_enabled(true)
	await _unmount_viewport_session(vp)
	if AudioServer.get_bus_count() > 0:
		assert_eq(AudioServer.get_bus_volume_db(0), 0.0, "exit_tree_restores_bus_0_db")
		assert_false(AudioServer.is_bus_mute(0), "exit_tree_restores_bus_0_unmuted")
	return true


func test_settings_overlay_ui_zero_esc_pause_and_turbo_sync() -> bool:
	var fake := FakePlatformBridge.new()
	fake.device_type = "mobile"
	fake.audio_enabled = true
	var vp: SubViewport = await _mount_viewport_session(fake, Vector2i(1280, 720))
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "settings_ui_session_mounts")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	var hud: SiphonRunHud = session.get_hud()
	var station: StationHub = session.get_station_hub()
	var toast: NarrativeToast = session.get_narrative_toast()
	var arena: SiphonRunArena = session.get_arena()
	var rig: MiningRig = arena.get_mining_rig()
	var overlay: SettingsOverlay = session.get_settings_overlay()
	assert_not_null(overlay, "main_scene_has_settings_overlay")
	if overlay == null:
		await _unmount_viewport_session(vp)
		return true

	# Layer ordering & entry buttons.
	assert_eq(overlay.layer, 11, "settings_overlay_layer_11")
	assert_gt(float(overlay.layer), float(hud.layer), "settings_layer_above_hud_10")
	assert_false(overlay.is_overlay_visible(), "settings_hidden_initially")
	assert_not_null(hud.get_settings_button(), "hud_has_settings_button")
	assert_not_null(station.get_settings_button(), "station_has_settings_button")

	# Mobile touch on HUD SettingsButton opens Settings without steering MiningRig,
	# pauses timer, stops gameplay, hides NarrativeToast without resetting its remaining time,
	# and MUST NOT show PAUSED portal banner!
	assert_true(toast.is_toast_visible(), "toast_visible_before_settings_open")
	toast.step_timer(1.25)
	var toast_beat_before_settings: String = toast.get_active_beat_id()
	var stop_before: int = fake.gameplay_stop_count
	var start_before: int = fake.gameplay_start_count
	var pause_overlay := hud.get_hud_root().get_node_or_null("%PauseOverlay") as Control
	# Start holding mobile Boost BEFORE opening Settings, then verify opening Settings clears it immediately
	# and disables HUD buttons without showing PauseOverlay.
	var boost_events: Array[bool] = []
	var vent_count: Array[int] = [0]
	var boost_spy: Callable = func(held: bool) -> void: boost_events.append(held)
	var vent_spy: Callable = func() -> void: vent_count[0] += 1
	hud.boost_held_changed.connect(boost_spy)
	hud.heat_vent_requested.connect(vent_spy)
	var boost_center: Vector2 = hud.get_boost_button().get_global_rect().get_center()
	var vent_center: Vector2 = hud.get_vent_button().get_global_rect().get_center()
	var boost_hold := InputEventScreenTouch.new()
	boost_hold.index = 2
	boost_hold.pressed = true
	boost_hold.position = boost_center
	vp.push_input(boost_hold)
	await physics_frame
	assert_true(boost_events.size() > 0 and boost_events[boost_events.size() - 1], "mobile_boost_active_before_settings")
	boost_events.clear()

	var pos_before_touch: Vector2 = rig.global_position
	var set_btn_center: Vector2 = hud.get_settings_button().get_global_rect().get_center()
	var touch_down := InputEventScreenTouch.new()
	touch_down.index = 0
	touch_down.pressed = true
	touch_down.position = set_btn_center
	vp.push_input(touch_down)
	for _i: int in range(6):
		await physics_frame
	var touch_up := InputEventScreenTouch.new()
	touch_up.index = 0
	touch_up.pressed = false
	touch_up.position = set_btn_center
	vp.push_input(touch_up)
	await physics_frame
	await process_frame
	assert_lt(rig.global_position.distance_to(pos_before_touch), 1.0, "mobile_touch_on_set_button_does_not_steer_rig")
	assert_true(session.is_settings_open(), "hud_set_opens_settings")
	assert_true(overlay.is_overlay_visible(), "settings_overlay_visible_when_open")
	assert_false(toast.is_toast_visible(), "settings_hides_narrative_toast")
	var toast_remaining_at_open: float = toast.get_remaining_sec()
	assert_gt(toast_remaining_at_open, 0.5, "toast_has_remaining_time_while_settings_open")
	assert_lt(toast_remaining_at_open, NarrativeToast.DISPLAY_DURATION_SEC - 1.0, "toast_remaining_not_reset_on_open")
	toast.step_timer(2.0)
	assert_true(is_equal_approx(toast.get_remaining_sec(), toast_remaining_at_open), "toast_timer_frozen_while_settings_open")
	assert_false(pause_overlay.visible, "settings_does_not_show_portal_paused_banner")
	assert_true(boost_events.has(false) and not boost_events.has(true), "settings_open_clears_held_mobile_boost")
	assert_true(hud.get_warp_button().disabled, "settings_disables_hud_warp_button")
	assert_true(hud.get_settings_button().disabled, "settings_disables_hud_settings_button")
	assert_true(hud.get_boost_button().disabled, "settings_disables_hud_boost_button")
	assert_true(hud.get_vent_button().disabled, "settings_disables_hud_vent_button")
	# Touching inside BoostButton and VentButton rects while Settings is open must NOT fire boost/vent
	# and must NOT be swallowed before Layer 11 SettingsOverlay.
	boost_events.clear()
	vent_count[0] = 0
	var overlay_center := overlay.get_overlay_root().get_node_or_null("CenterWrap") as Control
	var overlay_hits: Array[Vector2] = []
	var overlay_spy: Callable = func(ev: InputEvent) -> void:
		if ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed:
			overlay_hits.append((ev as InputEventScreenTouch).position)
		elif ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			overlay_hits.append((ev as InputEventMouseButton).position)
	assert_not_null(overlay_center, "settings_center_wrap_present")
	if overlay_center != null:
		overlay_center.gui_input.connect(overlay_spy)
	for probe_pos: Vector2 in [boost_center, vent_center]:
		var p_down := InputEventScreenTouch.new()
		p_down.index = 3
		p_down.pressed = true
		p_down.position = probe_pos
		vp.push_input(p_down)
		var p_up := InputEventScreenTouch.new()
		p_up.index = 3
		p_up.pressed = false
		p_up.position = probe_pos
		vp.push_input(p_up)
	await process_frame
	assert_eq(boost_events.size(), 0, "settings_blocks_boost_touch_emissions")
	assert_eq(vent_count[0], 0, "settings_blocks_vent_touch_emissions")
	assert_eq(overlay_hits.size(), 2, "settings_overlay_receives_touches_over_boost_and_vent")
	if overlay_center != null:
		overlay_center.gui_input.disconnect(overlay_spy)
	hud.boost_held_changed.disconnect(boost_spy)
	hud.heat_vent_requested.disconnect(vent_spy)
	assert_eq(fake.gameplay_stop_count, stop_before + 1, "settings_open_in_run_notifies_gameplay_stop")
	var time_before_open: float = arena.get_time_remaining()
	for _i: int in range(6):
		await physics_frame
	assert_eq(arena.get_time_remaining(), time_before_open, "settings_pauses_siphon_run_timer")
	assert_eq(vp.gui_get_focus_owner(), overlay.get_close_button(), "settings_focuses_close_button")
	assert_eq(_has_clean_visible_copy(overlay.get_overlay_root()), 0, "settings_clean_copy_no_esc_emoji_credits")
	assert_true(overlay.get_turbo_button().disabled, "settings_turbo_locked_before_3_strikes")
	assert_true(overlay.get_turbo_button().text.contains("0/3"), "settings_turbo_shows_0_of_3")

	# Exercise live UI controls inside SettingsOverlay:
	# 1) Keyboard/gamepad slider adjustment (no drag_started) persists immediately.
	var saves_before_kbd: int = fake.saved_payloads.size()
	overlay.get_shake_slider().value = 0.45
	await process_frame
	assert_true(is_equal_approx(session.get_economy_state().settings_shake_scale, 0.45), "ui_kbd_shake_updates_economy")
	assert_eq(fake.saved_payloads.size(), saves_before_kbd + 1, "ui_kbd_shake_persists_immediately")

	# 2) Pointer drag (drag_started -> value_changed -> drag_ended(true)) batches save to drag_ended(true).
	var saves_before_drag: int = fake.saved_payloads.size()
	overlay.get_shake_slider().drag_started.emit()
	overlay.get_shake_slider().value = 0.25
	assert_eq(fake.saved_payloads.size(), saves_before_drag, "ui_pointer_drag_defers_save_mid_drag")
	overlay.get_shake_slider().drag_ended.emit(true)
	assert_eq(fake.saved_payloads.size(), saves_before_drag + 1, "ui_pointer_drag_saves_on_drag_ended")

	var saves_before_ui: int = fake.saved_payloads.size()
	overlay.get_flash_button().pressed.emit()
	overlay.get_volume_slider().drag_started.emit()
	overlay.get_volume_slider().value = 0.5
	assert_eq(fake.saved_payloads.size(), saves_before_ui + 1, "ui_vol_drag_defers_save_mid_drag")
	overlay.get_volume_slider().drag_ended.emit(true)
	overlay.get_mute_button().pressed.emit()
	await process_frame
	assert_true(is_equal_approx(session.get_economy_state().settings_shake_scale, 0.25), "ui_shake_slider_updates_economy")
	assert_true(session.get_economy_state().settings_reduced_flash, "ui_flash_button_enables_reduced_flash")
	assert_true(is_equal_approx(session.get_economy_state().settings_master_volume, 0.5), "ui_volume_slider_updates_economy")
	assert_true(session.get_economy_state().settings_muted, "ui_mute_button_mutes")
	assert_gt(float(fake.saved_payloads.size()), float(saves_before_ui), "ui_settings_changes_persist")

	# 3) Leave volume dirty mid-drag, then trigger platform pause:
	# pause flushes save AND clears _settings_dirty; sliders ignore edits while suspended!
	var saves_before_dirty_pause: int = fake.saved_payloads.size()
	overlay.get_volume_slider().drag_started.emit()
	overlay.get_volume_slider().value = 0.35
	assert_eq(fake.saved_payloads.size(), saves_before_dirty_pause, "ui_dirty_vol_drag_not_saved_yet")
	fake.simulate_pause(true)
	await process_frame
	assert_eq(fake.saved_payloads.size(), saves_before_dirty_pause + 1, "pause_flushes_dirty_settings_once")
	assert_true(pause_overlay.visible, "platform_pause_shows_pause_overlay_over_settings")
	assert_false(overlay.is_overlay_visible(), "platform_pause_hides_settings_overlay_temporarily")
	assert_true(session.is_settings_open(), "platform_pause_keeps_settings_open_flag")
	overlay.get_shake_slider().value = 0.9
	overlay.get_shake_slider().drag_ended.emit(true)
	overlay.get_volume_slider().value = 0.95
	overlay.get_volume_slider().drag_ended.emit(true)
	assert_true(is_equal_approx(session.get_economy_state().settings_shake_scale, 0.25), "suspended_shake_slider_ignored")
	assert_true(is_equal_approx(session.get_economy_state().settings_master_volume, 0.35), "suspended_volume_slider_ignored")
	fake.simulate_pause(false)
	await process_frame
	assert_false(pause_overlay.visible, "platform_resume_hides_pause_overlay")
	assert_true(overlay.is_overlay_visible(), "platform_resume_restores_settings_overlay")
	assert_eq(arena.get_time_remaining(), time_before_open, "platform_resume_still_paused_by_settings")

	# 4) import_save_snapshot while SettingsOverlay is open syncs slider/toggle controls immediately.
	var snap_open: Dictionary = session.export_save_snapshot()
	snap_open["permanent"]["settings"]["shake_scale"] = 0.25
	snap_open["permanent"]["settings"]["master_volume"] = 0.70
	snap_open["permanent"]["settings"]["muted"] = false
	assert_true(session.import_save_snapshot(snap_open), "import_while_settings_open_succeeds")
	assert_true(is_equal_approx(overlay.get_volume_slider().value, 0.70), "import_syncs_open_volume_slider")
	assert_eq(overlay.get_mute_button().text, "ON", "import_syncs_open_mute_button")

	# Ad open/close takes precedence over SettingsOverlay identically!
	fake.simulate_ad_state("opened", "rewarded")
	await process_frame
	assert_false(overlay.is_overlay_visible(), "ad_hides_settings_overlay_temporarily")
	fake.simulate_ad_state("closed", "rewarded")
	await process_frame
	assert_true(overlay.is_overlay_visible(), "ad_close_restores_settings_overlay")

	# Close via UI CLOSE button -> resumes run timer, NarrativeToast remaining time & gameplay_start,
	# and does NOT perform a redundant save after pause already flushed dirty settings!
	var saves_before_close: int = fake.saved_payloads.size()
	overlay.get_close_button().pressed.emit()
	await process_frame
	assert_false(session.is_settings_open(), "close_button_closes_settings")
	assert_false(overlay.is_overlay_visible(), "close_button_hides_overlay")
	assert_eq(fake.saved_payloads.size(), saves_before_close, "close_does_not_redundant_save_after_pause_flush")
	assert_true(toast.is_toast_visible(), "settings_close_resumes_active_toast")
	assert_eq(toast.get_active_beat_id(), toast_beat_before_settings, "settings_close_preserves_toast_beat")
	assert_le(toast.get_remaining_sec(), toast_remaining_at_open + 0.001, "settings_close_did_not_reset_toast_remaining")
	assert_gt(toast.get_remaining_sec(), toast_remaining_at_open - 0.5, "settings_close_resumes_toast_remaining")
	# Closed sliders must ignore stray programmatic changes.
	overlay.get_shake_slider().value = 0.85
	overlay.get_volume_slider().value = 0.15
	assert_true(is_equal_approx(session.get_economy_state().settings_shake_scale, 0.25), "closed_shake_slider_ignored")
	assert_true(is_equal_approx(session.get_economy_state().settings_master_volume, 0.70), "closed_volume_slider_ignored")
	assert_eq(fake.gameplay_start_count, start_before + 1, "settings_close_in_run_notifies_gameplay_start")
	for _i: int in range(4):
		await physics_frame
	assert_lt(arena.get_time_remaining(), time_before_open, "settings_close_resumes_run_timer")

	# StationHub cooperation: UpgradePanel preserved, underlying buttons disabled, focus restored,
	# Turbo Strike two-way synced after unlock, and blocked during ORBITAL_STRIKE!
	session.request_manual_warp()
	await process_frame
	_import_session_overrides(session, {
		"aether_energy": 60,
		"strikes_fired_count": 3,
		"turbo_strike_unlocked": true,
		"turbo_strike_enabled": false,
	})
	station.open_upgrade_panel()
	await process_frame
	var focus_before_station_set: Control = vp.gui_get_focus_owner()
	station.get_settings_button().pressed.emit()
	await process_frame
	assert_true(session.is_settings_open(), "station_set_opens_settings")
	assert_true(station.get_upgrade_panel().visible, "settings_preserves_open_upgrade_panel")
	assert_true(station.get_launch_run_button().disabled, "settings_disables_station_launch")
	assert_true(station.get_upgrades_button().disabled, "settings_disables_station_upgrades")
	assert_false(overlay.get_turbo_button().disabled, "settings_turbo_unlocked_after_3")
	overlay.get_turbo_button().pressed.emit()
	await process_frame
	assert_true(session.is_turbo_strike_enabled(), "settings_turbo_toggle_enables_turbo")
	assert_true(session.get_economy_state().settings_turbo_strike, "settings_turbo_toggle_persists_pref")
	assert_true(station.get_turbo_toggle_button().text.contains("ON"), "station_turbo_button_synced_on")
	overlay.get_close_button().pressed.emit()
	await process_frame
	assert_eq(vp.gui_get_focus_owner(), focus_before_station_set, "settings_close_restores_previous_station_focus")
	assert_false(station.get_launch_run_button().disabled, "settings_close_reenables_station_launch")
	station.close_upgrade_panel(false)

	# Flip StationHub Turbo button OFF -> Settings reflects OFF when reopened.
	station.get_turbo_toggle_button().toggled.emit(false)
	await process_frame
	assert_false(session.is_turbo_strike_enabled(), "station_turbo_turns_off")
	station.get_settings_button().pressed.emit()
	await process_frame
	assert_true(overlay.get_turbo_button().text.contains("OFF"), "settings_turbo_synced_off")
	overlay.get_close_button().pressed.emit()
	await process_frame

	# Blocked during ORBITAL_STRIKE.
	station.get_presenter().set_auto_step_enabled(false)
	assert_true(session.fire_orbital_strike(15), "settings_strike_guard_fires")
	assert_true(station.get_settings_button().disabled, "station_set_disabled_during_strike")
	assert_false(session.open_settings(), "open_settings_blocked_during_strike")
	await _finish_active_strike(session)
	station.get_presenter().set_auto_step_enabled(true)

	# Works cleanly during PERK_DRAFT & ACT1_COMPLETE too (without loosening set_turbo_strike_enabled guards).
	_import_session_overrides(session, {
		"pending_perk_drafts": 1,
		"current_draft_options": [PerkCatalog.ID_CRYSTAL_FOREST, PerkCatalog.ID_ION_AURORA, PerkCatalog.ID_SHOCKWAVE_VENT] as Array[String],
	})
	await process_frame
	assert_eq(session.get_state(), GameSession.State.PERK_DRAFT, "settings_in_perk_draft")
	assert_false(station.get_settings_button().disabled, "settings_button_available_in_perk_draft")
	station.get_settings_button().pressed.emit()
	await process_frame
	assert_true(session.is_settings_open(), "settings_opens_over_perk_draft")
	assert_true(station.get_perk_draft_overlay().visible, "perk_draft_preserved_under_settings")
	overlay.get_close_button().pressed.emit()
	await process_frame
	assert_false(session.is_settings_open(), "settings_closes_back_to_perk_draft")

	await _unmount_viewport_session(vp)
	return true


func test_defensive_save_schema_and_import_snapshot_sync() -> bool:
	var econ := EconomyState.new()
	econ.aether_energy = 77
	econ.legacy_points = 5
	econ.quota_index = 2
	var baseline: Dictionary = econ.to_save_dict()

	# Unknown newer schema_version must be rejected cleanly without mutating state.
	var bad_ver: Dictionary = baseline.duplicate(true)
	bad_ver["schema_version"] = EconomyState.SAVE_SCHEMA_VERSION + 1
	assert_false(econ.from_save_dict(bad_ver), "save_rejects_newer_schema_version")
	assert_eq(econ.aether_energy, 77, "save_reject_keeps_aether")
	assert_eq(econ.quota_index, 2, "save_reject_keeps_quota_index")

	# Non-Dictionary cycle / permanent sections must be rejected cleanly without mutating state.
	var bad_cycle := {"schema_version": 1, "cycle": "corrupt", "permanent": {}}
	assert_false(econ.from_save_dict(bad_cycle), "save_rejects_non_dict_cycle")
	assert_eq(econ.aether_energy, 77, "save_bad_cycle_keeps_aether")

	var bad_perm := {"schema_version": 1, "cycle": {}, "permanent": 42}
	assert_false(econ.from_save_dict(bad_perm), "save_rejects_non_dict_permanent")
	assert_eq(econ.legacy_points, 5, "save_bad_perm_keeps_legacy")

	# Bad numeric types fall back safely without throwing or corrupting state.
	var bad_types: Dictionary = baseline.duplicate(true)
	bad_types["cycle"]["quota_index"] = "oops"
	bad_types["cycle"]["aether_energy"] = []
	bad_types["cycle"]["planet_restoration"] = "nan"
	bad_types["permanent"]["legacy_points"] = {}
	assert_true(econ.from_save_dict(bad_types), "save_loads_tolerating_bad_field_types")
	assert_eq(econ.quota_index, 1, "save_bad_quota_index_defaults_1")
	assert_eq(econ.aether_energy, 0, "save_bad_aether_defaults_0")
	assert_eq(econ.planet_restoration, 0.0, "save_bad_restoration_defaults_0")
	assert_eq(econ.legacy_points, 0, "save_bad_legacy_defaults_0")

	# Peak best_restoration_pct updates on Orbital Strike commit (before Blackout) AND import_save_snapshot syncs arena & station UI.
	var fake := FakePlatformBridge.new()
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "import_sync_session_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true
	session.request_manual_warp()
	await process_frame

	var valid_snap: Dictionary = session.export_save_snapshot()
	valid_snap["cycle"]["aether_energy"] = 60
	valid_snap["cycle"]["quota_index"] = 2
	valid_snap["cycle"]["quota_target"] = 90
	valid_snap["cycle"]["quota_paid"] = 20
	valid_snap["cycle"]["runs_remaining"] = 2
	valid_snap["cycle"]["strikes_fired_count"] = 3
	valid_snap["cycle"]["turbo_strike_unlocked"] = true
	valid_snap["cycle"]["planet_restoration"] = 0.15
	valid_snap["cycle"]["nebula_depletion"] = 0.18
	valid_snap["permanent"]["legacy_points"] = 4
	valid_snap["permanent"]["best_restoration_pct"] = 0.10
	assert_true(session.import_save_snapshot(valid_snap), "session_import_valid_snapshot")
	var station: StationHub = session.get_station_hub()
	assert_true(is_equal_approx(session.get_arena().get_nebula_depletion(), 0.18), "import_syncs_arena_nebula_depletion")
	assert_true(station.get_aether_text().contains("60"), "import_syncs_station_aether")
	assert_true(station.get_legacy_text().contains("4"), "import_syncs_station_legacy")
	assert_true(station.get_quota_text().contains("Q2: 20/90"), "import_syncs_station_quota")
	assert_true(station.get_progress_text().contains("EARTH 15.0%"), "import_syncs_station_progress")
	assert_true(station.get_strikes_label().text.contains("3"), "import_syncs_station_strikes")

	# Rejecting invalid snapshot in GameSession leaves current state untouched.
	assert_false(session.import_save_snapshot({"schema_version": 99, "cycle": {}, "permanent": {}}), "session_rejects_bad_snapshot")
	assert_eq(session.get_aether_energy(), 60, "session_bad_snapshot_preserves_aether")

	# Fire one strike -> pre-Blackout snapshot must immediately record new peak best_restoration_pct!
	assert_true(session.fire_orbital_strike(15), "peak_rest_strike_fires")
	await _finish_active_strike(session)
	await process_frame
	var after_snap: Dictionary = session.export_save_snapshot()
	var recorded_best: float = float(after_snap["permanent"]["best_restoration_pct"])
	assert_gt(recorded_best, 0.15, "pre_blackout_snapshot_records_peak_restoration")
	assert_true(is_equal_approx(recorded_best, session.get_planet_restoration()), "peak_restoration_matches_current")

	await _unmount_main_session(session)
	return true


func test_ad_state_pause_and_audio_isolation() -> bool:
	var fake := FakePlatformBridge.new()
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "ad_isolation_session_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	fake.lifecycle_events.clear()
	assert_false(session.is_ad_active(), "ad_inactive_initially")
	assert_false(session.is_audio_suppressed(), "audio_not_suppressed_initially")

	# Ad opened during Siphon Run pauses arena, suppresses audio, mutes Master bus, stops gameplay.
	fake.simulate_ad_state("opened", "rewarded")
	await process_frame
	assert_true(session.is_ad_active(), "ad_active_on_opened")
	assert_false(session.is_platform_paused(), "ad_does_not_clobber_platform_paused")
	assert_true(session.is_audio_suppressed(), "ad_suppresses_audio")
	if AudioServer.get_bus_count() > 0:
		assert_true(AudioServer.is_bus_mute(0), "ad_open_mutes_master_bus")
	assert_true(session.get_arena().is_paused(), "ad_pauses_arena")
	assert_eq(fake.lifecycle_events, ["gameplay_stop"] as Array[String], "ad_open_stops_gameplay")

	# Rewarded callback MUST keep game paused and audio muted until "closed" arrives!
	fake.simulate_ad_state("rewarded", "rewarded")
	await process_frame
	assert_true(session.is_ad_active(), "ad_stays_active_on_rewarded_before_closed")
	assert_true(session.is_audio_suppressed(), "audio_stays_suppressed_on_rewarded")
	if AudioServer.get_bus_count() > 0:
		assert_true(AudioServer.is_bus_mute(0), "master_bus_stays_muted_on_rewarded")
	assert_true(session.get_arena().is_paused(), "arena_stays_paused_on_rewarded")

	# Ad closed restores arena, audio, Master bus mute, and gameplay_start.
	fake.simulate_ad_state("closed", "rewarded")
	await process_frame
	assert_false(session.is_ad_active(), "ad_inactive_on_closed")
	assert_false(session.is_audio_suppressed(), "audio_restored_after_ad_closed")
	if AudioServer.get_bus_count() > 0:
		assert_false(AudioServer.is_bus_mute(0), "master_bus_unmuted_after_ad_closed")
	assert_false(session.get_arena().is_paused(), "arena_resumed_after_ad_closed")
	assert_eq(fake.lifecycle_events, ["gameplay_stop", "gameplay_start"] as Array[String], "ad_close_resumes_gameplay")

	# Portal audio_enabled_changed(false) mutes Master bus even outside ads; unmuting restores it.
	fake.simulate_audio_enabled(false)
	await process_frame
	assert_true(session.is_audio_suppressed(), "portal_audio_off_suppresses_audio")
	if AudioServer.get_bus_count() > 0:
		assert_true(AudioServer.is_bus_mute(0), "portal_audio_off_mutes_master_bus")
	fake.simulate_ad_state("opened", "rewarded")
	fake.simulate_ad_state("closed", "rewarded")
	await process_frame
	assert_true(session.is_audio_suppressed(), "audio_stays_suppressed_after_ad_when_portal_muted")
	if AudioServer.get_bus_count() > 0:
		assert_true(AudioServer.is_bus_mute(0), "master_bus_stays_muted_after_ad_when_portal_muted")
	fake.simulate_audio_enabled(true)
	await process_frame
	assert_false(session.is_audio_suppressed(), "portal_audio_on_restores_audio")
	if AudioServer.get_bus_count() > 0:
		assert_false(AudioServer.is_bus_mute(0), "portal_audio_on_unmutes_master_bus")

	# Ad failed restores arena, audio, and gameplay_start when platform is not paused.
	fake.simulate_ad_state("opened", "rewarded")
	fake.simulate_ad_state("failed", "rewarded")
	await process_frame
	assert_false(session.is_ad_active(), "ad_inactive_on_failed")
	assert_false(session.is_audio_suppressed(), "audio_restored_after_ad_failed")
	assert_false(session.get_arena().is_paused(), "arena_resumed_after_ad_failed")

	# Overlapping platform pause + ad: closing ad MUST keep game paused until platform resumes.
	fake.simulate_pause(true)
	await process_frame
	fake.simulate_ad_state("opened", "interstitial")
	await process_frame
	fake.simulate_ad_state("closed", "interstitial")
	await process_frame
	assert_false(session.is_ad_active(), "interstitial_cleared_after_close")
	assert_true(session.is_platform_paused(), "platform_pause_remains_true_after_ad_close")
	assert_true(session.get_arena().is_paused(), "arena_stays_paused_while_platform_paused")

	fake.simulate_pause(false)
	await process_frame
	assert_false(session.get_arena().is_paused(), "arena_resumes_once_both_pause_and_ad_clear")

	# Also verify "cancelled" clears _ad_active cleanly.
	fake.simulate_ad_state("opened", "rewarded")
	fake.simulate_ad_state("cancelled", "rewarded")
	await process_frame
	assert_false(session.is_ad_active(), "ad_inactive_on_cancelled")

	await _unmount_main_session(session)
	return true


func test_earth_quota_3_run_cycle_partial_strikes_and_legacy_payout() -> bool:
	var fake := FakePlatformBridge.new()
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "quota_session_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	var quota_completed: Array[Dictionary] = []
	session.quota_paid_completed.connect(
		func(q_idx: int, legacy_gained: int) -> void:
			quota_completed.append({"quota_index": q_idx, "legacy_gained": legacy_gained})
	)

	assert_eq(session.get_quota_index(), 1, "quota_starts_at_1")
	assert_eq(session.get_quota_target(), 45, "quota_1_target_45")
	assert_eq(session.get_quota_paid(), 0, "quota_starts_paid_0")
	assert_eq(session.get_runs_remaining(), 3, "quota_starts_3_runs")
	assert_eq(session.get_legacy_points(), 0, "legacy_starts_0")

	# Restarting mid-run must NOT burn a run (decrement happens on run completion).
	session.start_siphon_run(35.0)
	await process_frame
	assert_eq(session.get_runs_remaining(), 3, "restart_mid_run_does_not_burn_run")

	var arena: SiphonRunArena = session.get_arena()
	# Run 1 finishes with 30 Shards -> runs_remaining 3 -> 2.
	arena.add_star_shards(30)
	session.request_manual_warp()
	await process_frame
	assert_eq(session.get_runs_remaining(), 2, "run1_finish_decrements_runs_to_2")
	assert_true(session.fire_orbital_strike(), "quota_partial_strike_1")
	await _finish_active_strike(session)
	await process_frame
	assert_eq(session.get_quota_paid(), 15, "quota_paid_15_after_strike_1")
	assert_eq(session.get_runs_remaining(), 2, "partial_strike_keeps_runs_2")

	# Run 2 finishes with 25 Shards -> runs_remaining 2 -> 1, Aether 15+25=40.
	session.start_siphon_run()
	await process_frame
	arena.add_star_shards(25)
	session.request_manual_warp()
	await process_frame
	assert_eq(session.get_runs_remaining(), 1, "run2_finish_decrements_runs_to_1")
	assert_true(session.fire_orbital_strike(25), "quota_partial_strike_25")
	await _finish_active_strike(session)
	await process_frame
	assert_eq(session.get_quota_paid(), 40, "quota_paid_40_remaining_5")
	assert_eq(session.get_orbital_strike_cost(), 5, "quota_caps_default_strike_cost_to_5")
	assert_eq(session.get_aether_energy(), 15, "quota_has_15_aether_left")

	# Run 3 finishes with 0 Shards -> runs_remaining 1 -> 0 (deadline reached, NO auto-wipe!).
	session.start_siphon_run()
	await process_frame
	session.request_manual_warp()
	await process_frame
	assert_eq(session.get_runs_remaining(), 0, "run3_finish_decrements_runs_to_0")
	assert_true(session.is_deadline_reached(), "quota_deadline_reached_at_0_runs")
	assert_eq(session.get_aether_energy(), 15, "quota_deadline_does_not_auto_wipe_aether")
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "quota_deadline_stays_in_station_hub")

	# Launching a new run while at deadline must be blocked!
	session.start_siphon_run()
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "quota_deadline_blocks_new_run")

	# Capped final strike spends ONLY 5 Aether (not 15!), completes Quota 1, awards +1 Legacy, resets runs=3.
	assert_true(session.fire_orbital_strike(), "quota_capped_finishing_strike_fires")
	assert_eq(session.get_aether_energy(), 10, "quota_capped_strike_spends_exact_5_keeps_10")
	await _finish_active_strike(session)
	await process_frame
	assert_eq(session.get_state(), GameSession.State.PERK_DRAFT, "quota_1_opens_perk_draft_after_beat4")
	_pick_first_perk_if_pending(session)
	await process_frame
	assert_eq(session.get_quota_index(), 2, "quota_advanced_to_2")
	assert_eq(session.get_quota_target(), 90, "quota_2_target_90")
	assert_eq(session.get_quota_paid(), 0, "quota_2_paid_starts_0")
	assert_eq(session.get_runs_remaining(), 3, "quota_completion_resets_runs_to_3")
	assert_false(session.is_deadline_reached(), "quota_completion_clears_deadline")
	assert_eq(session.get_legacy_points(), 1, "quota_1_awards_1_legacy_point")
	assert_eq(quota_completed.size(), 1, "quota_1_emits_quota_paid_completed")
	if quota_completed.size() == 1:
		assert_eq(int(quota_completed[0]["quota_index"]), 1, "quota_1_event_index")
		assert_eq(int(quota_completed[0]["legacy_gained"]), 1, "quota_1_event_legacy")

	# Test multiple quota completion math & Act 1 totals (Q1..Q5 -> 37.5% Earth, 45.0% Nebula, 12 Legacy).
	var act1 := EconomyState.new()
	var total_completions: Array[Dictionary] = []
	for q_target: int in [45, 90, 150, 225, 320]:
		act1.aether_energy += q_target
		var proj: Dictionary = act1.project_orbital_strike(q_target)
		assert_true(bool(proj["valid"]), "act1_proj_valid_q_%d" % act1.quota_index)
		act1.aether_energy -= int(proj["spend"])
		act1.planet_restoration = float(proj["target_restoration"])
		act1.nebula_depletion = float(proj["target_depletion"])
		total_completions.append_array(act1.apply_quota_credit(int(proj["credit"])))
	assert_eq(total_completions.size(), 5, "act1_completes_5_quotas")
	assert_eq(act1.quota_index, 6, "act1_advances_to_q6")
	assert_eq(act1.quota_target, 433, "act1_q6_target_433")
	assert_eq(act1.legacy_points, 12, "act1_total_legacy_is_12")
	assert_true(is_equal_approx(act1.planet_restoration, 0.375), "act1_earth_restoration_37_5_pct")
	assert_true(is_equal_approx(act1.nebula_depletion, 0.450), "act1_nebula_depletion_45_0_pct")

	# Verify apply_quota_credit handles multi-quota rollover cleanly in one call.
	var multi := EconomyState.new()
	multi.aether_energy = 200
	var multi_done: Array[Dictionary] = multi.apply_quota_credit(150) # Q1 (45) + Q2 (90) + 15/150 on Q3
	assert_eq(multi_done.size(), 2, "multi_quota_rollover_completes_2")
	assert_eq(multi.quota_index, 3, "multi_quota_rollover_lands_on_q3")
	assert_eq(multi.quota_paid, 15, "multi_quota_rollover_carries_15_to_q3")
	assert_eq(multi.legacy_points, 3, "multi_quota_rollover_awards_q1_plus_q2_legacy")

	await _unmount_main_session(session)
	return true


func test_all_9_base_and_legacy_upgrades_modify_real_gameplay_and_reject_unaffordable() -> bool:
	var fake := FakePlatformBridge.new()
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "upgrades_session_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	# Wrong state guard: cannot purchase during active SIPHON_RUN.
	_import_session_overrides(session, {"aether_energy": 500}, {"legacy_points": 50})
	assert_false(session.purchase_upgrade("rig_laser_power"), "upgrade_rejected_during_siphon_run")

	var arena: SiphonRunArena = session.get_arena()
	var rig: MiningRig = arena.get_mining_rig()
	session.request_manual_warp()
	await process_frame

	# Paused guard: cannot purchase while paused.
	fake.simulate_pause(true)
	await process_frame
	assert_false(session.purchase_upgrade("rig_laser_power"), "upgrade_rejected_while_paused")
	fake.simulate_pause(false)
	await process_frame

	# Unaffordable guard & unknown ID guard.
	_import_session_overrides(session, {"aether_energy": 5}, {"legacy_points": 0})
	assert_false(session.purchase_upgrade("rig_laser_power"), "upgrade_rejected_insufficient_aether")
	assert_false(session.purchase_upgrade("legacy_resonance_gain"), "upgrade_rejected_insufficient_legacy")
	assert_false(session.purchase_upgrade("does_not_exist"), "upgrade_rejected_unknown_id")

	# Mid-strike guard: cannot purchase during ORBITAL_STRIKE.
	_import_session_overrides(session, {"aether_energy": 100})
	var station: StationHub = session.get_station_hub()
	station.get_presenter().set_auto_step_enabled(false)
	assert_true(session.fire_orbital_strike(), "upgrade_mid_strike_setup")
	assert_false(session.purchase_upgrade("rig_laser_power"), "upgrade_rejected_mid_strike")
	await _finish_active_strike(session)
	await process_frame
	station.get_presenter().set_auto_step_enabled(true)

	# Grant ample balance & capture baseline metrics via save snapshot boundary.
	var base_rest: float = session.get_planet_restoration()
	var base_depl: float = session.get_nebula_depletion()
	_import_session_overrides(session, {"aether_energy": 1500}, {"legacy_points": 50})

	var purchased_events: Array[String] = []
	session.upgrade_purchased.connect(func(id: String, lvl: int) -> void: purchased_events.append("%s:%d" % [id, lvl]))

	# Purchase all 8 Aether cycle upgrades + 3 permanent Legacy upgrades (Lv 1 each, then run_duration to Lv 5).
	assert_true(session.purchase_upgrade("rig_laser_power"), "buy_rig_laser_power")
	assert_true(session.purchase_upgrade("rig_heat_control"), "buy_rig_heat_control")
	assert_true(session.purchase_upgrade("rig_shield_magnet"), "buy_rig_shield_magnet")
	assert_true(session.purchase_upgrade("relay_aether_ratio"), "buy_relay_aether_ratio")
	assert_true(session.purchase_upgrade("relay_overdrive"), "buy_relay_overdrive")
	for _i: int in range(5):
		assert_true(session.purchase_upgrade("relay_run_duration"), "buy_relay_run_duration")
	assert_false(session.purchase_upgrade("relay_run_duration"), "reject_upgrade_above_max_level")
	assert_true(session.purchase_upgrade("bio_glow_spread"), "buy_bio_glow_spread")
	assert_true(session.purchase_upgrade("bio_quota_efficiency"), "buy_bio_quota_efficiency")
	assert_true(session.purchase_upgrade("legacy_resonance_gain"), "buy_legacy_resonance_gain")
	assert_true(session.purchase_upgrade("legacy_starting_aether"), "buy_legacy_starting_aether")
	assert_true(session.purchase_upgrade("legacy_shard_yield"), "buy_legacy_shard_yield")
	assert_eq(purchased_events.size(), 15, "upgrade_purchased_signal_fired_for_each_buy")

	# Verify Bio glow spread + Quota efficiency affect real Orbital Strike output.
	# Q1 has 30 remaining after setup strike; with 1.10x efficiency, 15 raw Aether -> round(16.5)=17 credit.
	# Glow spread Lv 1 = 1.04x -> rest gain = (17/45)*0.075*1.04, depl gain = (17/45)*0.090*1.04.
	var quota_paid_before: int = session.get_quota_paid()
	assert_true(session.fire_orbital_strike(15), "upgraded_strike_fires")
	await _finish_active_strike(session)
	await process_frame
	assert_eq(session.get_quota_paid(), quota_paid_before + 17, "bio_quota_efficiency_boosts_credit_to_17")
	var expected_rest: float = base_rest + (17.0 / 45.0) * 0.075 * 1.04
	var expected_depl: float = base_depl + (17.0 / 45.0) * 0.090 * 1.04
	assert_le(absf(session.get_planet_restoration() - expected_rest), 0.0005, "bio_glow_spread_boosts_restoration")
	assert_le(absf(session.get_nebula_depletion() - expected_depl), 0.0005, "bio_glow_spread_boosts_depletion")

	# Verify Legacy Resonance adds +1 Legacy on Quota completion (Q1 base +1 + resonance Lv1 = +2).
	var legacy_before_q1: int = session.get_legacy_points()
	assert_true(session.fire_orbital_strike(), "finish_q1_with_resonance")
	await _finish_active_strike(session)
	await process_frame
	_pick_first_perk_if_pending(session, true)
	await process_frame
	assert_eq(session.get_legacy_points(), legacy_before_q1 + 2, "legacy_resonance_adds_bonus_legacy")

	# Verify Aether Ratio (1.0 + 0.15 + 0.12 = 1.27) and Run Duration (35 -> 45s) + Rig stats!
	assert_le(absf(session.get_shard_to_aether_ratio() - 1.27), 0.0001, "aether_ratio_stacks_relay_and_legacy")
	session.start_siphon_run()
	await process_frame
	assert_le(absf(arena.get_time_remaining() - 45.0), 0.1, "relay_run_duration_lv5_gives_45s")
	assert_le(absf(rig.get_effective_laser_dps() - 84.0), 0.01, "rig_laser_power_lv1_dps_84")
	rig.update_laser_beam(true, rig.global_position + Vector2(100.0, 0.0))
	assert_le(absf(rig.get_laser_beam_width() - 11.2), 0.01, "rig_laser_power_lv1_widens_beam")
	assert_le(absf(rig.get_max_siphon_heat() - 115.0), 0.01, "rig_heat_control_lv1_max_heat_115")
	assert_le(absf(rig.heat_cool_rate - 29.0), 0.01, "rig_heat_control_lv1_cool_rate_29")
	assert_le(absf(rig.get_shield() - 120.0), 0.01, "rig_shield_magnet_lv1_shield_120")
	assert_le(absf(rig.get_effective_magnet_radius() - 178.0), 0.01, "rig_shield_magnet_lv1_magnet_178")
	assert_le(absf(rig.boost_dps_multiplier - 1.95), 0.01, "relay_overdrive_lv1_boost_dps_1_95")
	assert_le(absf(rig.boost_range_multiplier - 1.43), 0.01, "relay_overdrive_lv1_boost_range_1_43")

	# Verify shard->Aether conversion uses 1.27x ratio (10 shards -> 13 Aether).
	var aether_before_warp: int = session.get_aether_energy()
	arena.add_star_shards(10)
	session.request_manual_warp()
	await process_frame
	assert_eq(session.get_aether_energy(), aether_before_warp + 13, "converted_aether_reflects_1_27_ratio")
	assert_eq(session.get_economy_state().get_starting_aether_bonus(), 8, "legacy_starting_aether_bonus_is_8")

	await _unmount_main_session(session)
	return true


func test_blackout_resets_cycle_preserves_legacy_and_biomes_and_extra_run_ad_once() -> bool:
	var fake := FakePlatformBridge.new()
	fake.rewarded_supported = false
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "blackout_session_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	var arena: SiphonRunArena = session.get_arena()
	# Set up cycle progress + permanent state via save snapshot boundary.
	_import_session_overrides(session, {}, {"legacy_points": 4, "discovered_biomes": ["crystal_forest"]})
	session.request_manual_warp() # runs 3 -> 2
	await process_frame
	_import_session_overrides(session, {"aether_energy": 100})
	assert_true(session.purchase_upgrade("rig_laser_power"), "blackout_setup_buy_cycle_upgrade")
	assert_true(session.purchase_upgrade("legacy_starting_aether"), "blackout_setup_buy_relay_reserve")
	assert_true(session.purchase_upgrade("legacy_resonance_gain"), "blackout_setup_buy_legacy_resonance")
	for _i: int in range(3):
		assert_true(session.fire_orbital_strike(), "blackout_setup_strike_%d" % _i)
		await _finish_active_strike(session)
		await process_frame
		_pick_first_perk_if_pending(session, true)
	# After 3 strikes on Q1 (45), Q1 completed -> Q2 (90), runs=3, turbo unlocked, legacy=2+1=3.
	assert_eq(session.get_quota_index(), 2, "blackout_setup_at_q2")
	assert_true(session.is_turbo_strike_unlocked(), "blackout_setup_turbo_unlocked")
	assert_false(session.trigger_blackout(), "blackout_rejected_before_deadline")

	# Spend remaining Aether down to 5 and burn 3 runs -> deadline reached at Q2 (0/90).
	_import_session_overrides(session, {"aether_energy": 5})
	for _r: int in range(3):
		session.start_siphon_run()
		await process_frame
		session.request_manual_warp()
		await process_frame
	assert_true(session.is_deadline_reached(), "blackout_reached_deadline_q2")
	assert_false(session.can_offer_extra_run_ad(), "extra_run_ad_hidden_when_unsupported")
	assert_false(session.request_extra_run_ad(), "extra_run_ad_rejected_when_unsupported")
	assert_eq(fake.rewarded_calls.size(), 0, "no_ad_call_when_unsupported")

	# Enable rewarded ads -> failed ad grants 0 runs and does NOT burn the 1x cycle attempt.
	fake.rewarded_supported = true
	fake.rewarded_result = false
	assert_true(session.can_offer_extra_run_ad(), "extra_run_ad_offered_when_supported")
	assert_false(session.request_extra_run_ad(), "failed_extra_run_ad_returns_false")
	assert_eq(session.get_runs_remaining(), 0, "failed_extra_run_ad_grants_0_runs")
	assert_false(session.is_extra_run_ad_used(), "failed_extra_run_ad_does_not_burn_attempt")

	# Successful ad grants +1 run and marks extra_run_ad_used = true.
	fake.rewarded_result = true
	assert_true(session.request_extra_run_ad(), "successful_extra_run_ad_returns_true")
	assert_eq(session.get_runs_remaining(), 1, "successful_extra_run_ad_grants_1_run")
	assert_true(session.is_extra_run_ad_used(), "successful_extra_run_ad_marks_used")
	assert_false(session.can_offer_extra_run_ad(), "extra_run_ad_blocked_after_used_once")
	assert_false(session.request_extra_run_ad(), "second_extra_run_ad_rejected_same_cycle")

	# Play the rescue run and fail to pay Q2 -> back at deadline.
	session.start_siphon_run()
	await process_frame
	session.request_manual_warp()
	await process_frame
	assert_true(session.is_deadline_reached(), "deadline_reached_again_after_rescue_run")

	# Last-Chance Strike test: with enough Aether while runs == 0, player can still fire to save Q2!
	_import_session_overrides(session, {"aether_energy": 90})
	assert_true(session.can_afford_orbital_strike(), "last_chance_strike_affordable")
	assert_true(session.fire_orbital_strike(90), "last_chance_strike_saves_cycle")
	await _finish_active_strike(session)
	await process_frame
	_pick_first_perk_if_pending(session, true)
	await process_frame
	assert_eq(session.get_quota_index(), 3, "last_chance_strike_advances_to_q3")
	assert_eq(session.get_runs_remaining(), 3, "last_chance_strike_resets_runs_to_3")
	assert_false(session.is_deadline_reached(), "last_chance_strike_clears_deadline")

	# Now hit deadline again on Q3 (150) with 0 Aether and trigger Blackout!
	_import_session_overrides(session, {"aether_energy": 0})
	for _r: int in range(3):
		session.start_siphon_run()
		await process_frame
		session.request_manual_warp()
		await process_frame
	assert_true(session.is_deadline_reached(), "q3_deadline_reached")
	var legacy_before_blackout: int = session.get_legacy_points()
	var seen_states: Array[GameSession.State] = []
	var blackout_count: Array[int] = [0]
	session.state_changed.connect(func(s: GameSession.State) -> void: seen_states.append(s))
	session.blackout_triggered.connect(func() -> void: blackout_count[0] += 1)

	fake.simulate_pause(true)
	await process_frame
	assert_false(session.trigger_blackout(), "blackout_rejected_while_paused")
	fake.simulate_pause(false)
	await process_frame

	assert_true(session.trigger_blackout(), "blackout_executes_at_deadline")
	assert_eq(blackout_count[0], 1, "blackout_emits_signal_once")
	assert_true(seen_states.has(GameSession.State.BLACKOUT), "blackout_visits_blackout_state")
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "blackout_returns_to_station_hub")
	assert_eq(session.get_quota_index(), 1, "session_blackout_resets_quota_1")
	assert_eq(session.get_quota_paid(), 0, "session_blackout_resets_paid_0")
	assert_eq(session.get_runs_remaining(), 3, "session_blackout_resets_runs_3")
	assert_false(session.is_extra_run_ad_used(), "session_blackout_resets_ad_used")
	assert_eq(session.get_aether_energy(), 8, "session_blackout_grants_8_starting_aether")
	assert_eq(session.get_upgrade_level("rig_laser_power"), 0, "session_blackout_resets_cycle_upgrade")
	assert_eq(session.get_strikes_fired_count(), 0, "session_blackout_resets_strikes")
	assert_false(session.is_turbo_strike_unlocked(), "session_blackout_relocks_turbo")
	assert_eq(session.get_planet_restoration(), 0.0, "session_blackout_resets_restoration")
	assert_eq(session.get_nebula_depletion(), 0.0, "session_blackout_resets_depletion")
	assert_eq(arena.get_nebula_depletion(), 0.0, "session_blackout_syncs_arena_depletion_0")
	assert_eq(session.get_legacy_points(), legacy_before_blackout, "session_blackout_preserves_legacy")
	assert_eq(session.get_upgrade_level("legacy_starting_aether"), 1, "session_blackout_preserves_relay_reserve")
	assert_eq(session.get_upgrade_level("legacy_resonance_gain"), 1, "session_blackout_preserves_resonance")
	var post_blackout_biomes: Array = session.export_save_snapshot()["permanent"]["discovered_biomes"]
	assert_eq(post_blackout_biomes, ["crystal_forest"], "session_blackout_preserves_biomes")
	assert_true(
		session.get_station_hub().get_progress_text().contains("EARTH 0.0%"),
		"session_blackout_resets_station_progress_readout"
	)

	await _unmount_main_session(session)
	return true


func test_extra_run_ad_resets_on_quota_advance() -> bool:
	var fake := FakePlatformBridge.new()
	fake.rewarded_supported = true
	fake.rewarded_result = true
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "ad_reset_session_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	# Reach deadline on Q1 with 0 Aether, use +1 RUN (AD), then earn enough to pay Q1.
	for _r: int in range(3):
		if session.get_state() == GameSession.State.STATION_HUB:
			session.start_siphon_run()
			await process_frame
		session.request_manual_warp()
		await process_frame
	assert_true(session.is_deadline_reached(), "ad_reset_q1_deadline_reached")
	assert_true(session.request_extra_run_ad(), "ad_reset_uses_ad_on_q1")
	assert_true(session.is_extra_run_ad_used(), "ad_reset_flag_true_after_q1_ad")
	assert_eq(session.get_runs_remaining(), 1, "ad_reset_q1_grants_1_run")

	# Play rescue run, harvest 45 shards, pay Q1 -> advance to Q2!
	session.start_siphon_run()
	await process_frame
	session.get_arena().add_star_shards(45)
	session.request_manual_warp()
	await process_frame
	assert_true(session.fire_orbital_strike(45), "ad_reset_pays_q1_full")
	await _finish_active_strike(session)
	await process_frame
	_pick_first_perk_if_pending(session)
	await process_frame
	assert_eq(session.get_quota_index(), 2, "ad_reset_advanced_to_q2")
	assert_false(session.is_extra_run_ad_used(), "ad_reset_clears_extra_run_ad_used_on_q2")

	# Fail Q2 at 0 runs -> +1 RUN (AD) must be available again on Q2!
	for _r: int in range(3):
		session.start_siphon_run()
		await process_frame
		session.request_manual_warp()
		await process_frame
	assert_true(session.is_deadline_reached(), "ad_reset_q2_deadline_reached")
	assert_true(session.can_offer_extra_run_ad(), "ad_reset_offers_ad_again_on_q2")
	assert_true(session.request_extra_run_ad(), "ad_reset_grants_ad_again_on_q2")
	assert_eq(session.get_runs_remaining(), 1, "ad_reset_q2_runs_now_1")

	await _unmount_main_session(session)
	return true


func test_upgrade_blackout_mutual_exclusion_and_focus_safety() -> bool:
	var fake := FakePlatformBridge.new()
	fake.rewarded_supported = true
	fake.rewarded_result = true
	var vp: SubViewport = await _mount_viewport_session(fake, Vector2i(800, 450))
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "focus_mutex_session_instantiates")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	var station: StationHub = session.get_station_hub()
	var panel: UpgradePanel = station.get_upgrade_panel()
	var overlay: BlackoutOverlay = station.get_blackout_overlay()
	session.request_manual_warp()
	await process_frame

	# Give exact Aether for 1 Laser Power upgrade (12) + 1 strike later -> first test buy-disables-focus!
	var snap: Dictionary = session.export_save_snapshot()
	snap["cycle"]["aether_energy"] = 12
	snap["cycle"]["runs_remaining"] = 0
	snap["cycle"]["quota_paid"] = 0
	snap["cycle"]["quota_target"] = 45
	session.import_save_snapshot(snap)
	await process_frame
	await process_frame

	assert_true(overlay.visible, "mutex_blackout_visible_at_deadline")
	assert_false(panel.visible, "mutex_upgrade_panel_closed_initially")

	# Opening UpgradePanel hides BlackoutOverlay and grabs focus inside panel!
	station.open_upgrade_panel()
	await process_frame
	assert_true(panel.visible, "mutex_upgrade_panel_opened")
	assert_false(overlay.visible, "mutex_blackout_hidden_while_upgrades_open")
	assert_false(station.get_upgrades_button().disabled, "mutex_upgrades_button_clickable")
	var focus_in_panel: Control = vp.gui_get_focus_owner()
	assert_not_null(focus_in_panel, "mutex_open_panel_focuses_control")
	if focus_in_panel != null:
		assert_true(panel.is_ancestor_of(focus_in_panel), "mutex_focus_inside_upgrade_panel")

	# Close guard: CloseButton signal must be ignored while paused!
	fake.simulate_pause(true)
	await process_frame
	panel.get_close_button().pressed.emit()
	await process_frame
	assert_true(panel.visible, "mutex_close_blocked_while_paused")
	fake.simulate_pause(false)
	await process_frame

	# Buying the only affordable upgrade disables the focused BuyButton -> focus MUST stay non-null inside panel!
	var buy_btn0: Button = panel.get_row_buy_button(0)
	buy_btn0.grab_focus()
	await process_frame
	buy_btn0.pressed.emit()
	await process_frame
	assert_true(buy_btn0.disabled, "mutex_buy_btn_disabled_after_spending_all_aether")
	var focus_after_buy: Control = vp.gui_get_focus_owner()
	assert_not_null(focus_after_buy, "mutex_focus_not_null_after_buy_disables_button")
	if focus_after_buy != null:
		assert_true(panel.is_ancestor_of(focus_after_buy), "mutex_focus_stays_inside_panel_after_buy")

	# Closing UpgradePanel restores BlackoutOverlay and moves focus onto overlay action button!
	panel.get_close_button().pressed.emit()
	await process_frame
	assert_false(panel.visible, "mutex_panel_closed_via_close_button")
	assert_true(overlay.visible, "mutex_blackout_restored_after_panel_close")
	assert_not_null(vp.gui_get_focus_owner(), "mutex_focus_restored_after_panel_close")

	# Failed Last-Chance Strike (15 Aether -> 0 Aether, still Q1 15/45, runs == 0) restores BlackoutOverlay & focus!
	snap = session.export_save_snapshot()
	snap["cycle"]["aether_energy"] = 15
	snap["cycle"]["runs_remaining"] = 0
	snap["cycle"]["quota_paid"] = 0
	session.import_save_snapshot(snap)
	await process_frame
	station.open_upgrade_panel()
	await process_frame
	assert_false(station.get_fire_beam_button().disabled, "mutex_fire_beam_clickable_with_upgrades_open")
	assert_true(session.fire_orbital_strike(15), "mutex_failed_last_chance_strike_fires")
	await _finish_active_strike(session)
	await process_frame
	assert_true(overlay.visible, "mutex_blackout_returns_after_failed_last_chance_strike")
	var focus_after_strike: Control = vp.gui_get_focus_owner()
	assert_eq(focus_after_strike, overlay.get_extra_run_ad_button(), "mutex_focus_on_ad_btn_after_failed_strike")

	# Requesting +1 RUN (AD) restores focus onto LaunchRunButton!
	assert_true(session.request_extra_run_ad(), "mutex_extra_run_ad_granted")
	await process_frame
	assert_false(overlay.visible, "mutex_overlay_hidden_after_ad")
	assert_eq(vp.gui_get_focus_owner(), station.get_launch_run_button(), "mutex_focus_on_launch_after_ad")

	# Trigger Blackout and confirm focus is restored onto LaunchRunButton!
	snap = session.export_save_snapshot()
	snap["cycle"]["aether_energy"] = 0
	snap["cycle"]["runs_remaining"] = 0
	session.import_save_snapshot(snap)
	await process_frame
	assert_true(session.trigger_blackout(), "mutex_blackout_executes")
	await process_frame
	assert_eq(vp.gui_get_focus_owner(), station.get_launch_run_button(), "mutex_focus_on_launch_after_blackout")

	await _unmount_viewport_session(vp)
	return true


func test_station_typography_theme_and_copy_clarity() -> bool:
	# 1. Source hygiene: no ad-hoc StyleBoxFlat or font/color overrides in UpgradePanel/BlackoutOverlay.
	for gd_path: String in [
		"res://scripts/station/upgrade_panel.gd",
		"res://scripts/station/blackout_overlay.gd",
		"res://scripts/station/perk_draft_overlay.gd",
		"res://scripts/station/act1_complete_overlay.gd",
		"res://scripts/ui/narrative_toast.gd",
	]:
		var gd_src: String = FileAccess.get_file_as_string(gd_path)
		assert_false(gd_src.contains("StyleBoxFlat.new()"), "theme_no_stylebox_alloc_%s" % gd_path.get_file())
		assert_false(gd_src.contains("add_theme_stylebox_override"), "theme_no_stylebox_override_%s" % gd_path.get_file())
		assert_false(gd_src.contains("add_theme_color_override"), "theme_no_color_override_%s" % gd_path.get_file())
	for tscn_path: String in [
		"res://scenes/station/upgrade_panel.tscn",
		"res://scenes/station/blackout_overlay.tscn",
		"res://scenes/station/perk_draft_overlay.tscn",
		"res://scenes/station/act1_complete_overlay.tscn",
		"res://scenes/ui/narrative_toast.tscn",
	]:
		var tscn_src: String = FileAccess.get_file_as_string(tscn_path)
		assert_false(tscn_src.contains("theme_override_font_sizes/"), "tscn_no_font_override_%s" % tscn_path.get_file())
		assert_false(tscn_src.contains("theme_override_colors/"), "tscn_no_color_override_%s" % tscn_path.get_file())

	# 2. UpgradeCatalog copy & shorthand audit across ALL defs.
	var catalog_bad_count: int = 0
	var rng_rx := RegEx.new()
	rng_rx.compile("\\brng\\b")
	var leg_rx := RegEx.new()
	leg_rx.compile("\\bleg\\b")
	for def: UpgradeCatalog.UpgradeDef in UpgradeCatalog.get_all_defs():
		for txt: String in [def.display_name, def.short_stat]:
			var lower: String = txt.to_lower()
			if (
				_text_has_emoji(txt)
				or _text_has_esc_word(txt)
				or lower.contains("credit")
				or txt.contains("$")
				or rng_rx.search(lower) != null
				or leg_rx.search(lower) != null
			):
				catalog_bad_count += 1
	assert_eq(catalog_bad_count, 0, "catalog_copy_clean_no_banned_terms_or_shorthand")
	var overdrive_def: UpgradeCatalog.UpgradeDef = UpgradeCatalog.get_upgrade_def(UpgradeCatalog.ID_RELAY_OVERDRIVE)
	assert_eq(overdrive_def.short_stat, "+0.20x DPS / +0.08x range", "catalog_overdrive_clear_stat")
	var quota_eff_def: UpgradeCatalog.UpgradeDef = UpgradeCatalog.get_upgrade_def(UpgradeCatalog.ID_BIO_QUOTA_EFFICIENCY)
	assert_eq(quota_eff_def.short_stat, "+10% quota eff.", "catalog_quota_eff_no_credit_word")

	# 3. Runtime font sizes >= 18, no clip_text on StatLabel, active tab highlight, copy clarity.
	var fake := FakePlatformBridge.new()
	var vp: SubViewport = await _mount_viewport_session(fake, Vector2i(800, 450))
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "typo_session_instantiates")
	if session == null:
		await _unmount_viewport_session(vp)
		return true
	session.request_manual_warp()
	await process_frame

	var snap: Dictionary = session.export_save_snapshot()
	snap["cycle"]["aether_energy"] = 60
	snap["cycle"]["base_upgrade_levels"][UpgradeCatalog.ID_BIO_QUOTA_EFFICIENCY] = 1
	snap["permanent"]["legacy_points"] = 4
	session.import_save_snapshot(snap)
	await process_frame

	var station: StationHub = session.get_station_hub()
	var panel: UpgradePanel = station.get_upgrade_panel()
	var overlay: BlackoutOverlay = station.get_blackout_overlay()

	# StationHub FireBeamButton displays boosted credit when Quota Efficiency > 1.0x!
	assert_eq(station.get_fire_beam_button().text, "FIRE 15 (->17)", "station_fire_button_shows_boosted_credit")

	station.open_upgrade_panel()
	await process_frame
	for tab_id: String in ["RIG", "RELAY", "BIO", "LEGACY"]:
		panel.select_tab(tab_id)
		await process_frame
		var active_btn: Button = panel.get_tab_button(tab_id)
		assert_eq(active_btn.theme_type_variation, &"UpgradeTabActiveButton", "panel_active_tab_uses_active_variation_%s" % tab_id)
		var active_pressed_sb: StyleBox = active_btn.get_theme_stylebox("pressed")
		var active_hover_pressed_sb: StyleBox = active_btn.get_theme_stylebox("hover_pressed")
		var other_tab: String = "RELAY" if tab_id == "RIG" else "RIG"
		var idle_normal_sb: StyleBox = panel.get_tab_button(other_tab).get_theme_stylebox("normal")
		assert_true(active_pressed_sb != idle_normal_sb, "panel_active_pressed_distinct_%s" % tab_id)
		assert_true(active_hover_pressed_sb != idle_normal_sb, "panel_active_hover_pressed_distinct_%s" % tab_id)
		for node: Node in panel.find_children("*", "Control", true, false):
			var ctrl := node as Control
			if ctrl == null or not ctrl.is_visible_in_tree():
				continue
			if ctrl is Label:
				var lbl := ctrl as Label
				assert_ge(float(lbl.get_theme_font_size("font_size")), 18.0, "panel_label_font_ge_18_%s_%s" % [tab_id, lbl.name])
				if lbl.name == "StatLabel":
					assert_false(lbl.clip_text, "panel_stat_no_clip_text_%s" % tab_id)
			elif ctrl is Button:
				var btn := ctrl as Button
				assert_ge(float(btn.get_theme_font_size("font_size")), 18.0, "panel_btn_font_ge_18_%s_%s" % [tab_id, btn.name])
		if tab_id == "BIO":
			assert_true(panel.get_currency_text().contains("AETHER: 60") and panel.get_currency_text().contains("LEGACY: 4"), "panel_bio_header_shows_both_currencies")
			var row2_name: Label = panel.find_child("Row2", true, false).find_child("NameLabel", true, false) as Label
			var row2_cost: Label = panel.find_child("Row2", true, false).find_child("CostLabel", true, false) as Label
			assert_true(row2_name.text.contains("PERM"), "panel_bio_slot3_marked_perm")
			assert_true(row2_cost.text.contains("Legacy"), "panel_bio_slot3_uses_legacy_word")
			assert_false(row2_cost.text.contains("LEG"), "panel_bio_slot3_no_leg_shorthand")
	station.close_upgrade_panel(false)

	# BlackoutOverlay partial vs full payoff copy + fonts >= 18.
	overlay.configure_state(true, 10, 45, true, false, false, false, 15)
	await process_frame
	assert_eq(overlay.get_title_text(), "LAST STRIKE (25/45)", "blackout_partial_last_strike_copy")
	overlay.configure_state(true, 30, 45, true, false, false, false, 15)
	await process_frame
	assert_eq(overlay.get_title_text(), "FINAL CALL: PAY QUOTA", "blackout_full_payoff_copy")
	for node: Node in overlay.find_children("*", "Control", true, false):
		var ctrl := node as Control
		if ctrl == null or not ctrl.is_visible_in_tree():
			continue
		if ctrl is Label:
			assert_ge(float((ctrl as Label).get_theme_font_size("font_size")), 18.0, "overlay_label_font_ge_18_%s" % ctrl.name)
		elif ctrl is Button:
			assert_ge(float((ctrl as Button).get_theme_font_size("font_size")), 18.0, "overlay_btn_font_ge_18_%s" % ctrl.name)

	await _unmount_viewport_session(vp)
	return true


func test_upgrade_panel_and_blackout_overlay_end_to_end_interactions() -> bool:
	var fake := FakePlatformBridge.new()
	fake.rewarded_supported = false
	var vp: SubViewport = await _mount_viewport_session(fake, Vector2i(1280, 720))
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "ui_s6_session_instantiates")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	var station: StationHub = session.get_station_hub()
	_import_session_overrides(session, {"aether_energy": 50}, {"legacy_points": 3})

	session.request_manual_warp()
	await process_frame
	await process_frame

	var upgrades_btn: Button = station.get_upgrades_button()
	var panel: UpgradePanel = station.get_upgrade_panel()
	var overlay: BlackoutOverlay = station.get_blackout_overlay()
	assert_not_null(upgrades_btn, "ui_s6_upgrades_button_present")
	assert_not_null(panel, "ui_s6_upgrade_panel_present")
	assert_not_null(overlay, "ui_s6_blackout_overlay_present")
	if upgrades_btn == null or panel == null or overlay == null:
		await _unmount_viewport_session(vp)
		return true

	# Panel starts closed; quota/runs/legacy readouts visible in StationHub.
	assert_false(panel.visible, "ui_s6_panel_starts_closed")
	assert_false(overlay.visible, "ui_s6_blackout_overlay_starts_hidden")
	assert_true(station.get_quota_text().contains("Q1: 0/45"), "ui_s6_quota_label_shows_q1")
	assert_true(station.get_quota_text().contains("RUNS 2/3"), "ui_s6_quota_label_shows_runs_2_of_3")
	assert_true(station.get_legacy_text().contains("LEGACY: 3"), "ui_s6_legacy_label_shows_3")

	# Open panel via UPGRADES button.
	upgrades_btn.pressed.emit()
	await process_frame
	assert_true(panel.visible, "ui_s6_panel_opens_on_toggle")
	assert_eq(panel.get_active_tab(), "RIG", "ui_s6_panel_defaults_to_rig")
	assert_eq(panel.get_visible_row_count(), 3, "ui_s6_panel_shows_3_rows")
	assert_true(panel.get_currency_text().contains("50"), "ui_s6_panel_shows_aether_50")

	# Buy RIG slot 1 (Laser Power, cost 12) via UI '+' button.
	var buy_rig_btn: Button = panel.get_row_buy_button(0)
	assert_false(buy_rig_btn.disabled, "ui_s6_rig_buy_enabled")
	buy_rig_btn.pressed.emit()
	await process_frame
	assert_eq(session.get_upgrade_level("rig_laser_power"), 1, "ui_s6_panel_buys_laser_power")
	assert_eq(session.get_aether_energy(), 38, "ui_s6_panel_deducts_12_aether")
	assert_eq(panel.get_row_filled_pips(0), 1, "ui_s6_panel_fills_1_pip")
	assert_true(panel.get_currency_text().contains("38"), "ui_s6_panel_updates_currency_to_38")

	# Switch to BIO tab and buy slot 3 (Legacy Resonance, cost 1 Legacy) -> synced in LEGACY slot 1!
	panel.select_tab("BIO")
	await process_frame
	assert_eq(panel.get_active_tab(), "BIO", "ui_s6_bio_tab_active")
	assert_eq(panel.get_row_upgrade_id(2), "legacy_resonance_gain", "ui_s6_bio_slot3_is_legacy_resonance")
	panel.get_row_buy_button(2).pressed.emit()
	await process_frame
	assert_eq(session.get_upgrade_level("legacy_resonance_gain"), 1, "ui_s6_bio_buys_legacy_resonance")
	assert_eq(session.get_legacy_points(), 2, "ui_s6_legacy_deducted_to_2")
	assert_true(station.get_legacy_text().contains("LEGACY: 2"), "ui_s6_station_legacy_label_updated")

	panel.select_tab("LEGACY")
	await process_frame
	assert_eq(panel.get_row_upgrade_id(0), "legacy_resonance_gain", "ui_s6_legacy_slot1_matches")
	assert_eq(panel.get_row_filled_pips(0), 1, "ui_s6_legacy_slot1_pip_synced_to_1")

	# Switch to RELAY tab and confirm close on Orbital Strike!
	panel.select_tab("RELAY")
	await process_frame
	assert_eq(panel.get_visible_row_count(), 3, "ui_s6_relay_tab_3_rows")
	assert_true(session.fire_orbital_strike(), "ui_s6_strike_fires_with_panel_open")
	assert_false(panel.visible, "ui_s6_panel_auto_closes_on_strike")
	await _finish_active_strike(session)
	await process_frame

	# Re-open then verify auto-close on Launch!
	upgrades_btn.pressed.emit()
	await process_frame
	assert_true(panel.visible, "ui_s6_panel_reopens")
	station.get_launch_run_button().pressed.emit()
	await process_frame
	assert_false(panel.visible, "ui_s6_panel_auto_closes_on_launch")

	# Finish remaining runs -> deadline reached with Aether >= 15 -> Last-Chance Strike mode!
	session.request_manual_warp() # runs 2 -> 1
	await process_frame
	session.start_siphon_run()
	await process_frame
	session.request_manual_warp() # runs 1 -> 0
	await process_frame
	await process_frame
	assert_true(overlay.visible, "ui_s6_blackout_overlay_visible_at_deadline")
	assert_true(station.get_launch_run_button().disabled, "ui_s6_launch_disabled_at_deadline")
	assert_true(overlay.get_title_text().contains("LAST STRIKE (30/45)"), "ui_s6_last_chance_header_shown")
	assert_false(station.get_fire_beam_button().disabled, "ui_s6_fire_beam_enabled_for_last_chance")
	assert_eq(overlay.mouse_filter, Control.MOUSE_FILTER_IGNORE, "ui_s6_overlay_outer_ignores_mouse")
	assert_false(overlay.is_extra_run_ad_button_visible(), "ui_s6_ad_btn_hidden_when_unsupported")

	# Drop Aether to 0 and enable rewarded ad -> QUOTA UNPAID + '+1 RUN (AD)' visible!
	fake.rewarded_supported = true
	fake.rewarded_result = true
	_import_session_overrides(session, {"aether_energy": 0})
	await process_frame
	assert_true(overlay.get_title_text().contains("QUOTA UNPAID"), "ui_s6_quota_unpaid_header_shown")
	assert_true(overlay.is_extra_run_ad_button_visible(), "ui_s6_ad_btn_visible_when_supported")

	# PauseOverlay (layer 10) must sit above StationHub (layer 5) and release BlackoutOverlay focus.
	overlay.get_blackout_button().grab_focus()
	await process_frame
	fake.simulate_pause(true)
	await process_frame
	assert_true(session.get_hud().layer > station.layer, "ui_s6_pause_layer_above_station")
	assert_true(overlay.get_blackout_button().disabled, "ui_s6_pause_disables_blackout_btn")
	fake.simulate_pause(false)
	await process_frame

	# Clicking '+1 RUN (AD)' grants +1 run and hides overlay!
	overlay.get_extra_run_ad_button().pressed.emit()
	await process_frame
	assert_eq(session.get_runs_remaining(), 1, "ui_s6_ad_btn_grants_extra_run")
	assert_false(overlay.visible, "ui_s6_overlay_hides_after_ad_rescue")
	assert_false(station.get_launch_run_button().disabled, "ui_s6_launch_re_enabled_after_ad_rescue")

	# Burn rescue run -> back at deadline, ad button now HIDDEN, click BLACKOUT -> clean reset!
	session.start_siphon_run()
	await process_frame
	session.request_manual_warp()
	await process_frame
	assert_true(overlay.visible, "ui_s6_overlay_returns_after_rescue_run")
	assert_false(overlay.is_extra_run_ad_button_visible(), "ui_s6_ad_btn_hidden_after_used_once")
	overlay.get_blackout_button().pressed.emit()
	await process_frame
	assert_false(overlay.visible, "ui_s6_overlay_hides_after_blackout")
	assert_eq(session.get_quota_index(), 1, "ui_s6_blackout_btn_resets_quota_1")
	assert_eq(session.get_runs_remaining(), 3, "ui_s6_blackout_btn_resets_runs_3")
	assert_eq(session.get_legacy_points(), 2, "ui_s6_blackout_btn_keeps_legacy_2")

	await _unmount_viewport_session(vp)
	return true


func test_perk_catalog_and_economy_draft_state() -> bool:
	# Canonical 6 Mutation Perks & copy hygiene.
	var defs: Array[PerkCatalog.PerkDef] = PerkCatalog.get_all_defs()
	assert_eq(defs.size(), 6, "perk_catalog_has_6_canonical_perks")
	var expected_ids: Array[String] = [
		"crystal_forest",
		"ion_aurora",
		"shockwave_vent",
		"overcharge_chain",
		"magnetic_surge",
		"emergency_warp_boost",
	]
	var bad_copy_count: int = 0
	for def: PerkCatalog.PerkDef in defs:
		assert_true(expected_ids.has(def.id), "perk_id_canonical_%s" % def.id)
		for txt: String in [def.display_name, def.short_desc, def.role_tag]:
			var lower: String = txt.to_lower()
			if _text_has_emoji(txt) or _text_has_esc_word(txt) or lower.contains("credit") or txt.contains("$"):
				bad_copy_count += 1
		assert_le(float(def.short_desc.length()), 40.0, "perk_desc_compact_%s" % def.id)
	assert_eq(bad_copy_count, 0, "perk_catalog_copy_clean")
	assert_eq(PerkCatalog.get_perk_def("crystal_forest").biome_id, "crystal_forest", "perk_cf_biome_id")
	assert_eq(PerkCatalog.get_perk_def("ion_aurora").biome_id, "ion_aurora", "perk_ia_biome_id")
	assert_eq(PerkCatalog.get_perk_def("shockwave_vent").biome_id, "", "perk_sv_no_biome")

	# Deterministic seeded 1-of-3 generation: unique IDs & unowned priority.
	var rng_a := RandomNumberGenerator.new()
	rng_a.seed = 12345
	var rng_b := RandomNumberGenerator.new()
	rng_b.seed = 12345
	var draw_a: Array[String] = PerkCatalog.generate_draft_options([] as Array[String], rng_a, 3)
	var draw_b: Array[String] = PerkCatalog.generate_draft_options([] as Array[String], rng_b, 3)
	assert_eq(draw_a.size(), 3, "perk_draft_returns_3_options")
	assert_eq(draw_a, draw_b, "perk_draft_deterministic_for_seed")
	assert_true(draw_a[0] != draw_a[1] and draw_a[1] != draw_a[2] and draw_a[0] != draw_a[2], "perk_draft_unique_3")

	# When 4 perks are owned (only 2 unowned remain), both unowned MUST appear + 1 owned for stacking.
	var owned_4: Array[String] = ["crystal_forest", "ion_aurora", "shockwave_vent", "overcharge_chain"]
	var rng_c := RandomNumberGenerator.new()
	rng_c.seed = 99
	var draw_c: Array[String] = PerkCatalog.generate_draft_options(owned_4, rng_c, 3)
	assert_eq(draw_c.size(), 3, "perk_draft_tops_up_to_3")
	assert_true(draw_c.has("magnetic_surge"), "perk_draft_prioritizes_unowned_magnetic")
	assert_true(draw_c.has("emergency_warp_boost"), "perk_draft_prioritizes_unowned_warp")
	assert_true(draw_c[0] != draw_c[1] and draw_c[1] != draw_c[2] and draw_c[0] != draw_c[2], "perk_draft_topup_unique_3")

	# All 6 owned still produces 3 unique stackable perks.
	var rng_d := RandomNumberGenerator.new()
	rng_d.seed = 777
	var draw_d: Array[String] = PerkCatalog.generate_draft_options(expected_ids, rng_d, 3)
	assert_eq(draw_d.size(), 3, "perk_draft_all_owned_returns_3")
	assert_true(draw_d[0] != draw_d[1] and draw_d[1] != draw_d[2] and draw_d[0] != draw_d[2], "perk_draft_all_owned_unique")

	# EconomyState draft queue, backward-compatible save load, biome discovery & Blackout reset.
	var econ := EconomyState.new()
	var legacy_v1_snap: Dictionary = econ.to_save_dict()
	(legacy_v1_snap["cycle"] as Dictionary).erase("pending_perk_drafts")
	(legacy_v1_snap["cycle"] as Dictionary).erase("current_draft_options")
	(legacy_v1_snap["cycle"] as Dictionary).erase("perk_rng_state")
	assert_true(econ.from_save_dict(legacy_v1_snap), "econ_loads_v1_without_draft_keys")
	assert_eq(econ.pending_perk_drafts, 0, "econ_missing_pending_defaults_0")
	assert_eq(econ.current_draft_options.size(), 0, "econ_missing_options_defaults_empty")

	econ.set_perk_draft_seed(2026)
	econ.pending_perk_drafts = 2
	var options: Array[String] = econ.prepare_perk_draft()
	assert_eq(options.size(), 3, "econ_prepare_perk_draft_3")
	# Calling prepare_perk_draft again keeps current options stable (no free reroll).
	assert_eq(econ.prepare_perk_draft(), options, "econ_prepare_perk_draft_idempotent")

	# Reject perk not in current_draft_options.
	var rejected: Dictionary = econ.apply_perk_choice("invalid_id")
	assert_false(bool(rejected["accepted"]), "econ_rejects_unknown_perk")
	assert_eq(econ.pending_perk_drafts, 2, "econ_reject_keeps_pending_count")

	# Force a deterministic biome option check via draft snapshot, save round-trip mid-draft.
	var snap: Dictionary = econ.to_save_dict()
	snap["cycle"]["current_draft_options"] = ["crystal_forest", "ion_aurora", "shockwave_vent"] as Array[String]
	assert_true(econ.from_save_dict(snap), "econ_roundtrips_mid_draft_snapshot")
	assert_eq(econ.pending_perk_drafts, 2, "econ_mid_draft_pending_preserved")
	assert_eq(econ.current_draft_options, ["crystal_forest", "ion_aurora", "shockwave_vent"] as Array[String], "econ_mid_draft_options_preserved")

	# Unknown perk ID already inside active_perks stays intact on round-trip.
	econ.active_perks.append("overcharge_burst")
	var pick_res: Dictionary = econ.apply_perk_choice("crystal_forest")
	assert_true(bool(pick_res["accepted"]), "econ_accepts_offered_crystal_forest")
	assert_eq(int(pick_res["stacks"]), 1, "econ_cf_stack_1")
	assert_true(bool(pick_res["newly_discovered"]), "econ_cf_newly_discovered")
	assert_eq(econ.pending_perk_drafts, 1, "econ_pending_decremented_to_1")
	assert_eq(econ.current_draft_options.size(), 0, "econ_current_options_cleared_after_pick")
	assert_true(econ.discovered_biomes.has("crystal_forest"), "econ_discovered_biomes_has_cf")
	assert_true(econ.has_biome_active("crystal_forest"), "econ_cf_active_in_cycle")
	assert_eq(econ.get_perk_stacks("crystal_forest"), 1, "econ_get_perk_stacks_1")

	# Picking crystal_forest a second time stacks it to 2 and does NOT duplicate discovered_biomes.
	var dup_snap: Dictionary = econ.to_save_dict()
	dup_snap["cycle"]["current_draft_options"] = ["crystal_forest", "magnetic_surge", "emergency_warp_boost"] as Array[String]
	assert_true(econ.from_save_dict(dup_snap), "econ_loads_second_draft")
	var pick_res2: Dictionary = econ.apply_perk_choice("crystal_forest")
	assert_true(bool(pick_res2["accepted"]), "econ_accepts_second_cf")
	assert_eq(int(pick_res2["stacks"]), 2, "econ_cf_stacks_to_2")
	assert_false(bool(pick_res2["newly_discovered"]), "econ_cf_not_newly_discovered_twice")
	assert_eq(econ.discovered_biomes.count("crystal_forest"), 1, "econ_discovered_biomes_no_duplicates")
	assert_true(econ.active_perks.has("overcharge_burst"), "econ_preserves_unknown_perk_id")

	# Blackout clears active_perks, pending_perk_drafts, current_draft_options while keeping discovered_biomes!
	econ.pending_perk_drafts = 1
	econ.current_draft_options = ["ion_aurora", "shockwave_vent", "magnetic_surge"] as Array[String]
	econ.reset_cycle_for_blackout()
	assert_eq(econ.active_perks.size(), 0, "blackout_clears_active_perks")
	assert_eq(econ.pending_perk_drafts, 0, "blackout_clears_pending_perk_drafts")
	assert_eq(econ.current_draft_options.size(), 0, "blackout_clears_current_draft_options")
	assert_false(econ.has_biome_active("crystal_forest"), "blackout_deactivates_cf_biome")
	assert_true(econ.discovered_biomes.has("crystal_forest"), "blackout_keeps_discovered_biomes_cf")

	return true


func test_perk_draft_state_post_beat4_multi_quota_and_guards() -> bool:
	var fake := FakePlatformBridge.new()
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "draft_state_session_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	var opened_events: Array[Dictionary] = []
	var selected_events: Array[Dictionary] = []
	var biome_events: Array[String] = []
	session.perk_draft_opened.connect(
		func(options: Array[String], pending_count: int) -> void:
			opened_events.append({"options": options.duplicate(), "pending": pending_count})
	)
	session.perk_selected.connect(
		func(perk_id: String, stacks: int) -> void:
			selected_events.append({"perk_id": perk_id, "stacks": stacks})
	)
	session.biome_discovered.connect(
		func(biome_id: String) -> void:
			biome_events.append(biome_id)
	)

	session.request_manual_warp()
	await process_frame

	# Pay Q1 (45) and stop RIGHT AFTER Beat 3 impact (before Beat 4 settles): must NOT enter PERK_DRAFT yet!
	_import_session_overrides(session, {"aether_energy": 200, "quota_index": 1, "quota_paid": 0, "runs_remaining": 3})
	var station: StationHub = session.get_station_hub()
	var presenter: OrbitalStrikePresenter = station.get_presenter()
	presenter.set_auto_step_enabled(false)
	assert_true(session.fire_orbital_strike(45), "draft_q1_strike_fires")
	presenter.step_sequence(0.62) # enter Beat 2
	presenter.step_sequence(0.40) # enter Beat 3 impact
	await process_frame
	assert_eq(session.get_quota_index(), 2, "draft_q1_committed_at_beat3")
	assert_eq(session.get_pending_perk_drafts(), 1, "draft_pending_1_after_beat3")
	assert_eq(session.get_state(), GameSession.State.ORBITAL_STRIKE, "draft_waits_until_beat4_finishes")
	assert_eq(opened_events.size(), 0, "draft_not_opened_before_beat4")

	# Finish Beat 3 & Beat 4 -> transitions directly to PERK_DRAFT!
	await _finish_active_strike(session)
	await process_frame
	presenter.set_auto_step_enabled(true)
	assert_eq(session.get_state(), GameSession.State.PERK_DRAFT, "draft_entered_after_beat4")
	assert_eq(opened_events.size(), 1, "draft_opened_signal_fired_once")
	var options_1: Array[String] = session.get_current_draft_options()
	assert_eq(options_1.size(), 3, "draft_has_3_unique_options")
	assert_true(
		options_1[0] != options_1[1] and options_1[1] != options_1[2] and options_1[0] != options_1[2],
		"draft_options_all_unique"
	)

	# Guard checks while PERK_DRAFT is active.
	session.start_siphon_run()
	assert_eq(session.get_state(), GameSession.State.PERK_DRAFT, "draft_blocks_start_siphon_run")
	assert_false(session.fire_orbital_strike(), "draft_blocks_fire_orbital_strike")
	assert_false(session.purchase_upgrade("rig_laser_power"), "draft_blocks_purchase_upgrade")
	assert_false(session.trigger_blackout(), "draft_blocks_blackout")
	fake.rewarded_supported = true
	fake.rewarded_result = true
	assert_false(session.request_extra_run_ad(), "draft_blocks_extra_run_ad")
	session.set_turbo_strike_enabled(true)
	assert_false(session.is_turbo_strike_enabled(), "draft_blocks_turbo_toggle")

	# Pause guard: select_perk rejected while paused!
	fake.simulate_pause(true)
	await process_frame
	assert_false(session.select_perk(options_1[0]), "draft_blocks_select_while_paused")
	fake.simulate_pause(false)
	await process_frame

	# Selecting invalid perk is rejected.
	assert_false(session.select_perk("not_in_draft"), "draft_rejects_unoffered_perk")
	assert_eq(session.get_state(), GameSession.State.PERK_DRAFT, "draft_stays_open_after_reject")

	# Force crystal_forest into options via save snapshot to verify biome_discovered signal.
	_import_session_overrides(session, {
		"pending_perk_drafts": 1,
		"current_draft_options": ["crystal_forest", "shockwave_vent", "magnetic_surge"] as Array[String],
	})
	assert_true(session.select_perk("crystal_forest"), "draft_selects_crystal_forest")
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "draft_returns_station_hub_when_done")
	assert_eq(session.get_pending_perk_drafts(), 0, "draft_pending_cleared")
	assert_eq(session.get_perk_stacks("crystal_forest"), 1, "draft_cf_stack_1")
	assert_eq(biome_events, ["crystal_forest"] as Array[String], "draft_emits_biome_discovered_once")
	assert_eq(session.get_discovered_biomes(), ["crystal_forest"] as Array[String], "draft_records_discovered_biome")

	# Multi-quota draft queue via save-resume seam (pending_perk_drafts = 2 -> 2 consecutive drafts before STATION_HUB)!
	_import_session_overrides(session, {
		"aether_energy": 250,
		"quota_index": 3,
		"quota_paid": 0,
		"runs_remaining": 3,
		"pending_perk_drafts": 2,
		"current_draft_options": ["crystal_forest", "ion_aurora", "overcharge_chain"] as Array[String],
	})
	assert_eq(session.get_pending_perk_drafts(), 2, "draft_multi_quota_queues_2_drafts")
	assert_eq(session.get_state(), GameSession.State.PERK_DRAFT, "draft_multi_quota_enters_draft_1")
	assert_false(session.fire_orbital_strike(90), "draft_multi_blocks_strike_until_all_drafts_picked")

	# Pick crystal_forest again -> MUST stay in PERK_DRAFT (1 left) and MUST NOT re-emit biome_discovered!
	assert_true(session.select_perk("crystal_forest"), "draft_multi_pick_1_cf_stack")
	assert_eq(session.get_state(), GameSession.State.PERK_DRAFT, "draft_multi_stays_open_for_draft_2")
	assert_eq(session.get_pending_perk_drafts(), 1, "draft_multi_1_remaining")
	assert_eq(session.get_perk_stacks("crystal_forest"), 2, "draft_cf_stacked_to_2")
	assert_eq(biome_events, ["crystal_forest"] as Array[String], "draft_no_duplicate_biome_discovered_signal")

	# Second draft pick: ion_aurora -> emits biome_discovered("ion_aurora") & returns to STATION_HUB!
	_import_session_overrides(session, {
		"pending_perk_drafts": 1,
		"current_draft_options": ["ion_aurora", "shockwave_vent", "emergency_warp_boost"] as Array[String],
	})
	assert_true(session.select_perk("ion_aurora"), "draft_multi_pick_2_ion_aurora")
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "draft_multi_finishes_to_station")
	assert_eq(biome_events, ["crystal_forest", "ion_aurora"] as Array[String], "draft_emits_ion_aurora_discovered")
	assert_eq(selected_events.size(), 3, "draft_emits_perk_selected_3_times")

	await _unmount_main_session(session)
	return true


func test_perk_draft_overlay_ui_focus_pause_and_mutex() -> bool:
	var fake := FakePlatformBridge.new()
	var vp: SubViewport = await _mount_viewport_session(fake, Vector2i(800, 450))
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "perk_ui_session_instantiates")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	var station: StationHub = session.get_station_hub()
	var overlay: PerkDraftOverlay = station.get_perk_draft_overlay()
	var upgrade_panel: UpgradePanel = station.get_upgrade_panel()
	var blackout_overlay: BlackoutOverlay = station.get_blackout_overlay()
	assert_not_null(overlay, "perk_ui_overlay_present")
	if overlay == null:
		await _unmount_viewport_session(vp)
		return true

	session.request_manual_warp()
	await process_frame
	assert_false(overlay.visible, "perk_ui_hidden_initially")

	# Open UpgradePanel & trigger deadline BlackoutOverlay first, then enter PERK_DRAFT via save snapshot.
	_import_session_overrides(session, {"runs_remaining": 0, "aether_energy": 30, "quota_paid": 0})
	station.open_upgrade_panel()
	await process_frame
	assert_true(upgrade_panel.visible, "perk_ui_setup_upgrades_open")

	_import_session_overrides(session, {
		"pending_perk_drafts": 2,
		"current_draft_options": ["crystal_forest", "ion_aurora", "shockwave_vent"] as Array[String],
		"active_perks": ["crystal_forest"] as Array[String],
		"strikes_fired_count": 3,
		"turbo_strike_unlocked": true,
		"turbo_strike_enabled": false,
	})
	await process_frame
	await process_frame

	assert_true(overlay.visible, "perk_ui_visible_in_perk_draft")
	assert_false(upgrade_panel.visible, "perk_ui_closes_upgrade_panel")
	assert_false(blackout_overlay.visible, "perk_ui_hides_blackout_overlay")
	assert_true(station.get_upgrades_button().disabled, "perk_ui_disables_upgrades_btn")
	assert_true(station.get_turbo_toggle_button().disabled, "perk_ui_disables_turbo_btn")
	assert_true(station.get_fire_beam_button().disabled, "perk_ui_disables_fire_btn")
	assert_true(station.get_launch_run_button().disabled, "perk_ui_disables_launch_btn")
	# Direct signal guards inside StationHub while PERK_DRAFT is active (even if unlocked/emitted directly).
	var turbo_emitted: Array[bool] = []
	var turbo_cb := func(val: bool) -> void: turbo_emitted.append(val)
	var launch_emitted: Array[bool] = []
	var launch_cb := func() -> void: launch_emitted.append(true)
	station.turbo_toggled.connect(turbo_cb)
	station.launch_run_requested.connect(launch_cb)
	station.get_turbo_toggle_button().toggled.emit(true)
	station.get_launch_run_button().pressed.emit()
	station.get_upgrades_button().pressed.emit()
	await process_frame
	assert_eq(turbo_emitted.size(), 0, "perk_ui_station_guards_turbo_toggled")
	assert_false(station.get_turbo_toggle_button().button_pressed, "perk_ui_station_reverts_turbo_pressed")
	assert_eq(launch_emitted.size(), 0, "perk_ui_station_guards_launch_pressed")
	assert_false(upgrade_panel.visible, "perk_ui_station_guards_upgrades_pressed")
	station.turbo_toggled.disconnect(turbo_cb)
	station.launch_run_requested.disconnect(launch_cb)
	# Verify placeholder scene defaults in perk_draft_overlay.tscn match Biome tag variation & spacer mouse_filter.
	var packed_overlay: PackedScene = load("res://scenes/station/perk_draft_overlay.tscn") as PackedScene
	var fresh_overlay := packed_overlay.instantiate() as PerkDraftOverlay
	assert_eq(
		(fresh_overlay.find_child("Card0", true, false).find_child("TagLabel", true, false) as Label).theme_type_variation,
		&"PerkTagBiomeLabel",
		"perk_tscn_card0_tag_biome_variation"
	)
	assert_eq(
		(fresh_overlay.find_child("Card1", true, false).find_child("TagLabel", true, false) as Label).theme_type_variation,
		&"PerkTagBiomeLabel",
		"perk_tscn_card1_tag_biome_variation"
	)
	for spacer_card: String in ["Card0", "Card1", "Card2"]:
		assert_eq(
			(fresh_overlay.find_child(spacer_card, true, false).find_child("CardSpacer", true, false) as Control).mouse_filter,
			Control.MOUSE_FILTER_IGNORE,
			"perk_tscn_%s_spacer_mouse_ignore" % spacer_card.to_lower()
		)
	fresh_overlay.free()
	assert_eq(overlay.get_card_count(), 3, "perk_ui_renders_3_cards")
	assert_eq(overlay.get_card_perk_id(0), "crystal_forest", "perk_ui_card0_id")
	assert_eq(overlay.get_card_perk_id(1), "ion_aurora", "perk_ui_card1_id")
	assert_eq(overlay.get_card_perk_id(2), "shockwave_vent", "perk_ui_card2_id")
	assert_true(overlay.get_header_text().contains("2"), "perk_ui_header_shows_pending_count_2")
	assert_true(session.get_hud().layer > station.layer, "perk_ui_layer_below_pause_overlay")

	# Card 0 focus on open + horizontal layout at 800x450.
	assert_eq(vp.gui_get_focus_owner(), overlay.get_select_button(0), "perk_ui_focuses_card0_on_open")
	assert_false(overlay.is_stacked_vertical(), "perk_ui_horizontal_at_800x450")

	# Pause disables all 3 SELECT buttons and releases focus; resume restores focus on card 0.
	fake.simulate_pause(true)
	await process_frame
	for i: int in range(3):
		assert_true(overlay.get_select_button(i).disabled, "perk_ui_pause_disables_btn_%d" % i)
	assert_true(vp.gui_get_focus_owner() != overlay.get_select_button(0), "perk_ui_pause_releases_focus")
	fake.simulate_pause(false)
	await process_frame
	assert_eq(vp.gui_get_focus_owner(), overlay.get_select_button(0), "perk_ui_resume_restores_focus")

	# Selecting card 1 refreshes draft for pending_perk_drafts == 1 (stays visible!).
	overlay.get_select_button(1).pressed.emit()
	await process_frame
	await process_frame
	assert_eq(session.get_state(), GameSession.State.PERK_DRAFT, "perk_ui_stays_open_for_second_draft")
	assert_true(overlay.visible, "perk_ui_still_visible_for_second_draft")
	assert_eq(session.get_perk_stacks("ion_aurora"), 1, "perk_ui_select_grants_ion_aurora")

	# At 720x720 portrait/square narrow width, cards stack vertically!
	vp.size = Vector2i(720, 720)
	await process_frame
	await process_frame
	assert_true(overlay.is_stacked_vertical(), "perk_ui_vertical_at_720x720")

	# Select card 0 to complete final draft -> overlay hides, returns STATION_HUB, focus restored!
	var final_pick: String = overlay.get_card_perk_id(0)
	overlay.get_select_button(0).pressed.emit()
	await process_frame
	await process_frame
	assert_false(overlay.visible, "perk_ui_hides_after_last_draft")
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "perk_ui_returns_station_hub")
	assert_ge(session.get_perk_stacks(final_pick), 1, "perk_ui_final_pick_applied")
	assert_not_null(vp.gui_get_focus_owner(), "perk_ui_restores_station_focus_after_draft")

	await _unmount_viewport_session(vp)
	return true


func test_crystal_forest_and_ion_aurora_gameplay_and_shader() -> bool:
	var fake := FakePlatformBridge.new()
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "biomes_session_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var rig: MiningRig = arena.get_mining_rig()
	var station: StationHub = session.get_station_hub()
	var planet_rect := station.get_node_or_null("%PlanetRect") as ColorRect
	var planet_mat: ShaderMaterial = planet_rect.material as ShaderMaterial if planet_rect != null else null
	assert_not_null(planet_mat, "biomes_planet_material_present")

	# Baseline: no biomes active -> shader uniforms 0.0, cool rate 24.0.
	arena.set_auto_pulsar_enabled(false)
	assert_eq(float(planet_mat.get_shader_parameter("crystal_forest_active")), 0.0, "biomes_cf_uniform_starts_0")
	assert_eq(float(planet_mat.get_shader_parameter("ion_aurora_active")), 0.0, "biomes_ia_uniform_starts_0")
	assert_true(is_equal_approx(rig.heat_cool_rate, 24.0), "biomes_base_cool_rate_24")

	# Activate crystal_forest (1 stack) + ion_aurora (1 stack) via save snapshot boundary.
	_import_session_overrides(session, {
		"active_perks": ["crystal_forest", "ion_aurora"] as Array[String],
		"planet_restoration": 0.15,
	}, {
		"discovered_biomes": ["crystal_forest", "ion_aurora"] as Array[String],
	})
	assert_eq(float(planet_mat.get_shader_parameter("crystal_forest_active")), 1.0, "biomes_cf_uniform_active")
	assert_eq(float(planet_mat.get_shader_parameter("ion_aurora_active")), 1.0, "biomes_ia_uniform_active")
	assert_true(is_equal_approx(rig.heat_cool_rate, 24.0 * 1.45), "biomes_ia_cool_rate_plus_45_pct")

	# Test crystal_forest ricochet: 3 crystals in a line within 220px hops (primary c1 -> c2; c3 waits for stack 2).
	arena.clear_harvestables()
	await process_frame
	rig.global_position = Vector2(0.0, 0.0)
	rig.set_pointer_target(rig.global_position)
	var c1: StarCrystal = arena.spawn_crystal_at(Vector2(100.0, 0.0), 500.0, 3)
	var c2: StarCrystal = arena.spawn_crystal_at(Vector2(260.0, 0.0), 500.0, 3) # 160px from c1
	var c3: StarCrystal = arena.spawn_crystal_at(Vector2(420.0, 0.0), 500.0, 3) # 160px from c2
	await physics_frame
	await physics_frame
	assert_lt(c1.get_hp_ratio(), 1.0, "cf_primary_crystal_damaged")
	assert_lt(c2.get_hp_ratio(), 1.0, "cf_ricochet_hop1_damaged")
	assert_eq(c3.get_hp_ratio(), 1.0, "cf_stack1_does_not_hit_hop2")
	assert_eq(rig.get_active_ricochet_beam_count(), 1, "cf_stack1_shows_1_ricochet_beam")

	# Stack crystal_forest x2 -> ricochet hits c3 as well (2 beams)!
	_import_session_overrides(session, {
		"active_perks": ["crystal_forest", "crystal_forest", "ion_aurora"] as Array[String],
	})
	await physics_frame
	await physics_frame
	assert_lt(c3.get_hp_ratio(), 1.0, "cf_stack2_ricochet_hop2_damaged")
	assert_eq(rig.get_active_ricochet_beam_count(), 2, "cf_stack2_shows_2_ricochet_beams")

	# Verify Ion Aurora rolling combo bonus shards & world-space combo pop (no extra HudCompactLabel).
	arena.clear_harvestables()
	await process_frame
	var s1: StarCrystal = arena.spawn_crystal_at(Vector2(100.0, 0.0), 10.0, 3)
	var s2: StarCrystal = arena.spawn_crystal_at(Vector2(140.0, 0.0), 10.0, 3)
	assert_true(s1.apply_damage(20.0), "ia_shatter_1")
	assert_eq(arena.get_combo_count(), 1, "ia_combo_1_after_first_shatter")
	assert_true(s2.apply_damage(20.0), "ia_shatter_2")
	assert_eq(arena.get_combo_count(), 2, "ia_combo_2_after_second_shatter")
	assert_ge(arena.get_active_combo_effect_count(), 1, "ia_spawns_world_space_combo_pop")
	# Base shards: 3 + 3 = 6; combo 2 bonus on s2: round(3 * 0.15 * 1) = 0 -> min +1 -> 7 total pickups!
	var shard_nodes: int = 0
	for ch: Node in arena.find_children("*", "Area2D", true, false):
		if ch is StarShardPickup:
			shard_nodes += 1
	assert_eq(shard_nodes, 7, "ia_combo_2_awards_bonus_shard")

	# Blackout resets biome shader uniforms to 0.0 while keeping discovered_biomes permanent!
	session.request_manual_warp()
	await process_frame
	_import_session_overrides(session, {"runs_remaining": 0, "aether_energy": 0, "quota_paid": 0})
	assert_true(session.trigger_blackout(), "biomes_blackout_triggers")
	assert_eq(float(planet_mat.get_shader_parameter("crystal_forest_active")), 0.0, "biomes_blackout_clears_cf_uniform")
	assert_eq(float(planet_mat.get_shader_parameter("ion_aurora_active")), 0.0, "biomes_blackout_clears_ia_uniform")
	assert_eq(session.get_discovered_biomes(), ["crystal_forest", "ion_aurora"] as Array[String], "biomes_blackout_keeps_discovered")

	await _unmount_main_session(session)
	return true


func test_shockwave_vent_and_overcharge_chain_effects() -> bool:
	var fake := FakePlatformBridge.new()
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "vent_chain_session_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var rig: MiningRig = arena.get_mining_rig()
	arena.set_auto_pulsar_enabled(false)

	# 1. Shockwave Vent: crystal at 210px is OUTSIDE normal min-heat vent radius (135px),
	#    but INSIDE Shockwave Vent radius (135 * 1.75 = 236.25px) and takes 2x damage!
	arena.clear_harvestables()
	await process_frame
	rig.global_position = Vector2(0.0, 0.0)
	rig.set_pointer_target(rig.global_position)
	_import_session_overrides(session, {"active_perks": ["shockwave_vent"] as Array[String]})
	var saved_rise_rate: float = rig.heat_rise_rate
	rig.heat_rise_rate = 180.0
	rig.set_device_type("mobile")
	rig.set_mobile_boost_held(true)
	var charge_frames: int = 0
	while not rig.can_heat_vent() and charge_frames < 30:
		await physics_frame
		charge_frames += 1
	rig.set_mobile_boost_held(false)
	rig.heat_rise_rate = saved_rise_rate
	var far_crystal: StarCrystal = arena.spawn_crystal_at(Vector2(225.0, 0.0), 200.0, 3)
	var captured_vent: Array[float] = []
	var vent_cb := func(_o: Vector2, _vh: float, hr: float, r: float, d: float) -> void:
		captured_vent.append(hr)
		captured_vent.append(r)
		captured_vent.append(d)
	rig.heat_vented.connect(vent_cb, CONNECT_ONE_SHOT)
	assert_true(rig.try_heat_vent(), "sv_vent_fires")
	assert_eq(captured_vent.size(), 3, "sv_vent_emitted_params")
	var hr: float = captured_vent[0]
	var expected_r: float = lerpf(135.0, 240.0, hr) * 1.75
	var expected_d: float = lerpf(24.0, 90.0, hr) * 2.0
	assert_true(is_equal_approx(captured_vent[1], expected_r), "sv_radius_scaled_1_75x")
	assert_true(is_equal_approx(captured_vent[2], expected_d), "sv_damage_scaled_2x")
	assert_true(is_equal_approx(far_crystal.get_hp_ratio(), (200.0 - expected_d) / 200.0), "sv_damages_crystal_at_225px_2x")

	# 2. Overcharge Chain: small crystal shatter does NOT chain; large crystal shatter DOES chain!
	arena.clear_harvestables()
	await process_frame
	_import_session_overrides(session, {"active_perks": ["overcharge_chain"] as Array[String]})
	var small_src: StarCrystal = arena.spawn_crystal_at(Vector2(0.0, 0.0), 10.0, 3, false)
	var neighbor_a: StarCrystal = arena.spawn_crystal_at(Vector2(90.0, 0.0), 100.0, 3, false)
	assert_false(small_src.is_large, "oc_small_crystal_flag_false")
	assert_true(small_src.apply_damage(20.0), "oc_small_crystal_shatters")
	assert_eq(neighbor_a.get_hp_ratio(), 1.0, "oc_small_shatter_does_not_chain")
	assert_eq(arena.get_active_chain_effect_count(), 0, "oc_small_shatter_no_chain_fx")

	var large_src: StarCrystal = arena.spawn_crystal_at(Vector2(0.0, 0.0), 10.0, 5, true)
	assert_true(large_src.is_large, "oc_large_crystal_flag_true")
	var visual_node := large_src.get_node_or_null("CrystalVisual") as Node2D
	assert_not_null(visual_node, "oc_large_visual_present")
	if visual_node != null:
		assert_ge(visual_node.scale.x, 1.25, "oc_large_crystal_scaled_up")
	assert_true(large_src.apply_damage(20.0), "oc_large_crystal_shatters")
	assert_true(is_equal_approx(neighbor_a.get_hp_ratio(), 0.50), "oc_large_shatter_deals_50_to_neighbor")
	assert_ge(arena.get_active_chain_effect_count(), 1, "oc_large_shatter_spawns_chain_fx")

	# 3. Recursion safety: 4 large crystals spaced 130px apart (radius 155px) -> depth cap = 2 stops before l4!
	arena.clear_harvestables()
	await process_frame
	var l1: StarCrystal = arena.spawn_crystal_at(Vector2(0.0, 0.0), 10.0, 5, true)
	var l2: StarCrystal = arena.spawn_crystal_at(Vector2(130.0, 0.0), 10.0, 5, true)
	var l3: StarCrystal = arena.spawn_crystal_at(Vector2(260.0, 0.0), 10.0, 5, true)
	var l4: StarCrystal = arena.spawn_crystal_at(Vector2(390.0, 0.0), 10.0, 5, true)
	assert_true(l1.apply_damage(20.0), "oc_chain_seed_large_1_shatters")
	assert_false(l2.is_alive(), "oc_chain_depth1_shatters_l2")
	assert_false(l3.is_alive(), "oc_chain_depth2_shatters_l3")
	assert_true(l4.is_alive(), "oc_chain_depth_cap_stops_before_l4")

	await _unmount_main_session(session)
	return true


func test_magnetic_surge_and_emergency_warp_boost_effects() -> bool:
	var fake := FakePlatformBridge.new()
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "mag_warp_session_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var rig: MiningRig = arena.get_mining_rig()
	arena.set_auto_pulsar_enabled(false)

	# 1. Without magnetic_surge: shard 550px away stays idle even while boosting.
	arena.clear_harvestables()
	await process_frame
	rig.global_position = Vector2(-200.0, 0.0)
	rig.set_pointer_target(rig.global_position)
	rig.set_device_type("mobile")
	var far_shard_base: StarShardPickup = arena.spawn_shard_at(Vector2(350.0, 0.0)) # 550px away
	var start_x_base: float = far_shard_base.global_position.x
	rig.set_mobile_boost_held(true)
	for _f: int in range(6):
		await physics_frame
	rig.set_mobile_boost_held(false)
	assert_true(is_equal_approx(far_shard_base.global_position.x, start_x_base), "ms_without_perk_shard_stays_idle")

	# 2. With magnetic_surge: without boost stays idle; WITH boost pulls rapidly toward rig from 550px!
	arena.clear_harvestables()
	await process_frame
	_import_session_overrides(session, {"active_perks": ["magnetic_surge"] as Array[String]})
	rig.global_position = Vector2(-200.0, 0.0)
	rig.set_pointer_target(rig.global_position)
	var far_shard: StarShardPickup = arena.spawn_shard_at(Vector2(350.0, 0.0)) # 550px away
	var x_before_idle: float = far_shard.global_position.x
	for _f: int in range(4):
		await physics_frame
	assert_true(is_equal_approx(far_shard.global_position.x, x_before_idle), "ms_without_boost_shard_stays_idle")

	rig.set_mobile_boost_held(true)
	for _f: int in range(8):
		await physics_frame
	rig.set_mobile_boost_held(false)
	assert_lt(far_shard.global_position.x, x_before_idle - 10.0, "ms_with_boost_pulls_distant_shard")

	# 3. Emergency Warp Boost:
	#    (a) SHIELD_DEPLETED with 0 shards -> 0 bonus (no AFK exploit).
	_import_session_overrides(session, {"active_perks": ["emergency_warp_boost"] as Array[String], "aether_energy": 0, "runs_remaining": 3})
	arena.warp_out(SiphonRunResult.EndReason.SHIELD_DEPLETED)
	await process_frame
	assert_eq(session.get_last_aether_gained(), 0, "ewb_zero_shards_grants_0")
	assert_eq(session.get_last_emergency_warp_bonus(), 0, "ewb_zero_shards_bonus_0")

	#    (b) MANUAL_WARP with 40 shards -> 0 bonus.
	session.start_siphon_run()
	await process_frame
	arena.add_star_shards(40)
	session.request_manual_warp()
	await process_frame
	assert_eq(session.get_last_aether_gained(), 40, "ewb_manual_warp_no_bonus")
	assert_eq(session.get_last_emergency_warp_bonus(), 0, "ewb_manual_warp_bonus_0")

	#    (c) TIMER_EXPIRED with 40 shards -> 0 bonus.
	session.start_siphon_run()
	await process_frame
	arena.add_star_shards(40)
	arena.warp_out(SiphonRunResult.EndReason.TIMER_EXPIRED)
	await process_frame
	assert_eq(session.get_last_aether_gained(), 40, "ewb_timer_expired_no_bonus")
	assert_eq(session.get_last_emergency_warp_bonus(), 0, "ewb_timer_expired_bonus_0")

	#    (d) SHIELD_DEPLETED with 40 shards (1 stack -> +25% = +10 -> 50 Aether, receipt shows (+10)).
	_import_session_overrides(session, {"runs_remaining": 3})
	session.start_siphon_run()
	await process_frame
	arena.add_star_shards(40)
	arena.warp_out(SiphonRunResult.EndReason.SHIELD_DEPLETED)
	await process_frame
	assert_eq(session.get_last_emergency_warp_bonus(), 10, "ewb_shield_depleted_bonus_10")
	assert_eq(session.get_last_aether_gained(), 50, "ewb_shield_depleted_total_50")
	assert_eq(session.get_aether_energy(), 130, "ewb_aether_energy_accumulated_130")
	assert_true(session.get_station_hub().get_receipt_text().contains("(+10 warp)"), "ewb_receipt_shows_bonus_10")

	#    (e) Small base (8 shards, 1 stack -> min floor +4 -> 12 Aether).
	_import_session_overrides(session, {"runs_remaining": 3})
	session.start_siphon_run()
	await process_frame
	arena.add_star_shards(8)
	arena.warp_out(SiphonRunResult.EndReason.SHIELD_DEPLETED)
	await process_frame
	assert_eq(session.get_last_emergency_warp_bonus(), 4, "ewb_small_base_floor_4")
	assert_eq(session.get_last_aether_gained(), 12, "ewb_small_base_total_12")

	await _unmount_main_session(session)
	return true


func test_mutation_perk_end_to_end_cycle_and_blackout_persistence() -> bool:
	var fake := FakePlatformBridge.new()
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "e2e_perk_session_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var rig: MiningRig = arena.get_mining_rig()
	var station: StationHub = session.get_station_hub()
	var overlay: PerkDraftOverlay = station.get_perk_draft_overlay()
	var planet_rect := station.get_node_or_null("%PlanetRect") as ColorRect
	var planet_mat: ShaderMaterial = planet_rect.material as ShaderMaterial if planet_rect != null else null
	arena.set_auto_pulsar_enabled(false)

	# Run 1: earn 45 shards -> warp -> pay Q1 -> Beat 4 completes -> PERK_DRAFT opens!
	arena.add_star_shards(45)
	session.request_manual_warp()
	await process_frame
	assert_true(session.fire_orbital_strike(45), "e2e_q1_strike_fires")
	await _finish_active_strike(session)
	await process_frame
	assert_eq(session.get_state(), GameSession.State.PERK_DRAFT, "e2e_enters_perk_draft_after_beat4")
	assert_true(overlay.visible, "e2e_perk_overlay_visible")

	# Seed crystal_forest into card 0 via save snapshot and pick via UI button signal.
	_import_session_overrides(session, {
		"pending_perk_drafts": 1,
		"current_draft_options": ["crystal_forest", "ion_aurora", "magnetic_surge"] as Array[String],
	})
	await process_frame
	overlay.get_select_button(0).pressed.emit()
	await process_frame
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "e2e_returns_station_after_pick")
	assert_false(overlay.visible, "e2e_overlay_hides_after_pick")
	assert_true(session.get_discovered_biomes().has("crystal_forest"), "e2e_cf_discovered")
	assert_eq(float(planet_mat.get_shader_parameter("crystal_forest_active")), 1.0, "e2e_cf_shader_active")

	# Launch Q2 run and confirm ricochet beam fires in real arena.
	station.get_launch_run_button().pressed.emit()
	await process_frame
	arena.clear_harvestables()
	await process_frame
	rig.global_position = Vector2(0.0, 0.0)
	rig.set_pointer_target(rig.global_position)
	var p1: StarCrystal = arena.spawn_crystal_at(Vector2(100.0, 0.0), 400.0, 3)
	var p2: StarCrystal = arena.spawn_crystal_at(Vector2(230.0, 0.0), 400.0, 3)
	await physics_frame
	await physics_frame
	assert_lt(p1.get_hp_ratio(), 1.0, "e2e_primary_hit")
	assert_lt(p2.get_hp_ratio(), 1.0, "e2e_ricochet_hit_in_q2_run")
	assert_eq(rig.get_active_ricochet_beam_count(), 1, "e2e_ricochet_beam_visible")

	# Burn Q2's 3 runs -> Blackout -> active perk & shader reset, discovered_biomes preserved!
	session.request_manual_warp() # 3 -> 2
	await process_frame
	for _r: int in range(2):
		session.start_siphon_run()
		await process_frame
		session.request_manual_warp()
		await process_frame
	assert_true(session.is_deadline_reached(), "e2e_q2_deadline_reached")
	assert_true(session.trigger_blackout(), "e2e_blackout_executes")
	assert_eq(session.get_perk_stacks("crystal_forest"), 0, "e2e_blackout_clears_active_cf")
	assert_eq(float(planet_mat.get_shader_parameter("crystal_forest_active")), 0.0, "e2e_blackout_clears_shader")
	assert_true(session.get_discovered_biomes().has("crystal_forest"), "e2e_blackout_keeps_discovered_cf")

	await _unmount_main_session(session)
	return true


func test_perk_save_validation_and_json_roundtrip() -> bool:
	# 1. JSON.stringify -> JSON.parse_string round-trip preserves perk_rng_state identically.
	var src := EconomyState.new()
	src.set_perk_draft_seed(314159)
	src.pending_perk_drafts = 2
	var first_draw: Array[String] = src.prepare_perk_draft()
	assert_eq(first_draw.size(), 3, "json_src_first_draw_3")
	var json_text: String = JSON.stringify(src.to_save_dict())
	var parsed: Variant = JSON.parse_string(json_text)
	assert_true(parsed is Dictionary, "json_roundtrip_parsed_dict")
	var dst := EconomyState.new()
	assert_true(dst.from_save_dict(parsed as Dictionary), "json_roundtrip_loads_ok")
	assert_eq(dst.current_draft_options, first_draw, "json_roundtrip_keeps_current_options")
	# Advance both after picking option 0 and confirm identical next draft options (RNG state intact).
	assert_true(bool(src.apply_perk_choice(first_draw[0])["accepted"]), "json_src_pick0")
	assert_true(bool(dst.apply_perk_choice(first_draw[0])["accepted"]), "json_dst_pick0")
	assert_eq(dst.prepare_perk_draft(), src.prepare_perk_draft(), "json_roundtrip_rng_state_matches")

	# 2. Corrupt / oversized pending_perk_drafts clamped to [0, 10] and non-strings dropped.
	var corrupt: Dictionary = src.to_save_dict()
	corrupt["cycle"]["pending_perk_drafts"] = 999
	corrupt["cycle"]["active_perks"] = ["overcharge_burst", 42, {"bad": 1}, null, true, "crystal_forest"]
	corrupt["permanent"]["discovered_biomes"] = ["crystal_forest", 99, null]
	corrupt["permanent"]["seen_narrative_beats"] = [NarrativeCatalog.BEAT_FIRST_STRIKE, "beat1", {"x": 2}]
	assert_true(dst.from_save_dict(corrupt), "corrupt_save_loads_defensively")
	assert_eq(dst.pending_perk_drafts, 10, "corrupt_pending_clamped_max_10")
	assert_eq(dst.active_perks, ["overcharge_burst", "crystal_forest"] as Array[String], "corrupt_active_perks_strings_only_keeps_unknown")
	assert_eq(dst.discovered_biomes, ["crystal_forest"] as Array[String], "corrupt_biomes_strings_only")
	assert_eq(dst.seen_narrative_beats, [NarrativeCatalog.BEAT_FIRST_STRIKE] as Array[String], "corrupt_beats_strings_only")

	var neg_pending: Dictionary = src.to_save_dict()
	neg_pending["cycle"]["pending_perk_drafts"] = -3
	neg_pending["cycle"]["current_draft_options"] = ["crystal_forest", "ion_aurora", "shockwave_vent"]
	assert_true(dst.from_save_dict(neg_pending), "neg_pending_loads_ok")
	assert_eq(dst.pending_perk_drafts, 0, "neg_pending_clamped_to_0")
	assert_eq(dst.current_draft_options.size(), 0, "options_cleared_when_pending_0")

	# 3. Invalid, duplicate, or truncated current_draft_options cleared & regenerated cleanly.
	for bad_case: Array in [
		["crystal_forest", "crystal_forest", "ion_aurora"],
		["crystal_forest", "not_a_real_perk", "ion_aurora"],
		["crystal_forest", "ion_aurora"],
		["crystal_forest", "ion_aurora", "shockwave_vent", "magnetic_surge"],
	]:
		var bad_snap: Dictionary = src.to_save_dict()
		bad_snap["cycle"]["pending_perk_drafts"] = 1
		bad_snap["cycle"]["current_draft_options"] = bad_case
		assert_true(dst.from_save_dict(bad_snap), "bad_options_loads_ok")
		assert_eq(dst.current_draft_options.size(), 0, "bad_options_cleared_on_load")
		var regen: Array[String] = dst.prepare_perk_draft()
		assert_eq(regen.size(), 3, "bad_options_regenerates_3")
		assert_true(regen[0] != regen[1] and regen[1] != regen[2] and regen[0] != regen[2], "bad_options_regenerates_unique_3")

	# 4. Legacy v1 save missing perk_rng_state resets RNG to default seed when loaded onto a used EconomyState.
	var fresh := EconomyState.new()
	fresh.pending_perk_drafts = 1
	var fresh_draw: Array[String] = fresh.prepare_perk_draft()
	var used := EconomyState.new()
	used.set_perk_draft_seed(987654)
	used.pending_perk_drafts = 1
	used.prepare_perk_draft()
	var legacy_v1: Dictionary = EconomyState.new().to_save_dict()
	(legacy_v1["cycle"] as Dictionary).erase("pending_perk_drafts")
	(legacy_v1["cycle"] as Dictionary).erase("current_draft_options")
	(legacy_v1["cycle"] as Dictionary).erase("perk_rng_state")
	assert_true(used.from_save_dict(legacy_v1), "legacy_v1_onto_used_loads_ok")
	used.pending_perk_drafts = 1
	assert_eq(used.prepare_perk_draft(), fresh_draw, "legacy_v1_resets_perk_rng_state_to_default")

	return true


func test_perk_draft_fallback_strike_and_import_from_title_or_run() -> bool:
	var fake := FakePlatformBridge.new()
	# 1. import_save_snapshot() during State.TITLE (before deferred _begin_initial_boot runs!).
	var services: PlatformServicesNode = _get_platform_services()
	assert_not_null(services, "import_title_services_present")
	services.set_bridge(fake)
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var title_session := packed.instantiate() as GameSession
	root.add_child(title_session)
	# Immediately import mid-draft snapshot while still in State.TITLE (before deferred boot).
	assert_eq(title_session.get_state(), GameSession.State.TITLE, "import_title_starts_in_title")
	_import_session_overrides(title_session, {
		"pending_perk_drafts": 1,
		"current_draft_options": ["crystal_forest", "ion_aurora", "shockwave_vent"] as Array[String],
	})
	assert_eq(title_session.get_state(), GameSession.State.PERK_DRAFT, "import_title_enters_perk_draft")
	assert_true(title_session.get_station_hub().visible, "import_title_shows_station_hub")
	assert_true(title_session.get_station_hub().get_perk_draft_overlay().visible, "import_title_shows_overlay")
	assert_false(title_session.get_arena().visible, "import_title_hides_arena")
	# Wait 2 frames so deferred _begin_initial_boot() executes — must NOT overwrite PERK_DRAFT with SIPHON_RUN!
	await process_frame
	await process_frame
	assert_eq(title_session.get_state(), GameSession.State.PERK_DRAFT, "boot_does_not_overwrite_imported_perk_draft")
	assert_true(title_session.get_station_hub().get_perk_draft_overlay().visible, "boot_keeps_overlay_visible")
	await _unmount_main_session(title_session)

	# 2. import_save_snapshot() during active State.SIPHON_RUN pauses/hides arena, shows station & draft overlay.
	var session: GameSession = await _mount_session(fake)
	assert_eq(session.get_state(), GameSession.State.SIPHON_RUN, "import_run_starts_in_siphon_run")
	_import_session_overrides(session, {
		"pending_perk_drafts": 1,
		"current_draft_options": ["crystal_forest", "ion_aurora", "magnetic_surge"] as Array[String],
	})
	await process_frame
	assert_eq(session.get_state(), GameSession.State.PERK_DRAFT, "import_run_enters_perk_draft")
	assert_false(session.get_arena().visible, "import_run_hides_arena")
	assert_true(session.get_arena().is_paused(), "import_run_pauses_arena")
	assert_true(session.get_station_hub().visible, "import_run_shows_station_hub")
	assert_true(session.get_station_hub().get_perk_draft_overlay().visible, "import_run_shows_overlay")

	# Pick perk -> transitions to STATION_HUB cleanly and can launch next run.
	assert_true(session.select_perk("crystal_forest"), "import_run_pick_perk_ok")
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "import_run_returns_station_hub")

	# 3. Fallback fire_orbital_strike() when play_orbital_strike() returns false (presenter busy) opens PERK_DRAFT on quota payoff.
	_import_session_overrides(session, {"aether_energy": 60, "quota_index": 1, "quota_paid": 0, "runs_remaining": 3})
	var opened_events: Array[int] = []
	var opened_cb := func(_opts: Array[String], cnt: int) -> void: opened_events.append(cnt)
	session.perk_draft_opened.connect(opened_cb)
	var presenter: OrbitalStrikePresenter = session.get_station_hub().get_presenter()
	presenter.set_auto_step_enabled(false)
	assert_true(presenter.start_strike(0.0, 0.0, 0.05, 0.05, false), "fallback_draft_make_presenter_busy")
	assert_true(session.fire_orbital_strike(45), "fallback_draft_strike_fires")
	presenter.cancel_strike()
	presenter.set_auto_step_enabled(true)
	assert_eq(session.get_quota_index(), 2, "fallback_draft_quota_committed")
	assert_eq(session.get_pending_perk_drafts(), 1, "fallback_draft_pending_1")
	assert_eq(session.get_state(), GameSession.State.PERK_DRAFT, "fallback_draft_opens_perk_draft")
	assert_eq(opened_events.size(), 1, "fallback_draft_emits_opened_once")
	assert_true(session.get_station_hub().get_perk_draft_overlay().visible, "fallback_draft_overlay_visible")
	session.perk_draft_opened.disconnect(opened_cb)

	await _unmount_main_session(session)
	return true


func test_arena_antitunneling_warp_cap_pause_ring_and_shader_uniforms() -> bool:
	# 1. Magnetic Surge 2-stack at 30 Hz (delta = 1/30) MUST NOT tunnel past the rig!
	var shard_scene: PackedScene = load("res://scenes/arena/star_shard_pickup.tscn") as PackedScene
	var shard := shard_scene.instantiate() as StarShardPickup
	root.add_child(shard)
	shard.global_position = Vector2(30.0, 0.0)
	var accel_mult: float = PerkCatalog.get_magnetic_surge_accel_mult(2)
	var speed_mult: float = PerkCatalog.get_magnetic_surge_speed_mult(2)
	shard.launch(Vector2(-shard.max_pull_speed * speed_mult, 0.0))
	var collected_flag: Array[bool] = []
	shard.collected.connect(func(_amt: int) -> void: collected_flag.append(true))
	shard.step_pickup(1.0 / 30.0, Vector2.ZERO, PerkCatalog.MAGNETIC_SURGE_RADIUS, 28.0, accel_mult, speed_mult)
	assert_eq(collected_flag.size(), 1, "ms_2stack_30hz_no_tunneling")
	if is_instance_valid(shard) and not shard.is_queued_for_deletion():
		shard.queue_free()
	await process_frame

	# 2. Emergency Warp Boost stack balance cap: stack 1 unchanged (+25%, min +4), capped at 75%!
	assert_eq(PerkCatalog.get_emergency_warp_bonus(40, 1), 10, "ewb_cap_stack1_40")
	assert_eq(PerkCatalog.get_emergency_warp_bonus(8, 1), 4, "ewb_cap_stack1_floor_4")
	assert_eq(PerkCatalog.get_emergency_warp_bonus(40, 2), 20, "ewb_cap_stack2_40")
	assert_eq(PerkCatalog.get_emergency_warp_bonus(40, 3), 30, "ewb_cap_stack3_40")
	assert_eq(PerkCatalog.get_emergency_warp_bonus(40, 4), 30, "ewb_cap_stack4_capped_75pct")
	assert_eq(PerkCatalog.get_emergency_warp_bonus(100, 4), 75, "ewb_cap_stack4_100_capped_75")
	assert_eq(PerkCatalog.get_emergency_warp_bonus(8, 4), 6, "ewb_cap_stack4_8_no_suicide_exploit")
	assert_eq(PerkCatalog.get_emergency_warp_bonus(0, 4), 0, "ewb_cap_zero_base_0")

	# 3. ComboPopEffect centered draw_string box (96px wide, no width=-1.0).
	var combo_src: String = FileAccess.get_file_as_string("res://scripts/arena/combo_pop_effect.gd")
	assert_true(combo_src.contains("Vector2(-48.0, rise_y)"), "combo_pop_centered_origin")
	assert_true(combo_src.contains("96.0"), "combo_pop_centered_width_96")
	assert_false(combo_src.contains("-1.0"), "combo_pop_no_unbounded_width")

	# 4. MiningRig pause ring cleanup & reset.
	var rig_src: String = FileAccess.get_file_as_string("res://scripts/arena/mining_rig.gd")
	var reset_start: int = rig_src.find("func reset_for_run(")
	var set_active_start: int = rig_src.find("func set_active(")
	var reset_body: String = rig_src.substr(reset_start, set_active_start - reset_start)
	assert_true(reset_body.contains("_magnet_pulse_phase = 0.0"), "rig_resets_magnet_pulse_phase_in_reset_for_run")
	assert_true(reset_body.contains("queue_redraw()"), "rig_reset_for_run_queues_redraw")
	assert_true(rig_src.contains("_mobile_boost_held = false\n\t\tqueue_redraw()"), "rig_set_paused_queues_redraw")

	# 5. planet_sphere.gdshader promotes biome/rim colors to source_color uniforms & blends outer_halo.
	var shader: Shader = load("res://shaders/planet_sphere.gdshader") as Shader
	assert_not_null(shader, "planet_shader_loads")
	var uniform_names: Array[String] = []
	for u: Dictionary in shader.get_shader_uniform_list():
		uniform_names.append(str(u.get("name", "")))
	for expected_u: String in [
		"forest_primary_color",
		"forest_secondary_color",
		"aurora_primary_color",
		"aurora_secondary_color",
		"aurora_rim_color",
	]:
		assert_true(uniform_names.has(expected_u), "planet_shader_uniform_%s" % expected_u)
	var shader_code: String = FileAccess.get_file_as_string("res://shaders/planet_sphere.gdshader")
	assert_true(shader_code.contains("uniform vec4 forest_primary_color : source_color"), "planet_shader_forest_source_color")
	assert_true(shader_code.contains("uniform vec4 aurora_primary_color : source_color"), "planet_shader_aurora_source_color")
	assert_true(shader_code.contains("uniform vec4 aurora_rim_color : source_color"), "planet_shader_rim_source_color")
	assert_true(shader_code.contains("mix(atmo_color.rgb, aurora_rim_color.rgb, ion_aurora_active"), "planet_shader_halo_blends_ion_aurora")

	return true


func test_ion_aurora_cooling_combo_expiry_cap_and_chain_combo() -> bool:
	var fake := FakePlatformBridge.new()
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "ia_extra_session_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	var arena: SiphonRunArena = session.get_arena()
	var rig: MiningRig = arena.get_mining_rig()
	arena.set_auto_pulsar_enabled(false)
	arena.clear_harvestables()
	await process_frame

	# 1. Actual cooling over physics frames: baseline vs Ion Aurora (+45%).
	rig.set_device_type("mobile")
	var saved_rise: float = rig.heat_rise_rate
	rig.heat_rise_rate = 300.0
	rig.set_mobile_boost_held(true)
	for _f: int in range(10):
		await physics_frame
	rig.set_mobile_boost_held(false)
	rig.heat_rise_rate = saved_rise
	var start_heat_base: float = rig.get_siphon_heat()
	assert_gt(start_heat_base, 30.0, "ia_cool_base_has_heat")
	for _f: int in range(10):
		await physics_frame
	var cooled_base: float = start_heat_base - rig.get_siphon_heat()

	# Reset heat and apply Ion Aurora x1.
	rig.reset_for_run(arena.get_arena_bounds().get_center())
	_import_session_overrides(session, {"active_perks": ["ion_aurora"] as Array[String]})
	rig.heat_rise_rate = 300.0
	rig.set_mobile_boost_held(true)
	for _f: int in range(10):
		await physics_frame
	rig.set_mobile_boost_held(false)
	rig.heat_rise_rate = saved_rise
	var start_heat_ia: float = rig.get_siphon_heat()
	for _f: int in range(10):
		await physics_frame
	var cooled_ia: float = start_heat_ia - rig.get_siphon_heat()
	assert_gt(cooled_ia, cooled_base * 1.35, "ia_cools_significantly_faster_over_physics_frames")

	# 2. Combo cap (10) & 3.0s expiry.
	arena.clear_harvestables()
	await process_frame
	for i: int in range(12):
		var c: StarCrystal = arena.spawn_crystal_at(Vector2(-300.0 + float(i) * 40.0, -100.0), 10.0, 2, false)
		c.apply_damage(20.0)
	assert_eq(arena.get_combo_count(), PerkCatalog.ION_AURORA_COMBO_CAP, "ia_combo_capped_at_10")
	# Simulate 3.05s of run time -> combo expires back to 0.
	arena._physics_process(3.05)
	assert_eq(arena.get_combo_count(), 0, "ia_combo_expires_after_3s")

	# 3. Ion Aurora + Overcharge Chain combo interaction: large shatter chains small neighbor -> combo 2 + FX!
	arena.clear_harvestables()
	await process_frame
	_import_session_overrides(session, {"active_perks": ["ion_aurora", "overcharge_chain"] as Array[String]})
	var large_c: StarCrystal = arena.spawn_crystal_at(Vector2(0.0, 0.0), 10.0, 5, true)
	var neighbor_c: StarCrystal = arena.spawn_crystal_at(Vector2(80.0, 0.0), 20.0, 3, false)
	assert_true(large_c.apply_damage(20.0), "ia_oc_large_shatters")
	assert_false(neighbor_c.is_alive(), "ia_oc_chain_shatters_neighbor")
	assert_eq(arena.get_combo_count(), 2, "ia_oc_chain_advances_combo_to_2")
	assert_ge(arena.get_active_combo_effect_count(), 1, "ia_oc_spawns_combo_pop_fx")
	assert_ge(arena.get_active_chain_effect_count(), 1, "ia_oc_spawns_chain_fx")

	# 4. _finish_run() pauses active arena effects (no runaway animations while hidden behind station).
	arena.warp_out(SiphonRunResult.EndReason.MANUAL_WARP)
	await process_frame
	var fx_layer: Node = arena.get_node_or_null("EffectsLayer")
	assert_not_null(fx_layer, "ia_oc_effects_layer_present")
	var paused_fx_count: int = 0
	var unpaused_fx_count: int = 0
	if fx_layer != null:
		for child: Node in fx_layer.get_children():
			if child is TimedArenaEffect:
				if (child as TimedArenaEffect).is_paused():
					paused_fx_count += 1
				else:
					unpaused_fx_count += 1
	assert_eq(unpaused_fx_count, 0, "finish_run_pauses_all_active_fx")
	assert_ge(paused_fx_count, 2, "finish_run_checked_both_fx")

	await _unmount_main_session(session)
	return true


func test_narrative_catalog_and_external_url_contract() -> bool:
	assert_eq(NarrativeCatalog.get_speaker_label(), "DR. NARA", "narrative_speaker_label")
	var expected_beats: Array[String] = ["run_start", "first_strike", "first_biome", "act1_complete"]
	assert_eq(NarrativeCatalog.ALL_BEATS, expected_beats, "narrative_all_beats_exact_order")
	assert_true(NarrativeCatalog.validate_all_beats(), "narrative_catalog_validates_all_beats")
	assert_false(NarrativeCatalog.has_beat("unknown_beat"), "narrative_rejects_unknown_beat")
	assert_eq(NarrativeCatalog.get_line("unknown_beat"), "", "narrative_unknown_beat_empty")

	for beat_id: String in NarrativeCatalog.ALL_BEATS:
		assert_true(NarrativeCatalog.has_beat(beat_id), "narrative_has_beat_%s" % beat_id)
		var line: String = NarrativeCatalog.get_line(beat_id)
		assert_false(line.is_empty(), "narrative_non_empty_%s" % beat_id)
		assert_true(NarrativeCatalog.is_single_sentence(line), "narrative_single_sentence_%s" % beat_id)
		var wc: int = NarrativeCatalog.count_words(line)
		assert_ge(float(wc), 1.0, "narrative_word_count_pos_%s" % beat_id)
		assert_le(float(wc), 10.0, "narrative_word_count_le_10_%s" % beat_id)
		assert_false(_text_has_emoji(line), "narrative_no_emoji_%s" % beat_id)
		assert_false(_text_has_esc_word(line), "narrative_no_esc_%s" % beat_id)
		assert_false(line.to_lower().contains("credit"), "narrative_no_credit_%s" % beat_id)
		assert_false(line.contains("$"), "narrative_no_dollar_%s" % beat_id)

	var base_bridge := PlatformBridge.new()
	assert_false(base_bridge.open_external_url("https://store.steampowered.com/"), "base_bridge_open_url_noop_false")
	var fake := FakePlatformBridge.new()
	fake.external_links_allowed = false
	assert_false(fake.open_external_url("https://store.steampowered.com/"), "fake_bridge_blocks_url_when_disallowed")
	assert_eq(fake.opened_urls.size(), 0, "fake_bridge_no_url_recorded_when_blocked")
	fake.external_links_allowed = true
	fake.open_url_result = true
	assert_false(fake.open_external_url(""), "fake_bridge_rejects_empty_url")
	assert_false(fake.open_external_url("   "), "fake_bridge_rejects_whitespace_url")
	assert_false(fake.open_external_url("http://example.com/"), "fake_bridge_rejects_non_https_url")
	assert_eq(fake.opened_urls.size(), 0, "fake_bridge_no_invalid_url_recorded")
	assert_true(fake.open_external_url("  https://store.steampowered.com/  "), "fake_bridge_allows_url")
	assert_eq(fake.opened_urls, ["https://store.steampowered.com/"] as Array[String], "fake_bridge_records_trimmed_url")
	fake.open_url_result = false
	assert_false(fake.open_external_url("https://store.steampowered.com/app/2"), "fake_bridge_respects_open_url_result")
	assert_eq(fake.opened_urls.size(), 1, "fake_bridge_does_not_record_failed_url")
	return true


func test_economy_act1_climax_and_narrative_state() -> bool:
	assert_eq(UpgradeCatalog.ACT1_QUOTA_COUNT, 5, "act1_quota_count_is_5")
	var eco := EconomyState.new()
	assert_false(eco.pending_act1_complete, "eco_pending_act1_default_false")
	assert_false(eco.endless_mode, "eco_endless_default_false")
	assert_false(eco.act1_completed, "eco_act1_completed_default_false")

	# Q1..Q4 payoffs never complete Q5.
	assert_false(eco.would_complete_quota(45, UpgradeCatalog.ACT1_QUOTA_COUNT), "q1_does_not_complete_q5")
	assert_false(eco.would_complete_quota(45 + 90 + 150 + 225, UpgradeCatalog.ACT1_QUOTA_COUNT), "q1_to_q4_does_not_complete_q5")
	# Single rollover crossing Q5 (Q1 -> Q6) returns true!
	assert_true(eco.would_complete_quota(45 + 90 + 150 + 225 + 320, UpgradeCatalog.ACT1_QUOTA_COUNT), "rollover_to_q6_completes_q5")

	# Advance to Q4 paid 0 -> Q4->Q6 rollover returns true; partial Q4 does not.
	eco.apply_quota_credit(45 + 90 + 150)
	assert_eq(eco.quota_index, 4, "eco_at_q4")
	assert_false(eco.would_complete_quota(225, UpgradeCatalog.ACT1_QUOTA_COUNT), "q4_exact_does_not_complete_q5")
	assert_true(eco.would_complete_quota(225 + 320, UpgradeCatalog.ACT1_QUOTA_COUNT), "q4_to_q6_rollover_completes_q5")

	# Advance to Q5 exact payoff -> returns true; short by 1 -> false.
	eco.apply_quota_credit(225)
	assert_eq(eco.quota_index, 5, "eco_at_q5")
	assert_false(eco.would_complete_quota(319, UpgradeCatalog.ACT1_QUOTA_COUNT), "q5_short_does_not_complete")
	assert_true(eco.would_complete_quota(320, UpgradeCatalog.ACT1_QUOTA_COUNT), "q5_exact_completes")

	# Narrative beat deduplication (permanent).
	assert_false(eco.has_seen_narrative(NarrativeCatalog.BEAT_RUN_START), "narrative_unseen_initially")
	assert_true(eco.mark_narrative_seen(NarrativeCatalog.BEAT_RUN_START), "narrative_first_mark_returns_true")
	assert_false(eco.mark_narrative_seen(NarrativeCatalog.BEAT_RUN_START), "narrative_repeat_mark_returns_false")
	assert_false(eco.mark_narrative_seen("nonexistent_beat"), "narrative_invalid_mark_returns_false")
	assert_true(eco.has_seen_narrative(NarrativeCatalog.BEAT_RUN_START), "narrative_marked_seen")
	assert_eq(eco.seen_narrative_beats.size(), 1, "narrative_seen_list_deduped")

	# Defensive save invariants: filter/dedupe seen_narrative_beats, enforce endless/pending/completed consistency,
	# and persist pending_act1_is_repeat inside cycle (default false, no schema bump).
	var dirty_snap: Dictionary = eco.to_save_dict()
	dirty_snap["permanent"]["seen_narrative_beats"] = [
		NarrativeCatalog.BEAT_RUN_START,
		"unknown_future_beat",
		NarrativeCatalog.BEAT_RUN_START,
		NarrativeCatalog.BEAT_FIRST_STRIKE,
		"",
	]
	dirty_snap["cycle"]["endless_mode"] = true
	dirty_snap["cycle"]["pending_act1_complete"] = true
	dirty_snap["cycle"]["pending_act1_is_repeat"] = true
	var dirty_loaded := EconomyState.new()
	assert_true(dirty_loaded.from_save_dict(dirty_snap), "dirty_save_loads_defensively")
	assert_eq(
		dirty_loaded.seen_narrative_beats,
		[NarrativeCatalog.BEAT_RUN_START, NarrativeCatalog.BEAT_FIRST_STRIKE] as Array[String],
		"save_filters_and_dedupes_seen_narrative_beats"
	)
	assert_true(dirty_loaded.endless_mode, "contradictory_save_preserves_endless_mode")
	assert_false(dirty_loaded.pending_act1_complete, "contradictory_endless_forces_pending_act1_false")
	assert_false(dirty_loaded.pending_act1_is_repeat, "contradictory_endless_forces_repeat_false")

	var pending_unmarked_snap: Dictionary = eco.to_save_dict()
	pending_unmarked_snap["cycle"]["endless_mode"] = false
	pending_unmarked_snap["cycle"]["pending_act1_complete"] = true
	pending_unmarked_snap["cycle"]["pending_act1_is_repeat"] = true
	pending_unmarked_snap["permanent"]["act1_completed"] = false
	var unmarked_loaded := EconomyState.new()
	assert_true(unmarked_loaded.from_save_dict(pending_unmarked_snap), "pending_without_act1_loads")
	assert_true(unmarked_loaded.act1_completed, "pending_act1_forces_act1_completed_true")
	assert_false(unmarked_loaded.endless_mode, "pending_act1_forces_endless_false")
	assert_true(unmarked_loaded.pending_act1_is_repeat, "pending_act1_preserves_is_repeat_true")

	var repeat_missing_snap: Dictionary = eco.to_save_dict()
	repeat_missing_snap["cycle"].erase("pending_act1_is_repeat")
	var repeat_default_loaded := EconomyState.new()
	assert_true(repeat_default_loaded.from_save_dict(repeat_missing_snap), "missing_repeat_key_loads")
	assert_false(repeat_default_loaded.pending_act1_is_repeat, "missing_repeat_key_defaults_false")

	var not_pending_snap: Dictionary = eco.to_save_dict()
	not_pending_snap["cycle"]["pending_act1_complete"] = false
	not_pending_snap["cycle"]["pending_act1_is_repeat"] = true
	var not_pending_loaded := EconomyState.new()
	assert_true(not_pending_loaded.from_save_dict(not_pending_snap), "not_pending_with_repeat_loads")
	assert_false(not_pending_loaded.pending_act1_is_repeat, "not_pending_clears_stale_is_repeat")

	var helper_eco := EconomyState.new()
	assert_true(helper_eco.mark_act1_quota_completed(), "mark_act1_first_returns_true")
	assert_true(helper_eco.act1_completed, "mark_act1_sets_completed")
	assert_true(helper_eco.pending_act1_complete, "mark_act1_sets_pending")
	assert_false(helper_eco.pending_act1_is_repeat, "mark_act1_first_not_repeat")
	assert_false(helper_eco.endless_mode, "mark_act1_ensures_not_endless")
	helper_eco.pending_act1_complete = false
	assert_false(helper_eco.mark_act1_quota_completed(), "mark_act1_repeat_returns_false")
	assert_true(helper_eco.pending_act1_is_repeat, "mark_act1_repeat_sets_is_repeat_true")
	assert_true(helper_eco.pending_act1_complete, "mark_act1_repeat_sets_pending")
	var repeat_saved: Dictionary = helper_eco.to_save_dict()
	assert_true(bool(repeat_saved["cycle"]["pending_act1_is_repeat"]), "save_serializes_pending_act1_is_repeat")
	helper_eco.start_endless_mode()
	assert_false(helper_eco.pending_act1_is_repeat, "start_endless_clears_is_repeat")
	helper_eco.mark_act1_quota_completed()
	helper_eco.start_new_cycle()
	assert_false(helper_eco.pending_act1_is_repeat, "start_new_cycle_clears_is_repeat")

	# Pending act1 complete round-trips and defaults false on legacy snapshots without key.
	eco.pending_act1_complete = true
	eco.act1_completed = true
	eco.discovered_biomes.append(PerkCatalog.BIOME_CRYSTAL_FOREST)
	eco.planet_restoration = 0.375
	eco.record_peak_restoration()
	eco.legacy_points = 12
	var snap: Dictionary = eco.to_save_dict()
	assert_true(bool(snap["cycle"]["pending_act1_complete"]), "save_serializes_pending_act1_complete")

	var loaded := EconomyState.new()
	assert_true(loaded.from_save_dict(snap), "load_pending_act1_valid")
	assert_true(loaded.pending_act1_complete, "load_restores_pending_act1_complete")
	assert_true(loaded.act1_completed, "load_restores_act1_completed")
	assert_eq(loaded.seen_narrative_beats, [NarrativeCatalog.BEAT_RUN_START] as Array[String], "load_restores_seen_beats")

	# Backward-compatibility: missing key defaults false without schema bump.
	assert_eq(int(snap["schema_version"]), 1, "schema_version_stays_1")
	snap["cycle"].erase("pending_act1_complete")
	var legacy_loaded := EconomyState.new()
	assert_true(legacy_loaded.from_save_dict(snap), "legacy_snapshot_still_loads")
	assert_false(legacy_loaded.pending_act1_complete, "missing_pending_act1_defaults_false")

	# Endless mode clears pending_act1_complete and Q6+ no longer completes Q5.
	loaded.start_endless_mode()
	assert_true(loaded.endless_mode, "start_endless_sets_flag")
	assert_false(loaded.pending_act1_complete, "start_endless_clears_pending")
	assert_false(loaded.would_complete_quota(999, UpgradeCatalog.ACT1_QUOTA_COUNT), "endless_q6_never_completes_q5")
	loaded.apply_quota_credit(320)
	assert_eq(loaded.quota_index, 6, "loaded_at_q6")
	assert_false(loaded.would_complete_quota(433, UpgradeCatalog.ACT1_QUOTA_COUNT), "q6_exact_never_completes_q5")

	# New cycle resets cycle state + endless + pending, preserves ALL permanent state + Relay Reserve.
	loaded.legacy_upgrade_levels[UpgradeCatalog.ID_LEGACY_STARTING_AETHER] = 2
	loaded.pending_act1_complete = true
	loaded.pending_perk_drafts = 2
	loaded.active_perks.append(PerkCatalog.ID_CRYSTAL_FOREST)
	loaded.start_new_cycle()
	assert_eq(loaded.quota_index, 1, "new_cycle_resets_quota_1")
	assert_false(loaded.endless_mode, "new_cycle_clears_endless")
	assert_false(loaded.pending_act1_complete, "new_cycle_clears_pending_act1")
	assert_eq(loaded.pending_perk_drafts, 0, "new_cycle_clears_pending_drafts")
	assert_eq(loaded.active_perks.size(), 0, "new_cycle_clears_active_perks")
	assert_eq(loaded.aether_energy, 16, "new_cycle_grants_relay_reserve_aether")
	assert_true(loaded.act1_completed, "new_cycle_keeps_act1_completed")
	assert_eq(loaded.legacy_points, 16, "new_cycle_keeps_legacy_points")
	assert_eq(loaded.discovered_biomes, [PerkCatalog.BIOME_CRYSTAL_FOREST] as Array[String], "new_cycle_keeps_biomes")
	assert_eq(loaded.best_restoration_pct, 0.375, "new_cycle_keeps_best_restoration")
	assert_eq(loaded.seen_narrative_beats, [NarrativeCatalog.BEAT_RUN_START] as Array[String], "new_cycle_keeps_seen_beats")
	return true


func test_act1_eerie_contrast_state_machine_endless_and_new_cycle() -> bool:
	var fake := FakePlatformBridge.new()
	fake.external_links_allowed = true
	var session: GameSession = await _mount_session(fake)
	assert_not_null(session, "act1_sm_session_instantiates")
	if session == null:
		await _unmount_main_session(null)
		return true

	var station: StationHub = session.get_station_hub()
	var presenter: OrbitalStrikePresenter = station.get_presenter()
	presenter.set_auto_step_enabled(false)

	# 1. Verify OrbitalStrikePresenter Beat 4 durations (normal vs Turbo, standard vs Eerie Contrast).
	assert_eq(presenter.get_beat_duration(OrbitalStrikePresenter.Beat.SETTLE, false), 0.60, "beat4_standard_normal_0_6s")
	assert_true(is_equal_approx(presenter.get_beat_duration(OrbitalStrikePresenter.Beat.SETTLE, true), 0.21), "beat4_standard_turbo_0_21s")
	assert_eq(presenter.get_beat_duration(OrbitalStrikePresenter.Beat.SETTLE, false, true), 2.0, "beat4_eerie_normal_2_0s")
	assert_true(is_equal_approx(presenter.get_beat_duration(OrbitalStrikePresenter.Beat.SETTLE, true, true), 0.70), "beat4_eerie_turbo_0_70s")

	var act1_signals: Array[int] = [0]
	var new_cycle_signals: Array[int] = [0]
	var blackout_signals: Array[int] = [0]
	session.act1_completed.connect(func() -> void: act1_signals[0] += 1)
	session.new_cycle_started.connect(func() -> void: new_cycle_signals[0] += 1)
	session.blackout_triggered.connect(func() -> void: blackout_signals[0] += 1)

	# Enter station & stage Q4 -> Q5 exact completion? First test exact Q5 payoff with Turbo OFF (2.0s pullback).
	session.request_manual_warp()
	await process_frame
	_import_session_overrides(session, {
		"quota_index": 5,
		"quota_paid": 0,
		"runs_remaining": 2,
		"aether_energy": 320,
		"strikes_fired_count": 4,
		"turbo_strike_unlocked": true,
		"turbo_strike_enabled": false,
		"planet_restoration": 0.30,
		"nebula_depletion": 0.36,
	}, {"legacy_points": 8})
	await process_frame

	assert_true(session.fire_orbital_strike(320), "q5_strike_fires")
	# Step through Beat 1 (0.60), Beat 2 (0.40), Beat 3 (1.40 + hitstop recovery).
	presenter.step_sequence(0.61)
	presenter.step_sequence(0.41)
	var hs_deadline: int = Time.get_ticks_msec() + 250
	while presenter.is_hitstop_active() and Time.get_ticks_msec() < hs_deadline:
		await process_frame
	presenter.step_sequence(1.41)
	assert_eq(presenter.get_current_beat(), OrbitalStrikePresenter.Beat.SETTLE, "q5_entered_beat4_settle")
	assert_true(presenter.is_eerie_contrast_active(), "q5_enabled_eerie_contrast")
	# Halfway into 2.0s Beat 4: still settling AND WorldPivot pulled back (< 1.0), while nebula stays full-bleed!
	presenter.step_sequence(1.0)
	await process_frame
	assert_eq(presenter.get_current_beat(), OrbitalStrikePresenter.Beat.SETTLE, "q5_still_in_2s_eerie_settle_at_1s")
	assert_lt(station.get_world_pivot_scale().x, 0.96, "q5_beat4_pulls_world_pivot_back")
	assert_true(station.is_nebula_backdrop_full_bleed(), "q5_beat4_nebula_stays_full_bleed")
	# Finish remaining 1.0s -> transitions to ACT1_COMPLETE (BEFORE Q5 PERK_DRAFT!).
	presenter.step_sequence(1.05)
	await process_frame
	assert_eq(session.get_state(), GameSession.State.ACT1_COMPLETE, "q5_enters_act1_complete_before_perk_draft")
	assert_true(session.get_economy_state().act1_completed, "q5_sets_act1_completed_permanent")
	assert_true(session.get_economy_state().pending_act1_complete, "q5_sets_pending_act1_complete")
	assert_eq(session.get_pending_perk_drafts(), 1, "q5_queued_perk_draft_preserved")
	assert_eq(act1_signals[0], 1, "q5_emits_act1_completed_once")
	assert_true(is_equal_approx(session.get_planet_restoration(), 0.375), "q5_restoration_37_5_pct")
	assert_true(is_equal_approx(session.get_nebula_depletion(), 0.450), "q5_depletion_45_pct")
	assert_eq(session.get_legacy_points(), 12, "q5_legacy_points_12")

	# Guards while in ACT1_COMPLETE.
	assert_false(session.fire_orbital_strike(), "act1_blocks_strike")
	assert_false(session.purchase_upgrade(UpgradeCatalog.ID_RIG_LASER_POWER), "act1_blocks_upgrade")
	assert_false(session.trigger_blackout(), "act1_blocks_blackout")
	assert_false(session.request_extra_run_ad(), "act1_blocks_ad")
	assert_false(session.select_perk(PerkCatalog.ID_CRYSTAL_FOREST), "act1_blocks_perk_select")
	session.set_turbo_strike_enabled(true)
	assert_false(session.is_turbo_strike_enabled(), "act1_blocks_turbo_toggle")
	session.start_siphon_run()
	assert_eq(session.get_state(), GameSession.State.ACT1_COMPLETE, "act1_blocks_start_run")

	# Pause guards Steam link, continue_endless, and start_new_cycle.
	fake.simulate_pause(true)
	await process_frame
	assert_false(session.open_steam_page(), "act1_steam_blocked_when_paused")
	assert_false(session.continue_endless(), "act1_endless_blocked_when_paused")
	assert_false(session.start_new_cycle(), "act1_new_cycle_blocked_when_paused")
	fake.simulate_pause(false)
	await process_frame

	# Steam link respects external_links_allowed.
	fake.external_links_allowed = false
	assert_false(session.open_steam_page(), "act1_steam_blocked_when_portal_disallows")
	assert_eq(fake.opened_urls.size(), 0, "act1_steam_no_url_recorded_when_disallowed")
	fake.external_links_allowed = true
	assert_true(session.open_steam_page(), "act1_steam_allowed_when_portal_permits")
	assert_eq(fake.opened_urls.size(), 1, "act1_steam_records_url")
	assert_true(fake.opened_urls[0].begins_with("https://store.steampowered.com/"), "act1_steam_url_is_placeholder_steam")

	# CONTINUE ENDLESS -> sets endless_mode=true, opens Q5's queued PERK_DRAFT!
	assert_true(session.continue_endless(), "act1_continue_endless_succeeds")
	assert_true(session.get_economy_state().endless_mode, "act1_continue_enables_endless_mode")
	assert_false(session.get_economy_state().pending_act1_complete, "act1_continue_clears_pending")
	assert_eq(session.get_state(), GameSession.State.PERK_DRAFT, "act1_continue_opens_q5_perk_draft")
	await _pick_first_perk_if_pending(session, false)
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "after_q5_perk_enters_station_hub")

	# Q6 payoff in Endless mode does NOT re-trigger ACT1_COMPLETE or Eerie Contrast!
	_import_session_overrides(session, {"aether_energy": 433, "quota_index": 6, "quota_paid": 0})
	assert_true(session.fire_orbital_strike(433), "q6_endless_strike_fires")
	await _finish_active_strike(session)
	assert_false(presenter.is_eerie_contrast_active(), "q6_endless_no_eerie_contrast")
	assert_eq(session.get_state(), GameSession.State.PERK_DRAFT, "q6_endless_goes_straight_to_perk_draft")
	assert_false(session.get_economy_state().pending_act1_complete, "q6_endless_does_not_set_pending_act1")
	await _pick_first_perk_if_pending(session, false)

	# Repeat Cycle Q5 payoff with Turbo ON triggers 0.70s Eerie Contrast + ACT1_COMPLETE (act1_completed not re-emitted)!
	_import_session_overrides(session, {
		"endless_mode": false,
		"pending_act1_complete": false,
		"quota_index": 5,
		"quota_paid": 0,
		"aether_energy": 320,
		"turbo_strike_unlocked": true,
		"turbo_strike_enabled": true,
	})
	assert_true(session.fire_orbital_strike(320), "repeat_q5_turbo_fires")
	presenter.step_sequence(0.22)
	presenter.step_sequence(0.15)
	hs_deadline = Time.get_ticks_msec() + 250
	while presenter.is_hitstop_active() and Time.get_ticks_msec() < hs_deadline:
		await process_frame
	presenter.step_sequence(0.50)
	assert_eq(presenter.get_current_beat(), OrbitalStrikePresenter.Beat.SETTLE, "repeat_q5_entered_beat4")
	assert_true(presenter.is_eerie_contrast_active(), "repeat_q5_enabled_eerie_contrast")
	presenter.step_sequence(0.50)
	assert_eq(presenter.get_current_beat(), OrbitalStrikePresenter.Beat.SETTLE, "repeat_q5_turbo_still_settling_at_0_50s")
	presenter.step_sequence(0.25)
	await process_frame
	assert_eq(session.get_state(), GameSession.State.ACT1_COMPLETE, "repeat_q5_enters_act1_complete")
	assert_eq(act1_signals[0], 1, "repeat_q5_does_not_reemit_act1_completed")

	# NEW CYCLE resets cycle state, emits new_cycle_started (NOT blackout_triggered), keeps permanent state!
	var legacy_before_reset: int = session.get_legacy_points()
	var biomes_before_reset: Array[String] = session.get_discovered_biomes()
	assert_true(session.start_new_cycle(), "new_cycle_succeeds_from_act1")
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "new_cycle_returns_to_station_hub")
	assert_eq(session.get_quota_index(), 1, "new_cycle_resets_to_q1")
	assert_false(session.get_economy_state().endless_mode, "new_cycle_clears_endless_mode")
	assert_false(session.get_economy_state().pending_act1_complete, "new_cycle_clears_pending_act1")
	assert_eq(session.get_pending_perk_drafts(), 0, "new_cycle_clears_queued_drafts")
	assert_eq(session.get_planet_restoration(), 0.0, "new_cycle_resets_restoration")
	assert_eq(session.get_nebula_depletion(), 0.0, "new_cycle_resets_depletion")
	assert_eq(session.get_legacy_points(), legacy_before_reset, "new_cycle_keeps_all_legacy")
	assert_eq(session.get_discovered_biomes(), biomes_before_reset, "new_cycle_keeps_all_biomes")
	assert_true(session.get_economy_state().act1_completed, "new_cycle_keeps_act1_completed")
	assert_eq(new_cycle_signals[0], 1, "new_cycle_emits_new_cycle_started_once")
	assert_eq(blackout_signals[0], 0, "new_cycle_does_not_emit_blackout")

	# import_save_snapshot() with pending_act1_complete=true & pending_act1_is_repeat=true keeps "CYCLE COMPLETE"!
	session.start_siphon_run()
	await process_frame
	assert_eq(session.get_state(), GameSession.State.SIPHON_RUN, "import_setup_in_siphon_run")
	_import_session_overrides(session, {
		"endless_mode": false,
		"pending_act1_complete": true,
		"pending_act1_is_repeat": true,
		"pending_perk_drafts": 1,
		"quota_index": 6,
		"planet_restoration": 0.375,
		"nebula_depletion": 0.450,
	}, {"act1_completed": true, "legacy_points": 12})
	await process_frame
	assert_eq(session.get_state(), GameSession.State.ACT1_COMPLETE, "import_pending_act1_from_run_enters_act1_complete")
	assert_true(session.get_economy_state().pending_act1_is_repeat, "import_preserves_pending_act1_is_repeat")
	assert_eq(station.get_act1_complete_overlay().get_title_text(), "CYCLE COMPLETE", "import_repeat_keeps_cycle_complete_title")

	# import_save_snapshot() exiting ACT1_COMPLETE when pending_act1_complete=false -> PERK_DRAFT (if drafts>0) and STATION_HUB (if drafts==0).
	_import_session_overrides(session, {
		"pending_act1_complete": false,
		"pending_act1_is_repeat": false,
		"pending_perk_drafts": 1,
	})
	await process_frame
	assert_eq(session.get_state(), GameSession.State.PERK_DRAFT, "import_exit_act1_to_perk_draft_when_drafts_pending")
	assert_false(station.get_act1_complete_overlay().visible, "import_exit_act1_hides_overlay_for_perk_draft")
	_import_session_overrides(session, {
		"pending_act1_complete": true,
		"pending_act1_is_repeat": false,
		"pending_perk_drafts": 0,
	}, {"act1_completed": true})
	await process_frame
	assert_eq(session.get_state(), GameSession.State.ACT1_COMPLETE, "import_reenters_act1_complete_first_title")
	assert_eq(station.get_act1_complete_overlay().get_title_text(), "ACT 1 COMPLETE", "import_first_keeps_act1_complete_title")
	_import_session_overrides(session, {
		"pending_act1_complete": false,
		"pending_perk_drafts": 0,
	})
	await process_frame
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "import_exit_act1_to_station_hub_when_no_drafts")
	assert_false(station.get_act1_complete_overlay().visible, "import_exit_act1_hides_overlay_for_station")

	presenter.set_auto_step_enabled(true)
	await _unmount_main_session(session)

	# import_save_snapshot() with pending_act1_complete=true directly from State.TITLE enters ACT1_COMPLETE cleanly!
	var title_fake := FakePlatformBridge.new()
	var services: PlatformServicesNode = _get_platform_services()
	if services != null:
		services.set_bridge(title_fake)
	var title_packed := load("res://scenes/main.tscn") as PackedScene
	var title_session := title_packed.instantiate() as GameSession
	root.add_child(title_session)
	assert_eq(title_session.get_state(), GameSession.State.TITLE, "import_from_title_initial_state")
	_import_session_overrides(title_session, {
		"endless_mode": false,
		"pending_act1_complete": true,
		"pending_act1_is_repeat": true,
		"pending_perk_drafts": 0,
		"quota_index": 6,
		"planet_restoration": 0.375,
		"nebula_depletion": 0.450,
	}, {"act1_completed": true, "legacy_points": 12})
	await process_frame
	await process_frame
	assert_eq(title_session.get_state(), GameSession.State.ACT1_COMPLETE, "import_pending_act1_from_title_enters_act1_complete")
	assert_eq(title_session.get_station_hub().get_act1_complete_overlay().get_title_text(), "CYCLE COMPLETE", "import_from_title_keeps_cycle_complete_title")
	await _unmount_main_session(title_session)
	return true


func test_narrative_toast_layer_input_passthrough_pause_and_once_only_beats() -> bool:
	# Direct narrative_beat_triggered signal assertion for run_start on first boot.
	var boot_fake := FakePlatformBridge.new()
	boot_fake.device_type = "desktop"
	var services: PlatformServicesNode = _get_platform_services()
	if services != null:
		services.set_bridge(boot_fake)
	var boot_packed := load("res://scenes/main.tscn") as PackedScene
	var boot_session := boot_packed.instantiate() as GameSession
	var boot_beats: Array[String] = []
	boot_session.narrative_beat_triggered.connect(func(beat_id: String, _line: String) -> void:
		boot_beats.append(beat_id)
	)
	root.add_child(boot_session)
	await process_frame
	await process_frame
	assert_eq(boot_beats, [NarrativeCatalog.BEAT_RUN_START] as Array[String], "boot_emits_run_start_signal_once")
	await _unmount_main_session(boot_session)

	var fake := FakePlatformBridge.new()
	fake.device_type = "desktop"
	fake.rewarded_supported = true
	fake.rewarded_result = true
	var vp: SubViewport = await _mount_viewport_session(fake, Vector2i(1280, 720))
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "toast_session_instantiates")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	var beats_fired: Array[String] = []
	session.narrative_beat_triggered.connect(func(beat_id: String, _line: String) -> void:
		beats_fired.append(beat_id)
	)

	var toast: NarrativeToast = session.get_narrative_toast()
	var hud: SiphonRunHud = session.get_hud()
	var station: StationHub = session.get_station_hub()
	assert_not_null(toast, "main_scene_has_narrative_toast")
	if toast == null:
		await _unmount_viewport_session(vp)
		return true

	# Layer ordering: strictly above StationHub (5) and strictly below SiphonRunHud/PauseOverlay (10).
	assert_eq(toast.layer, 9, "toast_layer_is_9")
	assert_gt(float(toast.layer), float(station.layer), "toast_above_station_hub")
	assert_lt(float(toast.layer), float(hud.layer), "toast_below_hud_and_pause")

	# On boot into first Siphon Run, run_start should have fired ONCE.
	# Note: signal connected after _mount_session's deferred boot, so verify seen_narrative_beats & toast state.
	assert_true(session.get_economy_state().has_seen_narrative(NarrativeCatalog.BEAT_RUN_START), "boot_records_run_start_beat")
	assert_true(toast.is_toast_visible(), "boot_shows_run_start_toast")
	assert_eq(toast.get_active_beat_id(), NarrativeCatalog.BEAT_RUN_START, "boot_toast_matches_run_start")
	assert_eq(toast.get_active_line_text(), NarrativeCatalog.get_line(NarrativeCatalog.BEAT_RUN_START), "boot_toast_line_exact")

	# Shared Dr. Nara portrait exists and uses zero emoji.
	var portrait := toast.find_child("DrNaraPortrait", true, false) as DrNaraPortrait
	assert_not_null(portrait, "toast_contains_shared_dr_nara_portrait")

	# EVERY Control inside NarrativeToast MUST have MOUSE_FILTER_IGNORE and never grab focus!
	var toast_root: Control = toast.get_toast_root()
	assert_eq(toast_root.mouse_filter, Control.MOUSE_FILTER_IGNORE, "toast_root_ignores_mouse")
	for node: Node in toast_root.find_children("*", "Control", true, false):
		var c := node as Control
		if c != null:
			assert_eq(c.mouse_filter, Control.MOUSE_FILTER_IGNORE, "toast_child_ignores_mouse_%s" % c.name)
	assert_true(vp.gui_get_focus_owner() == null, "toast_never_grabs_focus")

	# Touch/mouse over toast still steers MiningRig (zero input blocking!).
	var rig: MiningRig = session.get_arena().get_mining_rig()
	var pos_before_toast_move: Vector2 = rig.global_position
	var toast_center: Vector2 = toast.get_panel_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = toast_center
	motion.global_position = toast_center
	vp.push_input(motion)
	for _i: int in range(6):
		await physics_frame
	assert_gt(rig.global_position.x, pos_before_toast_move.x + 1.0, "mouse_over_toast_still_steers_rig")

	# Auto-dismiss timer freezes while paused and finishes cleanly on resume.
	var rem_before_pause: float = toast.get_remaining_sec()
	fake.simulate_pause(true)
	await process_frame
	toast.step_timer(3.0)
	assert_eq(toast.get_remaining_sec(), rem_before_pause, "toast_timer_frozen_while_paused")
	assert_true(toast.is_toast_visible(), "toast_stays_visible_while_paused")
	fake.simulate_pause(false)
	await process_frame
	toast.step_timer(NarrativeToast.DISPLAY_DURATION_SEC + 0.1)
	assert_false(toast.is_toast_visible(), "toast_auto_dismisses_after_duration")

	# Repeat Siphon Run does NOT re-trigger run_start.
	session.request_manual_warp()
	await process_frame
	session.start_siphon_run()
	await process_frame
	assert_eq(beats_fired.size(), 0, "repeat_run_does_not_retrigger_run_start")

	# First strike triggers first_strike ONCE (2nd strike does NOT).
	session.request_manual_warp()
	await process_frame
	_import_session_overrides(session, {
		"aether_energy": 60,
		"quota_index": 1,
		"quota_paid": 0,
		"runs_remaining": 3,
		"strikes_fired_count": 0,
	})
	var presenter: OrbitalStrikePresenter = station.get_presenter()
	presenter.set_auto_step_enabled(false)
	assert_true(session.fire_orbital_strike(15), "toast_strike_1_fires")
	await _finish_active_strike(session)
	assert_eq(beats_fired, [NarrativeCatalog.BEAT_FIRST_STRIKE] as Array[String], "strike_1_triggers_first_strike_once")
	assert_true(toast.is_toast_visible(), "strike_1_shows_toast")
	assert_eq(toast.get_active_beat_id(), NarrativeCatalog.BEAT_FIRST_STRIKE, "strike_1_toast_id")
	assert_true(session.fire_orbital_strike(15), "toast_strike_2_fires")
	await _finish_active_strike(session)
	assert_eq(beats_fired, [NarrativeCatalog.BEAT_FIRST_STRIKE] as Array[String], "strike_2_does_not_retrigger")

	# First biome discovery triggers first_biome ONCE, stays hidden/deferred during PERK_DRAFT,
	# then displays on returning cleanly to STATION_HUB; 2nd biome discovery does NOT re-trigger!
	assert_true(session.fire_orbital_strike(15), "toast_strike_3_finishes_q1")
	await _finish_active_strike(session)
	assert_eq(session.get_state(), GameSession.State.PERK_DRAFT, "toast_enters_perk_draft_q1")
	assert_false(toast.is_toast_visible(), "toast_hidden_while_perk_draft_open")
	_import_session_overrides(session, {
		"pending_perk_drafts": 2,
		"current_draft_options": [PerkCatalog.ID_CRYSTAL_FOREST, PerkCatalog.ID_ION_AURORA, PerkCatalog.ID_SHOCKWAVE_VENT] as Array[String],
	})
	assert_true(session.select_perk(PerkCatalog.ID_CRYSTAL_FOREST), "toast_pick_first_biome")
	assert_eq(beats_fired, [NarrativeCatalog.BEAT_FIRST_STRIKE, NarrativeCatalog.BEAT_FIRST_BIOME] as Array[String], "first_biome_triggers_once")
	assert_false(toast.is_toast_visible(), "first_biome_toast_deferred_while_perk_draft_active")
	_import_session_overrides(session, {
		"pending_perk_drafts": 1,
		"current_draft_options": [PerkCatalog.ID_ION_AURORA, PerkCatalog.ID_SHOCKWAVE_VENT, PerkCatalog.ID_OVERCHARGE_CHAIN] as Array[String],
	})
	assert_true(session.select_perk(PerkCatalog.ID_ION_AURORA), "toast_pick_second_biome")
	assert_eq(beats_fired.size(), 2, "second_biome_does_not_retrigger_first_biome")
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "toast_returned_to_station_after_drafts")
	assert_true(toast.is_toast_visible(), "deferred_first_biome_toast_shows_after_perk_draft")
	assert_eq(toast.get_active_beat_id(), NarrativeCatalog.BEAT_FIRST_BIOME, "deferred_toast_shows_first_biome")

	# Active toast is hidden when BlackoutOverlay appears at deadline.
	_import_session_overrides(session, {"runs_remaining": 0, "quota_index": 1, "quota_paid": 0, "aether_energy": 0})
	await process_frame
	assert_true(station.get_blackout_overlay().visible, "toast_deadline_shows_blackout_overlay")
	assert_false(toast.is_toast_visible(), "toast_hidden_over_blackout_overlay")

	# Act 1 completion fires act1_complete signal ONCE & hides duplicate floating toast!
	_import_session_overrides(session, {
		"quota_index": 5,
		"quota_paid": 0,
		"runs_remaining": 3,
		"aether_energy": 320,
		"endless_mode": false,
		"pending_act1_complete": false,
	})
	toast.show_beat(NarrativeCatalog.BEAT_FIRST_BIOME, NarrativeCatalog.get_line(NarrativeCatalog.BEAT_FIRST_BIOME), false)
	assert_true(toast.is_toast_visible(), "pre_act1_toast_visible")
	assert_true(session.fire_orbital_strike(320), "toast_q5_strike_fires")
	await _finish_active_strike(session)
	assert_eq(session.get_state(), GameSession.State.ACT1_COMPLETE, "toast_entered_act1_complete")
	assert_eq(beats_fired, [
		NarrativeCatalog.BEAT_FIRST_STRIKE,
		NarrativeCatalog.BEAT_FIRST_BIOME,
		NarrativeCatalog.BEAT_ACT1_COMPLETE,
	] as Array[String], "act1_complete_fires_beat_once")
	assert_false(toast.is_toast_visible(), "act1_complete_suppresses_duplicate_floating_toast")

	# Cycle 2 repeat Q5 does NOT re-emit act1_complete!
	assert_true(session.start_new_cycle(), "toast_start_new_cycle")
	_import_session_overrides(session, {
		"quota_index": 5,
		"quota_paid": 0,
		"aether_energy": 320,
		"endless_mode": false,
		"pending_act1_complete": false,
	})
	assert_true(session.fire_orbital_strike(320), "toast_cycle2_q5_fires")
	await _finish_active_strike(session)
	assert_eq(beats_fired.size(), 3, "cycle2_q5_does_not_reemit_act1_complete")
	assert_eq(session.get_economy_state().seen_narrative_beats.size(), 4, "all_4_beats_recorded_once")

	# Deferral test A: Strike 1 completing Q1 immediately defers first_strike behind PerkDraftOverlay,
	# then displays first_strike after picking a tactical perk!
	_import_session_overrides(session, {
		"quota_index": 1,
		"quota_paid": 0,
		"runs_remaining": 3,
		"aether_energy": 45,
		"strikes_fired_count": 0,
		"pending_act1_complete": false,
		"pending_perk_drafts": 0,
		"current_draft_options": [] as Array[String],
	}, {
		"seen_narrative_beats": [NarrativeCatalog.BEAT_RUN_START] as Array[String],
		"discovered_biomes": [] as Array[String],
	})
	# Exit ACT1_COMPLETE cleanly back to STATION_HUB via import above.
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "defer_setup_in_station_hub")
	assert_true(session.fire_orbital_strike(45), "defer_strike1_finishes_q1")
	await _finish_active_strike(session)
	assert_eq(session.get_state(), GameSession.State.PERK_DRAFT, "defer_strike1_opens_perk_draft")
	assert_false(toast.is_toast_visible(), "defer_strike1_never_covers_perk_draft")
	_import_session_overrides(session, {
		"pending_perk_drafts": 1,
		"current_draft_options": [PerkCatalog.ID_SHOCKWAVE_VENT, PerkCatalog.ID_OVERCHARGE_CHAIN, PerkCatalog.ID_MAGNETIC_SURGE] as Array[String],
	})
	assert_true(session.select_perk(PerkCatalog.ID_SHOCKWAVE_VENT), "defer_pick_tactical_perk")
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "defer_returned_to_station_hub")
	assert_true(toast.is_toast_visible(), "defer_first_strike_shown_after_perk_draft")
	assert_eq(toast.get_active_beat_id(), NarrativeCatalog.BEAT_FIRST_STRIKE, "defer_toast_id_is_first_strike")

	# Deferral test B: first_strike on a deadline-still-unpaid last-chance strike stays hidden over BlackoutOverlay
	# and appears once extra-run ad clears the deadline!
	_import_session_overrides(session, {
		"quota_index": 1,
		"quota_paid": 0,
		"runs_remaining": 0,
		"extra_run_ad_used": false,
		"aether_energy": 15,
		"strikes_fired_count": 0,
	}, {
		"seen_narrative_beats": [NarrativeCatalog.BEAT_RUN_START] as Array[String],
	})
	toast.hide_toast()
	assert_true(station.get_blackout_overlay().visible, "defer_blackout_visible_for_last_chance")
	assert_true(session.fire_orbital_strike(15), "defer_last_chance_strike_fires")
	await _finish_active_strike(session)
	assert_true(station.get_blackout_overlay().visible, "defer_blackout_still_visible_after_short_strike")
	assert_false(toast.is_toast_visible(), "defer_first_strike_never_covers_blackout")
	assert_true(session.request_extra_run_ad(), "defer_extra_run_ad_clears_deadline")
	assert_false(station.get_blackout_overlay().visible, "defer_blackout_hidden_after_ad")
	assert_true(toast.is_toast_visible(), "defer_first_strike_shown_after_blackout_clears")
	assert_eq(toast.get_active_beat_id(), NarrativeCatalog.BEAT_FIRST_STRIKE, "defer_blackout_toast_id_is_first_strike")

	# Pre-#7 save guard: already has 1 discovered biome -> discovering 2nd biome does NOT fire BEAT_FIRST_BIOME!
	beats_fired.clear()
	_import_session_overrides(session, {
		"quota_index": 1,
		"quota_paid": 0,
		"runs_remaining": 3,
		"pending_perk_drafts": 1,
		"current_draft_options": [PerkCatalog.ID_ION_AURORA, PerkCatalog.ID_SHOCKWAVE_VENT, PerkCatalog.ID_OVERCHARGE_CHAIN] as Array[String],
	}, {
		"discovered_biomes": [PerkCatalog.BIOME_CRYSTAL_FOREST] as Array[String],
		"seen_narrative_beats": [NarrativeCatalog.BEAT_RUN_START] as Array[String],
	})
	assert_true(session.select_perk(PerkCatalog.ID_ION_AURORA), "pre7_discover_second_biome")
	assert_false(beats_fired.has(NarrativeCatalog.BEAT_FIRST_BIOME), "pre7_second_biome_skips_first_biome_beat")
	assert_false(session.get_economy_state().has_seen_narrative(NarrativeCatalog.BEAT_FIRST_BIOME), "pre7_first_biome_remains_unseen")

	presenter.set_auto_step_enabled(true)
	await _unmount_viewport_session(vp)
	return true


func test_act1_complete_overlay_ui_mutex_steam_flag_and_end_to_end() -> bool:
	var fake := FakePlatformBridge.new()
	fake.external_links_allowed = true
	var vp: SubViewport = await _mount_viewport_session(fake, Vector2i(1280, 720))
	var session := vp.get_child(0) as GameSession
	assert_not_null(session, "act1_ui_session_instantiates")
	if session == null:
		await _unmount_viewport_session(vp)
		return true

	var station: StationHub = session.get_station_hub()
	var presenter: OrbitalStrikePresenter = station.get_presenter()
	presenter.set_auto_step_enabled(false)
	var overlay: Act1CompleteOverlay = station.get_act1_complete_overlay()
	assert_not_null(overlay, "station_has_act1_complete_overlay")
	if overlay == null:
		presenter.set_auto_step_enabled(true)
		await _unmount_viewport_session(vp)
		return true

	assert_false(overlay.visible, "act1_overlay_hidden_initially")

	# Complete Q5 with 1 discovered biome and Steam links ALLOWED.
	session.request_manual_warp()
	await process_frame
	_import_session_overrides(session, {
		"quota_index": 5,
		"quota_paid": 0,
		"aether_energy": 320,
		"planet_restoration": 0.30,
		"nebula_depletion": 0.36,
		"endless_mode": false,
		"pending_act1_complete": false,
	}, {
		"legacy_points": 8,
		"discovered_biomes": [PerkCatalog.BIOME_CRYSTAL_FOREST] as Array[String],
	})
	station.open_upgrade_panel()
	await process_frame
	assert_true(session.fire_orbital_strike(320), "act1_ui_q5_fires")
	await _finish_active_strike(session)
	await process_frame

	assert_eq(session.get_state(), GameSession.State.ACT1_COMPLETE, "act1_ui_in_act1_complete")
	assert_true(overlay.visible, "act1_ui_overlay_visible")
	assert_false(station.get_upgrade_panel().visible, "act1_ui_hides_upgrade_panel")
	assert_false(station.get_blackout_overlay().visible, "act1_ui_hides_blackout_overlay")
	assert_false(station.get_perk_draft_overlay().visible, "act1_ui_hides_perk_draft_overlay")
	assert_false(session.get_narrative_toast().is_toast_visible(), "act1_ui_suppresses_floating_toast")

	# Mutual exclusion & disabled background controls.
	station.open_upgrade_panel()
	assert_false(station.get_upgrade_panel().visible, "act1_ui_blocks_upgrade_panel_open")
	assert_true(station.get_upgrades_button().disabled, "act1_ui_disables_upgrades_button")
	assert_true(station.get_fire_beam_button().disabled, "act1_ui_disables_fire_button")
	assert_true(station.get_launch_run_button().disabled, "act1_ui_disables_launch_button")
	assert_true(station.get_turbo_toggle_button().disabled, "act1_ui_disables_turbo_button")

	# Stats, shared Dr. Nara portrait, closing line, and title.
	assert_eq(overlay.get_title_text(), "ACT 1 COMPLETE", "act1_ui_title_first_cycle")
	var stats_text: String = overlay.get_stats_summary_text()
	assert_true(stats_text.contains("37.5%"), "act1_ui_shows_earth_37_5")
	assert_true(stats_text.contains("Depleted: 45.0%"), "act1_ui_shows_depleted_45_0")
	assert_false(stats_text.contains("Nebula:"), "act1_ui_replaces_nebula_label_with_depleted")
	assert_true(stats_text.contains("12"), "act1_ui_shows_legacy_12")
	assert_true(stats_text.contains("1/2"), "act1_ui_shows_biomes_1_of_2")
	assert_not_null(overlay.find_child("DrNaraPortrait", true, false) as DrNaraPortrait, "act1_ui_reuses_dr_nara_portrait")
	assert_eq(overlay.get_narrative_line_text(), NarrativeCatalog.get_line(NarrativeCatalog.BEAT_ACT1_COMPLETE), "act1_ui_shows_closing_line")

	# Focus safety & pause/resume.
	assert_eq(vp.gui_get_focus_owner(), overlay.get_continue_endless_button(), "act1_ui_focuses_continue_endless")
	fake.simulate_pause(true)
	await process_frame
	assert_true(overlay.get_continue_endless_button().disabled, "act1_ui_pause_disables_endless_btn")
	assert_true(overlay.get_new_cycle_button().disabled, "act1_ui_pause_disables_new_cycle_btn")
	assert_true(overlay.get_steam_button().disabled, "act1_ui_pause_disables_steam_btn")
	assert_true(vp.gui_get_focus_owner() != overlay.get_continue_endless_button(), "act1_ui_pause_releases_focus")
	fake.simulate_pause(false)
	await process_frame
	assert_eq(vp.gui_get_focus_owner(), overlay.get_continue_endless_button(), "act1_ui_resume_restores_focus")

	# Steam button VISIBLE & fires open_external_url when external_links_allowed == true!
	assert_true(overlay.get_steam_button().visible, "act1_ui_steam_visible_when_allowed")
	overlay.get_steam_button().pressed.emit()
	assert_eq(fake.opened_urls.size(), 1, "act1_ui_steam_click_opens_url")

	# Click CONTINUE ENDLESS -> closes overlay, opens Q5 PERK_DRAFT!
	overlay.get_continue_endless_button().pressed.emit()
	await process_frame
	assert_false(overlay.visible, "act1_ui_endless_hides_overlay")
	assert_true(session.get_economy_state().endless_mode, "act1_ui_endless_flag_enabled")
	assert_eq(session.get_state(), GameSession.State.PERK_DRAFT, "act1_ui_endless_opens_perk_draft")
	await _pick_first_perk_if_pending(session, false)

	# Now test external_links_allowed == false AND repeat cycle title + NEW CYCLE button!
	fake.external_links_allowed = false
	_import_session_overrides(session, {
		"endless_mode": false,
		"pending_act1_complete": false,
		"quota_index": 5,
		"quota_paid": 0,
		"aether_energy": 320,
	})
	assert_true(session.fire_orbital_strike(320), "act1_ui_repeat_q5_fires")
	await _finish_active_strike(session)
	await process_frame
	assert_true(overlay.visible, "act1_ui_repeat_overlay_visible")
	assert_eq(overlay.get_title_text(), "CYCLE COMPLETE", "act1_ui_repeat_title_cycle_complete")
	assert_true(overlay.get_narrative_line_text() != NarrativeCatalog.get_line(NarrativeCatalog.BEAT_ACT1_COMPLETE), "act1_ui_repeat_uses_neutral_line")
	assert_eq(_has_clean_visible_copy(overlay), 0, "act1_ui_repeat_clean_copy")
	assert_false(overlay.get_steam_button().visible, "act1_ui_steam_hidden_when_disallowed")
	assert_true(overlay.get_steam_button().disabled, "act1_ui_steam_disabled_when_disallowed")

	# Click NEW CYCLE -> closes overlay, resets to Q1 in STATION_HUB keeping Legacy & Biomes!
	overlay.get_new_cycle_button().pressed.emit()
	await process_frame
	assert_false(overlay.visible, "act1_ui_new_cycle_hides_overlay")
	assert_eq(session.get_state(), GameSession.State.STATION_HUB, "act1_ui_new_cycle_enters_station")
	assert_eq(session.get_quota_index(), 1, "act1_ui_new_cycle_resets_q1")
	assert_gt(float(session.get_legacy_points()), 12.0, "act1_ui_new_cycle_keeps_legacy")

	presenter.set_auto_step_enabled(true)
	await _unmount_viewport_session(vp)
	return true
