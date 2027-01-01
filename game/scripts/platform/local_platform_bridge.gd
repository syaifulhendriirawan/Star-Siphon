class_name LocalPlatformBridge
extends PlatformBridge
## Local desktop / standalone implementation of PlatformBridge.
## Only this adapter touches user:// directly; portal adapters in later issues
## swap this out behind PlatformServices without touching gameplay code.

var save_path: String = "user://save.json"


func save_data(json_payload: String) -> bool:
	if not _is_valid_json_dict(json_payload):
		print("LocalPlatformBridge: refused to save non-object or invalid JSON payload")
		return false
	var tmp_path: String = save_path + ".tmp"
	var bak_path: String = save_path + ".bak"
	var abs_save: String = ProjectSettings.globalize_path(save_path)
	var abs_tmp: String = ProjectSettings.globalize_path(tmp_path)
	var abs_bak: String = ProjectSettings.globalize_path(bak_path)

	var tmp_file: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if tmp_file == null:
		push_error("LocalPlatformBridge: failed to open %s for writing (err=%d)" % [
			tmp_path,
			FileAccess.get_open_error(),
		])
		return false
	var wrote_ok: bool = tmp_file.store_string(json_payload)
	tmp_file.flush()
	var write_err: Error = tmp_file.get_error()
	tmp_file.close()
	if not wrote_ok or write_err != OK:
		_remove_if_exists(abs_tmp)
		print("LocalPlatformBridge: failed writing %s (err=%d)" % [tmp_path, write_err])
		return false

	if FileAccess.file_exists(save_path):
		var existing_text: String = _read_file_text(save_path)
		if _is_valid_json_dict(existing_text):
			var bak_err: Error = DirAccess.rename_absolute(abs_save, abs_bak)
			if bak_err != OK:
				_remove_if_exists(abs_tmp)
				print("LocalPlatformBridge: failed rotating %s to backup (err=%d)" % [save_path, bak_err])
				return false
		else:
			print("LocalPlatformBridge: primary %s invalid; preserving existing backup" % save_path)

	var swap_err: Error = DirAccess.rename_absolute(abs_tmp, abs_save)
	if swap_err != OK:
		_remove_if_exists(abs_tmp)
		print("LocalPlatformBridge: failed committing %s to %s (err=%d)" % [tmp_path, save_path, swap_err])
		return false
	return true


func load_data() -> String:
	var candidates: Array[String] = [save_path, save_path + ".bak"]
	for candidate: String in candidates:
		if not FileAccess.file_exists(candidate):
			continue
		var text: String = _read_file_text(candidate)
		if _is_valid_json_dict(text):
			if candidate != save_path:
				print("LocalPlatformBridge: recovered valid save from %s" % candidate)
			return text
		print("LocalPlatformBridge: ignoring invalid save file %s" % candidate)
	return ""


func _read_file_text(path: String) -> String:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		print("LocalPlatformBridge: failed to open %s for reading (err=%d)" % [
			path,
			FileAccess.get_open_error(),
		])
		return ""
	var content: String = file.get_as_text()
	file.close()
	return content


func _is_valid_json_dict(payload: String) -> bool:
	if payload.strip_edges().is_empty():
		return false
	var parser := JSON.new()
	return parser.parse(payload) == OK and parser.data is Dictionary


func _remove_if_exists(abs_path: String) -> void:
	if FileAccess.file_exists(abs_path):
		DirAccess.remove_absolute(abs_path)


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
