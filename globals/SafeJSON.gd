extends Node


static func save_json(path: String, data: Dictionary) -> bool:
	var tmp_path := path + ".tmp"
	var bak_path := path + ".bak"

	# 1) Write to tmp
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		push_error("SafeJSON: Cannot open tmp file: " + tmp_path)
		#Data.print("SafeJSON: Cannot open tmp file: " + tmp_path)
		return false

	var json := JSON.stringify(data)
	f.store_string(json)
	f.flush()
	f.close()

	# 2) Backup old file
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, bak_path)

	# 3) Atomic replace
	DirAccess.remove_absolute(path)
	DirAccess.rename_absolute(tmp_path, path)

	return true


static func load_json(path: String) -> Dictionary:
	var data = _load_json_file(path)
	if data != null:
		return data

	# fallback to backup
	var bak_path := path + ".bak"
	if FileAccess.file_exists(bak_path):
		push_warning("SafeJSON: Main file invalid, using backup: " + path)
		#Data.print("SafeJSON: Main file invalid, using backup: " + path)
		data = _load_json_file(bak_path)
		if data != null:
			return data

	push_error("SafeJSON: Failed to load JSON and backup: " + path)
	#Data.print("SafeJSON: Failed to load JSON and backup: " + path)
	return {}
	
	
static func _load_json_file(path: String):
		if not FileAccess.file_exists(path):
			return null

		var f := FileAccess.open(path, FileAccess.READ)
		if f == null:
			return null

		var text := f.get_as_text()
		f.close()

		var parsed = JSON.parse_string(text)
		if typeof(parsed) != TYPE_DICTIONARY:
			return null

		return parsed


static func cleanup_tmp_files(folder: String):
	var dir := DirAccess.open(folder)
	if dir == null:
		return

	dir.list_dir_begin()
	var f := dir.get_next()
	while f != "":
		if f.ends_with(".tmp"):
			DirAccess.remove_absolute(folder + "/" + f)
		f = dir.get_next()
	dir.list_dir_end()
