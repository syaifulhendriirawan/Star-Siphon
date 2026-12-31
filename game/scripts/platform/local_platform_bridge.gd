class_name LocalPlatformBridge
extends PlatformBridge
## Local desktop / standalone implementation of PlatformBridge.
## Only this adapter touches user:// directly; portal adapters in later issues
## swap this out behind PlatformServices without touching gameplay code.

var save_path: String = "user://save.json"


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


func get_device_type() -> String:
	return resolve_device_type(
		OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios"),
		OS.has_feature("web"),
		OS.has_feature("web_android") or OS.has_feature("web_ios"),
		DisplayServer.is_touchscreen_available()
	)


func open_external_url(url: String) -> bool:
	var trimmed: String = url.strip_edges()
	if trimmed.is_empty() or not trimmed.begins_with("https://"):
		return false
	if not is_external_links_allowed():
		return false
	if DisplayServer.get_name() == "headless":
		return false
	return OS.shell_open(trimmed) == OK


static func resolve_device_type(
	is_mobile_native: bool,
	is_web: bool,
	is_web_mobile: bool,
	has_touchscreen: bool
) -> String:
	if is_mobile_native or is_web_mobile or (is_web and has_touchscreen):
		return "mobile"
	return "desktop"
