class_name PlatformServicesNode
extends Node
## Autoload singleton hosting the single PlatformBridge boundary.
## Registered FIRST in [autoload] so portal SDKs initialize before any scene.

signal pause_changed(paused: bool)
signal audio_enabled_changed(enabled: bool)
signal ad_state_changed(ad_type: String, state: String)

var _bridge: PlatformBridge = null


func _ready() -> void:
	if _bridge == null:
		set_bridge(_create_default_bridge())
	print("Star-Siphon PlatformServices ready (v%s, device=%s)" % [
		str(ProjectSettings.get_setting("application/config/version", "0.1.0")),
		get_device_type(),
	])


func get_bridge() -> PlatformBridge:
	return _bridge


func set_bridge(new_bridge: PlatformBridge) -> void:
	if new_bridge == null:
		push_error("PlatformServices.set_bridge: new_bridge cannot be null")
		return
	_disconnect_bridge(_bridge)
	_bridge = new_bridge
	_connect_bridge(_bridge)
	_bridge.init()


func reset_to_default() -> void:
	set_bridge(_create_default_bridge())


func notify_game_ready() -> void:
	if _bridge != null:
		_bridge.notify_game_ready()


func notify_gameplay_start() -> void:
	if _bridge != null:
		_bridge.notify_gameplay_start()


func notify_gameplay_stop() -> void:
	if _bridge != null:
		_bridge.notify_gameplay_stop()


func save_data(json_payload: String) -> bool:
	if _bridge == null:
		return false
	return _bridge.save_data(json_payload)


func load_data() -> String:
	if _bridge == null:
		return ""
	return _bridge.load_data()


func show_interstitial() -> bool:
	if _bridge == null:
		return false
	return _bridge.show_interstitial()


func is_rewarded_supported() -> bool:
	if _bridge == null:
		return false
	return _bridge.is_rewarded_supported()


func show_rewarded(placement_id: String) -> bool:
	if _bridge == null:
		return false
	return _bridge.show_rewarded(placement_id)


func get_device_type() -> String:
	if _bridge == null:
		return "desktop"
	return _bridge.get_device_type()


func get_language() -> String:
	if _bridge == null:
		return "en"
	return _bridge.get_language()


func is_audio_enabled() -> bool:
	if _bridge == null:
		return true
	return _bridge.is_audio_enabled()


func is_external_links_allowed() -> bool:
	if _bridge == null:
		return true
	return _bridge.is_external_links_allowed()


func open_external_url(url: String) -> bool:
	if _bridge == null or not is_external_links_allowed():
		return false
	return _bridge.open_external_url(url)


func _create_default_bridge() -> PlatformBridge:
	return LocalPlatformBridge.new()


func _connect_bridge(target: PlatformBridge) -> void:
	if target == null:
		return
	if not target.pause_changed.is_connected(_on_bridge_pause_changed):
		target.pause_changed.connect(_on_bridge_pause_changed)
	if not target.audio_enabled_changed.is_connected(_on_bridge_audio_enabled_changed):
		target.audio_enabled_changed.connect(_on_bridge_audio_enabled_changed)
	if not target.ad_state_changed.is_connected(_on_bridge_ad_state_changed):
		target.ad_state_changed.connect(_on_bridge_ad_state_changed)


func _disconnect_bridge(target: PlatformBridge) -> void:
	if target == null:
		return
	if target.pause_changed.is_connected(_on_bridge_pause_changed):
		target.pause_changed.disconnect(_on_bridge_pause_changed)
	if target.audio_enabled_changed.is_connected(_on_bridge_audio_enabled_changed):
		target.audio_enabled_changed.disconnect(_on_bridge_audio_enabled_changed)
	if target.ad_state_changed.is_connected(_on_bridge_ad_state_changed):
		target.ad_state_changed.disconnect(_on_bridge_ad_state_changed)


func _on_bridge_pause_changed(paused: bool) -> void:
	pause_changed.emit(paused)


func _on_bridge_audio_enabled_changed(enabled: bool) -> void:
	audio_enabled_changed.emit(enabled)


func _on_bridge_ad_state_changed(ad_type: String, state: String) -> void:
	ad_state_changed.emit(ad_type, state)
