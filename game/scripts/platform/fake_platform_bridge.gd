class_name FakePlatformBridge
extends PlatformBridge
## Deterministic in-memory PlatformBridge test double.
## Zero disk or network I/O; records lifecycle/ad/save calls and exposes helpers
## to simulate portal pause and audio events in headless tests.

var stored_data: String = ""
var device_type: String = "desktop"
var language: String = "en"
var audio_enabled: bool = true
var external_links_allowed: bool = true
var open_url_result: bool = true
var rewarded_supported: bool = false
var interstitial_result: bool = false
var rewarded_result: bool = false
var save_should_succeed: bool = true

var init_count: int = 0
var game_ready_count: int = 0
var gameplay_start_count: int = 0
var gameplay_stop_count: int = 0
var lifecycle_events: Array[String] = []
var saved_payloads: Array[String] = []
var interstitial_calls: int = 0
var rewarded_calls: Array[String] = []
var opened_urls: Array[String] = []


func init() -> void:
	init_count += 1


func notify_game_ready() -> void:
	game_ready_count += 1
	lifecycle_events.append("game_ready")


func notify_gameplay_start() -> void:
	gameplay_start_count += 1
	lifecycle_events.append("gameplay_start")


func notify_gameplay_stop() -> void:
	gameplay_stop_count += 1
	lifecycle_events.append("gameplay_stop")


func save_data(json_payload: String) -> bool:
	if not save_should_succeed:
		return false
	stored_data = json_payload
	saved_payloads.append(json_payload)
	return true


func load_data() -> String:
	return stored_data


func show_interstitial() -> bool:
	interstitial_calls += 1
	ad_state_changed.emit("interstitial", "opened")
	ad_state_changed.emit("interstitial", "closed" if interstitial_result else "failed")
	return interstitial_result


func is_rewarded_supported() -> bool:
	return rewarded_supported


func show_rewarded(placement_id: String) -> bool:
	rewarded_calls.append(placement_id)
	ad_state_changed.emit("rewarded", "opened")
	if rewarded_result:
		ad_state_changed.emit("rewarded", "rewarded")
		ad_state_changed.emit("rewarded", "closed")
	else:
		ad_state_changed.emit("rewarded", "failed")
	return rewarded_result


func get_device_type() -> String:
	return device_type


func get_language() -> String:
	return language


func is_audio_enabled() -> bool:
	return audio_enabled


func is_external_links_allowed() -> bool:
	return external_links_allowed


func open_external_url(url: String) -> bool:
	var trimmed: String = url.strip_edges()
	if trimmed.is_empty() or not trimmed.begins_with("https://"):
		return false
	if not external_links_allowed or not open_url_result:
		return false
	opened_urls.append(trimmed)
	return true


func simulate_pause(paused: bool) -> void:
	pause_changed.emit(paused)


func simulate_audio_enabled(enabled: bool) -> void:
	audio_enabled = enabled
	audio_enabled_changed.emit(enabled)


func simulate_ad_state(state: String, ad_type: String = "rewarded") -> void:
	ad_state_changed.emit(ad_type, state)
