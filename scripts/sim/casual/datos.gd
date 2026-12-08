class_name CasualData
extends RefCounted
# Ported from Notrunner d7c689923e2c9f364e5edbbffd9956fe47b55416.
# Dulce Voltaje's data (docs/versiones/DULCE_VOLTAJE.md): data/m3.json (points, rewards, schedule,
# boosters, achievements) and data/m3_formas.json (board shapes). Pure: loaded once, read by the
# board, the levels and the progress.

static var _cfg := {}
static var _shapes := {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/casual/m3.json"))
	return _cfg


static func shapes() -> Dictionary:
	if _shapes.is_empty():
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/casual/m3_formas.json"))
		d.erase("_doc")
		_shapes = d
	return _shapes


static func points(key: String) -> int:
	return int(cfg().puntos[key])
