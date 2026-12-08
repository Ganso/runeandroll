class_name I18n
extends RefCounted
## Bilingual localization helper (Spanish / English) with system locale detection and persistence.

const SETTINGS_PATH := "user://idioma.json"

static var _lang: String = ""
static var _cache: Dictionary = {}


static func saved_language() -> String:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return ""
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
	if parsed is Dictionary:
		var code := str(parsed.get("lang", "")).to_lower()
		if code in ["es", "en"]:
			return code
	return ""


static func lang() -> String:
	if _lang == "":
		_lang = saved_language()
		if _lang == "":
			_lang = "es" if OS.get_locale().to_lower().begins_with("es") else "en"
	return _lang


static func is_en() -> bool:
	return lang() == "en"


static func set_lang(code: String, persist: bool = true) -> void:
	var norm := "en" if code.to_lower().begins_with("en") else "es"
	_lang = norm
	if persist:
		var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify({"lang": norm}))
			f.flush()
			f.close()


static func pick(es_text: String, en_text: String) -> String:
	return en_text if is_en() else es_text


static func _load_table(code: String) -> Dictionary:
	if _cache.has(code):
		return _cache[code]
	var path := "res://textos/%s.json" % code
	var out := {}
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if parsed is Dictionary:
				out = parsed
	_cache[code] = out
	return out


static func t(key: String, args: Array = []) -> String:
	var table := _load_table(lang())
	var txt := str(table.get(key, ""))
	if txt == "":
		txt = str(_load_table("es").get(key, key))
	if not args.is_empty():
		return txt % args
	return txt
