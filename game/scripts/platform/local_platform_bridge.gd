class_name LocalPlatformBridge
extends PlatformBridge
## Local desktop / standalone implementation of PlatformBridge.
## Only this adapter touches user:// directly; portal adapters in later issues
## swap this out behind PlatformServices without touching gameplay code.

var save_path: String = "user://save.json"
var _recovered_from_backup: bool = false


func save_data(json_payload: String) -> bool:
	if not _is_valid_save_envelope(json_payload):
		print("LocalPlatformBridge: refused to save invalid save envelope payload")
		return false
	var tmp_path: String = save_path + ".tmp"
	var bak_path: String = save_path + ".bak"
	var abs_save: String = ProjectSettings.globalize_path(save_path)
	var abs_tmp: String = ProjectSettings.globalize_path(tmp_path)
	var abs_bak: String = ProjectSettings.globalize_path(bak_path)

	var tmp_file: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if tmp_file == null:
		push_warning("LocalPlatformBridge: failed to open %s for writing (err=%d)" % [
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
		push_warning("LocalPlatformBridge: failed writing %s (err=%d)" % [tmp_path, write_err])
		return false

	var rotated_to_backup: bool = false
	if FileAccess.file_exists(save_path):
		var existing_text: String = _read_file_text(save_path)
		if _is_valid_save_envelope(existing_text):
			var bak_err: Error = DirAccess.rename_absolute(abs_save, abs_bak)
			if bak_err != OK:
				_remove_if_exists(abs_tmp)
				push_warning("LocalPlatformBridge: failed rotating %s to backup (err=%d)" % [save_path, bak_err])
				return false
			rotated_to_backup = true
		else:
			print("LocalPlatformBridge: primary %s invalid; preserving existing backup" % save_path)

	var swap_err: Error = DirAccess.rename_absolute(abs_tmp, abs_save)
	if swap_err != OK:
		_remove_if_exists(abs_tmp)
		if rotated_to_backup and FileAccess.file_exists(abs_bak) and not FileAccess.file_exists(abs_save):
			var rollback_err: Error = DirAccess.rename_absolute(abs_bak, abs_save)
			if rollback_err != OK:
				push_warning("LocalPlatformBridge: failed rolling back %s to %s (err=%d)" % [
					bak_path,
					save_path,
					rollback_err,
				])
		push_warning("LocalPlatformBridge: failed committing %s to %s (err=%d)" % [tmp_path, save_path, swap_err])
		return false
	return true


func load_data() -> String:
	_recovered_from_backup = false
	var candidates: Array[String] = [save_path, save_path + ".bak"]
	for candidate: String in candidates:
		if not FileAccess.file_exists(candidate):
			continue
		var text: String = _read_file_text(candidate)
		if _is_valid_save_envelope(text):
			if candidate != save_path:
				_recovered_from_backup = true
				print("LocalPlatformBridge: recovered valid save from %s" % candidate)
			return text
		print("LocalPlatformBridge: ignoring invalid save file %s" % candidate)
	return ""


func did_recover_from_backup() -> bool:
	return _recovered_from_backup


func _read_file_text(path: String) -> String:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("LocalPlatformBridge: failed to open %s for reading (err=%d)" % [
			path,
			FileAccess.get_open_error(),
		])
		return ""
	var content: String = file.get_as_text()
	file.close()
	return content


func _is_valid_save_envelope(payload: String) -> bool:
	if payload.strip_edges().is_empty():
		return false
	var parser := JSON.new()
	if parser.parse(payload) != OK or not (parser.data is Dictionary):
		return false
	var data: Dictionary = parser.data as Dictionary
	if (
		not data.has("schema_version")
		or not (data.get("cycle", null) is Dictionary)
		or not (data.get("permanent", null) is Dictionary)
	):
		return false
	var raw_ver: Variant = data["schema_version"]
	var ver_type: int = typeof(raw_ver)
	if ver_type != TYPE_INT and ver_type != TYPE_FLOAT:
		return false
	var ver_f: float = float(raw_ver)
	return is_finite(ver_f) and ver_f == floorf(ver_f) and int(ver_f) >= 1


func _remove_if_exists(abs_path: String) -> void:
	if FileAccess.file_exists(abs_path):
		var err: Error = DirAccess.remove_absolute(abs_path)
		if err != OK:
			push_warning("LocalPlatformBridge: failed removing %s (err=%d)" % [abs_path, err])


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
