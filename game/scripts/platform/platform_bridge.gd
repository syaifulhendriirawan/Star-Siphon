class_name PlatformBridge
extends RefCounted
## Single external integration contract for Star-Siphon (Working Title).
## Gameplay code talks exclusively to this interface via PlatformServices so
## Playgama, CrazyGames, local desktop, and Steam exports stay cleanly separated.

signal pause_changed(paused: bool)
signal audio_enabled_changed(enabled: bool)
signal ad_state_changed(ad_type: String, state: String)


func init() -> void:
	pass


func notify_game_ready() -> void:
	pass


func notify_gameplay_start() -> void:
	pass


func notify_gameplay_stop() -> void:
	pass


func save_data(_json_payload: String) -> bool:
	return false


func load_data() -> String:
	return ""


func did_recover_from_backup() -> bool:
	return false


func show_interstitial() -> bool:
	return false


func is_rewarded_supported() -> bool:
	return false


func show_rewarded(_placement_id: String) -> bool:
	return false


func get_device_type() -> String:
	return "desktop"


func get_language() -> String:
	return "en"


func is_audio_enabled() -> bool:
	return true


func is_external_links_allowed() -> bool:
	return true


func open_external_url(_url: String) -> bool:
	return false
