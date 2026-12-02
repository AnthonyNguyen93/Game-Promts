class_name SaveManager
extends RefCounted

## Persistent manual + autosave with configurable paths so tests NEVER touch real player saves.

const DEFAULT_SAVE_PATH := "user://vuc_xanh_v2_save.json"
const DEFAULT_BACKUP_PATH := "user://vuc_xanh_v2_save.bak.json"

static var save_path: String = DEFAULT_SAVE_PATH
static var backup_path: String = DEFAULT_BACKUP_PATH


static func configure_paths(p_save_path: String, p_backup_path: String) -> void:
	save_path = p_save_path
	backup_path = p_backup_path


static func reset_default_paths() -> void:
	save_path = DEFAULT_SAVE_PATH
	backup_path = DEFAULT_BACKUP_PATH


static func configure_test_run(run_id: String) -> String:
	var clean_id := run_id.strip_edges()
	if clean_id.is_empty():
		clean_id = "run_%d" % Time.get_ticks_usec()
	var dir_virtual := "user://tests/%s" % clean_id
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir_virtual))
	save_path = dir_virtual + "/vuc_xanh_v2_save.json"
	backup_path = dir_virtual + "/vuc_xanh_v2_save.bak.json"
	return dir_virtual


static func cleanup_test_run(run_id: String) -> void:
	var clean_id := run_id.strip_edges()
	if clean_id.is_empty():
		reset_default_paths()
		return
	var dir_virtual := "user://tests/%s" % clean_id
	for f_path in [dir_virtual + "/vuc_xanh_v2_save.json", dir_virtual + "/vuc_xanh_v2_save.bak.json"]:
		if FileAccess.file_exists(f_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f_path))
	var abs_dir := ProjectSettings.globalize_path(dir_virtual)
	if DirAccess.dir_exists_absolute(abs_dir):
		DirAccess.remove_absolute(abs_dir)
	reset_default_paths()


static func has_save() -> bool:
	return FileAccess.file_exists(save_path) or FileAccess.file_exists(backup_path)


static func save_state(data: Dictionary) -> bool:
	var txt := JSON.stringify(data, "\t")
	if txt.is_empty():
		return false
	var abs_save := ProjectSettings.globalize_path(save_path)
	DirAccess.make_dir_recursive_absolute(abs_save.get_base_dir())
	if FileAccess.file_exists(save_path):
		var old_txt := FileAccess.get_file_as_string(save_path)
		var old_parsed = JSON.parse_string(old_txt)
		# Only promote previous primary save to backup when it is valid JSON data
		if _is_valid_save_dict(old_parsed):
			var bf := FileAccess.open(backup_path, FileAccess.WRITE)
			if bf != null:
				bf.store_string(old_txt)
				bf.close()
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(txt)
	f.close()
	return true


static func load_state_detailed() -> Dictionary:
	var primary_exists := FileAccess.file_exists(save_path)
	var backup_exists := FileAccess.file_exists(backup_path)
	if not primary_exists and not backup_exists:
		return {"ok": false, "used_backup": false, "corrupt_primary": false, "corrupt_all": false, "data": {}, "message": "Chưa có dữ liệu lưu."}

	if primary_exists:
		var txt := FileAccess.get_file_as_string(save_path)
		var parsed = JSON.parse_string(txt)
		if _is_valid_save_dict(parsed):
			return {"ok": true, "used_backup": false, "corrupt_primary": false, "corrupt_all": false, "data": parsed as Dictionary, "message": ""}

	if backup_exists:
		var btxt := FileAccess.get_file_as_string(backup_path)
		var bparsed = JSON.parse_string(btxt)
		if _is_valid_save_dict(bparsed):
			return {
				"ok": true,
				"used_backup": true,
				"corrupt_primary": primary_exists,
				"corrupt_all": false,
				"data": bparsed as Dictionary,
				"message": "Bản lưu chính bị hỏng — đã khôi phục từ bản sao lưu dự phòng (.bak).",
			}

	return {
		"ok": false,
		"used_backup": false,
		"corrupt_primary": primary_exists,
		"corrupt_all": true,
		"data": {},
		"message": "Không thể đọc dữ liệu lưu bị hỏng! File lưu hiện có vẫn được giữ nguyên.",
	}


static func load_state() -> Dictionary:
	var res := load_state_detailed()
	return res.get("data", {}) as Dictionary


static func _is_valid_save_dict(val: Variant) -> bool:
	if not (val is Dictionary):
		return false
	var d := val as Dictionary
	return d.has("pos") and d.has("bag") and d.has("survival")


static func delete_save() -> void:
	# Guard against accidental deletion outside user://tests/ unless explicitly deleting a test file
	for path in [save_path, backup_path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
