class_name LocalPlatformBridge
extends PlatformBridge
## Local desktop / standalone implementation of PlatformBridge.
## Only this adapter touches user:// directly; portal adapters in later issues
## swap this out behind PlatformServices without touching gameplay code.

var save_path: String = "user://save.json"
var _initialized: bool = false
var _audio_enabled: bool = true


func init() -> void:
	_initialized = true


func save_data(json_payload: String) -> bool:
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_error("LocalPlatformBridge: failed to open %s for writing (err=%d)" % [
			save_path,
			FileAccess.get_open_error(),
		])
		return false
	file.store_string(json_payload)
	file.flush()
	return true


func load_data() -> String:
	if not FileAccess.file_exists(save_path):
		return ""
	var file := FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		push_error("LocalPlatformBridge: failed to open %s for reading (err=%d)" % [
			save_path,
			FileAccess.get_open_error(),
		])
		return ""
	return file.get_as_text()


func show_interstitial() -> bool:
	return false


func is_rewarded_supported() -> bool:
	return false


func show_rewarded(_placement_id: String) -> bool:
	return false


func get_device_type() -> String:
	if OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios"):
		return "mobile"
	return "desktop"


func get_language() -> String:
	return "en"


func is_audio_enabled() -> bool:
	return _audio_enabled


func is_external_links_allowed() -> bool:
	return true
