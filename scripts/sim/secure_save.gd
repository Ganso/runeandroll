extends RefCounted

static var failed := false
static var recovered := false


static func _read(path: String, valid: Callable) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	var data: Variant = parser.data
	if data is Dictionary and not data.is_empty() and valid.call(data):
		return data
	return {}


static func read(path: String, valid: Callable) -> Dictionary:
	var data := _read(path, valid)
	if not data.is_empty():
		return data
	data = _read(path + ".bak", valid)
	if not data.is_empty():
		recovered = true
	elif FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak"):
		failed = true
	return data


static func _replace(path: String, text: String) -> Error:
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(text)
	file.flush()
	var error := file.get_error()
	file.close()
	if error == OK and FileAccess.get_file_as_string(temp) != text:
		error = ERR_FILE_CANT_WRITE
	if error == OK:
		error = DirAccess.rename_absolute(temp, path)
	if error != OK:
		DirAccess.remove_absolute(temp)
	return error


static func write(path: String, data: Dictionary, valid: Callable) -> Error:
	if not valid.call(data):
		failed = true
		return ERR_INVALID_DATA
	var text := JSON.stringify(data)
	var old := _read(path, valid)
	var error := OK
	# Never rotate a broken primary over a known good backup.
	if not old.is_empty():
		if JSON.stringify(old) == text and FileAccess.file_exists(path + ".bak"):
			return OK
		error = _replace(path + ".bak", JSON.stringify(old))
	elif _read(path + ".bak", valid).is_empty():
		error = _replace(path + ".bak", text)
	if error == OK:
		error = _replace(path, text)
	if error != OK:
		failed = true
	return error


static func clear(path: String) -> void:
	for suffix in ["", ".bak", ".tmp", ".bak.tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
