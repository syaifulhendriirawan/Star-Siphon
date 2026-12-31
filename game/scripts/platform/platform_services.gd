extends Node
## Autoload singleton hosting the single PlatformBridge boundary.
## Registered FIRST in [autoload] so portal SDKs initialize before any scene.

signal pause_changed(paused: bool)
signal audio_enabled_changed(enabled: bool)
signal ad_state_changed(ad_type: String, state: String)

var bridge: PlatformBridge = null


func _ready() -> void:
	if bridge == null:
		set_bridge(_create_default_bridge())
	print("Star-Siphon PlatformServices ready (v%s, device=%s)" % [
		str(ProjectSettings.get_setting("application/config/version", "0.1.0")),
		bridge.get_device_type(),
	])


func set_bridge(new_bridge: PlatformBridge) -> void:
	if new_bridge == null:
		push_error("PlatformServices.set_bridge: new_bridge cannot be null")
		return
	_disconnect_bridge(bridge)
	bridge = new_bridge
	_connect_bridge(bridge)
	bridge.init()


func reset_to_default() -> void:
	set_bridge(_create_default_bridge())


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
